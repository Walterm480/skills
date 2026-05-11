# Users, API-Tokens, ACL

## Realms

PVE unterstützt mehrere Auth-Realms:

| Realm | Zweck |
|-------|-------|
| `pam` | System-User (Linux PAM) — Default für `root` |
| `pve` | PVE-eigene Datenbank (für API-User) |
| `ad` | Active Directory |
| `ldap` | LDAP/OpenLDAP |
| `oidc` | OpenID Connect |
| `openid` | OAuth2/OpenID |

User-ID: `<username>@<realm>` (z.B. `red@pve`, `root@pam`)

## User erstellen

```bash
# PVE-realm User für Bot-Zugriff
scripts/pve_call.sh POST /api2/json/access/users '{
  "userid": "red@pve",
  "comment": "Bot-Account fuer red",
  "enable": 1,
  "expire": 0,
  "email": "red-bot@example.com"
}'

# Initial-Password setzen
scripts/pve_call.sh PUT /api2/json/access/password '{
  "userid": "red@pve",
  "password": "<temp-password>"
}'
```

## User listen / inspizieren

```bash
# Alle User
scripts/pve_call.sh GET /api2/json/access/users
# ?enabled=1 — nur aktive
# ?full=1   — mit tokens

# Detail
scripts/pve_call.sh GET /api2/json/access/users/red@pve
```

## API-Token erstellen

```bash
# Token für red@pve, name "red-bot"
scripts/pve_call.sh POST /api2/json/access/users/red@pve/token/red-bot '{
  "comment": "Token for red automation",
  "privsep": 0,
  "expire": 0
}'
# Response enthält das Token-Secret EINMALIG (nicht wiederherstellbar!)
# {"data":{"info":{...},"value":"12345678-1234-1234-1234-123456789abc","full-tokenid":"red@pve!red-bot"}}
```

| Parameter | Bedeutung |
|-----------|-----------|
| `privsep` | 0 = Token erbt User-Rechte (einfacher); 1 = eigene ACLs setzen |
| `expire` | Unix-timestamp; 0 = nie |
| `comment` | Beschreibung |

## Tokens listen

```bash
scripts/pve_call.sh GET /api2/json/access/users/red@pve/token

# Detail
scripts/pve_call.sh GET /api2/json/access/users/red@pve/token/red-bot
```

## Token löschen

```bash
scripts/pve_call.sh DELETE /api2/json/access/users/red@pve/token/red-bot
```

## ACL — Permissions

PVE-permissions sind path-basiert. Pfade:

| Pfad-Beispiel | Scope |
|---------------|-------|
| `/` | Cluster-weit (root) |
| `/access` | User-Management |
| `/datacenter` | Datacenter-Optionen |
| `/nodes` | Alle Nodes |
| `/nodes/<node>` | Spezifischer Node |
| `/vms` | Alle VMs cluster-weit |
| `/vms/<vmid>` | Eine VM |
| `/storage` | Alle Storage |
| `/storage/<id>` | Spezifisches Storage |
| `/pool/<id>` | Resource-Pool |
| `/sdn` | SDN-Konfig |

## Roles

```bash
# Liste
scripts/pve_call.sh GET /api2/json/access/roles

# Default-Roles:
#   Administrator       — alles
#   PVEAdmin            — VM, storage, ohne user-mgmt
#   PVEAuditor          — read-only
#   PVEDatastoreAdmin   — storage admin
#   PVEDatastoreUser    — kann zu storage allocaten
#   PVEPoolAdmin        — pool-management
#   PVEPoolUser         — pool-nutzer
#   PVESysAdmin         — node-management ohne VM
#   PVETemplateUser     — clone-from-template
#   PVEUserAdmin        — user-management
#   PVEVMAdmin          — VM-management
#   PVEVMUser           — VM use (start/stop/console, kein config)
#   NoAccess            — explicit deny

# Custom Role
scripts/pve_call.sh POST /api2/json/access/roles '{
  "roleid": "RedBotRole",
  "privs": "VM.Audit,VM.PowerMgmt,VM.Console,Datastore.Audit"
}'
```

## ACL setzen

```bash
# red@pve!red-bot bekommt VM-PowerMgmt auf VM 100
scripts/pve_call.sh PUT /api2/json/access/acl '{
  "path": "/vms/100",
  "users": "red@pve!red-bot",
  "roles": "PVEVMUser",
  "propagate": 1
}'

# Alle VMs in pool "production" für red@pve
scripts/pve_call.sh PUT /api2/json/access/acl '{
  "path": "/pool/production",
  "users": "red@pve",
  "roles": "PVEVMAdmin",
  "propagate": 1
}'

# ACL listen
scripts/pve_call.sh GET /api2/json/access/acl

# ACL entfernen (mit delete=1)
scripts/pve_call.sh PUT /api2/json/access/acl '{
  "path": "/vms/100",
  "users": "red@pve!red-bot",
  "roles": "PVEVMUser",
  "delete": 1
}'
```

## Token mit privsep=1 + custom ACLs

```bash
# 1. Token mit privsep
scripts/pve_call.sh POST /api2/json/access/users/red@pve/token/restricted-bot '{
  "privsep": 1,
  "comment": "Limited token"
}'

# 2. Token spezifische ACL geben
scripts/pve_call.sh PUT /api2/json/access/acl '{
  "path": "/vms/100",
  "tokens": "red@pve!restricted-bot",
  "roles": "PVEVMUser"
}'
# Token kann nur was in eigenen ACLs erlaubt ist UND was User auch hat
```

## TOTP / 2FA

```bash
# 2FA enrollen
scripts/pve_call.sh POST /api2/json/access/tfa/red@pve '{
  "type": "totp",
  "description": "Mobile Phone"
}'
# Response: secret + QR-code-data

# Verify (erstes mal):
scripts/pve_call.sh PUT /api2/json/access/tfa/red@pve/<id> \
  '{"value":"123456"}'   # 6-digit code aus app
```

## Ticket holen (Login flow für UI/cookie-auth)

```bash
# Username/Password gegen Ticket
RESP=$(curl -sk -d "username=root@pam&password=$PASS" \
  $PVE_URL/api2/json/access/ticket)

TICKET=$(echo "$RESP" | jq -r .data.ticket)
CSRF=$(echo "$RESP" | jq -r .data.CSRFPreventionToken)

# Mit Ticket weitere requests
curl -sk \
  -b "PVEAuthCookie=$TICKET" \
  -H "CSRFPreventionToken: $CSRF" \
  $PVE_URL/api2/json/cluster/status
```

Tickets sind 2h gültig, danach refresh.

## Best Practices

1. **NICHT root@pam für Bots** — eigenen User in `pve`-realm erstellen
2. **API-Token statt Password** — keine credential-rotation in code, separat revoke-bar
3. **privsep=1 für sensitive bots** — Token kriegt eigene ACL, nicht alle User-Rechte
4. **Pools verwenden** — VMs gruppieren, ACL einmal auf pool setzen
5. **PVEAuditor-Role als Start** — read-only, dann incrementell rights geben

## ACL für red@pve!red-bot — Empfohlene Setup

Für einen Bot der VMs starten/stoppen + Snapshot machen + Status lesen darf:

```bash
# Custom Role
scripts/pve_call.sh POST /api2/json/access/roles '{
  "roleid": "BotPowerControl",
  "privs": "VM.Audit,VM.PowerMgmt,VM.Console,VM.Snapshot,VM.Backup,VM.Snapshot.Rollback,Datastore.Audit"
}'

# Auf alle VMs (oder nur pool)
scripts/pve_call.sh PUT /api2/json/access/acl '{
  "path": "/vms",
  "tokens": "red@pve!red-bot",
  "roles": "BotPowerControl",
  "propagate": 1
}'
```
