#Requires -Version 5.1
[CmdletBinding()]
param()

$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptPaths = @(Get-ChildItem -LiteralPath $repoRoot -Recurse -File -Filter '*.ps1' -ErrorAction Stop |
    Select-Object -ExpandProperty FullName)
$scriptPaths += Join-Path $repoRoot 'Miscellaneous/Mount-NetworkDrive'

$issueCount = 0
foreach ($scriptPath in $scriptPaths) {
    $tokens = $null
    $issues = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$issues)
    foreach ($issue in $issues) {
        $relativePath = $scriptPath.Substring($repoRoot.Length + 1)
        $location = '{0}:{1}:{2}' -f $relativePath, $issue.Extent.StartLineNumber, $issue.Extent.StartColumnNumber
        Write-Host "$location - $($issue.Message)"
        $issueCount++
    }
}

if ($issueCount -gt 0) {
    throw "Found $issueCount PowerShell syntax errors."
}

Write-Output "Parsed $($scriptPaths.Count) PowerShell files successfully on PowerShell $($PSVersionTable.PSVersion)."
