---
name: network-scanner
description: Netzwerk scannen, aktive Hosts und offene Ports finden, Dienste identifizieren. Verwenden wenn der Benutzer nach Geräten im Netzwerk sucht, IPs oder Hostnamen herausfinden möchte, einen bestimmten Server sucht, Ports auf einem Host prüfen will, oder einen Überblick über das lokale Netzwerk braucht. Kein nmap nötig — läuft mit reinem Python.
---

# Network Scanner

Kein nmap, kein externes Tool — reiner Python TCP-Connect Scanner.

## Schnellstart

```bash
# Ganzes Netzwerk (auto-detect)
python3 ~/.openclaw/skills/network-scanner/scripts/scan_network.py

# Spezifisches Subnetz
python3 ~/.openclaw/skills/network-scanner/scripts/scan_network.py 192.168.80.0/24

# IP-Range
python3 ~/.openclaw/skills/network-scanner/scripts/scan_network.py 192.168.80.100-120

# Einzelner Host (alle Ports)
python3 ~/.openclaw/skills/network-scanner/scripts/scan_network.py 192.168.80.109
```

Ergebnis wird auch als JSON gespeichert: `/tmp/network_scan_result.json`

## Was der Scanner erkennt

Ports: SSH(22), HTTP(80/443/8080/8443), Home Assistant(8123), n8n(5678), Ollama(11434), llama.cpp(8080), Grafana(3000), Traefik(9090), MySQL(3306), Redis(6379), MongoDB(27017), WireGuard(51820) u.a.

HTTP-Ports: Banner + Seitentitel werden automatisch ausgelesen.

## Bekannte Hosts

Netzwerk-Karte: `references/known-hosts.md` — nach jedem Scan aktualisieren.

## Typischer Workflow

1. Scan ausführen
2. Ergebnis zusammenfassen
3. `references/known-hosts.md` aktualisieren wenn neue Geräte gefunden
4. Für neue Server: SSH-Manager Skill nutzen
