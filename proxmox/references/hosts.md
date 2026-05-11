# Proxmox Profile — Multi-Instance Registry

**Single source of truth.** Bei Änderungen NUR HIER aktualisieren.

## Aktuelle Profile

| Alias | HOST | PORT | API-Token-Env | SSH-User | SSH-Key | Standort |
|-------|------|------|---------------|----------|---------|----------|
| **main** ⭐ default | TODO-IP-EINTRAGEN | 8006 | PVE_TOKEN_MAIN | root | ~/.ssh/id_pve_main | TODO |

Weitere Profile (in `scripts/pve_use.sh` PROFILES-Block aktivieren):
- `test` — geplant für Test-Cluster
- `homelab` — geplant für Homelab

## Profil aktivieren

```bash
source <(scripts/pve_use.sh main)
scripts/pve_use.sh list
scripts/pve_use.sh status
```

Nach `source` sind diese env-vars gesetzt:

```bash
PVE_PROFILE=<alias>
PVE_HOST=<ip>
PVE_PORT=8006
PVE_URL=https://${PVE_HOST}:${PVE_PORT}
PVE_TOKEN=<USER@REALM!TOKEN-NAME=UUID>     # full token string
PVE_TOKEN_HEADER=PVEAPIToken=$PVE_TOKEN
PVE_SSH_USER=<user>
PVE_SSH_KEY=<key path>
```

## API-Token erstellen

In PVE-UI: **Datacenter → Permissions → API Tokens**

1. User auswählen (z.B. `root@pam` oder dedizierter API-User wie `red@pve`)
2. **Add** → Token-ID wählen (z.B. `red-bot`)
3. **Privilege Separation** abwählen (= Token erbt User-Rechte) ODER ACL-Rechte spezifisch zuweisen
4. Token-Secret notieren (nur einmal sichtbar)

Token-String hat Format: `<user>@<realm>!<tokenname>=<uuid>`
Beispiel: `red@pve!red-bot=12345678-1234-1234-1234-123456789abc`

## Token-Storage Pattern

```bash
# In red's .env (oder docker-compose env):
PVE_TOKEN_MAIN="red@pve!red-bot=12345678-1234-1234-1234-123456789abc"
PVE_TOKEN_TEST="red@pve!red-bot=...."

# scripts/pve_use.sh liest das via TOKEN_VAR[main]='PVE_TOKEN_MAIN' und expandiert.
```

NIEMALS Token im Skill committen.

## SSH-Setup pro Profil (für pvesh, vzdump-restore etc.)

```bash
# Key generieren (auf rog):
ssh-keygen -t ed25519 -f ~/.ssh/id_pve_main -C "red-bot to pve-main" -N ""

# Public key zum Proxmox-Node:
ssh-copy-id -i ~/.ssh/id_pve_main.pub root@<pve-host>

# Test:
ssh -i ~/.ssh/id_pve_main root@<pve-host> "pveversion"
```

## Cluster vs Single-Node

Wenn dein Profil ein **Cluster** ist:
- API-Anfragen können an JEDEN Node gehen (HTTPS port 8006)
- Resourcen-Pfade enthalten den Node-Namen: `/nodes/<node>/qemu/100`
- Cluster-API: `/cluster/resources` zeigt VMs cluster-weit

Wenn **Single-Node**:
- Node-Name ist meist `pve` oder der hostname
- `/cluster/...` funktioniert auch (degenerated cluster mit 1 node)

`scripts/pve_use.sh` kann optional einen `default-node` festlegen für jedes Profil:

```bash
# In PROFILES block:
DEFAULT_NODE[main]='pve1'    # Für Single-Node-Operationen
```

## Neuen Proxmox-Host hinzufügen

1. In `scripts/pve_use.sh` PROFILES-Block neue Zeilen ergänzen
2. API-Token erstellen, env-var setzen
3. SSH-Key generieren + public key authorized auf Node
4. Diese Tabelle hier aktualisieren
5. Test: `scripts/pve_use.sh exec <neuer-alias> scripts/pve_call.sh GET /api2/json/version`

## Quick Sanity Check

```bash
source <(scripts/pve_use.sh main)
curl -sk -H "Authorization: $PVE_TOKEN_HEADER" "$PVE_URL/api2/json/version" | jq .data
```

Erwartet:
```json
{"version":"8.x.x","release":"8.x","repoid":"abc..."}
```
