<#
.SYNOPSIS
    Erstellt einen Compliance- und Inaktivitätsbericht für Microsoft-Intune-Geräte über MS Graph.
.DESCRIPTION
    Fragt verwaltete Geräte über Microsoft.Graph.DeviceManagement ab, identifiziert nicht-konforme
    sowie inaktive Geräte (Standard: > 30 Tage ohne Sync) und exportiert sowohl CSV- als auch
    HTML-Berichte. Mit -DemoMode lässt sich der Report lokal ohne Tenant-Verbindung testen.
.PARAMETER StaleDays
    Anzahl der Tage ohne Intune-Check-in, ab der ein Gerät als inaktiv (Stale) markiert wird.
.PARAMETER OutputDirectory
    Zielverzeichnis für den CSV- und HTML-Export.
.PARAMETER DemoMode
    Verwendet realistische Beispieldaten anstelle einer Live-Verbindung zu Microsoft Graph.
.EXAMPLE
    .\Graph-Automation\Get-IntuneDeviceComplianceReport.ps1 -StaleDays 30
.EXAMPLE
    .\Graph-Automation\Get-IntuneDeviceComplianceReport.ps1 -DemoMode
#>

[CmdletBinding()]
param (
    [Parameter()]
    [int]$StaleDays = 30,

    [Parameter()]
    [string]$OutputDirectory,

    [Parameter()]
    [switch]$DemoMode
)

$ErrorActionPreference = 'Stop'

$scriptRoot = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $OutputDirectory) {
    $OutputDirectory = [System.IO.Path]::GetFullPath((Join-Path -Path $scriptRoot -ChildPath '..\reports'))
}

function Get-DemoManagedDevices {
    $now = Get-Date
    return @(
        [PSCustomObject]@{ DeviceName = 'NB-HH-001'; OperatingSystem = 'Windows'; OSVersion = '10.0.22631.4317'; ComplianceState = 'compliant'; UserPrincipalName = 'a.meier@contoso.de'; LastSyncDateTime = $now.AddHours(-2) }
        [PSCustomObject]@{ DeviceName = 'NB-HH-002'; OperatingSystem = 'Windows'; OSVersion = '10.0.22631.4317'; ComplianceState = 'compliant'; UserPrincipalName = 'l.schmidt@contoso.de'; LastSyncDateTime = $now.AddHours(-6) }
        [PSCustomObject]@{ DeviceName = 'NB-HH-003'; OperatingSystem = 'Windows'; OSVersion = '10.0.22621.3880'; ComplianceState = 'noncompliant'; UserPrincipalName = 'm.weber@contoso.de'; LastSyncDateTime = $now.AddDays(-1) }
        [PSCustomObject]@{ DeviceName = 'NB-HH-004'; OperatingSystem = 'Windows'; OSVersion = '10.0.19045.4651'; ComplianceState = 'noncompliant'; UserPrincipalName = 't.fischer@contoso.de'; LastSyncDateTime = $now.AddDays(-47) }
        [PSCustomObject]@{ DeviceName = 'MAC-HH-001'; OperatingSystem = 'macOS'; OSVersion = '15.1'; ComplianceState = 'compliant'; UserPrincipalName = 's.klein@contoso.de'; LastSyncDateTime = $now.AddHours(-4) }
        [PSCustomObject]@{ DeviceName = 'NB-HH-005'; OperatingSystem = 'Windows'; OSVersion = '10.0.22631.4317'; ComplianceState = 'compliant'; UserPrincipalName = 'k.wagner@contoso.de'; LastSyncDateTime = $now.AddDays(-35) }
    )
}

try {
    if ($DemoMode) {
        Write-Host '[DEMO] Verwende Beispieldaten (keine Live-Graph-Verbindung).' -ForegroundColor Yellow
        $devices = Get-DemoManagedDevices
    }
    else {
        if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.DeviceManagement)) {
            throw "Modul 'Microsoft.Graph.DeviceManagement' ist nicht installiert. Installation via: Install-Module Microsoft.Graph.DeviceManagement -Scope CurrentUser"
        }

        Import-Module Microsoft.Graph.DeviceManagement -ErrorAction Stop
        $connectParams = @{
            Scopes    = @('DeviceManagementManagedDevices.Read.All')
            NoWelcome = $true
        }
        Connect-MgGraph @connectParams

        Write-Host 'Lade verwaltete Geräte aus Microsoft Intune...' -ForegroundColor Cyan
        $devices = Get-MgDeviceManagementManagedDevice -All
    }

    $cutoffDate = (Get-Date).AddDays(-$StaleDays)

    $reportRows = foreach ($dev in $devices) {
        $lastSync = if ($dev.LastSyncDateTime) { [datetime]$dev.LastSyncDateTime } else { $null }
        $isStale = if ($lastSync) { $lastSync -lt $cutoffDate } else { $true }
        $daysSinceSync = if ($lastSync) { [math]::Round(((Get-Date) - $lastSync).TotalDays, 1) } else { $null }

        [PSCustomObject]@{
            DeviceName      = $dev.DeviceName
            OS              = $dev.OperatingSystem
            OSVersion       = $dev.OSVersion
            User            = $dev.UserPrincipalName
            ComplianceState = $dev.ComplianceState
            LastSync        = if ($lastSync) { $lastSync.ToString('dd.MM.yyyy HH:mm') } else { 'Nie' }
            DaysSinceSync   = $daysSinceSync
            IsStale         = $isStale
        }
    }

    $totalCount = $reportRows.Count
    $compliantCount = ($reportRows | Where-Object { $_.ComplianceState -eq 'compliant' }).Count
    $nonCompliantCount = ($reportRows | Where-Object { $_.ComplianceState -ne 'compliant' }).Count
    $staleCount = ($reportRows | Where-Object { $_.IsStale }).Count

    if (-not (Test-Path -Path $OutputDirectory)) {
        New-Item -Path $OutputDirectory -ItemType Directory -Force | Out-Null
    }

    $stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
    $csvPath = Join-Path -Path $OutputDirectory -ChildPath "Intune_Compliance_${stamp}.csv"
    $htmlPath = Join-Path -Path $OutputDirectory -ChildPath "Intune_Compliance_${stamp}.html"

    $csvParams = @{
        Path              = $csvPath
        NoTypeInformation = $true
        Delimiter         = ';'
        Encoding          = 'UTF8'
    }
    $reportRows | Export-Csv @csvParams

    $tableRows = foreach ($row in $reportRows) {
        $compClass = if ($row.ComplianceState -eq 'compliant') { 'ok' } else { 'crit' }
        $staleClass = if ($row.IsStale) { 'warn' } else { 'ok' }
        $staleText = if ($row.IsStale) { "Inaktiv ($($row.DaysSinceSync)d)" } else { 'Aktiv' }
        "<tr><td><strong>$($row.DeviceName)</strong></td><td>$($row.OS) $($row.OSVersion)</td><td>$($row.User)</td><td><span class='badge $compClass'>$($row.ComplianceState)</span></td><td>$($row.LastSync)</td><td><span class='badge $staleClass'>$staleText</span></td></tr>"
    }

    $html = @"
<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="UTF-8">
<title>Intune Compliance Report</title>
<style>
  body { font-family: "Segoe UI", sans-serif; background: #0f172a; color: #f1f5f9; padding: 24px; }
  .wrap { max-width: 1100px; margin: 0 auto; }
  .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin: 18px 0; }
  .card { background: #1e293b; border: 1px solid #334155; border-radius: 10px; padding: 16px; }
  .card small { color: #94a3b8; } .card h2 { margin: 6px 0 0; }
  table { width: 100%; border-collapse: collapse; background: #1e293b; border-radius: 10px; overflow: hidden; }
  th, td { padding: 10px 12px; border-bottom: 1px solid #334155; text-align: left; font-size: 0.9rem; }
  th { background: #172033; color: #94a3b8; }
  .badge { padding: 3px 9px; border-radius: 999px; font-size: 0.78rem; font-weight: 600; }
  .ok { background: rgba(34,197,94,.2); color: #4ade80; }
  .warn { background: rgba(245,158,11,.2); color: #fbbf24; }
  .crit { background: rgba(239,68,68,.2); color: #f87171; }
</style>
</head>
<body>
<div class="wrap">
  <h1>Microsoft Intune – Device Compliance Report</h1>
  <p style="color:#94a3b8;">Erstellt: $((Get-Date).ToString('dd.MM.yyyy HH:mm')) &middot; Inaktivitäts-Schwellenwert: $StaleDays Tage</p>
  <div class="kpis">
    <div class="card"><small>Geräte gesamt</small><h2>$totalCount</h2></div>
    <div class="card"><small>Compliant</small><h2 style="color:#4ade80;">$compliantCount</h2></div>
    <div class="card"><small>Non-Compliant</small><h2 style="color:#f87171;">$nonCompliantCount</h2></div>
    <div class="card"><small>Inaktiv (&gt; ${StaleDays}d)</small><h2 style="color:#fbbf24;">$staleCount</h2></div>
  </div>
  <table>
    <thead><tr><th>Gerät</th><th>Betriebssystem</th><th>Benutzer</th><th>Compliance</th><th>Letzter Sync</th><th>Aktivität</th></tr></thead>
    <tbody>$($tableRows -join "`n")</tbody>
  </table>
</div>
</body>
</html>
"@

    $utf8Bom = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText($htmlPath, $html, $utf8Bom)

    Write-Host ''
    Write-Host "Geräte gesamt : $totalCount | Compliant: $compliantCount | Non-Compliant: $nonCompliantCount | Stale: $staleCount" -ForegroundColor Cyan
    Write-Host "CSV-Bericht   : $csvPath" -ForegroundColor Green
    Write-Host "HTML-Bericht  : $htmlPath" -ForegroundColor Green
}
catch {
    Write-Error "Fehler beim Erstellen des Intune Compliance Reports: $($_.Exception.Message)"
    exit 1
}
