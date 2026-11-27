#Requires -Version 5.1
#Requires -RunAsAdministrator
#Requires -Modules Microsoft.PowerShell.LocalAccounts
<#
.SYNOPSIS
    Changes the password of the built-in local Administrator account.
.DESCRIPTION
    Looks up the built-in account by its SID, including on systems where the account was renamed.
    Requires 64-bit PowerShell on a 64-bit Windows installation.
.PARAMETER Password
    New password as a SecureString.
.EXAMPLE
    .\Replace-LocalAdminPassword.ps1 -Password (Read-Host -AsSecureString 'New password') -WhatIf
.NOTES
    Original script by ALBERT Jean-Marc.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNull()]
    [securestring]$Password
)

$administrator = Get-LocalUser -ErrorAction Stop | Where-Object { $_.SID.Value -like 'S-1-5-21-*-500' }
if (-not $administrator) {
    throw 'The built-in local Administrator account could not be found.'
}

if ($PSCmdlet.ShouldProcess("$env:COMPUTERNAME\$($administrator.Name)", 'Change password')) {
    Set-LocalUser -SID $administrator.SID -Password $Password -Confirm:$false -ErrorAction Stop
    Write-Verbose "Updated the password for '$($administrator.Name)'."
}
