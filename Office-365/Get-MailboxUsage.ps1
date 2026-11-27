#Requires -Version 7.4
#Requires -Modules @{ ModuleName = 'ExchangeOnlineManagement'; ModuleVersion = '3.5.0' }
<#
.SYNOPSIS
    Reports mailbox size and item count from Exchange Online.
.DESCRIPTION
    Connect using Connect-ExchangeOnline before running. By default reports primary user and shared
    mailboxes. Size in bytes is included when Exchange supplies it in the serialized statistics.
.EXAMPLE
    .\Get-MailboxUsage.ps1 -CsvPath .\mailbox-usage.csv
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string[]]$Identity,

    [ValidateNotNullOrEmpty()]
    [string]$CsvPath
)

. "$PSScriptRoot/Private/ExchangeOnline.ps1"
Assert-ExchangeOnlineConnection

$mailboxes = if ($Identity) {
    foreach ($mailboxId in $Identity) {
        Get-AdminExchangeMailbox -Identity $mailboxId
    }
} else {
    Get-EXOMailbox -RecipientTypeDetails UserMailbox, SharedMailbox -ResultSize Unlimited -ErrorAction Stop
}

$report = foreach ($mailbox in $mailboxes) {
    $address = [string]$mailbox.PrimarySmtpAddress
    if ([string]::IsNullOrWhiteSpace($address)) {
        throw "Mailbox '$($mailbox.DisplayName)' has no primary SMTP address."
    }

    $statistics = Get-EXOMailboxStatistics -PrimarySmtpAddress $address -ErrorAction Stop
    $sizeText = [string]$statistics.TotalItemSize
    $bytes = $null
    if ($sizeText -match '\((?<size>[0-9][0-9\p{Zs}.,]*)\s+[^)]+\)\s*$') {
        $bytes = [long]($Matches.size -replace '[^0-9]', '')
    }

    [pscustomobject]@{
        DisplayName          = $mailbox.DisplayName
        PrimarySmtpAddress   = $address
        RecipientTypeDetails = $mailbox.RecipientTypeDetails
        TotalItemSize        = $sizeText
        TotalItemSizeBytes   = $bytes
        ItemCount            = $statistics.ItemCount
    }
}

$report = $report | Sort-Object TotalItemSizeBytes -Descending
if ($CsvPath -and $report) {
    $report | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding utf8 -NoClobber -ErrorAction Stop
}
$report
