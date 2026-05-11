# inventory-patterns.md

Patterns nach denen `workspace-audit` sucht. Anpassbar im Script unter `DEFAULT_STALE_PATTERNS` oder via lokaler `.workspace-audit-config.json`.

## IP-Adressen (alt → neu)

| Alt | Bedeutung | Neu / Hinweis |
|---|---|---|
| 192.168.80.102 | alter Home-Assistant-Host | `192.168.80.200:8123` (Container auf rog) |
| 192.168.80.109 | "llm2" | existiert vermutlich nicht mehr — Eintrag pruefen |
| 192.168.80.112 | alter ROG-Host | `192.168.80.200` (rog) |
| 192.168.80.118 | alter llm-Host (Nemotron-Zeit) | `192.168.80.205` (llm, Qwen) |
| 192.168.80.220 | "Proxmox" | nicht erreichbar — Eintrag verifizieren |

## Modelle (deprecated / unused)

| Alt | Hinweis |
|---|---|
| `nemotron-49b` | nicht mehr im Einsatz (vLLM v0.9.2-Setup) |
| `gemma-4-26b-...` | offline (GPU fuer Luise-Training) — Refs ok wenn als Option erwaehnt, nicht als default |
| `gemma-4-31B` (`local-deep`) | hat es nie gegeben in unserem LiteLLM |
| `qwen-2.5-7b` | abgeloest durch `qwen-3.6-claude-local` (35B) |
| `claude-opus-4-6` | als Provider direkt nutzen ist ok, aber als LiteLLM-Alias ist es `claude-opus-cc` |

## Container-Namen (geloescht / umbenannt)

| Alt | Status |
|---|---|
| `chatterbox` | geloescht 2026-05-09 (Disk-Cleanup) |
| `firmasp`, `firmaSP` | geloescht 2026-05-09 |
| `red` | umbenannt → `openclaw_red` |
| `blue` | umbenannt → `openclaw_blue` |
| `hermes` (gestoppt-leiche) | geloescht 2026-05-09; aktiv ist `hermes_anton` |

## Credentials-Patterns (Klartext-Passwoerter)

Heuristische Regex die Verdacht melden:

- `pass(word)?\s*[:=]\s*\S+` → "pass: xxx" oder "password = xxx"
- `walterrog` → exposed rog-Passwort
- `walteristda` → exposed llm-Passwort
- `sk-proj-[A-Za-z0-9]{20,}` → OpenAI API-Keys im Klartext
- `sk_mt_[a-f0-9]{40,}` → MetaMCP API-Keys im Klartext
- `eyJ[A-Za-z0-9_-]{20,}\.eyJ[A-Za-z0-9_-]{20,}\.` → JWT (n8n etc.)
- `xoxb-[0-9]{10,}-[0-9]{10,}` → Slack Bot Token
- `ghp_[A-Za-z0-9]{36}` → GitHub PAT
- `hf_[A-Za-z0-9]{30,}` → HuggingFace Token

**Regel**: NIE Passwoerter oder API-Keys in workspace-MD-Files. Stattdessen: env-vars referenzieren (`${env:VAR_NAME}`) oder `.env`-File-Pfad nennen.

## Pfade (existence check)

Skript pruef referenzierte Pfade auf Existenz:

- `/root/.openclaw/workspace/news/`
- `/root/.openclaw/workspace/security/`
- `/root/.openclaw/workspace/llm-news/`
- Beliebige andere `/root/.openclaw/...`-Pfade aus dem Text

Wenn referenzierter Pfad nicht existiert → MEDIUM-Severity Finding.

## Dienste (HTTP-check optional)

Mit `--http-probe` flag werden referenzierte URLs auch live getestet:

- `http://localhost:PORT/`
- `http://192.168.80.X:PORT/`
- `https://example.com/`

Findings: 'unreachable' (000), 'gone' (404), 'auth-required' (401/403).

## Schweregrad-Logik

- 🔴 **HIGH**: Klartext-Credential oder Pfad/Service der explizit als "aktiv" deklariert ist aber nicht existiert
- 🟡 **MEDIUM**: Veraltete IP/Modell/Container-Name, alte sync-Daten
- 🟢 **OK**: keine bekannten stale patterns gefunden

## Eigene Patterns hinzufuegen

Lokal in `~/.openclaw/workspace/.workspace-audit-config.json`:

```json
{
  "ip_addresses": {
    "10.99.99.99": "deprecated VPN-host"
  },
  "models": {
    "internal-finetune-v1": "ersetzt durch v3"
  },
  "containers": {
    "old-bot": "stillgelegt"
  }
}
```

Wird automatisch mit Defaults gemerged.
