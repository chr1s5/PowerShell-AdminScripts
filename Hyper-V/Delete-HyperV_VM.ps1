#Requires -Version 5.1
#Requires -Modules Hyper-V
<#
.SYNOPSIS
    Removes virtual machines listed in a CSV from the local Hyper-V host.
.DESCRIPTION
    Validates all VM names before making changes. Each VM must be shut down first.
    Hyper-V removes the VM configuration and handles any checkpoints. Virtual hard disks are retained.
.PARAMETER CsvPath
    Path to a CSV with a Name column containing the exact VM names.
.PARAMETER Delimiter
    CSV field separator. Defaults to semicolon for compatibility with existing VM lists.
.EXAMPLE
    .\Delete-HyperV_VM.ps1 -CsvPath .\VMs.csv -WhatIf
.NOTES
    Original script by ALBERT Jean-Marc.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [char]$Delimiter = ';'
)

$records = @(Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -ErrorAction Stop)
if ($records.Count -eq 0 -or 'Name' -notin $records[0].PSObject.Properties.Name) {
    throw 'The CSV must contain a Name column and at least one virtual machine.'
}

$vmsByName = @{}
foreach ($vm in Get-VM -ErrorAction Stop) {
    if ($vmsByName.ContainsKey($vm.Name)) {
        $vmsByName[$vm.Name] = $null
    } else {
        $vmsByName[$vm.Name] = $vm
    }
}

$seenIds = [System.Collections.Generic.HashSet[guid]]::new()
$targets = foreach ($record in $records) {
    if ([string]::IsNullOrWhiteSpace($record.Name)) {
        throw 'The CSV contains an empty virtual machine name.'
    }

    if (-not $vmsByName.ContainsKey($record.Name)) {
        throw "No local virtual machine named '$($record.Name)' was found."
    }

    $vm = $vmsByName[$record.Name]
    if (-not $vm) {
        throw "More than one local virtual machine is named '$($record.Name)'."
    }

    if ($vm.State -ne 'Off') {
        throw "Virtual machine '$($vm.Name)' must be shut down before removal."
    }

    if ($seenIds.Add($vm.Id)) {
        $vm
    }
}

foreach ($vm in $targets) {
    if ($PSCmdlet.ShouldProcess($vm.Name, 'Remove Hyper-V virtual machine')) {
        $currentVm = Get-VM -Id $vm.Id -ErrorAction Stop
        if ($currentVm.State -ne 'Off') {
            throw "Virtual machine '$($vm.Name)' changed state before removal."
        }
        Remove-VM -VM $currentVm -Confirm:$false -ErrorAction Stop
    }
}
