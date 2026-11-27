# PowerShell Admin Scripts

A collection of PowerShell scripts for Windows Server, Active Directory, Hyper-V, and Microsoft 365. Use the reports to inventory an environment, and preview administrative changes with `-WhatIf`.

[Script catalog](#script-catalog) · [Microsoft 365 setup](docs/microsoft-365.md) · [Legacy scripts](docs/legacy.md) · [Contributing](CONTRIBUTING.md)

## Quick start

Clone the repository and run a script directly from PowerShell. Start with a read-only check.

```powershell
.\Network\TestServerPortConnectivity.ps1 -ComputerName server01 -Port 443 -Count 3
.\Miscellaneous\Get-WindowsDiskSpace.ps1 -LowSpaceOnly -ThresholdPercent 15
.\ActiveDirectoryCertificateServices\Get-ExpiringCertificate.ps1 -Days 30
```

Use `Get-Help .\path\to\script.ps1 -Examples` for script-specific examples. Windows scripts require Windows PowerShell 5.1 or PowerShell 7 with the listed Windows modules or RSAT features. Microsoft 365 scripts require PowerShell 7.4+ and a compatible module version. See the [connection and migration guide](docs/microsoft-365.md).

## Script catalog

### Inventory and troubleshooting

| Script | What it does | Requirements |
| --- | --- | --- |
| [TCP connectivity](Network/TestServerPortConnectivity.ps1) | Checks a TCP port and reports timestamped results. | Windows, NetTCPIP |
| [Windows disk space](Miscellaneous/Get-WindowsDiskSpace.ps1) | Reports available space on fixed drives with letters. Accepts an existing CIM session for a remote computer. | Windows, CimCmdlets |
| [Certificate expiry](ActiveDirectoryCertificateServices/Get-ExpiringCertificate.ps1) | Finds certificates nearing expiry in a local certificate store. | Windows certificate provider |
| [AD password expiry](ActiveDirectory/Get-ADPasswordExpiry.ps1) | Finds enabled accounts with upcoming password expiry under the effective AD policy. | ActiveDirectory |
| [AD group membership](ActiveDirectory/Export-ADGroupMemberToCSV/Export-ADGroupMemberToCSV.ps1) | Reports group members, optionally including nested members. Can export CSV. | ActiveDirectory |
| [DHCP leases and reservations](DHCP/Backup-DHCPLeases.ps1) | Reports IPv4 leases or reservations across scopes and can export CSV. | DhcpServer |
| [File hash inventory](Security/Get-FileHashInventory.ps1) | Calculates SHA-256 hashes locally for file verification and triage. | PowerShell 5.1+ |

### Windows and server administration

| Script | What it does | Requirements |
| --- | --- | --- |
| [BitLocker recovery backup](Bitlocker/Backup-BitlockerRecoveryKeyToAD.ps1) | Backs up recovery password protectors to AD DS without returning the recovery passwords. | Elevated Windows session, BitLocker, domain connectivity |
| [Create a local administrator](LocalUsersAndGroups/Create-LocalAdminAccount.ps1) | Creates a named account or adds an existing local account to Administrators. Existing passwords are preserved. | Elevated 64-bit Windows session, LocalAccounts |
| [Change the built-in administrator password](LocalUsersAndGroups/Replace-LocalAdminPassword.ps1) | Sets a SecureString password on the built-in local administrator, including renamed accounts. | Elevated 64-bit Windows session, LocalAccounts |
| [Store a SecureString](Miscellaneous/Store-SecurestringToFile.ps1) | Writes a DPAPI-encrypted value for the same Windows user and computer. | Windows |
| [Create Hyper-V VMs](Hyper-V/Create-HyperV_VM.ps1) | Creates blank VMs from a [CSV template](Hyper-V/Create-HyperV_VM--template.csv). | Hyper-V, local host permissions |
| [Remove Hyper-V VMs](Hyper-V/Delete-HyperV_VM.ps1) | Removes powered-off VMs named in a CSV with a `Name` header. Virtual disks are retained. Hyper-V can merge checkpoints into their parent disks. | Hyper-V, local host permissions |
| [Create FSRM quotas](FSRM/New-FSRMQuota.ps1) | Applies named quota templates to explicit local folders from CSV. | FileServerResourceManager |
| [Enable local Exchange archives](Exchange/EnableOnlineArchive.ps1) | Enables mailbox archives on a specified on-premises database. | On-premises Exchange Management Shell |

### Exchange Online and Microsoft Entra

| Script | What it does |
| --- | --- |
| [Mailbox usage](Office-365/Get-MailboxUsage.ps1) | Reports mailbox size and item count, with optional CSV output. |
| [Shared-mailbox delegation](Office-365/Add-DelegationRights.ps1) | Grants Full Access and optional Send As using a [CSV template](Office-365/Add-DelegationRights--template.csv). |
| [Shared-mailbox sent copies](Office-365/Get-CopyOnSharedboxForSendAsAndSendOnBehalfMessage.ps1) | Reports copy settings and can enable them on specified shared mailboxes. |
| [Room and equipment calendars](Office-365/Set-DefaultUserAsRoomsCalenderReviewer.ps1) | Grants Reviewer to the Default calendar principal for selected resource mailboxes. |
| [Enable Exchange Online archives](Office-365/Enable-MailboxArchive.ps1) | Enables archives for selected cloud-managed mailboxes with eligible licenses. |
| [Outlook on the web signatures](Office-365/Set-Office365Signature.ps1) | Sets HTML signatures for specific users on tenants where roaming signatures are already postponed. |
| [Update UPN and licenses](Office-365/Update-UPNandLicence.ps1) | Changes cloud-only member UPNs and usage locations, and optionally assigns a license using a [CSV template](Office-365/Update-UPNandLicence--template.csv). |

The [legacy script index](docs/legacy.md) lists older scripts, dependencies, and retired entry points. Generated reports can contain internal names and identifiers. Save them outside the checkout or under the ignored `reports/` directory.

## Validation and license

Windows CI parses all PowerShell files with Windows PowerShell 5.1 and PowerShell 7, then runs the Microsoft 365 regression tests with simulated cmdlets on PowerShell 7. See [Contributing](CONTRIBUTING.md) for local commands.

This collection is based on [wikijm/PowerShell-AdminScripts](https://github.com/wikijm/PowerShell-AdminScripts) and distributed under the [MIT License](LICENSE).
