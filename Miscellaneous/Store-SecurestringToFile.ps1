#Requires -Version 5.1
<#
.SYNOPSIS
    Saves a SecureString encrypted by Windows DPAPI.
.DESCRIPTION
    Read the output with ConvertTo-SecureString on the same Windows computer and under the same
    Windows account. Choose a directory with appropriate access controls.
.EXAMPLE
    .\Store-SecurestringToFile.ps1 -Path .\service.key -Password (Read-Host 'Password' -AsSecureString)
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Path,

    [Parameter(Mandatory)]
    [ValidateNotNull()]
    [securestring]$Password
)

if ($env:OS -ne 'Windows_NT') {
    throw 'Windows DPAPI is required.'
}

$provider = $null
$drive = $null
$outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path, [ref]$provider, [ref]$drive)
if ($provider.Name -ne 'FileSystem') {
    throw 'Path must be in the file system.'
}

if ($PSCmdlet.ShouldProcess($outputPath, 'Write DPAPI-encrypted SecureString')) {
    $encrypted = ConvertFrom-SecureString -SecureString $Password -ErrorAction Stop
    $encrypted | Out-File -LiteralPath $outputPath -Encoding ascii -NoClobber -ErrorAction Stop
}
