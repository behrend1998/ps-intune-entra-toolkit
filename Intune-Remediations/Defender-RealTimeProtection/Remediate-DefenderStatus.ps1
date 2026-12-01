<#
.SYNOPSIS
    Intune Proactive Remediation (Remediation): Aktiviert Defender Echtzeitschutz und aktualisiert Signaturen.
#>

$ErrorActionPreference = 'Stop'

try {
    Set-MpPreference -DisableRealtimeMonitoring $false
    Update-MpSignature -ErrorAction Stop
    Write-Output 'Remediation erfolgreich: Defender Echtzeitschutz aktiviert und Signaturen aktualisiert.'
    exit 0
}
catch {
    Write-Output "Fehler bei Defender-Remediation: $($_.Exception.Message)"
    exit 1
}
