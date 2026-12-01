<#
.SYNOPSIS
    Intune Proactive Remediation (Detection): Prüft den BitLocker-Status auf dem Systemlaufwerk.
.DESCRIPTION
    Exit 0 = Compliant (BitLocker-Schutz aktiv).
    Exit 1 = Non-Compliant (Remediation auslösen).
#>

$ErrorActionPreference = 'Stop'

try {
    $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive
    if ($volume.ProtectionStatus -eq 'On' -and $volume.VolumeStatus -eq 'FullyEncrypted') {
        Write-Output "Compliant: BitLocker ist auf $($env:SystemDrive) aktiv ($($volume.EncryptionMethod))."
        exit 0
    }
    else {
        Write-Output "Non-Compliant: ProtectionStatus=$($volume.ProtectionStatus), VolumeStatus=$($volume.VolumeStatus)."
        exit 1
    }
}
catch {
    Write-Output "Fehler bei BitLocker-Prüfung: $($_.Exception.Message)"
    exit 1
}
