<#
.SYNOPSIS
    Intune Proactive Remediation (Remediation): Entfernt nicht autorisierte Konten aus der lokalen Administratoren-Gruppe.
#>

$ErrorActionPreference = 'Stop'

$allowedMembers = @(
    'Administrator',
    'LAPSAdmin',
    'Domain Admins',
    'Domänen-Admins'
)

try {
    $adminGroup = Get-LocalGroup -SID 'S-1-5-32-544'
    $members = Get-LocalGroupMember -Group $adminGroup.Name
    $removed = @()

    foreach ($m in $members) {
        $shortName = ($m.Name -split '\\')[-1]
        if ($m.SID.Value -like 'S-1-12-1-*') { continue }

        if ($allowedMembers -notcontains $shortName) {
            Remove-LocalGroupMember -Group $adminGroup.Name -Member $m.Name -ErrorAction Stop
            $removed += $m.Name
        }
    }

    if ($removed.Count -gt 0) {
        Write-Output "Remediation erfolgreich: Entfernte Konten: $($removed -join ', ')"
    }
    else {
        Write-Output 'Keine Änderungen erforderlich.'
    }
    exit 0
}
catch {
    Write-Output "Fehler beim Bereinigen der lokalen Admins: $($_.Exception.Message)"
    exit 1
}
