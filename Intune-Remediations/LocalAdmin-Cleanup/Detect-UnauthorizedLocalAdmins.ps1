<#
.SYNOPSIS
    Intune Proactive Remediation (Detection): Prüft die lokale Administratoren-Gruppe gegen eine Allowlist.
.DESCRIPTION
    Nutzt die sprachunabhängige Well-Known SID S-1-5-32-544, sodass das Skript sowohl auf
    deutschen ('Administratoren') als auch englischen ('Administrators') Windows-Clients funktioniert.
#>

$ErrorActionPreference = 'Stop'

# Erlaubte Konten (Endung / Name ohne Domain-Präfix)
$allowedMembers = @(
    'Administrator',
    'LAPSAdmin',
    'Domain Admins',
    'Domänen-Admins'
)

try {
    $adminGroup = Get-LocalGroup -SID 'S-1-5-32-544'
    $members = Get-LocalGroupMember -Group $adminGroup.Name

    $unauthorized = foreach ($m in $members) {
        $shortName = ($m.Name -split '\\')[-1]
        # Entra-ID-SIDs (AzureAD-Rollen wie Global Admin / Device Admin) über SID-Präfix zulassen
        if ($m.SID.Value -like 'S-1-12-1-*') { continue }
        if ($allowedMembers -notcontains $shortName) {
            $m.Name
        }
    }

    if ($unauthorized.Count -gt 0) {
        Write-Output "Non-Compliant: Unberechtigte lokale Admins gefunden: $($unauthorized -join ', ')"
        exit 1
    }
    else {
        Write-Output 'Compliant: Keine unberechtigten lokalen Administratoren gefunden.'
        exit 0
    }
}
catch {
    Write-Output "Fehler bei Prüfung der lokalen Admins: $($_.Exception.Message)"
    exit 1
}
