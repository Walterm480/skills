---
name: ssh-manager
description: SSH-Verbindungen zu Remote-Servern aufbauen, Befehle ausführen, Docker installieren und Server verwalten. Verwenden wenn der Benutzer einen Server per SSH verwalten, Docker installieren, Dienste starten/stoppen, Dateien übertragen oder Remote-Befehle ausführen möchte. Auch für erstmalige Server-Einrichtung, System-Updates oder Container-Deployments via SSH.
---

# SSH Manager

## Voraussetzungen

SSH muss im Container verfügbar sein:
```bash
which ssh || apt-get install -y openssh-client
```

SSH Keys liegen unter `/root/.openclaw/workspace/.ssh/`. Verzeichnis anlegen falls nicht vorhanden:
```bash
mkdir -p /root/.openclaw/workspace/.ssh && chmod 700 /root/.openclaw/workspace/.ssh
```

## Server-Registry

Bekannte Server und Keys: siehe `references/server-registry.md`. Beim Hinzufügen neuer Server dort eintragen.

## Verbindung aufbauen

```bash
# Mit Key
ssh -o StrictHostKeyChecking=no -i /root/.openclaw/workspace/.ssh/keyname user@host "befehl"

# Ohne Key (Passwort / lokales Netz)
ssh -o StrictHostKeyChecking=no user@host "befehl"
```

Skript für einzelne Befehle: `scripts/ssh_exec.sh <host> <user> <key_path> <command>`

## Docker installieren

```bash
bash scripts/install_docker.sh <host> <user> [key_path]
```

Unterstützt: Ubuntu, Debian, CentOS, RHEL, Fedora. Fallback: get.docker.com convenience script.

## Häufige Aufgaben

**System-Update:**
```bash
ssh user@host "apt-get update && apt-get upgrade -y"
```

**Service-Status:**
```bash
ssh user@host "systemctl status docker"
```

**Datei übertragen:**
```bash
scp -i key local_file user@host:/remote/path/
```

**Docker Container starten:**
```bash
ssh user@host "docker run -d --name myapp -p 80:80 image:tag"
```

## SSH Key erstellen und übertragen

```bash
# Key generieren
ssh-keygen -t ed25519 -f /root/.openclaw/workspace/.ssh/servername -N ""

# Public Key auf Server kopieren
ssh-copy-id -i /root/.openclaw/workspace/.ssh/servername.pub user@host
```

## Neuen Server einrichten (Workflow)

1. Verbindung testen: `ssh user@host "uname -a"`
2. System updaten
3. Docker installieren (falls gewünscht): `scripts/install_docker.sh`
4. User zur docker-Gruppe hinzufügen: `usermod -aG docker $USER`
5. Server in `references/server-registry.md` eintragen
