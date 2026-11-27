#Requires -Version 7.4
#Requires -Modules @{ ModuleName = 'ExchangeOnlineManagement'; ModuleVersion = '3.5.0' }
<#
.SYNOPSIS
    Grants Full Access and optional Send As on Exchange Online shared mailboxes.
.DESCRIPTION
    Connect using Connect-ExchangeOnline first. CSV columns are UserEmailAddress, SharedboxName,
    SendAs and Automapping. The last two accept Yes/No, Oui/Non or True/False. Existing Full Access
    and its automapping setting are preserved. This script only grants rights.
.EXAMPLE
    .\Add-DelegationRights.ps1 -CsvPath .\delegation.csv -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [char]$Delimiter = ';'
)

. "$PSScriptRoot/Private/ExchangeOnline.ps1"

function ConvertFrom-DelegationFlag {
    param([string]$Value, [string]$Column, [bool]$Default)
    if ([string]::IsNullOrWhiteSpace($Value)) {
        return $Default
    }
    switch ($Value.Trim()) {
        { $_ -in 'Yes', 'Oui', 'True' } { return $true }
        { $_ -in 'No', 'Non', 'False' } { return $false }
        default { throw "Invalid value '$Value' in column '$Column'." }
    }
}

$rows = @(Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding utf8 -ErrorAction Stop)
$requiredColumns = 'UserEmailAddress', 'SharedboxName', 'SendAs', 'Automapping'
if (-not $rows -or ($requiredColumns | Where-Object { $_ -notin $rows[0].PSObject.Properties.Name })) {
    throw "The CSV needs at least one row and these columns: $($requiredColumns -join ', ')."
}

$requested = foreach ($row in $rows) {
    if ([string]::IsNullOrWhiteSpace($row.UserEmailAddress) -or [string]::IsNullOrWhiteSpace($row.SharedboxName)) {
        throw 'Each row needs a delegate and a shared mailbox.'
    }
    [pscustomobject]@{
        Delegate    = $row.UserEmailAddress.Trim()
        Mailbox     = $row.SharedboxName.Trim()
        SendAs      = ConvertFrom-DelegationFlag $row.SendAs SendAs $false
        AutoMapping = ConvertFrom-DelegationFlag $row.Automapping Automapping $true
    }
}

Assert-ExchangeOnlineConnection
$seen = @{}
$grants = foreach ($request in $requested) {
    $mailbox = Get-AdminExchangeMailbox -Identity $request.Mailbox -RecipientType SharedMailbox
    $delegates = @(Get-EXORecipient -Identity $request.Delegate -ErrorAction Stop)
    if ($delegates.Count -ne 1 -or -not $delegates[0].PrimarySmtpAddress) {
        throw "Expected one mail-enabled delegate for '$($request.Delegate)'."
    }

    $address = [string]$mailbox.PrimarySmtpAddress
    $delegate = [string]$delegates[0].PrimarySmtpAddress
    $key = "$address|${delegate}"
    if ($seen.ContainsKey($key)) {
        $prior = $seen[$key]
        if ($request.SendAs -ne $prior.SendAs -or $request.AutoMapping -ne $prior.AutoMapping) {
            throw "Conflicting requests for '$delegate' on '$address'."
        }
        continue
    }
    $seen[$key] = $request

    $fullAccess = @(Get-MailboxPermission -Identity $address -User $delegate -ErrorAction Stop |
        Where-Object { 'FullAccess' -in $_.AccessRights })
    if ($fullAccess | Where-Object Deny) {
        throw "A Full Access deny entry exists for '$delegate' on '$address'."
    }
    $needsSendAs = $false
    if ($request.SendAs) {
        $sendAs = @(Get-RecipientPermission -Identity $address -Trustee $delegate -ErrorAction Stop |
            Where-Object { 'SendAs' -in $_.AccessRights })
        if ($sendAs | Where-Object AccessControlType -eq 'Deny') {
            throw "A Send As deny entry exists for '$delegate' on '$address'."
        }
        $needsSendAs = -not $sendAs
    }

    [pscustomobject]@{
        Mailbox         = $address
        Delegate        = $delegate
        NeedsFullAccess = -not $fullAccess
        NeedsSendAs     = $needsSendAs
        AutoMapping     = $request.AutoMapping
    }
}

foreach ($grant in $grants) {
    $target = "$($grant.Delegate) on $($grant.Mailbox)"
    if ($grant.NeedsFullAccess -and $PSCmdlet.ShouldProcess($target, 'Grant Full Access')) {
        Add-MailboxPermission -Identity $grant.Mailbox -User $grant.Delegate -AccessRights FullAccess -InheritanceType All -AutoMapping:$grant.AutoMapping -Confirm:$false -ErrorAction Stop | Out-Null
    }
    if ($grant.NeedsSendAs -and $PSCmdlet.ShouldProcess($target, 'Grant Send As')) {
        Add-RecipientPermission -Identity $grant.Mailbox -Trustee $grant.Delegate -AccessRights SendAs -Confirm:$false -ErrorAction Stop | Out-Null
    }
}
