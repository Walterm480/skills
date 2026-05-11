# Proxmox API — Überblick (REST + pvesh + Ticket)

Base-URL: `https://${PVE_HOST}:8006/api2/json/`

## Auth-Methoden

### API-Token (empfohlen)

```bash
curl -sk -H "Authorization: PVEAPIToken=USER@REALM!TOKENNAME=UUID" \
  "https://${PVE_HOST}:8006/api2/json/version"
```

Vorteil: langlebig, kein CSRF-Token, ideal für Bots.

### Ticket+CSRF (Login-basiert, 2h gültig)

```bash
# Login (gibt ticket + CSRFToken)
RESPONSE=$(curl -sk -d "username=root@pam&password=$PASS" \
  "https://${PVE_HOST}:8006/api2/json/access/ticket")
TICKET=$(echo "$RESPONSE" | jq -r .data.ticket)
CSRF=$(echo "$RESPONSE" | jq -r .data.CSRFPreventionToken)

# Subsequent requests:
curl -sk \
  -b "PVEAuthCookie=$TICKET" \
  -H "CSRFPreventionToken: $CSRF" \
  "https://${PVE_HOST}:8006/api2/json/cluster/status"
```

Hinweis: für GET reicht der Cookie, **CSRF nur für POST/PUT/DELETE**.

### SSH (für `pvesh`-CLI auf Nodes direkt)

```bash
ssh -i $PVE_SSH_KEY $PVE_SSH_USER@$PVE_HOST "pvesh get /version --output-format json"
```

`pvesh` ist die offizielle CLI auf jedem PVE-Node, identisch zur REST-API.

## HTTPS und self-signed certs

PVE nutzt by default ein self-signed Cert. Optionen:
- `curl -k` (insecure, akzeptiert alles) — pragmatisch
- `--cacert /path/to/pve-root-ca.pem` (sicher) — Node-CA von `/etc/pve/pve-root-ca.pem`

## Response-Format

Alle Endpoints liefern JSON:
```json
{
  "data": <result>,
  "errors": {...}    // optional bei validation errors
}
```

Erfolg: HTTP 200 + `data` Feld.
Fehler: HTTP 4xx/5xx + `errors`-objekt.

## REST-Verben

| Verb | Wirkung |
|------|---------|
| GET | Lesen |
| POST | Aktion ausführen oder Resource erstellen |
| PUT | Resource updaten |
| DELETE | Resource löschen |

## Async-Operations und Tasks

Viele PVE-actions starten **background-tasks** (z.B. backup, migrate, clone). Response gibt UPID:

```json
{"data": "UPID:pve1:00012345:0123ABCD:65A1B2C3:vzbackup:100:root@pam:"}
```

Task-Status pollen:
```bash
curl -sk -H "Authorization: $PVE_TOKEN_HEADER" \
  "$PVE_URL/api2/json/nodes/pve1/tasks/UPID:pve1:.../status"
# data.status: "running" | "stopped"
# data.exitstatus: bei stopped — "OK" oder Error-Text

# Task-Log holen
curl -sk -H "Authorization: $PVE_TOKEN_HEADER" \
  "$PVE_URL/api2/json/nodes/pve1/tasks/UPID:pve1:.../log"
```

`pve_call.sh` gibt UPID einfach zurück. `pve_ssh.sh` mit `pvesh` blockt synchron auf task-completion.

## Wichtige Endpoints (zentrale Übersicht)

### Cluster & Nodes
```
GET  /api2/json/version
GET  /api2/json/cluster/status                 # node states
GET  /api2/json/cluster/resources              # all VMs/storage/sdn cluster-weit
GET  /api2/json/cluster/resources?type=vm      # nur VMs
GET  /api2/json/cluster/tasks                  # alle laufenden tasks
GET  /api2/json/nodes                          # node-liste
GET  /api2/json/nodes/<n>/status               # einzelner node
GET  /api2/json/nodes/<n>/syslog               # node syslog
```

### VMs (qemu)
```
GET    /api2/json/nodes/<n>/qemu               # VMs auf node
GET    /api2/json/nodes/<n>/qemu/<vmid>/status/current
GET    /api2/json/nodes/<n>/qemu/<vmid>/config
POST   /api2/json/nodes/<n>/qemu               # neue VM
POST   /api2/json/nodes/<n>/qemu/<vmid>/status/start
POST   /api2/json/nodes/<n>/qemu/<vmid>/status/stop
POST   /api2/json/nodes/<n>/qemu/<vmid>/status/shutdown   # graceful
POST   /api2/json/nodes/<n>/qemu/<vmid>/status/reset
POST   /api2/json/nodes/<n>/qemu/<vmid>/status/suspend
POST   /api2/json/nodes/<n>/qemu/<vmid>/status/resume
PUT    /api2/json/nodes/<n>/qemu/<vmid>/config            # update config
POST   /api2/json/nodes/<n>/qemu/<vmid>/clone             # clone
POST   /api2/json/nodes/<n>/qemu/<vmid>/migrate
POST   /api2/json/nodes/<n>/qemu/<vmid>/snapshot          # create snapshot
GET    /api2/json/nodes/<n>/qemu/<vmid>/snapshot          # list snapshots
DELETE /api2/json/nodes/<n>/qemu/<vmid>/snapshot/<name>
POST   /api2/json/nodes/<n>/qemu/<vmid>/snapshot/<name>/rollback
DELETE /api2/json/nodes/<n>/qemu/<vmid>                   # destroy VM
```

### LXC Container
```
# identisch wie qemu, aber /lxc/ statt /qemu/
GET    /api2/json/nodes/<n>/lxc
POST   /api2/json/nodes/<n>/lxc                          # neuer Container
POST   /api2/json/nodes/<n>/lxc/<ctid>/status/start
GET    /api2/json/nodes/<n>/lxc/<ctid>/config
# ...
```

### Storage
```
GET  /api2/json/storage                                  # cluster-storage-defs
GET  /api2/json/nodes/<n>/storage                        # storage-status auf node
GET  /api2/json/nodes/<n>/storage/<store>/content        # ISOs, Backups, Templates
POST /api2/json/nodes/<n>/storage/<store>/upload         # ISO upload
POST /api2/json/nodes/<n>/storage/<store>/download-url   # URL→storage import
```

### Backups
```
POST /api2/json/nodes/<n>/vzdump                         # backup starten
GET  /api2/json/cluster/backup                           # cluster-schedules
POST /api2/json/cluster/backup                           # neuer schedule
DELETE /api2/json/cluster/backup/<id>
```

### Network
```
GET  /api2/json/nodes/<n>/network                        # bridges/vlans
POST /api2/json/nodes/<n>/network                        # neues interface
PUT  /api2/json/nodes/<n>/network/<iface>
PUT  /api2/json/nodes/<n>/network                        # apply pending
```

### Firewall
```
GET  /api2/json/cluster/firewall/rules                   # cluster-fw
GET  /api2/json/nodes/<n>/firewall/rules                 # node-fw
GET  /api2/json/nodes/<n>/qemu/<vmid>/firewall/rules     # VM-fw
POST /api2/json/cluster/firewall/rules                   # neue rule
```

### Access (Users, Tokens, ACL)
```
GET  /api2/json/access/users
POST /api2/json/access/users                             # user erstellen
GET  /api2/json/access/users/<userid>/token              # tokens listen
POST /api2/json/access/users/<userid>/token/<tid>        # token erstellen
GET  /api2/json/access/acl                               # alle ACLs
PUT  /api2/json/access/acl                               # ACL setzen
GET  /api2/json/access/roles
```

### HA (High Availability)
```
GET  /api2/json/cluster/ha/status/current
GET  /api2/json/cluster/ha/resources                     # HA-Ressourcen
POST /api2/json/cluster/ha/resources                     # VM unter HA stellen
GET  /api2/json/cluster/ha/groups
```

## pvesh-CLI (auf node via SSH)

`pvesh` ist die exact gleiche API als CLI. Vorteil: shell-piping, kein curl-Overhead.

```bash
# Liste aller endpoints (rekursiv)
pvesh ls /

# GET (default)
pvesh get /cluster/resources --output-format json
pvesh get /nodes/pve1/qemu/100/status/current

# POST/PUT mit Parametern
pvesh create /nodes/pve1/qemu/100/snapshot --snapname pre-test --description "before test"
pvesh set /nodes/pve1/qemu/100/config --memory 4096

# DELETE
pvesh delete /nodes/pve1/qemu/100/snapshot/pre-test

# Help für jeden endpoint:
pvesh usage /nodes/pve1/qemu/100/snapshot
```

`pve_ssh.sh` ist Wrapper: `scripts/pve_ssh.sh "pvesh get /cluster/resources"`.

## Output-Formats

```bash
pvesh get /version --output-format json     # JSON (default für scripts)
pvesh get /version --output-format yaml
pvesh get /version --output-format text     # human-readable Tabelle
pvesh get /version --output-format json-pretty
```

## Common HTTP Errors

| Code | Bedeutung | Fix |
|------|-----------|-----|
| 401 | Auth fehlt/falsch | Token prüfen, scripts/pve_use.sh status |
| 403 | Keine Berechtigung (User-ACL) | Permissions prüfen unter `/access/acl` |
| 404 | Endpoint/Resource existiert nicht | URL prüfen, ggf. Node oder VMID falsch |
| 500 | Internal error | Node syslog: `pve_ssh.sh "journalctl -u pveproxy -n 100"` |
| 596 | Cluster-Node nicht erreichbar | quorum prüfen `pvecm status` |
