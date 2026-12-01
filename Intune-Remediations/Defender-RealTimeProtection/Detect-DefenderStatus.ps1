<#
.SYNOPSIS
    Intune Proactive Remediation (Detection): Prüft Microsoft Defender Echtzeitschutz und Signaturalter.
.DESCRIPTION
    Exit 0 = Echtzeitschutz aktiv und Signaturen <= 3 Tage alt.
    Exit 1 = Remediation erforderlich.
#>

$ErrorActionPreference = 'Stop'
$maxSignatureAgeDays = 3

try {
    $status = Get-MpComputerStatus
    if ($status.AntivirusEnabled -and $status.RealTimeProtectionEnabled -and $status.AntivirusSignatureAge -le $maxSignatureAgeDays) {
        Write-Output "Compliant: Defender aktiv, Signaturalter=$($status.AntivirusSignatureAge) Tage."
        exit 0
    }
    else {
        Write-Output "Non-Compliant: RealTime=$($status.RealTimeProtectionEnabled), Signaturalter=$($status.AntivirusSignatureAge) Tage."
        exit 1
    }
}
catch {
    Write-Output "Fehler bei Defender-Prüfung: $($_.Exception.Message)"
    exit 1
}
