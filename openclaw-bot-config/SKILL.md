---
name: openclaw-bot-config
description: Konfiguriere Anton und Blue (OpenClaw Bots auf ROG 192.168.80.112). Nutze wenn du Bot-Config ändern, Tools sperren, Model wechseln oder Sessions löschen willst.
---

# OpenClaw Bot Config Skill

Verwalte Anton und Blue auf ROG (192.168.80.112).

## SSH Zugang
- Host: walter@192.168.80.112
- Passwort: walterrog
- Config-Pfade: /home/walter/anton/dotopenclaw/openclaw.json, /home/walter/blue/dotopenclaw/openclaw.json

## Wichtige Operationen

### Model ändern (nur Nemotron, kein Fallback)
```bash
docker exec anton python3 -c "
import json
with open('/root/.openclaw/openclaw.json') as f: d=json.load(f)
d['agents']['defaults']['model'] = {'primary': 'local-vllm/nemotron-finetuned'}
with open('/root/.openclaw/openclaw.json', 'w') as f: json.dump(d, f, indent=2)
"
```

### Tools sperren
```bash
# tools.deny Liste in openclaw.json setzen:
# ['process', 'browser', 'web_fetch', 'web_search', 'canvas', 'image_generate', 'sessions_spawn']
# exec kann drin bleiben falls nötig
```

### Sessions löschen (bei Halluzinationen)
```bash
docker exec anton sh -c 'find /root/.openclaw/agents/main/sessions/ -name "*.jsonl" ! -name "*.reset*" ! -name "*.deleted*" -delete'
docker restart anton
```

### .env — nur diese Keys gehören rein
- TELEGRAM_BOT_TOKEN
- GEMINI_API_KEY
- Kein ANTHROPIC_API_KEY, kein OPENAI, kein STRIPE, kein HASS_TOKEN

## Hooks
- vllm-guard Hook: /home/walter/anton/dotopenclaw/hooks/vllm-guard/
- Prüft ob vLLM erreichbar ist, antwortet direkt wenn down
