#Requires -Version 7.4
#Requires -Modules @{ ModuleName = 'ExchangeOnlineManagement'; ModuleVersion = '3.5.0' }
<#
.SYNOPSIS
    Reports Exchange Online shared-mailbox sent-items settings.
.DESCRIPTION
    Connect using Connect-ExchangeOnline first. Use -EnableCopy with explicit mailbox identities to
    enable both settings. Running without -EnableCopy only reads settings.
.EXAMPLE
    .\Get-CopyOnSharedboxForSendAsAndSendOnBehalfMessage.ps1
.EXAMPLE
    .\Get-CopyOnSharedboxForSendAsAndSendOnBehalfMessage.ps1 -Identity help@example.com -EnableCopy -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Report')]
param(
    [Parameter(ParameterSetName = 'Report')]
    [Parameter(Mandatory, ParameterSetName = 'Enable')]
    [ValidateNotNullOrEmpty()]
    [string[]]$Identity,

    [Parameter(Mandatory, ParameterSetName = 'Enable')]
    [switch]$EnableCopy
)

. "$PSScriptRoot/Private/ExchangeOnline.ps1"
Assert-ExchangeOnlineConnection

$mailboxes = if ($Identity) {
    foreach ($mailboxId in $Identity) {
        $mailbox = Get-AdminExchangeMailbox -Identity $mailboxId -RecipientType SharedMailbox
        Get-Mailbox -Identity $mailbox.PrimarySmtpAddress -ErrorAction Stop
    }
} else {
    Get-Mailbox -RecipientTypeDetails SharedMailbox -ResultSize Unlimited -ErrorAction Stop
}

foreach ($mailbox in $mailboxes | Sort-Object -Property PrimarySmtpAddress -Unique) {
    $address = [string]$mailbox.PrimarySmtpAddress
    $sendAs = $mailbox.MessageCopyForSentAsEnabled
    $sendOnBehalf = $mailbox.MessageCopyForSendOnBehalfEnabled

    if ($EnableCopy -and (-not $sendAs -or -not $sendOnBehalf) -and
        $PSCmdlet.ShouldProcess($address, 'Enable shared-mailbox copies for Send As and Send on Behalf')) {
        Set-Mailbox -Identity $address -MessageCopyForSentAsEnabled $true -MessageCopyForSendOnBehalfEnabled $true -Confirm:$false -ErrorAction Stop
        $sendAs = $true
        $sendOnBehalf = $true
    }

    [pscustomobject]@{
        PrimarySmtpAddress                = $address
        MessageCopyForSentAsEnabled       = $sendAs
        MessageCopyForSendOnBehalfEnabled = $sendOnBehalf
    }
}
