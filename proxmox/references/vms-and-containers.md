# VMs (qemu) und Container (LXC) — Cookbook

VMs und LXC sind in Proxmox sehr ähnlich konfiguriert. Pfade unterscheiden sich nur in `/qemu/` vs `/lxc/`.

## VM (qemu) erstellen

```bash
# Minimale VM (Linux, KVM):
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu '{
  "vmid": 200,
  "name": "test-vm",
  "memory": 2048,
  "cores": 2,
  "sockets": 1,
  "ostype": "l26",
  "scsihw": "virtio-scsi-single",
  "scsi0": "local-lvm:32",
  "ide2": "local:iso/ubuntu-24.04-live-server-amd64.iso,media=cdrom",
  "net0": "virtio,bridge=vmbr0,firewall=1",
  "boot": "order=ide2;scsi0;net0",
  "agent": 1,
  "onboot": 1
}'
```

| Parameter | Bedeutung |
|-----------|-----------|
| `vmid` | Eindeutige ID (cluster-weit, z.B. 100-999) |
| `name` | Anzeigename |
| `memory` | RAM in MB |
| `cores` × `sockets` | Total CPUs |
| `scsi0`, `ide2`, `virtio0` | Disks/CD: `<storage>:<size>` oder `<storage>:iso/...` |
| `net0` | Network-card: `<model>,bridge=<bridge>,firewall=<0|1>` |
| `boot` | Boot-order `order=ide2;scsi0;net0` |
| `agent` | qemu-guest-agent enable |
| `onboot` | Auto-Start bei Node-Boot |
| `ostype` | l26 (Linux), win11, win10, w2k22, etc. |
| `cpu` | CPU-Type: `host` (max performance), `kvm64` (compat) |
| `numa` | NUMA aktivieren (für big VMs) |
| `vga` | std, qxl, virtio (für Display) |

## LXC Container erstellen

```bash
scripts/pve_call.sh POST /api2/json/nodes/pve1/lxc '{
  "vmid": 300,
  "ostemplate": "local:vztmpl/debian-12-standard_12.7-1_amd64.tar.zst",
  "hostname": "test-ct",
  "memory": 1024,
  "swap": 512,
  "cores": 2,
  "rootfs": "local-lvm:8",
  "net0": "name=eth0,bridge=vmbr0,ip=dhcp,firewall=1",
  "ssh-public-keys": "ssh-ed25519 AAAA...",
  "password": "<set-during-create-only>",
  "unprivileged": 1,
  "onboot": 1,
  "features": "nesting=1"
}'
```

Templates listen:
```bash
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage/local/content?content=vztmpl
```

Templates downloaden (per pveam):
```bash
scripts/pve_ssh.sh "pveam update && pveam available | grep debian"
scripts/pve_ssh.sh "pveam download local debian-12-standard_12.7-1_amd64.tar.zst"
```

## VM/CT Lifecycle

| Aktion | Endpoint (qemu) | LXC analog |
|--------|----------------|------------|
| Start | `POST /nodes/<n>/qemu/<id>/status/start` | `/lxc/<id>/status/start` |
| Shutdown (graceful) | `/status/shutdown` | gleich |
| Stop (force) | `/status/stop` | gleich |
| Reset | `/status/reset` | (LXC: reboot) |
| Suspend | `/status/suspend` | (nur qemu) |
| Resume | `/status/resume` | gleich |
| Status | `GET /status/current` | gleich |
| Config | `GET /config` / `PUT /config` | gleich |

### Beispiele

```bash
# VM 100 graceful shutdown
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/shutdown

# Mit Timeout (warte 60s, dann force):
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/shutdown '{"timeout":60}'

# Status (running/stopped/paused)
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/status/current | jq .data.status

# Config update (RAM auf 8GB)
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config '{"memory":8192}'

# Disk hinzufügen
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"scsi1":"local-lvm:50,backup=1,discard=on,iothread=1"}'

# Disk-Resize
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/resize \
  '{"disk":"scsi0","size":"+10G"}'
```

## Snapshot

```bash
# Erstellen
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/snapshot \
  '{"snapname":"pre-update-2026-05-09","description":"before update","vmstate":1}'
# vmstate=1: speichert auch RAM (für laufende VM, longer time)

# Listen
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/snapshot

# Rollback
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/snapshot/pre-update/rollback

# Löschen
scripts/pve_call.sh DELETE /api2/json/nodes/pve1/qemu/100/snapshot/pre-update
```

## Clone

```bash
# Linked clone (schnell, nur deltas)
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/clone '{
  "newid": 201,
  "name": "klon-vm",
  "snapname": "pre-update",
  "full": 0
}'

# Full clone (independent, slow)
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/clone '{
  "newid": 202,
  "name": "klon-full",
  "full": 1,
  "target": "pve2",          # Optional auf anderen Node
  "storage": "ceph-pool"     # Optional anderer storage
}'
```

## Template aus VM machen

```bash
# Vorbereiten: VM stoppen, dann template-Flag setzen
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/template
# Danach: VM ist read-only, kann via clone als Vorlage dienen
```

## Migration (Node-zu-Node)

```bash
# Online-Migration (VM läuft weiter)
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/migrate '{
  "target": "pve2",
  "online": 1,
  "with-local-disks": 1
}'

# Offline (VM gestoppt, schneller)
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/migrate '{
  "target": "pve2",
  "online": 0
}'
```

Returnt UPID — task-status pollen.

## VM/CT Console (VNC/SPICE/xterm.js)

API gibt einen Ticket+Port-Pair zurück, mit dem ein WebSocket aufgemacht werden kann. Üblicherweise besser via Web-UI (Console-Button).

```bash
# WebSocket-VNC ticket holen:
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/vncproxy
# data.ticket + data.port — Im Browser https://<host>:8006/?console=kvm&vmid=100&...
```

## Guest-Agent (qemu-guest-agent in der VM)

Wenn `agent: 1` aktiviert UND qemu-guest-agent in der VM läuft:

```bash
# IP-Adressen der VM (aus dem Gast)
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/agent/network-get-interfaces

# Hostname
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/agent/get-host-name

# Filesystem usage
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/agent/get-fsinfo

# Shell-Befehl im Gast ausführen
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/agent/exec \
  '{"command":["uname","-a"]}'
```

## VM/CT Destroy

```bash
# Stop first wenn running
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/stop

# Destroy
scripts/pve_call.sh DELETE /api2/json/nodes/pve1/qemu/100
# Optional: ?destroy-unreferenced-disks=1&purge=1 für komplett-cleanup
```

## VM/CT-Listen mit Filter

```bash
# Alle running VMs cluster-weit:
scripts/pve_call.sh GET /api2/json/cluster/resources?type=vm | \
  jq '.data[] | select(.status=="running") | "\(.vmid) \(.name) on \(.node)"' -r

# Sortiert nach Memory:
scripts/pve_call.sh GET /api2/json/cluster/resources?type=vm | \
  jq '.data | sort_by(-.maxmem) | .[] | "\(.maxmem/1024/1024/1024)GB \(.vmid) \(.name)"' -r

# VMs auf einem bestimmten Node:
scripts/pve_call.sh GET /api2/json/cluster/resources?type=vm | \
  jq '.data[] | select(.node=="pve1")'
```

## Cloud-Init für VMs

VMs mit cloud-init-Template:

```bash
# 1. Cloud-init drive hinzufügen:
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"ide2":"local-lvm:cloudinit"}'

# 2. cloud-init Settings:
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config '{
  "ciuser": "ubuntu",
  "cipassword": "<hashed>",
  "sshkeys": "ssh-ed25519%20AAAA...",
  "ipconfig0": "ip=192.168.1.100/24,gw=192.168.1.1",
  "nameserver": "1.1.1.1",
  "searchdomain": "local"
}'
# (sshkeys URL-encoded!)

# 3. Cloud-init custom config (user-data) via storage:
# Lege /var/lib/vz/snippets/user.yml ab, dann:
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"cicustom":"user=local:snippets/user.yml"}'
```
