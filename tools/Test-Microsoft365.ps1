#Requires -Version 7.4
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repo 'Office-365'
$fixture = New-Item -ItemType Directory -Path ([IO.Path]::Combine([IO.Path]::GetTempPath(), "admin-scripts-$([guid]::NewGuid())"))
$createdPaths = [System.Collections.Generic.List[string]]::new()

function Assert-That {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

function Assert-Throws {
    param([scriptblock]$Operation, [string]$Message)
    try {
        & $Operation
    } catch {
        if ($_.Exception.Message -like "*$Message*") { return }
        throw
    }
    throw "Expected an error containing '$Message'."
}

$state = @{
    Writes       = [System.Collections.Generic.List[string]]::new()
    TenantId     = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
    UserId       = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
    SkuId        = [guid]'cccccccc-cccc-cccc-cccc-cccccccccccc'
    Synchronized = $false
    HasFull      = $false
    HasSendAs    = $false
    UPN          = 'old@example.com'
    Location     = 'US'
    Assigned     = @()
}

function Get-ConnectionInformation {
    [CmdletBinding()] param()
    [pscustomobject]@{ State = 'Connected'; ModulePrefix = $null; IsEopSession = $false }
}
function Get-EXOMailbox {
    [CmdletBinding()] param([string]$Identity)
    [pscustomobject]@{
        DisplayName = 'Test Help Desk'
        PrimarySmtpAddress = $Identity
        RecipientTypeDetails = if ($Identity -eq 'room@example.com') { 'RoomMailbox' } else { 'SharedMailbox' }
    }
}
function Get-EXORecipient {
    [CmdletBinding()] param([string]$Identity)
    [pscustomobject]@{ PrimarySmtpAddress = $Identity }
}
function Get-MailboxPermission {
    [CmdletBinding()] param([string]$Identity, [string]$User)
    if ($state.HasFull) { [pscustomobject]@{ AccessRights = 'FullAccess'; Deny = $false } }
}
function Get-RecipientPermission {
    [CmdletBinding()] param([string]$Identity, [string]$Trustee)
    if ($state.HasSendAs) { [pscustomobject]@{ AccessRights = 'SendAs'; AccessControlType = 'Allow' } }
}
function Add-MailboxPermission {
    [CmdletBinding(SupportsShouldProcess)]
    param([string]$Identity, [string]$User, [string]$AccessRights, [string]$InheritanceType, [bool]$AutoMapping)
    $state.Writes.Add("FullAccess:$Identity/$User/$AutoMapping")
    $state.HasFull = $true
}
function Add-RecipientPermission {
    [CmdletBinding(SupportsShouldProcess)] param([string]$Identity, [string]$Trustee, [string]$AccessRights)
    $state.Writes.Add("SendAs:$Identity/$Trustee")
    $state.HasSendAs = $true
}
function Get-EXOMailboxStatistics {
    [CmdletBinding()] param([string]$PrimarySmtpAddress)
    [pscustomobject]@{ TotalItemSize = '1.21 KB (1,234 bytes)'; ItemCount = 4 }
}
function Get-EXOMailboxFolderStatistics {
    [CmdletBinding()] param([string]$PrimarySmtpAddress, [string]$FolderScope)
    [pscustomobject]@{ Name = 'Calendrier'; FolderType = 'Calendar' }
    [pscustomobject]@{ Name = 'Birthdays'; FolderType = 'BirthdayCalendar' }
}
function Get-MailboxFolderPermission {
    [CmdletBinding()] param([string]$Identity, [string]$User)
    [pscustomobject]@{ AccessRights = 'AvailabilityOnly' }
}
function Set-MailboxFolderPermission {
    [CmdletBinding(SupportsShouldProcess)] param([string]$Identity, [string]$User, [string]$AccessRights)
    $state.Writes.Add("$Identity/$User/$AccessRights")
}
function Get-MgContext { [pscustomobject]@{ TenantId = $state.TenantId } }
function Get-MgSubscribedSku {
    [CmdletBinding()] param([switch]$All)
    [pscustomobject]@{ SkuPartNumber = 'TESTSKU'; SkuId = $state.SkuId; AppliesTo = 'User' }
}
function Get-MgUser {
    [CmdletBinding()] param([string]$UserId, [string[]]$Property, [string]$Filter, [int]$Top)
    if ($Filter) { return }
    [pscustomobject]@{
        Id = $state.UserId
        UserType = 'Member'
        UserPrincipalName = $state.UPN
        UsageLocation = $state.Location
        OnPremisesSyncEnabled = $state.Synchronized
        AssignedLicenses = $state.Assigned
    }
}
function Update-MgUser {
    [CmdletBinding()] param([string]$UserId, [string]$UserPrincipalName, [string]$UsageLocation)
    $state.Writes.Add("Profile:$UserId/$UserPrincipalName/$UsageLocation")
    $state.UPN = $UserPrincipalName
    $state.Location = $UsageLocation
}
function Set-MgUserLicense {
    [CmdletBinding()] param([string]$UserId, [hashtable[]]$AddLicenses, [guid[]]$RemoveLicenses)
    Assert-That ($RemoveLicenses.Count -eq 0) 'A license was marked for removal.'
    $state.Writes.Add("License:$UserId/$($AddLicenses[0].SkuId)")
    $state.Assigned = @([pscustomobject]@{ SkuId = $AddLicenses[0].SkuId })
}

try {
    $private = New-Item -ItemType Directory -Path (Join-Path $fixture.FullName 'Private')
    $helper = Join-Path $private.FullName 'ExchangeOnline.ps1'
    Copy-Item -LiteralPath (Join-Path $source 'Private/ExchangeOnline.ps1') -Destination $helper
    $createdPaths.Add($helper)
    $scripts = @{}
    foreach ($name in 'Add-DelegationRights', 'Get-MailboxUsage', 'Set-DefaultUserAsRoomsCalenderReviewer', 'Update-UPNandLicence') {
        $path = Join-Path $fixture.FullName "$name.ps1"
        $createdPaths.Add($path)
        # The fixtures use the mock functions above in place of installed cloud modules.
        Get-Content -LiteralPath (Join-Path $source "$name.ps1") |
            Where-Object { $_ -notmatch '^#Requires -Modules ' } |
            Set-Content -LiteralPath $path -Encoding utf8
        $scripts[$name] = $path
    }

    $delegationCsv = Join-Path $fixture.FullName 'delegation.csv'
    $createdPaths.Add($delegationCsv)
    @('UserEmailAddress;SharedboxName;SendAs;Automapping', 'jordan@example.com;help@example.com;Oui;Non') |
        Set-Content -LiteralPath $delegationCsv
    & $scripts['Add-DelegationRights'] -CsvPath $delegationCsv -WhatIf
    Assert-That ($state.Writes.Count -eq 0) 'Delegation preview tried to write.'
    & $scripts['Add-DelegationRights'] -CsvPath $delegationCsv -Confirm:$false
    & $scripts['Add-DelegationRights'] -CsvPath $delegationCsv -Confirm:$false
    Assert-That (($state.Writes -join ',') -eq 'FullAccess:help@example.com/jordan@example.com/False,SendAs:help@example.com/jordan@example.com') 'Delegation produced unexpected or duplicate writes.'
    $state.Writes.Clear()
    Add-Content -LiteralPath $delegationCsv -Value 'jordan@example.com;help@example.com;Maybe;Yes'
    Assert-Throws { & $scripts['Add-DelegationRights'] -CsvPath $delegationCsv -Confirm:$false } 'Invalid value'
    Assert-That ($state.Writes.Count -eq 0) 'Delegation tried to write before validating the entire CSV.'

    $usage = & $scripts['Get-MailboxUsage'] -Identity help@example.com
    Assert-That ($usage.TotalItemSizeBytes -eq 1234 -and $usage.ItemCount -eq 4) 'Mailbox usage was formatted incorrectly.'
    & $scripts['Set-DefaultUserAsRoomsCalenderReviewer'] -Identity room@example.com -Confirm:$false
    Assert-That (($state.Writes -join ',') -eq 'room@example.com:\Calendrier/Default/Reviewer') 'Calendar selection failed for a localized calendar.'
    $state.Writes.Clear()

    $usersCsv = Join-Path $fixture.FullName 'users.csv'
    $createdPaths.Add($usersCsv)
    @('ObjectId,NewUPN,UsageLocation,SkuPartNumber', "$($state.UserId),new@example.com,CH,TESTSKU") |
        Set-Content -LiteralPath $usersCsv
    $graph = $scripts['Update-UPNandLicence']
    Assert-Throws { & $graph -CsvPath $usersCsv -TenantId ([guid]::Empty) -Confirm:$false } 'expected Microsoft Graph tenant'
    $state.Synchronized = $true
    Assert-Throws { & $graph -CsvPath $usersCsv -TenantId $state.TenantId -Confirm:$false } 'cloud-only member'
    $state.Synchronized = $false
    & $graph -CsvPath $usersCsv -TenantId $state.TenantId -WhatIf
    Assert-That ($state.Writes.Count -eq 0) 'Graph preflight tried to write.'
    & $graph -CsvPath $usersCsv -TenantId $state.TenantId -Confirm:$false
    & $graph -CsvPath $usersCsv -TenantId $state.TenantId -Confirm:$false
    Assert-That (($state.Writes -join ',') -eq "Profile:$($state.UserId)/new@example.com/CH,License:$($state.UserId)/$($state.SkuId)") 'Graph changes used the wrong order, target, or SKU, or repeated a write.'
} finally {
    foreach ($path in $createdPaths) {
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    if ($private) { Remove-Item -LiteralPath $private.FullName }
    Remove-Item -LiteralPath $fixture.FullName
}

Write-Output 'Microsoft 365 regression checks passed.'
