#Requires -Version 7.4
#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Users.Actions, Microsoft.Graph.Identity.DirectoryManagement
<#
.SYNOPSIS
    Updates cloud-only Entra user UPNs and usage locations and optionally assigns a license.
.DESCRIPTION
    Connect using Connect-MgGraph first. The active tenant must match -TenantId.
    CSV columns are ObjectId or OldUPN, NewUPN, UsageLocation, and optional SkuPartNumber.
    The legacy o365OldUPN, EmailAddress and o365License headers are also accepted.
    Use ObjectId for repeatable runs. Existing licenses and service-plan settings are preserved.
.EXAMPLE
    .\Update-UPNandLicence.ps1 -CsvPath .\users.csv -TenantId 11111111-1111-1111-1111-111111111111 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [Parameter(Mandatory)]
    [guid]$TenantId,

    [char]$Delimiter = ','
)

$rows = @(Import-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -Encoding utf8 -ErrorAction Stop)
if (-not $rows) {
    throw 'The CSV must have at least one user row.'
}

$columns = $rows[0].PSObject.Properties.Name
$sourceUpnColumn = if ('OldUPN' -in $columns) { 'OldUPN' } else { 'o365OldUPN' }
$targetUpnColumn = if ('NewUPN' -in $columns) { 'NewUPN' } else { 'EmailAddress' }
$skuColumn = if ('SkuPartNumber' -in $columns) { 'SkuPartNumber' } else { 'o365License' }

$newUpns = @{}
$requested = foreach ($row in $rows) {
    $objectId = ([string]$row.ObjectId).Trim()
    $oldUpn = ([string]($row.$sourceUpnColumn)).Trim()
    $newUpn = ([string]($row.$targetUpnColumn)).Trim()
    $location = ([string]$row.UsageLocation).Trim().ToUpperInvariant()
    $sku = ([string]($row.$skuColumn)).Trim()

    if ($objectId) {
        $parsedId = [guid]::Empty
        if (-not [guid]::TryParse($objectId, [ref]$parsedId) -or $parsedId -eq [guid]::Empty) {
            throw "Invalid ObjectId '$objectId'."
        }
        $objectId = $parsedId.ToString()
    } elseif ($oldUpn -notmatch '^[^@\s]+@[^@\s]+$') {
        throw 'Each row must specify an ObjectId or a valid source UPN.'
    }
    if ($newUpn -notmatch '^[^@\s]+@[^@\s]+$' -or $location -cnotmatch '^[A-Z]{2}$') {
        throw 'Each row needs a valid destination UPN and a two-letter UsageLocation.'
    }
    if ($newUpns.ContainsKey($newUpn)) {
        throw "Destination UPN '$newUpn' occurs more than once."
    }
    $newUpns[$newUpn] = $true

    [pscustomobject]@{
        Identifier    = if ($objectId) { $objectId } else { $oldUpn }
        NewUPN        = $newUpn
        UsageLocation = $location
        SkuPartNumber = ($sku -split ':', 2)[-1]
    }
}

$context = Get-MgContext
if (-not $context -or $context.TenantId -ne $TenantId.ToString()) {
    throw "Connect to the expected Microsoft Graph tenant '$TenantId' before running this script."
}

$skusByName = @{}
if ($requested | Where-Object SkuPartNumber) {
    foreach ($sku in Get-MgSubscribedSku -All -ErrorAction Stop) {
        if ($sku.AppliesTo -eq 'User') {
            $skusByName[$sku.SkuPartNumber] = $sku.SkuId
        }
    }
}

$userIds = @{}
$changes = foreach ($request in $requested) {
    $user = Get-MgUser -UserId $request.Identifier -Property Id, UserPrincipalName, UserType, OnPremisesSyncEnabled, UsageLocation, AssignedLicenses -ErrorAction Stop
    if (-not $user.Id -or $user.UserType -ne 'Member' -or $user.OnPremisesSyncEnabled) {
        throw "'$($request.Identifier)' must be a cloud-only member user."
    }
    if ($userIds.ContainsKey($user.Id)) {
        throw "User '$($user.Id)' occurs more than once."
    }
    $userIds[$user.Id] = $true

    $profile = @{}
    if ($user.UserPrincipalName -ne $request.NewUPN) {
        $escapedUpn = $request.NewUPN.Replace("'", "''")
        if (Get-MgUser -Filter "userPrincipalName eq '$escapedUpn'" -Top 1 -ErrorAction Stop) {
            throw "Destination UPN '$($request.NewUPN)' is already in use."
        }
        $profile.UserPrincipalName = $request.NewUPN
    }
    if ($user.UsageLocation -ne $request.UsageLocation) {
        $profile.UsageLocation = $request.UsageLocation
    }

    $skuId = $null
    if ($request.SkuPartNumber) {
        if (-not $skusByName.ContainsKey($request.SkuPartNumber)) {
            throw "Unknown user license SKU '$($request.SkuPartNumber)'."
        }
        $requestedSku = $skusByName[$request.SkuPartNumber]
        if ($requestedSku -notin $user.AssignedLicenses.SkuId) {
            $skuId = $requestedSku
        }
    }

    [pscustomobject]@{
        UserId        = $user.Id
        Target        = "$($request.NewUPN) [$($user.Id)]"
        Profile       = $profile
        LicenseSkuId  = $skuId
        SkuPartNumber = $request.SkuPartNumber
    }
}

foreach ($change in $changes) {
    $operations = @(
        if ($change.Profile.Count) { 'update user profile' }
        if ($change.LicenseSkuId) { "assign license $($change.SkuPartNumber)" }
    )
    if (-not $operations -or -not $PSCmdlet.ShouldProcess($change.Target, ($operations -join ' and '))) {
        continue
    }

    if ($change.Profile.Count) {
        $profile = $change.Profile
        Update-MgUser -UserId $change.UserId @profile -ErrorAction Stop
    }
    if ($change.LicenseSkuId) {
        Set-MgUserLicense -UserId $change.UserId -AddLicenses @(@{ SkuId = $change.LicenseSkuId }) -RemoveLicenses @() -ErrorAction Stop | Out-Null
    }
}
