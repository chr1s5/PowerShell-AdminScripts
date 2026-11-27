#Requires -Version 7.4
#Requires -Modules @{ ModuleName = 'ExchangeOnlineManagement'; ModuleVersion = '3.5.0' }
<#
.SYNOPSIS
    Sets the Outlook on the web HTML signature for specific Exchange Online mailboxes.
.DESCRIPTION
    Connect using Connect-ExchangeOnline first. This script uses the documented signature settings
    for organizations where roaming signatures are already postponed. Confirm that Outlook on the
    web uses these settings in your tenant before running. Pass a UTF-8 HTML file.
.EXAMPLE
    .\Set-Office365Signature.ps1 -Identity alex@example.com -HtmlPath .\Signature.htm -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string[]]$Identity,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$HtmlPath
)

$html = Get-Content -LiteralPath $HtmlPath -Raw -Encoding utf8 -ErrorAction Stop
if ([string]::IsNullOrWhiteSpace($html)) {
    throw 'The signature file is empty.'
}

. "$PSScriptRoot/Private/ExchangeOnline.ps1"
Assert-ExchangeOnlineConnection
$organization = Get-OrganizationConfig -ErrorAction Stop
if ($organization.PostponeRoamingSignaturesUntilLater -ne $true) {
    throw 'The tenant does not report postponed roaming signatures. This script requires the legacy Outlook on the web signature settings.'
}

$addresses = foreach ($mailboxId in $Identity) {
    $mailbox = Get-AdminExchangeMailbox -Identity $mailboxId -RecipientType UserMailbox
    [string]$mailbox.PrimarySmtpAddress
}

foreach ($address in $addresses | Sort-Object -Unique) {
    if ($PSCmdlet.ShouldProcess($address, 'Set Outlook on the web signature and enable it for new messages')) {
        Set-MailboxMessageConfiguration -Identity $address -SignatureHtml $html -AutoAddSignature $true -Confirm:$false -ErrorAction Stop
    }
}
