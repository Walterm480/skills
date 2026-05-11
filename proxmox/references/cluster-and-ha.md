# Cluster, HA und Replication

## Cluster-Status

```bash
# Cluster-Übersicht
scripts/pve_call.sh GET /api2/json/cluster/status
# Response data: list of {type:cluster|node, name, ip, online, level, ...}

# Quorum check (kritisch!)
scripts/pve_ssh.sh "pvecm status"

# Welche Nodes
scripts/pve_call.sh GET /api2/json/nodes
```

## Cluster erstellen / joinen

### Neuen Cluster (auf node1) erstellen
```bash
scripts/pve_ssh.sh "pvecm create my-cluster"
```

### Anderen Node joinen
```bash
# Auf neuem Node:
scripts/pve_ssh.sh "pvecm add 192.168.x.y"   # IP des cluster-master
# Wird interaktiv nach root-pass von master fragen
```

### Node aus cluster entfernen
```bash
# Node herunterfahren, dann auf einem anderen Node:
scripts/pve_ssh.sh "pvecm delnode <nodename>"
```

## High Availability (HA)

HA bedeutet: VM/CT wird automatisch auf einem anderen Node gestartet wenn aktueller Node ausfällt. Erfordert:
- Cluster mit ≥3 Nodes (für quorum)
- Shared storage für VM-disks (Ceph, NFS)
- HA-Manager-Service (läuft als pve-ha-crm/lrm)

### HA-Status

```bash
# Cluster-weit
scripts/pve_call.sh GET /api2/json/cluster/ha/status/current

# HA-Resources (was unter HA steht)
scripts/pve_call.sh GET /api2/json/cluster/ha/resources

# Individual resource
scripts/pve_call.sh GET /api2/json/cluster/ha/resources/vm:100
```

### VM unter HA stellen

```bash
scripts/pve_call.sh POST /api2/json/cluster/ha/resources '{
  "sid": "vm:100",
  "max_restart": 2,
  "max_relocate": 1,
  "state": "started",
  "comment": "Critical web server"
}'

# State kann sein:
#   started   = soll laufen (HA gewünschtes Verhalten)
#   stopped   = soll aus
#   ignored   = HA nicht aktiv
#   disabled  = unter HA aber nicht aktiv überwacht
```

### HA-Groups (für node-affinity)

```bash
# Gruppe erstellen — bevorzuge pve1, fallback pve2
scripts/pve_call.sh POST /api2/json/cluster/ha/groups '{
  "group": "primary-pve1",
  "nodes": "pve1:2,pve2:1",
  "restricted": 0,
  "nofailback": 0
}'

# VM zur Group zuweisen
scripts/pve_call.sh PUT /api2/json/cluster/ha/resources/vm:100 \
  '{"group":"primary-pve1"}'
```

| Param | Bedeutung |
|-------|-----------|
| `nodes` | `node:priority,node:priority` — höher = bevorzugt |
| `restricted` | 1 = nur auf gelisteten Nodes erlauben |
| `nofailback` | 1 = nicht zurück migrieren wenn primärer Node wieder online |

### HA Migration (manuell)

```bash
# VM-resource auf anderen node migrieren
scripts/pve_call.sh POST /api2/json/cluster/ha/resources/vm:100/migrate \
  '{"node":"pve2"}'
```

## Replication (ZFS-basiert)

Lokale Replikation zwischen Nodes ohne shared-storage. Erfordert ZFS auf beiden Nodes.

```bash
# Job erstellen
scripts/pve_call.sh POST /api2/json/cluster/replication '{
  "id": "100-1",
  "type": "local",
  "source": "pve1",
  "target": "pve2",
  "schedule": "*/15",
  "rate": 100,
  "comment": "Replicate VM 100 every 15 min"
}'
# id-Format: <vmid>-<job-nr>

# Listen
scripts/pve_call.sh GET /api2/json/cluster/replication

# Einzelner Job-Status auf node
scripts/pve_call.sh GET /api2/json/nodes/pve1/replication/100-1/status

# Manuell triggern
scripts/pve_call.sh POST /api2/json/nodes/pve1/replication/100-1/schedule_now
```

## Tasks (laufende Jobs / History)

```bash
# Cluster-weit
scripts/pve_call.sh GET /api2/json/cluster/tasks

# Auf node
scripts/pve_call.sh GET /api2/json/nodes/pve1/tasks

# Filter (nur laufend)
scripts/pve_call.sh GET /api2/json/nodes/pve1/tasks?source=active

# Filter (vmid)
scripts/pve_call.sh GET /api2/json/nodes/pve1/tasks?vmid=100

# Task-Status
scripts/pve_call.sh GET "/api2/json/nodes/pve1/tasks/UPID:.../status"

# Task-Log (tail)
scripts/pve_call.sh GET "/api2/json/nodes/pve1/tasks/UPID:.../log"

# Task abbrechen (laufend)
scripts/pve_call.sh DELETE "/api2/json/nodes/pve1/tasks/UPID:..."
```

## Resource-Pools

Pools gruppieren VMs/Storage für ACL/Übersicht.

```bash
# Liste
scripts/pve_call.sh GET /api2/json/pools

# Erstellen
scripts/pve_call.sh POST /api2/json/pools '{
  "poolid": "production",
  "comment": "Production VMs"
}'

# Mitglied hinzufügen
scripts/pve_call.sh PUT /api2/json/pools/production '{
  "vms": "100,101,102",
  "storage": "ceph-pool"
}'

# Pool löschen (entfernt nicht die VMs!)
scripts/pve_call.sh DELETE /api2/json/pools/old-pool
```

## Ceph (falls verwendet)

```bash
# Status
scripts/pve_call.sh GET /api2/json/nodes/pve1/ceph/status

# Pools
scripts/pve_call.sh GET /api2/json/cluster/ceph/pools

# OSDs
scripts/pve_call.sh GET /api2/json/nodes/pve1/ceph/osd

# Health-Detail
scripts/pve_ssh.sh "ceph -s; ceph health detail"
```

## Cluster-Wartung (single Node downtime)

```bash
# 1. VMs vom Node migrieren (alle, online wenn möglich)
scripts/pve_ssh.sh "ha-manager migrate vm:100 pve2"
# oder Bulk:
scripts/pve_ssh.sh "for vm in \$(qm list | tail -n+2 | awk '{print \$1}'); do qm migrate \$vm pve2 --online; done"

# 2. Updates installieren
scripts/pve_ssh.sh "apt update && apt dist-upgrade -y"

# 3. Reboot
scripts/pve_ssh.sh "reboot"

# 4. Nach Reboot: HA-resources zurück migrieren (falls nofailback=0 nicht aktiv)
```

## Common Cluster-Probleme

| Symptom | Diagnose | Fix |
|---------|----------|-----|
| Nodes "no quorum" | `pvecm status` zeigt Vote-loss | Network zwischen Nodes prüfen, corosync-restart |
| HA "fence-pending" | Node wird gleich gefenced | unverzüglich Quorum wieder herstellen oder Node sauber herunterfahren |
| VMs auf node "starten nicht" | Node-quorum check, storage-availability | `pvecm status`, `pvesm status` |
| Replication-Lag | `pvesr status` → letzte erfolgreiche replication | network speed, ZFS-quota check |
