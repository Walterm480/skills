---
name: proxmox
description: Vollumfängliche Steuerung und Verwaltung von Proxmox VE (PVE) Clustern. Verwende diesen Skill für ALLE Proxmox-Aufgaben - VMs erstellen oder schalten (qemu), LXC Container managen, Storage verwalten, Backups laufen lassen oder restoren, Netzwerke und Bridges anlegen, Firewall-Regeln setzen, Cluster und HA verwalten, User und API-Tokens managen, Templates klonen, Snapshots, Migration zwischen Nodes, Logs und Tasks pruefen. Multi-Instance-faehig - Profile in references/hosts.md. Auch fuer SSH-Zugriff auf einzelne PVE-Nodes.
---

# Proxmox VE Skill

## Multi-Instance Workflow

Proxmox-Hosts sind in `references/hosts.md` registriert. **Vor jedem Befehl** das passende Profil aktivieren:

```bash
source <(scripts/pve_use.sh main)         # Haupt-cluster (default)
source <(scripts/pve_use.sh test)         # Test-cluster

scripts/pve_use.sh list                   # alle Profile
scripts/pve_use.sh status                 # aktives Profil
scripts/pve_use.sh exec main scripts/pve_call.sh GET /api2/json/nodes
```

**Standort-Erkennung:**
- "PVE-Status auf main" → main
- "VM 100 starten" → kein Profil → default verwenden
- Mehrdeutig bei mehreren Profilen → NACHFRAGEN

## Auth-Methoden

Proxmox unterstützt drei Auth-Methoden:

1. **API-Token** (empfohlen, langlebig) — `Authorization: PVEAPIToken=USER@REALM!TOKENNAME=UUID`
2. **Ticket+CSRF** (Session-basiert, 2h gültig) — Login holt ticket, dann mit Cookie auth
3. **SSH** (für `pvesh` und shell-commands direkt auf Nodes)

`scripts/pve_call.sh` nutzt API-Token. `scripts/pve_ssh.sh` nutzt SSH.

## Quick Reference - was wo nachlesen

| Aufgabe | Datei |
|---------|-------|
| **Profile / Multi-Instance** | `references/hosts.md` |
| API-Zugriff (REST + pvesh + ticket flow) | `references/api-overview.md` |
| VMs (qemu) + LXC Container | `references/vms-and-containers.md` |
| Storage + Backups (vzdump, restore) | `references/storage-and-backups.md` |
| Networks + Firewall | `references/networks-and-firewall.md` |
| Cluster + HA + Replication | `references/cluster-and-ha.md` |
| Users + API-Tokens + ACL | `references/users-tokens.md` |
| Troubleshooting | `references/troubleshooting.md` |

## Helper-Scripts (in scripts/)

| Script | Zweck |
|--------|-------|
| `scripts/pve_use.sh` | Profile-Switcher (multi-instance) |
| `scripts/pve_call.sh` | Universal REST-API Caller (POST/GET/PUT/DELETE) |
| `scripts/pve_ssh.sh` | SSH-Wrapper für pvesh und shell-commands |

## Standard Workflow

### 1. Profil aktivieren
```bash
source <(scripts/pve_use.sh main)
```

### 2. Cluster-Übersicht
```bash
scripts/pve_call.sh GET /api2/json/cluster/resources
# oder
scripts/pve_call.sh GET /api2/json/nodes
```

### 3. Alle VMs listen (cluster-weit)
```bash
scripts/pve_call.sh GET /api2/json/cluster/resources?type=vm | jq '.data[] | {vmid,name,node,status,type}'
```

### 4. VM starten / stoppen
```bash
# VM 100 auf node pve1 starten:
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/start
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/stop
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/shutdown   # graceful
```

### 5. VM-Status / Konfig
```bash
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/status/current
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/config
```

### 6. Snapshot erstellen
```bash
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/snapshot \
  '{"snapname":"pre-update","description":"vor System-Update"}'
```

### 7. Direkter SSH-Zugriff für komplexe Operationen
```bash
scripts/pve_ssh.sh "pvesh get /cluster/resources --type vm --output-format json"
scripts/pve_ssh.sh "pvesh create /nodes/pve1/qemu/200/clone -newid 201 -name klon-vm"
```

## API-Resource-Hierarchie (Cheatsheet)

```
/api2/json/
├── version
├── cluster/
│   ├── resources              # cluster-weite resource-listen (vms/storage/sdn)
│   ├── status
│   ├── tasks                  # laufende background-tasks
│   ├── ha/                    # HA-Status, manager, groups, resources
│   ├── backup                 # Backup-Schedules
│   ├── replication
│   ├── firewall/
│   ├── sdn/
│   └── ceph/                  # falls Ceph-Storage
├── nodes/<node>/
│   ├── qemu/                  # VMs auf diesem Node
│   │   └── <vmid>/
│   │       ├── status/        # current, start, stop, shutdown, suspend, resume, reset
│   │       ├── config         # GET=read, POST=create, PUT=update
│   │       ├── snapshot/
│   │       ├── clone, migrate, template
│   │       └── firewall/
│   ├── lxc/                   # LXC Container
│   │   └── <ctid>/...         # gleich strukturiert wie qemu
│   ├── storage/<store>/
│   │   ├── content            # ISOs, Backups, VM-Images
│   │   └── upload, download-url, import
│   ├── network                # Bridges, VLANs
│   ├── tasks                  # Task-Log
│   ├── status, syslog
│   └── apt                    # Updates
├── storage                    # Cluster-storage-Definitionen
├── access/                    # users, groups, roles, acl, tickets, tfa
└── pools                      # Resource-Pools
```

## Diagnose vor Aktion

```bash
# 0. Profil prüfen
scripts/pve_use.sh status

# 1. API erreichbar?
scripts/pve_call.sh GET /api2/json/version

# 2. Welche Nodes sind online?
scripts/pve_call.sh GET /api2/json/cluster/status

# 3. Welche VMs/CTs gibt's?
scripts/pve_call.sh GET /api2/json/cluster/resources?type=vm | jq '.data[] | "\(.vmid) \(.name) on \(.node) [\(.status)]"' -r

# 4. Was läuft gerade an Tasks?
scripts/pve_call.sh GET /api2/json/cluster/tasks
```

## Bei Problemen

- `references/troubleshooting.md` — typische Fehler + Fix
- Logs auf node: `scripts/pve_ssh.sh "journalctl -u pveproxy -n 50"`
- Task-Log: `scripts/pve_call.sh GET /api2/json/nodes/<node>/tasks`
- Web-UI: `https://<host>:8006/`
