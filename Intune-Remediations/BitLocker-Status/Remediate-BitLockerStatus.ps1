<#
.SYNOPSIS
    Intune Proactive Remediation (Remediation): Setzt pausierten BitLocker-Schutz fort.
.DESCRIPTION
    Aktiviert den BitLocker-Schutz auf dem Systemlaufwerk wieder, falls dieser pausiert wurde.
    Hinweis: Eine vollständige Erstverschlüsselung sollte über eine Intune Disk-Encryption-Policy gesteuert werden.
#>

$ErrorActionPreference = 'Stop'

try {
    $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive
    if ($volume.VolumeStatus -eq 'FullyEncrypted' -and $volume.ProtectionStatus -eq 'Off') {
        Resume-BitLocker -MountPoint $env:SystemDrive | Out-Null
        Write-Output "Remediation erfolgreich: BitLocker-Schutz auf $($env:SystemDrive) wurde wieder aktiviert."
        exit 0
    }
    else {
        Write-Output "Manuelle Prüfung oder Intune-Policy erforderlich (VolumeStatus=$($volume.VolumeStatus))."
        exit 1
    }
}
catch {
    Write-Output "Fehler bei BitLocker-Remediation: $($_.Exception.Message)"
    exit 1
}
