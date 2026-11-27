# Legacy scripts

These directories contain older community contributions. Check the script, module, Windows version, and target environment before using them. The [main catalog](../README.md#script-catalog) lists the updated entry points.

| Area | Existing scripts and dependencies |
| --- | --- |
| [Active Directory](../ActiveDirectory) | Contact creation, GPO export, and OU selection scripts predate the current catalog. Some use WinForms, desktop dialogs, or site-specific selections. |
| [AD CS](../ActiveDirectoryCertificateServices) | The original CA report expects its own PKI and SMTP setup. The bundled PS PKI executable is a historical dependency. |
| [Application deployment](../APP-Deploy) | The Citrix Receiver batch file targets a specific older release. |
| [Microsoft 365 clients](../Office-365) and [Office](../Office) | The activation checker and LDAP address book setup target older desktop Office installations. Review the origin and version of the bundled LDAP installers. |
| [Outlook](../Outlook) | PST and rule scripts depend on the classic Outlook object model or client-specific settings. Review the target selection of AD email changes before running them. |
| [Networking](../Network) and [NPS](../Network%20Policy%20Server) | The older ping, port, and workstation prerequisite scripts use earlier PowerShell conventions. The catalog's TCP check provides a bounded, single-target alternative for troubleshooting. |
| [Server preparation](../PrepareServer) and [scheduled tasks](../ScheduledTasks) | The server preparation script can restart the machine. The credential script uses the Windows Task Scheduler COM API. |
| [Printing](../Printing), [VMware Workstation](../VMware%20Workstation), and [WSUS](../WSUS) | Scripts depend on their respective Windows services, roles, or local configuration. |
| [Domoticz](../Domoticz), [multimedia](../Multimedia), and [miscellaneous utilities](../Miscellaneous) | Review integrations, filesystem actions, and older desktop dependencies before running them. |

The [Malwr.com entry point](../Security/Submit-SuspiciousFilesToMalwrCOM) has been retired. [Get-FileHashInventory.ps1](../Security/Get-FileHashInventory.ps1) provides local SHA-256 inventory.

Historical revisions contain example local administrator passwords. Rotate those values in any environment where they were used.
