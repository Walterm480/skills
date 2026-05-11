# Proxmox — Troubleshooting

## Schnell-Diagnose

```bash
# 1. API erreichbar?
scripts/pve_call.sh GET /api2/json/version

# 2. Cluster-State / Quorum
scripts/pve_ssh.sh "pvecm status"

# 3. Storage online?
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage | jq '.data[] | {storage,active,enabled,type}'

# 4. Laufende Tasks (vielleicht hängt einer)
scripts/pve_call.sh GET /api2/json/cluster/tasks | jq '.data[] | select(.status==null) | {upid,user,status}'

# 5. Logs
scripts/pve_ssh.sh "journalctl -u pveproxy -n 30"
scripts/pve_ssh.sh "journalctl -u pve-cluster -n 30"
```

## Common Errors

### 401 Unauthorized
- Token abgelaufen oder revoked
- `scripts/pve_use.sh status` — Token gesetzt?
- Token-Format korrekt? `USER@REALM!TOKEN=UUID`
- Token noch existent? `pve_call.sh GET /api2/json/access/users/<user>/token`

### 403 Forbidden
- User/Token hat keine ACL für das Resource
- Check: `pve_call.sh GET /api2/json/access/acl`
- Bei privsep-Token: Token hat eigene ACL, mit User combiniert

### 404 Not Found
- VMID/Node-name falsch?
- VM auf anderem Node? `pve_call.sh GET /api2/json/cluster/resources?type=vm | jq '.data[] | select(.vmid==100)'`

### 500 Internal Server Error
- Node-Logs: `journalctl -u pveproxy -n 100`
- Cluster-state: `pvecm status` — quorum loss?
- API-daemon restart: `systemctl restart pveproxy`

### 596 No cluster connection
- Cluster-Quorum verloren — kritisch
- `pvecm status` zeigt < 50% online
- Network zwischen Nodes prüfen
- `corosync.conf` ist konsistent?

## VM-Probleme

### VM startet nicht ("config locked")
```bash
# VM könnte gelocked sein durch hängenden task
scripts/pve_ssh.sh "qm list | grep 100"
# Zeigt status "stopped" UND lock?

# Lock entfernen (gefährlich!)
scripts/pve_ssh.sh "qm unlock 100"

# Dann start retry
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/start
```

### VM startet nicht ("storage X not available")
```bash
# Storage prüfen
scripts/pve_call.sh GET /api2/json/nodes/pve1/storage | jq '.data[] | select(.active==0)'

# Storage manuell aktivieren
scripts/pve_ssh.sh "pvesm set <storage> --disable 0"

# Bei NFS: mount prüfen
scripts/pve_ssh.sh "df -h | grep <mount>"
scripts/pve_ssh.sh "mount -a"
```

### VM hängt im Boot ("kernel panic" / "no boot device")
```bash
# Boot-Order check
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/config | jq .data.boot

# Boot-Order setzen
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"boot":"order=scsi0;ide2;net0"}'

# Console-Output ansehen (für VM mit serial)
scripts/pve_ssh.sh "qm terminal 100"   # Strg+O zum lösen
```

## LXC-Probleme

### Container startet nicht
```bash
# Logs
scripts/pve_call.sh GET /api2/json/nodes/pve1/lxc/100/status/current

# Manuell + verbose
scripts/pve_ssh.sh "pct start 100 --debug"

# unprivileged + Bind-mounts: AppArmor-Probleme
scripts/pve_ssh.sh "tail -50 /var/log/syslog | grep -i apparmor"
```

### Container braucht nesting (für Docker im LXC)
```bash
scripts/pve_call.sh PUT /api2/json/nodes/pve1/lxc/100/config '{
  "features": "nesting=1,keyctl=1"
}'
# Plus container restart
```

## Storage-Probleme

### Storage zeigt 100% voll trotz frei sein
```bash
# Refresh
scripts/pve_ssh.sh "pvesm scan local"
# Force-refresh API-cache (selten nötig)
scripts/pve_ssh.sh "systemctl restart pvestatd"
```

### ZFS-Pool degraded
```bash
scripts/pve_ssh.sh "zpool status"
# DEGRADED → Disk ersetzen, dann:
scripts/pve_ssh.sh "zpool replace rpool /dev/sdX /dev/sdY"
```

### LVM-thin "out of metadata"
```bash
# Lebensgefährlich! Pool kann data verlieren.
scripts/pve_ssh.sh "lvs -o lv_name,data_percent,metadata_percent"
# Wenn metadata_percent > 90%: thin-pool extend:
scripts/pve_ssh.sh "lvextend --poolmetadatasize +1G pve/data"
```

## Backup-Probleme

### vzdump hängt
```bash
# Aktive backup-tasks
scripts/pve_call.sh GET /api2/json/cluster/tasks | jq '.data[] | select(.type=="vzdump")'

# Force-stop wenn hängt:
scripts/pve_call.sh DELETE /api2/json/nodes/pve1/tasks/<UPID>

# Manuell vzdump für eine VM
scripts/pve_ssh.sh "vzdump 100 --storage local --compress zstd --mode snapshot"
```

### "qmp command: 'guest-fsfreeze-freeze' failed"
- qemu-guest-agent in der VM nicht installiert/started
- Backup-mode auf "stop" oder "suspend" wechseln, oder agent in VM installieren

## Network-Probleme

### VM kann nicht ins Internet
```bash
# Firewall enabled?
scripts/pve_call.sh GET /api2/json/cluster/firewall/options
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/firewall/options

# Bridge ok?
scripts/pve_ssh.sh "brctl show vmbr0"
scripts/pve_ssh.sh "ip a"

# IPtables zeigt drops?
scripts/pve_ssh.sh "iptables -L PVEFW-FORWARD -n -v | head -20"

# Tcpdump auf bridge
scripts/pve_ssh.sh "tcpdump -i vmbr0 -nn host <vm-ip> -c 10"
```

## Cluster-Recovery

### Node komplett tot — VMs auf anderen Nodes recovern
```bash
# 1. Node aus Cluster entfernen (auf anderem Node)
scripts/pve_ssh.sh "pvecm delnode <dead-node>"

# 2. VMs auf shared/replicated storage manuell auf neuem node registrieren:
scripts/pve_ssh.sh "qm rescan"

# 3. Wenn HA aktiv: HA-resource auf anderem node enabled — sollte automatisch starten
scripts/pve_call.sh GET /api2/json/cluster/ha/resources
```

### Quorum kaputt nach Network-Partition
```bash
# Single-node-survival mode (NUR im Notfall):
scripts/pve_ssh.sh "pvecm expected 1"
# Damit kann der überlebende Node weiter VMs starten
# Sobald network zurück: 'pvecm expected <real-count>'
```

## Updates

### Cluster-weit aktualisieren

```bash
# 1. APT update auf jedem node
for n in pve1 pve2 pve3; do
  scripts/pve_ssh.sh "apt update"  # macht Profile auf $n? Nein - wir haben nur 1 SSH per profil
done

# Besser pro node ssh:
scripts/pve_ssh.sh "ssh pve2 'apt update && apt list --upgradable | head'"

# 2. Node-für-Node:
#    a. VMs vom Node migrieren
#    b. apt dist-upgrade
#    c. reboot
#    d. VMs zurück
```

### Single-node Update (kein Cluster)

```bash
scripts/pve_ssh.sh "apt update && apt dist-upgrade -y && reboot"
```

## Logs — wichtige Stellen

| Komponente | Pfad |
|------------|------|
| pveproxy (Web/API) | `journalctl -u pveproxy` |
| pve-cluster | `journalctl -u pve-cluster` |
| pvedaemon | `journalctl -u pvedaemon` |
| pvestatd (status-collector) | `journalctl -u pvestatd` |
| pve-ha-crm | `journalctl -u pve-ha-crm` |
| pve-ha-lrm | `journalctl -u pve-ha-lrm` |
| corosync (cluster-comms) | `journalctl -u corosync` |
| Task-Logs | `/var/log/pve/tasks/<index>/UPID-...` |
| System | `journalctl -xb` (boot-log) |
