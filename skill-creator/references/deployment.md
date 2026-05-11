# Skill Deployment auf red, hermes, anton, blue

## Skill-Pfade pro Bot

| Bot | Container | Skills-Verzeichnis (host) |
|-----|-----------|---------------------------|
| **red** | red | `/home/walter/red/dotopenclaw/skills/<name>/` |
| **hermes_anton** | hermes_anton | `/opt/hermes_anton/data/skills/spcal/<name>/` |
| **anton** | hermes-anton (lokal) | (sehr unterschiedlich, prüfen) |
| **blue** | blue | (prüfen mit `find /home/walter/blue` und `docker inspect blue`) |

Innerhalb container: `/root/.openclaw/skills/<name>/` (für openclaw-basierte Bots).

## Standard-Install-Workflow

### 1. Skill lokal vorbereiten (auf Windows oder rog)

```
<name>/
├── SKILL.md
├── references/*.md
└── scripts/*
```

Permissions: `chmod +x scripts/*`.

### 2. Upload zu rog (skills-Sammelpunkt)

```bash
# Von Windows aus
pscp -pw walterrog -batch -r <local-skill-dir> walter@192.168.80.200:/tmp/skills_upload/
```

### 3. Auf rog installieren auf alle Bots

```bash
# Für red
sudo mkdir -p /home/walter/red/dotopenclaw/skills/<name>/{references,scripts}
sudo cp -r /tmp/skills_upload/<name>/SKILL.md /home/walter/red/dotopenclaw/skills/<name>/
sudo cp -r /tmp/skills_upload/<name>/references/* /home/walter/red/dotopenclaw/skills/<name>/references/
sudo cp -r /tmp/skills_upload/<name>/scripts/* /home/walter/red/dotopenclaw/skills/<name>/scripts/
sudo chown -R root:root /home/walter/red/dotopenclaw/skills/<name>/
sudo chmod 644 /home/walter/red/dotopenclaw/skills/<name>/SKILL.md
sudo chmod 644 /home/walter/red/dotopenclaw/skills/<name>/references/*.md
sudo chmod 755 /home/walter/red/dotopenclaw/skills/<name>/scripts/*

# Für hermes_anton (analog, anderer Pfad)
sudo cp -r /home/walter/red/dotopenclaw/skills/<name> /opt/hermes_anton/data/skills/spcal/<name>
```

### 4. Container restart

```bash
docker restart red hermes_anton
sleep 8
```

### 5. Verify

```bash
docker exec red sh -c "openclaw skills info <name> 2>&1" | head -10
# Erwartet: ✓ Ready  +  Description-Text  +  Path
```

## Update existing Skill

```bash
# 1. Backup-Schutz: NICHT als <name>.old.* renamen — das wird auch geladen!
sudo rm -rf /home/walter/red/dotopenclaw/skills/<name>.old.*

# 2. Files überschreiben (nicht das Verzeichnis verschieben)
sudo cp /tmp/skills_upload/<name>/SKILL.md /home/walter/red/dotopenclaw/skills/<name>/
sudo cp /tmp/skills_upload/<name>/references/*.md /home/walter/red/dotopenclaw/skills/<name>/references/

# 3. Restart
docker restart red
```

## Skill entfernen

```bash
sudo rm -rf /home/walter/red/dotopenclaw/skills/<name>
sudo rm -rf /opt/hermes_anton/data/skills/spcal/<name>
docker restart red hermes_anton
```

## Bulk-Install (mehrere Skills aus einem Ordner)

```bash
SRC=/tmp/skills_upload
RED=/home/walter/red/dotopenclaw/skills
HERMES=/opt/hermes_anton/data/skills/spcal

for f in "$SRC"/*.md; do
  fname=$(basename "$f" .md)
  skill_name=$(awk '/^name:/{print $2; exit}' "$f")
  [ -z "$skill_name" ] && skill_name="$fname"

  for dir in "$RED/$skill_name" "$HERMES/$skill_name"; do
    sudo mkdir -p "$dir/references"
    sudo cp "$f" "$dir/SKILL.md"
    sudo chown -R root:root "$dir"
  done
done

sudo docker restart red hermes_anton
```

## Container-File-Owner Trap

OpenClaw läuft als root, schreibt `~/.openclaw/...`. Auf host wird das als root:root sichtbar. Walter (UID 1000) kann nicht editieren ohne sudo.

**Lösung 1**: Edit immer als sudo:
```bash
sudo cp ... /home/walter/red/dotopenclaw/skills/<name>/...
```

**Lösung 2**: Eigenes user-Mount-pattern. Aber bei red/hermes ist's so wie's ist.

## Skill-Versionierung

OpenClaw hat kein build-in Versioning für skills. Pragmatisch:

```markdown
---
name: my-skill
description: ...
version: 1.2.0           # Optional, manchmal nicht beachtet
---

# My Skill

> v1.2.0 — Added webhook support
```

Im `references/CHANGELOG.md` führen.

## Multi-Bot-Skill-Sync (wenn alle Bots den gleichen skill brauchen)

```bash
# Master-Kopie auf rog: /home/walter/skills-shared/<name>/
SHARED=/home/walter/skills-shared

# Symlinks pro Bot:
sudo ln -sf "$SHARED/<name>" /home/walter/red/dotopenclaw/skills/<name>
sudo ln -sf "$SHARED/<name>" /opt/hermes_anton/data/skills/spcal/<name>
```

Ein update via `cp` zu /home/walter/skills-shared → alle Bots haben es nach restart.

⚠️ Symlinks außerhalb der skill-root können zu `[skills] Skipping skill path that resolves outside its configured root` führen. Test individual.

## Health-Check after deploy

```bash
# Skript, das skill-deployment health checkt:
for skill in <name1> <name2> <name3>; do
  status=$(docker exec red sh -c "openclaw skills info $skill 2>&1 | head -2 | tail -1")
  echo "$skill: $status"
done
```
