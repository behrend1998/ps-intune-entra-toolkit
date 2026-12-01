<#
.SYNOPSIS
    Automatisiert das Onboarding und Offboarding von Benutzern in Microsoft Entra ID über MS Graph.
.DESCRIPTION
    Unterstützt zwei Aktionen mit voller -WhatIf-Absicherung (SupportsShouldProcess):
    - Onboard: Legt einen neuen Entra-ID-Benutzer an und weist Sicherheitsgruppen zu.
    - Offboard: Sperrt das Konto (AccountEnabled = $false) und widerruft alle aktiven Anmelde-Sessions.
.PARAMETER Action
    Gewünschte Lifecycle-Aktion: 'Onboard' oder 'Offboard'.
.PARAMETER UserPrincipalName
    UPN des Zielbenutzers (z. B. max.mustermann@contoso.de).
.PARAMETER DisplayName
    Anzeigename (erforderlich bei 'Onboard').
.PARAMETER Department
    Abteilung des Benutzers (optional bei 'Onboard').
.PARAMETER UsageLocation
    ISO-Ländercode für Lizenzzuweisung (Standard: 'DE').
.PARAMETER GroupIds
    Optionale Objekt-IDs von Entra-ID-Gruppen, denen der neue Benutzer hinzugefügt wird.
.EXAMPLE
    .\Graph-Automation\Invoke-EntraUserLifecycle.ps1 -Action Onboard -UserPrincipalName 'm.mustermann@contoso.de' -DisplayName 'Max Mustermann' -Department 'IT' -WhatIf
.EXAMPLE
    .\Graph-Automation\Invoke-EntraUserLifecycle.ps1 -Action Offboard -UserPrincipalName 'm.mustermann@contoso.de' -WhatIf
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param (
    [Parameter(Mandatory)]
    [ValidateSet('Onboard', 'Offboard')]
    [string]$Action,

    [Parameter(Mandatory)]
    [string]$UserPrincipalName,

    [Parameter()]
    [string]$DisplayName,

    [Parameter()]
    [string]$Department = 'Allgemein',

    [Parameter()]
    [string]$UsageLocation = 'DE',

    [Parameter()]
    [string[]]$GroupIds = @()
)

$ErrorActionPreference = 'Stop'

function New-RandomInitialPassword {
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%'
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $bytes = New-Object byte[] 16
    $rng.GetBytes($bytes)
    $pwd = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
    return $pwd
}

try {
    if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Users)) {
        throw "Modul 'Microsoft.Graph.Users' ist nicht installiert. Installation via: Install-Module Microsoft.Graph.Users, Microsoft.Graph.Groups -Scope CurrentUser"
    }

    Import-Module Microsoft.Graph.Users -ErrorAction Stop

    $requiredScopes = @('User.ReadWrite.All', 'GroupMember.ReadWrite.All')
    if (-not (Get-MgContext)) {
        $connectParams = @{
            Scopes    = $requiredScopes
            NoWelcome = $true
        }
        Connect-MgGraph @connectParams
    }

    if ($Action -eq 'Onboard') {
        if (-not $DisplayName) {
            throw "Für '-Action Onboard' muss der Parameter '-DisplayName' angegeben werden."
        }

        $mailNickname = ($UserPrincipalName -split '@')[0] -replace '[^a-zA-Z0-9._-]', ''
        $initialPassword = New-RandomInitialPassword

        $userParams = @{
            AccountEnabled    = $true
            DisplayName       = $DisplayName
            MailNickname      = $mailNickname
            UserPrincipalName = $UserPrincipalName
            Department        = $Department
            UsageLocation     = $UsageLocation
            PasswordProfile   = @{
                ForceChangePasswordNextSignIn = $true
                Password                      = $initialPassword
            }
        }

        if ($PSCmdlet.ShouldProcess($UserPrincipalName, "Entra-ID-Benutzer anlegen ($DisplayName)")) {
            $newUser = New-MgUser @userParams
            Write-Host "[OK] Benutzer angelegt: $($newUser.UserPrincipalName) (ID: $($newUser.Id))" -ForegroundColor Green

            foreach ($gid in $GroupIds) {
                $memberParams = @{
                    GroupId           = $gid
                    DirectoryObjectId = $newUser.Id
                }
                New-MgGroupMember @memberParams
                Write-Host "  -> Zur Gruppe $gid hinzugefügt." -ForegroundColor Cyan
            }
        }
    }
    elseif ($Action -eq 'Offboard') {
        $existingUser = Get-MgUser -Filter "userPrincipalName eq '$UserPrincipalName'" -ErrorAction Stop | Select-Object -First 1
        if (-not $existingUser) {
            throw "Benutzer '$UserPrincipalName' wurde in Entra ID nicht gefunden."
        }

        if ($PSCmdlet.ShouldProcess($UserPrincipalName, 'Konto deaktivieren und alle aktiven Sessions widerrufen')) {
            $updateParams = @{
                UserId         = $existingUser.Id
                AccountEnabled = $false
            }
            Update-MgUser @updateParams
            Revoke-MgUserSignInSession -UserId $existingUser.Id | Out-Null

            Write-Host "[OK] Benutzer '$UserPrincipalName' wurde deaktiviert und alle Sessions wurden widerrufen." -ForegroundColor Yellow
        }
    }
}
catch {
    Write-Error "Fehler bei Entra-ID-Lifecycle-Aktion '$Action': $($_.Exception.Message)"
    exit 1
}
