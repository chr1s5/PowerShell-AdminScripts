# Contributing

Open an issue or pull request with the administrative task, supported Windows and PowerShell versions, and any required modules or roles. Use fictional hosts, mailboxes, and records in examples and test data.

- Keep scripts runnable directly from the relevant folder.
- Use parameters for paths and targets. Include a `Get-Help` example and document any required privileges.
- Return objects for reports and surface failures with enough detail to diagnose the affected operation.
- Use `SupportsShouldProcess` for infrastructure changes and include a `-WhatIf` example.
- Add user-facing scripts to the [catalog](README.md#script-catalog). For changes that would break an established entry point, document the new invocation.

Run the syntax check with both Windows PowerShell 5.1 and PowerShell 7. Run the regression checks with PowerShell 7.4 or later.

```powershell
.\tools\Test-PowerShellSyntax.ps1
.\tools\Test-Microsoft365.ps1
```

The regression suite uses temporary input files and simulated cloud cmdlets. If you validated a script against a lab server or test tenant, include the versions and the scenarios covered in the pull request.
