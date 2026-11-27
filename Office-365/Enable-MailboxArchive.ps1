#Requires -Version 7.4
#Requires -Modules @{ ModuleName = 'ExchangeOnlineManagement'; ModuleVersion = '3.5.0' }
<#
.SYNOPSIS
    Enables Exchange Online archives for selected user and shared mailboxes.
.DESCRIPTION
    Connect using Connect-ExchangeOnline first. Each mailbox needs an eligible license.
    Archive provisioning can take time. Existing archive GUIDs are left alone.
.EXAMPLE
    .\Enable-MailboxArchive.ps1 -Identity alex@example.com -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string[]]$Identity
)

. "$PSScriptRoot/Private/ExchangeOnline.ps1"
Assert-ExchangeOnlineConnection

$addresses = foreach ($mailboxId in $Identity) {
    $mailbox = Get-AdminExchangeMailbox -Identity $mailboxId -RecipientType UserMailbox, SharedMailbox
    $details = Get-Mailbox -Identity $mailbox.PrimarySmtpAddress -ErrorAction Stop
    if ($details.IsDirSynced) {
        throw "Mailbox '$mailboxId' is directory-synchronized. Manage hybrid archives from the authoritative Exchange environment."
    }
    if ($details.ArchiveGuid -eq [guid]::Empty -or -not $details.ArchiveGuid) {
        [string]$mailbox.PrimarySmtpAddress
    }
}

foreach ($address in $addresses | Sort-Object -Unique) {
    if ($PSCmdlet.ShouldProcess($address, 'Enable Exchange Online archive')) {
        Enable-Mailbox -Identity $address -Archive -Confirm:$false -ErrorAction Stop
    }
}
