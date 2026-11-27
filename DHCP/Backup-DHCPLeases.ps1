#Requires -Version 5.1
#Requires -Modules DhcpServer
<#
.SYNOPSIS
    Reports or exports IPv4 DHCP leases or reservations.
.DESCRIPTION
    Reports active and offered leases by default. Use -AllLeases to include other states or
    -ReservationsOnly for the reservation inventory. Every query targets the specified server.
.EXAMPLE
    .\Backup-DHCPLeases.ps1 -ComputerName dhcp01.example.com -ReservationsOnly -CsvPath .\reservations.csv
.NOTES
    Original script by ALBERT Jean-Marc.
#>
[CmdletBinding(DefaultParameterSetName = 'Leases')]
param(
    [Parameter(Position = 0)]
    [Alias('DHCPServer')]
    [ValidateNotNullOrEmpty()]
    [string]$ComputerName = $env:COMPUTERNAME,

    [ValidateNotNullOrEmpty()]
    [string]$CsvPath,

    [Parameter(ParameterSetName = 'Leases')]
    [switch]$AllLeases,

    [Parameter(Mandatory, ParameterSetName = 'Reservations')]
    [switch]$ReservationsOnly,

    [char]$Delimiter = ';'
)

$rows = foreach ($scope in Get-DhcpServerv4Scope -ComputerName $ComputerName -ErrorAction Stop) {
    $records = if ($ReservationsOnly) {
        Get-DhcpServerv4Reservation -ComputerName $ComputerName -ScopeId $scope.ScopeId -ErrorAction Stop
    } else {
        Get-DhcpServerv4Lease -ComputerName $ComputerName -ScopeId $scope.ScopeId -AllLeases:$AllLeases -ErrorAction Stop
    }

    foreach ($record in $records) {
        [pscustomobject]@{
            ComputerName    = $ComputerName
            ScopeId         = [string]$scope.ScopeId
            IPAddress       = [string]$record.IPAddress
            HostName        = if ($ReservationsOnly) { $record.Name } else { $record.HostName }
            ClientId        = $record.ClientId
            AddressState    = if ($ReservationsOnly) { 'Reservation' } else { [string]$record.AddressState }
            LeaseExpiryTime = $record.LeaseExpiryTime
        }
    }
}

if ($CsvPath -and $rows) {
    $rows | Export-Csv -LiteralPath $CsvPath -Delimiter $Delimiter -NoTypeInformation -Encoding utf8 -NoClobber -ErrorAction Stop
}
$rows
