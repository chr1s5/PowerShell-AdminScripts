#Requires -Version 5.1
#Requires -RunAsAdministrator
#Requires -Modules Microsoft.PowerShell.LocalAccounts
<#
.SYNOPSIS
    Creates a local Windows user and grants membership in the local Administrators group.
.DESCRIPTION
    If the named local account already exists, adds membership if needed and preserves its password
    and settings. Requires 64-bit PowerShell on a 64-bit Windows installation.
.PARAMETER Name
    Exact local account name.
.PARAMETER Password
    SecureString used when creating the account.
.PARAMETER Description
    Optional description for a newly created account.
.EXAMPLE
    .\Create-LocalAdminAccount.ps1 -Name 'OpsAdmin' -Password (Read-Host -AsSecureString 'New password') -WhatIf
.NOTES
    Original script by ALBERT Jean-Marc.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Name,

    [Parameter(Mandatory)]
    [ValidateNotNull()]
    [securestring]$Password,

    [ValidateLength(0, 48)]
    [string]$Description
)

$administrators = Get-LocalGroup -SID 'S-1-5-32-544' -ErrorAction Stop
$account = Get-LocalUser -ErrorAction Stop | Where-Object { $_.Name -eq $Name }
$members = @(Get-LocalGroupMember -Group $administrators -ErrorAction Stop)
if ($account -and $account.SID -in $members.SID) {
    Write-Verbose "'$Name' is already a member of '$($administrators.Name)'."
    return
}

$operation = "Add local account to '$($administrators.Name)'"
if (-not $account) {
    $operation = "Create local account and add it to '$($administrators.Name)'"
}

if ($PSCmdlet.ShouldProcess("$env:COMPUTERNAME\$Name", $operation)) {
    if (-not $account) {
        $newUserParameters = @{ Name = $Name; Password = $Password; ErrorAction = 'Stop' }
        if ($PSBoundParameters.ContainsKey('Description')) {
            $newUserParameters.Description = $Description
        }
        $account = New-LocalUser @newUserParameters -Confirm:$false
    }

    Add-LocalGroupMember -Group $administrators -Member $account -Confirm:$false -ErrorAction Stop
    Write-Verbose "Added '$Name' to '$($administrators.Name)'."
}
