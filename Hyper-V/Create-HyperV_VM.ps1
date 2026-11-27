#Requires -Version 5.1
#Requires -Modules Hyper-V
<#
.SYNOPSIS
    Creates blank Hyper-V virtual machines from a CSV on the local host.
.DESCRIPTION
    The CSV uses Name, DiskCapacityInGB, Generation, CPUNb, StartupRAMinMB, MinimumRAMinMB
    and SwitchName. The root directory and the virtual switch must already exist. An empty
    SwitchName creates a disconnected VM. VMs are powered off by default.
    If Hyper-V fails after creating a VM, inspect that VM before retrying the row.
.EXAMPLE
    .\Create-HyperV_VM.ps1 -CsvPath .\VMs.csv -VmRoot 'D:\Hyper-V' -WhatIf
.NOTES
    Original script by ALBERT Jean-Marc.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$VmRoot,

    [char]$Delimiter = ';',

    [switch]$Start
)

function ConvertTo-VmNumber {
    param([string]$Value, [string]$Column, [int]$UpperLimit = [int]::MaxValue)
    $number = 0
    if (-not [int]::TryParse($Value, [ref]$number) -or $number -lt 1 -or $number -gt $UpperLimit) {
        throw "Invalid '$Column' value '$Value'. Expected an integer between 1 and $UpperLimit."
    }
    $number
}

$root = Get-Item -LiteralPath $VmRoot -ErrorAction Stop
if ($root -isnot [System.IO.DirectoryInfo]) {
    throw 'VmRoot must be an existing file-system directory.'
}

$rows = @(Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding utf8 -ErrorAction Stop)
$required = 'Name', 'DiskCapacityInGB', 'Generation', 'CPUNb', 'StartupRAMinMB', 'MinimumRAMinMB', 'SwitchName'
if (-not $rows -or ($required | Where-Object { $_ -notin $rows[0].PSObject.Properties.Name })) {
    throw "The CSV needs at least one row and these columns: $($required -join ', ')."
}

$existingVmNames = @(Get-VM -ErrorAction Stop | Select-Object -ExpandProperty Name)
$switches = @(Get-VMSwitch -ErrorAction Stop)
$seenNames = @{}
$machines = foreach ($row in $rows) {
    $name = ([string]$row.Name).Trim()
    if (-not $name -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name.EndsWith('.') -or
        $name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)') {
        throw "Invalid VM name '$name'."
    }

    $diskPath = Join-Path $root.FullName "$name.vhdx"
    if ($seenNames.ContainsKey($name) -or $name -in $existingVmNames -or (Test-Path -LiteralPath $diskPath -ErrorAction Stop)) {
        throw "VM '$name' is duplicated or a VM or VHDX already exists."
    }
    $seenNames[$name] = $true

    $switchName = ([string]$row.SwitchName).Trim()
    if ($switchName -and @($switches | Where-Object Name -eq $switchName).Count -ne 1) {
        throw "Expected one virtual switch named '$switchName'."
    }

    $memoryStartup = ConvertTo-VmNumber $row.StartupRAMinMB StartupRAMinMB
    $memoryMinimum = ConvertTo-VmNumber $row.MinimumRAMinMB MinimumRAMinMB $memoryStartup
    $parameters = @{
        Name               = $name
        Path               = $root.FullName
        Generation         = ConvertTo-VmNumber $row.Generation Generation 2
        MemoryStartupBytes = 1MB * $memoryStartup
        NewVHDPath         = $diskPath
        NewVHDSizeBytes    = 1GB * (ConvertTo-VmNumber $row.DiskCapacityInGB DiskCapacityInGB 65536)
    }
    if ($switchName) { $parameters.SwitchName = $switchName }

    [pscustomobject]@{
        Parameters         = $parameters
        ProcessorCount     = ConvertTo-VmNumber $row.CPUNb CPUNb
        MinimumMemoryBytes = 1MB * $memoryMinimum
    }
}

foreach ($machine in $machines) {
    $parameters = $machine.Parameters
    $operation = "Create Hyper-V VM and VHDX '$($parameters.NewVHDPath)'"
    if ($Start) { $operation += ' and start the VM' }
    if ($PSCmdlet.ShouldProcess($parameters.Name, $operation)) {
        $vm = New-VM @parameters -Confirm:$false -ErrorAction Stop
        Set-VMProcessor -VM $vm -Count $machine.ProcessorCount -ErrorAction Stop
        Set-VMMemory -VM $vm -DynamicMemoryEnabled $true -StartupBytes $parameters.MemoryStartupBytes -MinimumBytes $machine.MinimumMemoryBytes -ErrorAction Stop
        if ($Start) {
            Start-VM -VM $vm -ErrorAction Stop
        }
        Get-VM -Id $vm.Id -ErrorAction Stop
    }
}
