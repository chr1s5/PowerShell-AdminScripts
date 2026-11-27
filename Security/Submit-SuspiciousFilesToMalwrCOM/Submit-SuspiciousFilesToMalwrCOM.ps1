#Requires -Version 5.1
<#
.SYNOPSIS
    Retired entry point for the Malwr.com file uploader.
.DESCRIPTION
    Use ../Get-FileHashInventory.ps1 to inventory files for local triage.
#>
[CmdletBinding()]
param()

throw 'The Malwr.com uploader is retired. Use Security/Get-FileHashInventory.ps1 for local SHA-256 inventory.'
