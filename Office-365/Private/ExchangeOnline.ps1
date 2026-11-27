function Assert-ExchangeOnlineConnection {
    $connections = @(Get-ConnectionInformation -ErrorAction Stop | Where-Object State -eq 'Connected')
    if ($connections.Count -ne 1 -or $connections[0].ModulePrefix -or $connections[0].IsEopSession) {
        throw 'In a fresh PowerShell session, create one unprefixed connection with Connect-ExchangeOnline.'
    }
}

function Get-AdminExchangeMailbox {
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ -not [string]::IsNullOrWhiteSpace($_) })]
        [string]$Identity,

        [string[]]$RecipientType
    )

    $mailboxes = @(Get-EXOMailbox -Identity $Identity -ErrorAction Stop)
    if ($mailboxes.Count -ne 1 -or -not $mailboxes[0].PrimarySmtpAddress) {
        throw "Expected one mailbox with a primary SMTP address for '$Identity'."
    }
    $mailbox = $mailboxes[0]
    if ($RecipientType -and $mailbox.RecipientTypeDetails -notin $RecipientType) {
        throw "Mailbox '$Identity' must be one of these types: $($RecipientType -join ', ')."
    }
    $mailbox
}
