#Requires -Version 5.1
<#
.SYNOPSIS
    Reports certificates approaching expiry in a Windows certificate store.
.EXAMPLE
    .\Get-ExpiringCertificate.ps1 -StoreLocation LocalMachine -StoreName My -Days 30
#>
[CmdletBinding()]
param(
    [ValidateSet('LocalMachine', 'CurrentUser')]
    [string]$StoreLocation = 'LocalMachine',

    [ValidatePattern('^[a-zA-Z0-9_-]+$')]
    [string]$StoreName = 'My',

    [ValidateRange(1, 3650)]
    [int]$Days = 30,

    [switch]$IncludeExpired
)

$now = [datetime]::UtcNow
$cutoff = $now.AddDays($Days)
$storePath = "Cert:\$StoreLocation\$StoreName"
$report = foreach ($certificate in Get-ChildItem -LiteralPath $storePath -ErrorAction Stop) {
    $expires = $certificate.NotAfter.ToUniversalTime()
    if ($expires -le $cutoff -and ($IncludeExpired -or $expires -ge $now)) {
        [pscustomobject]@{
            StorePath      = $storePath
            Subject        = $certificate.Subject
            Issuer         = $certificate.Issuer
            Thumbprint     = $certificate.Thumbprint
            ExpiresAtUtc   = $expires
            DaysToExpiry   = [int][math]::Ceiling(($expires - $now).TotalDays)
            Expired        = $expires -lt $now
        }
    }
}
$report | Sort-Object ExpiresAtUtc, Subject
