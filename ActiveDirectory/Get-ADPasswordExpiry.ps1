#Requires -Version 5.1
#Requires -Modules ActiveDirectory
<#
.SYNOPSIS
    Finds enabled AD users whose passwords expire within the specified number of days.
.DESCRIPTION
    Reads AD's computed password expiry, which accounts for fine-grained policies. Set SearchBase
    to limit the report to a particular OU. Only future expiries are included.
.EXAMPLE
    .\Get-ADPasswordExpiry.ps1 -Days 14 -SearchBase 'OU=Staff,DC=example,DC=com'
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 365)]
    [int]$Days = 30,

    [ValidateNotNullOrEmpty()]
    [string]$SearchBase,

    [ValidateNotNullOrEmpty()]
    [string]$Server
)

$expiryProperty = 'msDS-UserPasswordExpiryTimeComputed'
$query = @{
    Filter      = 'Enabled -eq $true -and PasswordNeverExpires -eq $false'
    Properties  = $expiryProperty
    ErrorAction = 'Stop'
}
if ($SearchBase) { $query.SearchBase = $SearchBase }
if ($Server) { $query.Server = $Server }

$now = [datetime]::UtcNow
$cutoff = $now.AddDays($Days)
$firstExpiry = $now.ToFileTimeUtc()
$lastExpiry = $cutoff.ToFileTimeUtc()
$report = foreach ($user in Get-ADUser @query) {
    $fileTime = [long]$user.$expiryProperty
    if ($fileTime -gt $firstExpiry -and $fileTime -le $lastExpiry) {
        $expiry = [datetime]::FromFileTimeUtc($fileTime)
        [pscustomobject]@{
            SamAccountName    = $user.SamAccountName
            UserPrincipalName = $user.UserPrincipalName
            ExpiresAtUtc      = $expiry
            DaysUntilExpiry   = [int][math]::Ceiling(($expiry - $now).TotalDays)
        }
    }
}
$report | Sort-Object ExpiresAtUtc, SamAccountName
