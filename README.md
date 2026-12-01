# ps-intune-entra-toolkit

![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-5391FE?logo=powershell&logoColor=white)
![Microsoft Intune](https://img.shields.io/badge/Microsoft-Intune%20%26%20Entra%20ID-0078D4?logo=microsoft&logoColor=white)
![MS Graph](https://img.shields.io/badge/API-Microsoft%20Graph-00A4EF)
![License](https://img.shields.io/badge/License-MIT-22c55e)

Eine praxisorientierte Sammlung von **Microsoft Graph PowerShell-Skripten** und **Intune Proactive Remediations** für den modernen Endpoint-Management-Alltag (MD-102-Schwerpunkte: Microsoft Intune, Entra ID, Defender for Endpoint).

---

## Enthaltene Werkzeuge

### 1. Microsoft Graph Automatisierung (`Graph-Automation/`)
* **`Get-IntuneDeviceComplianceReport.ps1`**
  * Liest alle verwalteten Geräte aus Microsoft Intune aus (`Microsoft.Graph.DeviceManagement`).
  * Identifiziert nicht-konforme Geräte (`noncompliant`) und inaktive Geräte (Standard: `> 30 Tage` ohne Check-in).
  * Exportiert sowohl eine auswertbare **CSV-Datei** als auch ein übersichtliches **HTML-Dashboard**.
  * Enthält einen **`-DemoMode`**, um den Report auch ohne Live-Tenant-Verbindung lokal zu testen.
* **`Invoke-EntraUserLifecycle.ps1`**
  * Automatisiert **Onboarding** (Benutzeranlage mit zufälligem Einmalpasswort + Gruppenzuweisung) und **Offboarding** (Konto sperren + `Revoke-MgUserSignInSession`).
  * Unterstützt nativ **`-WhatIf`** (`SupportsShouldProcess`) zur sicheren Vorabprüfung.

### 2. Intune Proactive Remediations (`Intune-Remediations/`)
Alle Remediations folgen dem Intune-Standard (`Exit 0 = Compliant`, `Exit 1 = Remediation erforderlich`):

| Remediation | Detection | Remediation | Besonderheit |
| :--- | :--- | :--- | :--- |
| **BitLocker-Status** | Prüft Schutz- & Verschlüsselungsstatus auf `C:` | Aktiviert pausierten BitLocker-Schutz (`Resume-BitLocker`) | Schützt vor versehentlich pausiertem BitLocker nach Updates |
| **Defender Real-Time** | Prüft Echtzeitschutz & Signaturalter (`<= 3 Tage`) | Aktiviert Real-Time Protection & stößt `Update-MpSignature` an | Stellt Grundschutz im Endpoint-Betrieb sicher |
| **LocalAdmin-Cleanup** | Vergleicht lokale Administratoren mit Allowlist | Entfernt nicht autorisierte Konten | Sprachunabhängig über Well-Known SID `S-1-5-32-544` + schützt Entra-ID-SIDs (`S-1-12-1-*`) |

---

## Projektstruktur

```text
ps-intune-entra-toolkit/
├── config/
│   └── tenant.example.json
├── Graph-Automation/
│   ├── Get-IntuneDeviceComplianceReport.ps1
│   └── Invoke-EntraUserLifecycle.ps1
├── Intune-Remediations/
│   ├── BitLocker-Status/
│   │   ├── Detect-BitLockerStatus.ps1
│   │   └── Remediate-BitLockerStatus.ps1
│   ├── Defender-RealTimeProtection/
│   │   ├── Detect-DefenderStatus.ps1
│   │   └── Remediate-DefenderStatus.ps1
│   └── LocalAdmin-Cleanup/
│       ├── Detect-UnauthorizedLocalAdmins.ps1
│       └── Remediate-UnauthorizedLocalAdmins.ps1
├── .gitignore
├── LICENSE
└── README.md
```

---

## Schnellstart

```powershell
# 1. Benötigte Microsoft-Graph-Module installieren (einmalig)
Install-Module Microsoft.Graph.DeviceManagement, Microsoft.Graph.Users, Microsoft.Graph.Groups -Scope CurrentUser

# 2. Compliance-Report im Demo-Modus testen (ohne Tenant)
.\Graph-Automation\Get-IntuneDeviceComplianceReport.ps1 -DemoMode

# 3. Compliance-Report gegen eigenen Tenant ausführen
.\Graph-Automation\Get-IntuneDeviceComplianceReport.ps1 -StaleDays 30

# 4. Entra-ID-Offboarding sicher per -WhatIf simulieren
.\Graph-Automation\Invoke-EntraUserLifecycle.ps1 -Action Offboard -UserPrincipalName "m.mustermann@contoso.de" -WhatIf
```

### Einsatz der Remediations in Microsoft Intune
1. Im **Microsoft Intune Admin Center** zu *Geräte → Skripte und Wartungen → Wartungen* navigieren.
2. Neues Paket erstellen, das jeweilige `Detect-*.ps1` und `Remediate-*.ps1` hochladen.
3. Empfohlene Einstellungen: **Dieses Skript mit den Anmeldeinformationen des angemeldeten Benutzers ausführen: Nein (SYSTEM)** und **Skript in 64-Bit-PowerShell ausführen: Ja**.

---

## Sicherheitshinweis

Dieses Repository enthält **keinerlei echte Tenant-IDs, Zugangsdaten oder produktive Benutzerdaten**. Alle Beispiele nutzen generische Platzhalter (`contoso.de`) und erfordern eine interaktive Anmeldung per Least-Privilege-Scopes.

---

## Autor

**Jan Behrend** – Angehender Fachinformatiker für Systemintegration (FISI)  
Fokus: Microsoft Intune, Entra ID, Defender for Endpoint (MD-102) & PowerShell-Automatisierung.
