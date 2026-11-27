#Requires -Version 5.1
#Requires -Modules ActiveDirectory
<#
.SYNOPSIS
    Reports or exports membership of an Active Directory group.
.DESCRIPTION
    Returns direct members by default. With -Recursive, returns leaf members of nested groups.
.EXAMPLE
    .\Export-ADGroupMemberToCSV.ps1 -Identity 'Help Desk' -Recursive -CsvPath .\members.csv
.NOTES
    Original script by ALBERT Jean-Marc.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Identity,

    [ValidateNotNullOrEmpty()]
    [string]$Server,

    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [switch]$Recursive
)

$query = @{ Identity = $Identity; Recursive = $Recursive; ErrorAction = 'Stop' }
if ($Server) {
    $query.Server = $Server
}
$members = Get-ADGroupMember @query |
    Select-Object Name, ObjectClass, SamAccountName, DistinguishedName |
    Sort-Object ObjectClass, SamAccountName

if ($CsvPath -and $members) {
    $members | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding utf8 -NoClobber -ErrorAction Stop
}
$members
