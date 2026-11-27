#Requires -Version 5.1
<#
.SYNOPSIS
    Reports free space on Windows fixed drives that have drive letters.
.DESCRIPTION
    Queries the local machine by default. Supply an existing CIM session to query a remote host.
    Use -LowSpaceOnly to return only drives at or below the free-space threshold.
.EXAMPLE
    .\Get-WindowsDiskSpace.ps1 -LowSpaceOnly -ThresholdPercent 15
#>
[CmdletBinding()]
param(
    [Microsoft.Management.Infrastructure.CimSession]$CimSession,

    [ValidateRange(0, 100)]
    [double]$ThresholdPercent = 15,

    [switch]$LowSpaceOnly
)

$query = @{ ClassName = 'Win32_LogicalDisk'; Filter = 'DriveType = 3'; ErrorAction = 'Stop' }
if ($CimSession) { $query.CimSession = $CimSession }

foreach ($disk in Get-CimInstance @query | Sort-Object DeviceID) {
    if ($disk.Size -le 0 -or $null -eq $disk.FreeSpace) {
        continue
    }
    $percentFree = 100 * ([double]$disk.FreeSpace / $disk.Size)
    $lowSpace = $percentFree -le $ThresholdPercent
    if (-not $LowSpaceOnly -or $lowSpace) {
        [pscustomobject]@{
            ComputerName = $disk.SystemName
            Drive        = $disk.DeviceID
            Label        = $disk.VolumeName
            SizeBytes    = $disk.Size
            FreeBytes    = $disk.FreeSpace
            PercentFree  = [math]::Round($percentFree, 2)
            LowSpace     = $lowSpace
        }
    }
}
