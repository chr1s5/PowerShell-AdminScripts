#Requires -Version 7.4
<#
.SYNOPSIS
    Grants shared-mailbox permissions using Add-DelegationRights.ps1.
.DESCRIPTION
    Compatibility entry point for the previous shared-mailbox script. Connect using
    Connect-ExchangeOnline first. See Add-DelegationRights.ps1 for the CSV format.
.EXAMPLE
    .\Add-UserToSharedMailbox.ps1 -CsvPath .\delegation.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [char]$Delimiter = ';'
)

& "$PSScriptRoot/../Add-DelegationRights.ps1" @PSBoundParameters
