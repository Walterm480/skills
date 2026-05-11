# Networks & Firewall

## Network-Interfaces auf Node

```bash
# Aktuelle Interfaces
scripts/pve_call.sh GET /api2/json/nodes/pve1/network

# Bridge-Beispiel:
{
  "iface": "vmbr0",
  "type": "bridge",
  "active": 1,
  "address": "192.168.80.10/24",
  "gateway": "192.168.80.1",
  "bridge_ports": "ens18",
  "bridge_stp": "off",
  "autostart": 1
}
```

## Bridge anlegen (vmbr1 für interne VMs)

```bash
scripts/pve_call.sh POST /api2/json/nodes/pve1/network '{
  "iface": "vmbr1",
  "type": "bridge",
  "address": "10.10.10.1",
  "netmask": "255.255.255.0",
  "bridge_ports": "",
  "autostart": 1,
  "comments": "Internal network for VM-to-VM only"
}'

# Pending Changes anwenden:
scripts/pve_call.sh PUT /api2/json/nodes/pve1/network
```

## VLAN auf Bridge

```bash
# vmbr0.10 (VLAN 10):
scripts/pve_call.sh POST /api2/json/nodes/pve1/network '{
  "iface": "vmbr0.10",
  "type": "vlan",
  "vlan-raw-device": "vmbr0",
  "address": "192.168.10.1",
  "netmask": "255.255.255.0",
  "autostart": 1
}'
```

Dann VM-network-card mit `tag=10` auf `vmbr0`:
```bash
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"net0":"virtio,bridge=vmbr0,tag=10"}'
```

## Bond (LACP/active-backup)

```bash
scripts/pve_call.sh POST /api2/json/nodes/pve1/network '{
  "iface": "bond0",
  "type": "bond",
  "bond_mode": "802.3ad",
  "bond_xmit_hash_policy": "layer2+3",
  "slaves": "ens18 ens19",
  "autostart": 1
}'
```

## SDN (Software Defined Networking)

PVE 8+: SDN als overlay. Cluster-weite VNets, Zones, IPAM.

```bash
# SDN Zones listen
scripts/pve_call.sh GET /api2/json/cluster/sdn/zones

# Simple Zone erstellen
scripts/pve_call.sh POST /api2/json/cluster/sdn/zones '{
  "type": "simple",
  "zone": "internal",
  "ipam": "pve",
  "nodes": "pve1,pve2"
}'

# VNet (virtual network) in zone
scripts/pve_call.sh POST /api2/json/cluster/sdn/vnets '{
  "vnet": "vnet1",
  "zone": "internal",
  "alias": "Internes VNet"
}'

# Subnet
scripts/pve_call.sh POST /api2/json/cluster/sdn/vnets/vnet1/subnets '{
  "subnet": "internal-10.20.30.0-24",
  "type": "subnet",
  "cidr": "10.20.30.0/24",
  "gateway": "10.20.30.1",
  "dhcp": "dnsmasq"
}'

# Apply (cluster-weit propagieren)
scripts/pve_call.sh PUT /api2/json/cluster/sdn
```

## Firewall — Hierarchie

PVE Firewall hat 3 Ebenen, alle müssen "enabled" sein damit greift:

1. **Datacenter** (Cluster-weit)
2. **Node** (pro Host)
3. **VM/CT** (pro Gast)

```bash
# Cluster firewall enabled?
scripts/pve_call.sh GET /api2/json/cluster/firewall/options

# Aktivieren
scripts/pve_call.sh PUT /api2/json/cluster/firewall/options '{"enable":1}'
```

## Firewall-Rules (cluster-weit)

```bash
# Listen
scripts/pve_call.sh GET /api2/json/cluster/firewall/rules

# Neue Rule (allow SSH from LAN to all VMs)
scripts/pve_call.sh POST /api2/json/cluster/firewall/rules '{
  "type": "in",
  "action": "ACCEPT",
  "proto": "tcp",
  "dport": "22",
  "source": "192.168.0.0/16",
  "comment": "SSH from LAN",
  "enable": 1
}'
```

| Parameter | Werte |
|-----------|-------|
| `type` | `in`, `out`, `group` |
| `action` | `ACCEPT`, `DROP`, `REJECT` |
| `proto` | `tcp`, `udp`, `icmp`, `gre`, etc. |
| `dport`, `sport` | port oder range `8000:9000` oder list `80,443,8080` |
| `source`, `dest` | IP, CIDR, IPset (`+myset`), alias (`@home`) |
| `iface` | `net0`, `eth0` etc. |
| `enable` | 0/1 |
| `log` | `nolog`, `info`, `warning`, `debug` |
| `pos` | rule-position 1..n |

## Security Groups

Wiederverwendbare Regel-Sets:
```bash
# Group erstellen
scripts/pve_call.sh POST /api2/json/cluster/firewall/groups '{
  "group": "web-allow",
  "comment": "HTTP/HTTPS public"
}'

# Rules zur Group
scripts/pve_call.sh POST /api2/json/cluster/firewall/groups/web-allow '{
  "type": "in", "action": "ACCEPT",
  "proto": "tcp", "dport": "80,443"
}'

# Group an VM-firewall binden
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/firewall/rules '{
  "type": "group",
  "action": "web-allow",
  "comment": "use web-allow rules"
}'
```

## VM-spezifische Firewall

```bash
# VM-firewall enabled?
scripts/pve_call.sh GET /api2/json/nodes/pve1/qemu/100/firewall/options

# Aktivieren auf VM-Network-Card
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config \
  '{"net0":"virtio,bridge=vmbr0,firewall=1"}'

# Plus options:
scripts/pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/firewall/options '{
  "enable": 1,
  "policy_in": "DROP",
  "policy_out": "ACCEPT"
}'

# Rule auf VM
scripts/pve_call.sh POST /api2/json/nodes/pve1/qemu/100/firewall/rules '{
  "type": "in",
  "action": "ACCEPT",
  "proto": "tcp",
  "dport": "22",
  "comment": "SSH"
}'
```

## IP-Sets (Aliases / dynamic lists)

```bash
# Cluster-IPset
scripts/pve_call.sh POST /api2/json/cluster/firewall/ipset '{
  "name": "trusted_admins",
  "comment": "Trusted admin IPs"
}'

# IPs hinzu
scripts/pve_call.sh POST /api2/json/cluster/firewall/ipset/trusted_admins '{
  "cidr": "192.168.80.10",
  "comment": "rog"
}'
scripts/pve_call.sh POST /api2/json/cluster/firewall/ipset/trusted_admins '{
  "cidr": "192.168.80.205",
  "comment": "llm"
}'

# In Rule nutzen:
scripts/pve_call.sh POST /api2/json/cluster/firewall/rules '{
  "type": "in", "action": "ACCEPT",
  "source": "+trusted_admins",
  "proto": "tcp", "dport": "8006",
  "comment": "PVE-UI nur von admin-IPs"
}'
```

## Aliases (named IPs/CIDRs)

```bash
scripts/pve_call.sh POST /api2/json/cluster/firewall/aliases '{
  "name": "home_lan",
  "cidr": "192.168.0.0/16",
  "comment": "Home LAN"
}'

# Verwendung:
"source": "@home_lan"
```

## Firewall-Macros (vorgefertigt)

PVE hat eingebaute Macros: `SSH`, `HTTP`, `HTTPS`, `MySQL`, `DNS`, etc.

```bash
scripts/pve_call.sh POST /api2/json/cluster/firewall/rules '{
  "type": "in", "action": "ACCEPT",
  "macro": "SSH",
  "source": "+trusted_admins"
}'
```

Komplette Liste:
```bash
scripts/pve_call.sh GET /api2/json/cluster/firewall/macros
```

## Firewall debug

```bash
# Log auf node
scripts/pve_ssh.sh "tail -f /var/log/syslog | grep -i 'fw\|kernel.*nf'"

# iptables direkt
scripts/pve_ssh.sh "iptables -L -n -v | head -40"

# Firewall-Ruleset komplett (gerendert)
scripts/pve_ssh.sh "pve-firewall localnet"
scripts/pve_ssh.sh "pve-firewall compile"
```

## DHCP-Server (im SDN-VNet, dnsmasq-basiert)

Nach VNet-Setup mit `dhcp: dnsmasq` läuft auf jedem Node ein dnsmasq für die SDN-Subnets. Reservations gehen via SDN-IPAM:

```bash
scripts/pve_call.sh POST /api2/json/cluster/sdn/ipams/pve/ip '{
  "vmid": 100,
  "subnet": "internal-10.20.30.0-24",
  "ip": "10.20.30.50",
  "mac": "BC:24:11:..."
}'
```
