# Google Workspace User-Felder Referenz

Vollständige Feldliste für die Admin Directory API v1 — User-Objekt.

## Pflichtfelder (beim Erstellen)

| Feld | Typ | Beschreibung |
|---|---|---|
| `primaryEmail` | string | Haupt-E-Mail-Adresse |
| `name.givenName` | string | Vorname |
| `name.familyName` | string | Nachname |
| `password` | string | Passwort (8–100 Zeichen) |

## Optionale Felder

| Feld | Typ | Beschreibung |
|---|---|---|
| `changePasswordAtNextLogin` | bool | Passwort-Änderung erzwingen |
| `suspended` | bool | Konto sperren |
| `orgUnitPath` | string | Org-Einheit z.B. `/Vertrieb` |
| `includeInGlobalAddressList` | bool | Im globalen Adressbuch anzeigen |
| `ipWhitelisted` | bool | IP-Whitelist aktivieren |
| `hashFunction` | string | `SHA-1` wenn Passwort gehashed |

## Arrays

### phones
```json
"phones": [
  {"value": "+49 89 123456", "type": "work"},
  {"value": "+49 170 9876543", "type": "mobile"}
]
```

### emails
```json
"emails": [
  {"address": "user@example.com", "type": "work", "primary": true},
  {"address": "user@privat.de", "type": "home"}
]
```

### addresses
```json
"addresses": [
  {
    "type": "work",
    "streetAddress": "Musterstraße 1",
    "locality": "München",
    "region": "BY",
    "postalCode": "80331",
    "country": "Germany"
  }
]
```

### organizations
```json
"organizations": [
  {
    "name": "Firma GmbH",
    "title": "Software Engineer",
    "department": "Engineering",
    "primary": true,
    "type": "work"
  }
]
```

### relations (Manager/Assistent)
```json
"relations": [
  {"value": "manager@example.com", "type": "manager"},
  {"value": "assistant@example.com", "type": "assistant"}
]
```

## Read-only Felder (nicht setzbar)

| Feld | Beschreibung |
|---|---|
| `id` | Eindeutige User-ID |
| `isAdmin` | Super-Admin (via makeAdmin setzen) |
| `isDelegatedAdmin` | Delegierter Admin |
| `lastLoginTime` | Letzter Login |
| `creationTime` | Erstellungszeitpunkt |
| `isMailboxSetup` | Mailbox aktiv |
| `customerId` | Kunden-ID des Workspace-Accounts |
| `aliases` | E-Mail-Aliasse |
| `nonEditableAliases` | Nicht editierbare Aliasse |

## Scopes

| Scope | Zugriff |
|---|---|
| `https://www.googleapis.com/auth/admin.directory.user` | Lesen + Schreiben |
| `https://www.googleapis.com/auth/admin.directory.user.readonly` | Nur lesen |
