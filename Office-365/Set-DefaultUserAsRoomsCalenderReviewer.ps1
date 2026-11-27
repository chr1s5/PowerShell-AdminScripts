#Requires -Version 7.4
#Requires -Modules @{ ModuleName = 'ExchangeOnlineManagement'; ModuleVersion = '3.5.0' }
<#
.SYNOPSIS
    Sets Default calendar access to Reviewer on selected room and equipment mailboxes.
.DESCRIPTION
    Connect using Connect-ExchangeOnline first. Reviewer can read calendar items. The calendar is
    located by folder type so localized folder names work.
.EXAMPLE
    .\Set-DefaultUserAsRoomsCalenderReviewer.ps1 -Identity room101@example.com -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string[]]$Identity
)

. "$PSScriptRoot/Private/ExchangeOnline.ps1"
Assert-ExchangeOnlineConnection

$targets = foreach ($mailboxId in $Identity) {
    $mailbox = Get-AdminExchangeMailbox -Identity $mailboxId -RecipientType RoomMailbox, EquipmentMailbox
    $calendars = @(Get-EXOMailboxFolderStatistics -PrimarySmtpAddress $mailbox.PrimarySmtpAddress -FolderScope Calendar -ErrorAction Stop |
        Where-Object FolderType -eq 'Calendar')
    if ($calendars.Count -ne 1 -or -not $calendars[0].Name) {
        throw "Cannot identify the primary calendar of '$mailboxId'."
    }

    $calendarId = '{0}:\{1}' -f $mailbox.PrimarySmtpAddress, $calendars[0].Name
    $permission = Get-MailboxFolderPermission -Identity $calendarId -User Default -ErrorAction Stop
    if (@($permission.AccessRights).Count -ne 1 -or 'Reviewer' -notin $permission.AccessRights) {
        $calendarId
    }
}

foreach ($calendarId in $targets | Sort-Object -Unique) {
    if ($PSCmdlet.ShouldProcess($calendarId, 'Give Default users Reviewer calendar access')) {
        Set-MailboxFolderPermission -Identity $calendarId -User Default -AccessRights Reviewer -Confirm:$false -ErrorAction Stop
    }
}
