# Storage und Backups

## Storage-Typen in Proxmox

| Typ | Inhalt | Use-Case |
|-----|--------|----------|
| `dir` | Dateisystem-Ordner | ISOs, Backups, Snippets, Templates |
| `lvm` / `lvmthin` | LVM-volumes | VM-disks (block) |
| `zfs` / `zfspool` | ZFS-pool | VM-disks + snapshots inline |
| `nfs` / `cifs` | Netzwerk-shares | Backups, ISOs |
| `ceph` (`rbd`/`cephfs`) | Ceph-cluster | shared VM-disks |
| `pbs` | Proxmox Backup Server | dedizierte Backup-storage |
| `iscsi`, `iscsidirect` | iSCSI | shared block |

## Storage-Konfiguration ansehen

```bash
# Alle storage-defs (cluster-weit)
scripts/pve_call.sh GET /api2/json/storage

# Status auf einem Node (inkl. used/avail)
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage
```

## Storage-Inhalt listen

```bash
# Alle Inhalte
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content

# Nach Typ filtern
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=iso
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=vztmpl   # LXC templates
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=backup

# Pretty-Print (z.B. ISOs)
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=iso | \
  jq '.data[] | "\(.volid) \(.size/1024/1024)MB"' -r
```

## ISO/Template upload

```bash
# Per API (multipart upload)
curl -sk -H "Authorization: $PVE_TOKEN_HEADER" \
  -F "content=iso" \
  -F "filename=@/local/path/ubuntu.iso" \
  "$PVE_URL/api2/json/nodes/pve1/storage/local/upload"

# Per URL (URL → storage)
scripts/pve_call.sh POST /api2/json/nodes/pve1/storage/local/download-url '{
  "url": "https://releases.ubuntu.com/24.04/ubuntu-24.04-live-server-amd64.iso",
  "content": "iso",
  "filename": "ubuntu-24.04.iso"
}'
# Returnt UPID, polle status

# Per SSH (alternative)
scripts/pve_ssh.sh "wget -O /var/lib/vz/template/iso/ubuntu.iso https://..."
```

## LXC Templates (vztmpl)

```bash
# Aktualisiere template-liste
scripts/pve_ssh.sh "pveam update"

# Verfügbare Templates
scripts/pve_ssh.sh "pveam available --section system"

# Template downloaden
scripts/pve_ssh.sh "pveam download local debian-12-standard_12.7-1_amd64.tar.zst"

# Liste lokal vorhandener
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=vztmpl
```

## Backups (vzdump)

### One-shot Backup

```bash
scripts/pve_call.sh POST /api2/json/nodes/pve1/vzdump '{
  "vmid": 100,
  "storage": "local",
  "compress": "zstd",
  "mode": "snapshot",
  "remove": 0
}'
# Returnt UPID — Task läuft im Hintergrund
```

| Parameter | Bedeutung |
|-----------|-----------|
| `vmid` | Eine oder mehrere (comma-sep) — oder `all=1` |
| `storage` | Backup-Ziel (z.B. `local` oder `pbs-backup`) |
| `compress` | `0`, `lzo`, `gzip`, `zstd` |
| `mode` | `snapshot` (live, qemu agent), `suspend` (kurz pause), `stop` (downtime) |
| `remove` | 1 = old backups gemäß keep-cap removen |
| `mailto` | Email bei done |
| `notes-template` | Custom notes (cluster name, etc.) |

### Backup-Schedule (Cluster-weit)

```bash
# Schedules listen
scripts/pve_call.sh GET /api2/json/cluster/backup

# Neuer Schedule (täglich 03:00)
scripts/pve_call.sh POST /api2/json/cluster/backup '{
  "id": "daily-vms",
  "schedule": "03:00",
  "all": 1,
  "exclude": "9999",
  "storage": "pbs-backup",
  "mode": "snapshot",
  "compress": "zstd",
  "prune-backups": "keep-daily=7,keep-weekly=4,keep-monthly=6",
  "enabled": 1
}'

# Schedule deaktivieren
scripts/pve_call.sh PUT /api2/json/cluster/backup/daily-vms '{"enabled":0}'

# Schedule löschen
scripts/pve_call.sh DELETE /api2/json/cluster/backup/daily-vms
```

Schedule-Syntax: cron-like
- `03:00` — täglich um 3:00
- `mon..fri 02:00` — werktags 2:00
- `mon,wed,fri 02:00`
- `*/4` — alle 4h

### Restore

```bash
# Backup-files listen
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=backup

# Restore zu neuer VMID
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu '{
  "vmid": 999,
  "archive": "local:backup/vzdump-qemu-100-2026_05_09-03_00_00.vma.zst",
  "storage": "local-lvm",
  "force": 1,
  "start": 0
}'
# Hinweis: für LXC-Restore /lxc statt /qemu, archive endet auf .tar.zst
```

### Restore via SSH (für komplette Migration)

```bash
# qmrestore (qemu)
scripts/pve_ssh.sh "qmrestore /var/lib/vz/dump/vzdump-qemu-100-...vma.zst 999 --force"

# pct restore (LXC)
scripts/pve_ssh.sh "pct restore 999 /var/lib/vz/dump/vzdump-lxc-200-...tar.zst --rootfs local-lvm:8"
```

## Proxmox Backup Server (PBS) Integration

```bash
# PBS als Storage hinzufügen (cluster-config)
scripts/pve_call.sh POST /api2/json/storage '{
  "storage": "pbs-main",
  "type": "pbs",
  "server": "pbs.example.com",
  "datastore": "main-datastore",
  "username": "backup-user@pbs",
  "password": "...",
  "fingerprint": "<sha256-fingerprint>",
  "content": "backup"
}'

# Verifications + GC laufen typisch auf PBS-side, nicht auf PVE.
```

## Storage-Konfig ändern

```bash
# Neues Storage hinzufügen (NFS-Beispiel)
scripts/pve_call.sh POST /api2/json/storage '{
  "storage": "nfs-backup",
  "type": "nfs",
  "server": "192.168.x.y",
  "export": "/mnt/storage/pve",
  "content": "backup,iso,vztmpl",
  "options": "vers=4.1,soft"
}'

# Storage-Default für VM-disks ändern
scripts/pve_call.sh PUT /api2/json/storage/local-lvm '{
  "content": "images,rootdir"
}'

# Storage entfernen (config only — disk-data bleibt)
scripts/pve_call.sh DELETE /api2/json/storage/old-nfs
```

## ZFS-spezifisch

```bash
# Pool-Status
scripts/pve_ssh.sh "zpool status"
scripts/pve_ssh.sh "zfs list"

# Snapshot manuell (außerhalb PVE-snapshot-API)
scripts/pve_ssh.sh "zfs snapshot rpool/data/vm-100-disk-0@manual-backup"

# Send ZFS snapshot zu remote-system
scripts/pve_ssh.sh "zfs send rpool/data/vm-100-disk-0@snap | ssh remote 'zfs recv rpool/data/vm-100-disk-0'"
```

## Disk-Resize / Move zu anderem Storage

```bash
# Resize
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/resize '{
  "disk": "scsi0",
  "size": "+10G"
}'

# Move zu anderem Storage (live!)
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/move_disk '{
  "disk": "scsi0",
  "storage": "ceph-pool",
  "delete": 1
}'
```

## Disk-Image direkt importieren (z.B. .qcow2 von extern)

```bash
# Datei muss auf dem PVE-Node liegen, dann:
scripts/pve_ssh.sh "qm importdisk 100 /tmp/import.qcow2 local-lvm --format qcow2"
# Damit ist die disk als unused0 in VM 100 sichtbar — dann config update:
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"scsi0":"local-lvm:vm-100-disk-1"}'
```
