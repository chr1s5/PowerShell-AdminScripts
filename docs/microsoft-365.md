# Microsoft 365 setup and migration

Use PowerShell 7.6 with current modules. PowerShell 7.4 can use ExchangeOnlineManagement 3.5 through 3.9.2. Microsoft lists version and platform requirements in the [Exchange Online module documentation](https://learn.microsoft.com/powershell/exchange/exchange-online-powershell-v2).

## Exchange Online

Use a fresh PowerShell session with one unprefixed Exchange Online connection and an account with the Exchange RBAC roles for your operation. The connection stays open for the caller to reuse.

```powershell
Install-Module ExchangeOnlineManagement -Scope CurrentUser
Connect-ExchangeOnline -UserPrincipalName admin@example.com

.\Office-365\Get-MailboxUsage.ps1 -Identity help@example.com
.\Office-365\Add-DelegationRights.ps1 -CsvPath .\delegation.csv -WhatIf
.\Office-365\Enable-MailboxArchive.ps1 -Identity alex@example.com -WhatIf

Disconnect-ExchangeOnline -Confirm:$false
```

Do not run the placeholder addresses or sample CSV rows against a real tenant. Copy the template and supply your targets. `-WhatIf` still needs a live connection because the scripts resolve targets and check current settings before proceeding.

| Previous use | Current use |
| --- | --- |
| Mailbox usage with a hard-coded export path | Output objects or use `-CsvPath` to create a new CSV. `TotalItemSizeBytes` is empty if the size format has no recognizable byte count. |
| Shared mailbox permission dialogs | Use `Add-DelegationRights.ps1 -CsvPath`. The older nested script forwards to it. Semicolon is the default delimiter. `SendAs` defaults to false and `Automapping` to true when cells are empty. Existing grants and automapping are preserved. |
| Shared-mailbox sent-copy updates | Running without `-EnableCopy` reports settings. To change settings, specify `-EnableCopy -Identity` and list the target mailboxes. |
| Default room or equipment calendar permissions | Specify resource mailboxes explicitly with `-Identity`. Reviewer allows the Default principal to read calendar item details. |
| Batch signature deployment | Supply explicit user mailboxes and a UTF-8 HTML file using `-Identity` and `-HtmlPath`. The settings apply to Outlook on the web in tenants that have already postponed roaming signatures. [Microsoft's signature limitations](https://learn.microsoft.com/powershell/module/exchangepowershell/set-mailboxmessageconfiguration#-signaturehtml) |
| On-premises archive activation | Keep using `Exchange/EnableOnlineArchive.ps1` in the Exchange Management Shell. Use `Office-365/Enable-MailboxArchive.ps1` for cloud-managed mailboxes with eligible licenses. [Archive requirements](https://learn.microsoft.com/purview/enable-archive-mailboxes) |

## Microsoft Graph

```powershell
Install-Module Microsoft.Graph.Users, Microsoft.Graph.Users.Actions, Microsoft.Graph.Identity.DirectoryManagement -Scope CurrentUser
$tenantId = '11111111-1111-1111-1111-111111111111'
Connect-MgGraph -TenantId $tenantId -ContextScope Process -Scopes 'User.ReadWrite.All','LicenseAssignment.Read.All'

.\Office-365\Update-UPNandLicence.ps1 -CsvPath .\users.csv -TenantId $tenantId -WhatIf

Disconnect-MgGraph
```

The example scopes cover user updates, subscription lookup, and license assignment. The signed-in user also needs appropriate Microsoft Entra roles for the target users. See the API documentation for [updating users](https://learn.microsoft.com/graph/api/user-update), [listing subscribed SKUs](https://learn.microsoft.com/graph/api/subscribedsku-list), and [assigning licenses](https://learn.microsoft.com/graph/api/user-assignlicense).

Copy the [user template](../Office-365/Update-UPNandLicence--template.csv). Use the user's immutable Entra `ObjectId` for repeatable runs. `OldUPN` is accepted for one-time migrations. Enter the destination in `NewUPN`, supply the two-letter `UsageLocation`, and optionally enter a `SkuPartNumber` such as `EXCHANGESTANDARD`. The older columns `o365OldUPN`, `EmailAddress`, and `o365License` are supported. Password fields from old exports can be removed.

The script checks the active tenant, verifies targets, and rejects guests and directory-synchronized users. It retains existing licenses. A profile change and a license assignment are separate Graph operations. If licensing fails after the profile update, rerun with the same `ObjectId` after correcting the license issue.
