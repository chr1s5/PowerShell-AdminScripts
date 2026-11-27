#Requires -Version 5.1
#Requires -RunAsAdministrator
#Requires -Modules BitLocker
<#
.SYNOPSIS
    Backs up BitLocker recovery password protectors to Active Directory Domain Services.
.DESCRIPTION
    Processes every mounted BitLocker volume by default. Displays mount points and protector IDs
    with -Verbose. Run on a domain-joined Windows computer with access to AD DS.
.PARAMETER MountPoint
    Limits the backup to the specified mount points, such as C: and D:.
.EXAMPLE
    .\Backup-BitlockerRecoveryKeyToAD.ps1 -MountPoint C: -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateNotNullOrEmpty()]
    [string[]]$MountPoint
)

$volumeParameters = @{ ErrorAction = 'Stop' }
if ($PSBoundParameters.ContainsKey('MountPoint')) {
    $volumeParameters.MountPoint = $MountPoint
}

foreach ($volume in Get-BitLockerVolume @volumeParameters) {
    if (-not $volume.MountPoint) {
        Write-Verbose 'Skipping a volume without a mount point.'
        continue
    }

    foreach ($protector in $volume.KeyProtector) {
        if ($protector.KeyProtectorType -ne 'RecoveryPassword') {
            continue
        }

        $target = '{0} ({1})' -f $volume.MountPoint, $protector.KeyProtectorId
        if ($PSCmdlet.ShouldProcess($target, 'Back up BitLocker protector to AD DS')) {
            Backup-BitLockerKeyProtector -MountPoint $volume.MountPoint -KeyProtectorId $protector.KeyProtectorId -Confirm:$false -ErrorAction Stop | Out-Null
            Write-Verbose "Backed up BitLocker protector for $target."
        }
    }
}
