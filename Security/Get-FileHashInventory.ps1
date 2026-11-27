#Requires -Version 5.1
<#
.SYNOPSIS
    Reports SHA-256 hashes of files in a local folder.
.DESCRIPTION
    Outputs full paths, file sizes and hashes. The folder is read locally. Use -Recurse to include
    subfolders and -Force to include hidden files.
.EXAMPLE
    .\Get-FileHashInventory.ps1 -Path .\Downloads -Recurse | Export-Csv .\hashes.csv -NoTypeInformation
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Path,

    [switch]$Recurse,

    [switch]$Force
)

$directory = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
if ($directory -isnot [System.IO.DirectoryInfo]) {
    throw "'$Path' must be a file-system directory."
}

foreach ($file in Get-ChildItem -LiteralPath $directory.FullName -File -Recurse:$Recurse -Force:$Force -ErrorAction Stop) {
    $hash = Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256 -ErrorAction Stop
    [pscustomobject]@{
        Path      = $file.FullName
        SizeBytes = $file.Length
        SHA256    = $hash.Hash
    }
}
