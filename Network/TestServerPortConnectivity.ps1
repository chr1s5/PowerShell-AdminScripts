#Requires -Version 5.1
<#
.SYNOPSIS
    Tests TCP connectivity to a Windows administrator's target.
.PARAMETER ComputerName
    DNS name or IP address to test.
.PARAMETER Port
    TCP port to test.
.PARAMETER Count
    Number of connection attempts. Defaults to one.
.PARAMETER IntervalSeconds
    Time between attempts in seconds. Defaults to five.
.EXAMPLE
    .\TestServerPortConnectivity.ps1 -ComputerName localhost -Port 443 -Count 3
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateNotNullOrEmpty()]
    [string]$ComputerName,

    [Parameter(Mandatory, Position = 1)]
    [ValidateRange(1, 65535)]
    [int]$Port,

    [ValidateRange(1, 2147483647)]
    [int]$Count = 1,

    [ValidateRange(0, 2147483647)]
    [int]$IntervalSeconds = 5
)

for ($attempt = 0; $attempt -lt $Count; $attempt++) {
    if ($attempt -gt 0 -and $IntervalSeconds -gt 0) {
        Start-Sleep -Seconds $IntervalSeconds
    }

    $connected = Test-NetConnection -ComputerName $ComputerName -Port $Port -InformationLevel Quiet -WarningAction SilentlyContinue -ErrorAction Stop

    [pscustomobject]@{
        Timestamp        = Get-Date
        ComputerName     = $ComputerName
        Port             = $Port
        TcpTestSucceeded = $connected
    }
}
