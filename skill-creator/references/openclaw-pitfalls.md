# OpenClaw Skill Pitfalls — Galerie

Fehler die ich beim Bauen erlebt habe. Vermeidbar.

## 1. Folder-Name ≠ frontmatter `name:`

**Problem:** Skill wird stillschweigend ignoriert (kein Fehler im log).

**Beispiel:**
```
skills/sprachinterface-skill/SKILL.md   # name: sprachinterface
                                          ↑ folder hat -skill suffix
```
→ openclaw lädt skill nicht. `openclaw skills list` zeigt ihn nicht.

**Fix:** Folder umbenennen so dass `name == folder`.

## 2. Em-Dash und Sonderzeichen in description

**Problem:** YAML-frontmatter parser stolpert über Em-dashes (—) oder andere Unicode-Sonderzeichen, lädt nicht.

**Beispiel:**
```yaml
description: Voice-Notes verarbeiten — transkribieren mit Whisper
                                      ↑ em-dash kann Probleme machen
```

**Fix:** Plain hyphens verwenden:
```yaml
description: Voice-Notes verarbeiten - transkribieren mit Whisper
```

Oder description als YAML-block:
```yaml
description: >
  Voice-Notes verarbeiten — transkribieren mit Whisper
  und antworten mit Sprachausgabe.
```

## 3. `[[tts:...]]` Tags in description

**Problem:** Wenn description `[[tts:foo]]` enthält, parsen LLMs das als Anweisung. Plus openclaw kann diese Tags als template-directives interpretieren.

**Fix:** Statt `[[tts:]]` schreibe "doppelte Klammer-TTS-Tags" (deskriptiv, nicht literal).

## 4. Backup-Folders mit gleichem `name:` im frontmatter

**Problem:** `home-assistant.old.1234567/SKILL.md` hat noch `name: home-assistant` im frontmatter. → Konflikt mit dem neuen `home-assistant/SKILL.md`. openclaw nimmt den ALTEN. 

**Fix:** Alte Backup-folders löschen oder den `name:` im frontmatter mit-anpassen:
```bash
rm -rf <skills-dir>/home-assistant.old.*
# oder:
sed -i 's/^name: home-assistant$/name: home-assistant-backup/' <skills-dir>/home-assistant.old.*/SKILL.md
```

## 5. Permissions falsch (für root-only-Skills)

**Problem:** Skill-Verzeichnis nicht mit korrekten owner. openclaw läuft als root im Container, kann skill-files nicht lesen wenn sie als walter-owned sind und 600 perms haben.

**Fix:**
```bash
sudo chown -R root:root <skill-dir>
sudo chmod 644 <skill-dir>/SKILL.md <skill-dir>/references/*.md
sudo chmod 755 <skill-dir>/scripts/*
```

## 6. Hardcoded IPs in references/

**Problem:** IP wechselt → muss skill an 50 Stellen updaten.

**Fix:** `references/hosts.md` als single source of truth, `${HOST}/${URL}` als Bash-vars in allen Beispielen.

Siehe `multi-instance-pattern.md`.

## 7. Special chars in heredocs

**Problem:** Bei `cat > file <<EOF` kannst du `$VAR`, backticks, oder `[[...]]` nicht raw schreiben — sie werden expanded oder geparst.

**Fix:**
```bash
cat > file <<'EOF'                    # Single-quoted EOF = NO expansion
$VAR bleibt $VAR statt expanded
EOF
```

## 8. Description zu kurz / zu spezifisch

**Problem:** Skill triggert nicht obwohl er passend wäre.

```yaml
description: Sends Telegram messages
```

**Fix:** Trigger-Keywords explizit auflisten:
```yaml
description: Telegram-Nachrichten senden — message, chat, telegram, an Walter senden, broadcast, notify, alert. Use this when user asks to send a Telegram message, notify someone, broadcast to a chat, schedule a Telegram alert, ...
```

## 9. Description zu generisch / zu lang

**Problem:** Skill triggert für ZU VIELE Anfragen, blockiert andere skills.

```yaml
description: This skill helps with everything related to web tasks, browsing, finding information, looking things up, doing research, gathering data, ...
```

**Fix:** Konkret bleiben. "alles mit X" → "X via DOMAIN spezifisch via Y-Pattern".

## 10. Quote-Hell in inline shell scripts

**Problem:** `echo` mit nested quotes über mehrere Layer (bash → ssh → docker exec → python -c) wird ein Albtraum.

**Fix:**
- File schreiben statt inline command
- `pscp` zum Container hochladen
- `docker exec ... bash <script>` ausführen

## 11. Validation-Errors die silently fallen

**Problem:** openclaw config-validation rejected but only logs as warning, kein Crash.

```
[plugins] plugins.allow is empty; discovered non-bundled plugins may auto-load
[skills] Skipping skill path that resolves outside its configured root.
```

**Fix:** logs nach Restart immer prüfen:
```bash
docker restart red
docker logs --since 30s red 2>&1 | grep -iE "skip|invalid|error|warn"
```

## 12. Mehrdeutige `[[tts:]]` und `[[trigger:]]` tags

**Problem:** openclaw interpretiert `[[tts:...]]`, `[[trigger:...]]`, `[[image:...]]` als template-directives. Wenn ein skill diese Worte literal beschreiben will, muss escaped werden.

**Fix:** Wenn die Tags doch erwähnt werden müssen, nutze "doppelte eckige Klammer" als Beschreibung statt literal `[[...]]`.

## 13. Skill enthält Geheimnisse

**Problem:** Token / API-keys versehentlich im Skill committed. Wird mit dem skill verteilt → security leak.

**Fix:**
- Tokens NUR via env-vars (HA_TOKEN, BROLI_TOKEN, etc.)
- references/hosts.md erwähnt nur den env-var-NAMEN, nicht den Wert
- Vor commit: `git diff` und `grep -rE "Bearer |sk-|api_key" <skill-dir>`

## 14. Vergessenes restart nach Skill-Install

**Problem:** Skill kopiert, aber vergessen `docker restart` zu machen → openclaw hat den skill noch nicht entdeckt.

**Fix:** Workflow:
```
1. install (cp files, chown, chmod)
2. docker restart red
3. sleep 6
4. docker exec red sh -c "openclaw skills list 2>/dev/null" | grep <name>
```

## 15. Description in fremder Sprache

**Problem:** Skill mit deutscher description triggert nicht für englische User-Queries.

**Fix:**
- Bot-Sprache match: deutsche Bots → deutsche descriptions; gemischt → bilingual
- Multi-language description:
  ```yaml
  description: |
    Webseite auditieren. Use this for SEO, performance, accessibility audits.
    Auch fuer: Webseiten-Analyse, Bewertung, Optimierungsvorschlaege.
  ```

## Standard-Diagnose-Sequenz nach Skill-Install

```bash
# 1. Folder-name match
ls /home/walter/red/dotopenclaw/skills/<name>/SKILL.md
head -3 /home/walter/red/dotopenclaw/skills/<name>/SKILL.md

# 2. Permissions
ls -la /home/walter/red/dotopenclaw/skills/<name>/

# 3. Restart + verify
docker restart red && sleep 8
docker exec red sh -c "openclaw skills info <name> 2>&1"

# 4. Errors
docker logs --since 15s red 2>&1 | grep -iE "skip|invalid|error" | grep -v vLLM
```
