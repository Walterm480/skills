---
name: vllm-setup
description: Kompletter vLLM-Server-Manager auf 192.168.80.118. Status-Checks, API-Inference, Training-Steuerung, Adapter-Deployment und Monitoring. Verwende diesen Skill für alles rund um den Nemotron-Server: Status prüfen, Modelle testen, Prompts ausführen, Training starten/stoppen, Adapter deployen und Logs lesen.
---

# vLLM Setup & Management

## Server-Infos

- **Host**: `192.168.80.118` (walter@192.168.80.118, Passwort: walteristda)
- **SSH**: `sshpass -p 'walteristda' ssh -o StrictHostKeyChecking=no walter@192.168.80.118 "..."`
- **vLLM API**: `http://192.168.80.118:8000/v1/` (API-Key: `sk-local-llm-key`)
- **Health-Check**: `http://192.168.80.118:8000/health`
- **Metrics**: `http://192.168.80.118:8000/metrics`
- **Workspace**: `/home/walter/llm-workspace/`
- **vLLM Docker**: `/home/walter/vllm/docker-compose.yml`

## Modelle

| Modell | Beschreibung |
|--------|-------------|
| `nvidia/Llama-3_3-Nemotron-Super-49B-v1_5` | Basis-Modell |
| `nemotron-finetuned` | LoRA Fine-Tune (OpenClaw-optimiert) |

## 1. Status & Health

### API Health Check
```bash
curl -sf http://192.168.80.118:8000/health && echo "✅ vLLM ONLINE" || echo "❌ vLLM OFFLINE"
```

### Modelle auflisten
```bash
curl -s --max-time 5 http://192.168.80.118:8000/v1/models \
  -H "Authorization: Bearer sk-local-llm-key" | python3 -c "
import json,sys
d=json.load(sys.stdin)
for m in d.get('data',[]): print('✅', m['id'])
"
```

### GPU & Request-Metriken
```bash
curl -s http://192.168.80.118:8000/metrics | grep -E 'num_requests_running|num_requests_waiting|gpu_cache_usage_perc' | grep -v '#'
```

### Quick Test (Inference)
```bash
curl -s --max-time 30 http://192.168.80.118:8000/v1/chat/completions \
  -H "Authorization: Bearer sk-local-llm-key" \
  -H "Content-Type: application/json" \
  -d '{"model":"nemotron-finetuned","messages":[{"role":"user","content":"Hallo"}],"max_tokens":20}'
```

## 2. API-Inference & Testing

### Chat-Completion
```bash
curl -s -H 'Authorization: Bearer sk-local-llm-key' \
  -H 'Content-Type: application/json' \
  -d '{
    "model": "nemotron-finetuned",
    "messages": [{"role": "user", "content": "PROMPT"}],
    "max_tokens": 200,
    "temperature": 0.7
  }' http://192.168.80.118:8000/v1/chat/completions \
  | python3 -c 'import json,sys; print(json.load(sys.stdin)["choices"][0]["message"]["content"])'
```

### Thinking-Tokens unterdrücken
Das Nemotron-Modell nutzt `</think>` intern. Um das zu unterdrücken:
- System-Prompt mit `/no_think` Flag beginnen oder enden lassen
- Oder: `temperature: 0.1` + kurze `max_tokens` für einfache Tests

### Modell-Vergleich (Basis vs. Fine-Tune)
Gleiche Anfrage an beide Modelle schicken:
- `nvidia/Llama-3_3-Nemotron-Super-49B-v1_5` — Standard-Verhalten
- `nemotron-finetuned` — OpenClaw-optimiert (Deutsch, direkter Stil, Walter's Kontext)

Bei Abweichungen: Fine-Tune zeigt Walter's Präferenzen, Basis zeigt generisches Verhalten.

## 3. Training-Steuerung

### Status prüfen
```bash
sshpass -p 'walteristda' ssh -o StrictHostKeyChecking=no walter@192.168.80.118 "bash /home/walter/llm-workspace/scripts/status.sh"
```

### Training manuell starten

1. vLLM stoppen (GPUs freigeben):
```bash
cd /home/walter/vllm && docker compose stop vllm
```

2. Trainer-Container starten (blockierend oder mit nohup):
```bash
nohup docker run --rm --runtime nvidia --gpus all --ipc=host --network llm-net \
  -e PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True \
  -v /home/walter/llm-workspace:/app \
  -v /home/walter/.cache/huggingface:/root/.cache/huggingface \
  llm-trainer > /home/walter/llm-workspace/logs/train_$(date +%Y%m%d_%H%M).log 2>&1 &
```

3. Log verfolgen:
```bash
tail -f /home/walter/llm-workspace/logs/train_*.log
```

### Training-Status prüfen
```bash
docker ps | grep llm-trainer  # läuft noch?
tail -20 $(ls -t /home/walter/llm-workspace/logs/train_*.log | head -1)
```

### Trainingsdaten vorbereiten (ohne Training)
```bash
docker run --rm --runtime nvidia --gpus all --ipc=host --network llm-net \
  -v /home/walter/llm-workspace:/app \
  -v /home/walter/.cache/huggingface:/root/.cache/huggingface \
  llm-trainer python3 /app/prepare_data.py
```

### Training-Parameter (aktuell)

| Parameter | Wert |
|-----------|------|
| Methode | QLoRA 4-bit (bitsandbytes) |
| LoRA rank | r=16, alpha=32 |
| Epochs | 3 |
| Batch | 1 (grad_accum=8) |
| Learning rate | 2e-4 (cosine) |
| Max length | 2048 tokens |
| System-Prompt | `/no_think` Flag (unterdrückt Thinking-Tokens) |
| Threshold SFT | reward > -0.3 |

## 4. Adapter-Deployment

```bash
# Symlink auf neuesten Checkpoint setzen
ln -sfn /home/walter/llm-workspace/checkpoints/$(ls -dt /home/walter/llm-workspace/checkpoints/2[0-9]* | head -1 | xargs basename) \
        /home/walter/llm-workspace/checkpoints/current

# vLLM neu starten
cd /home/walter/vllm && docker compose up -d vllm

# API testen
curl -s -H 'Authorization: Bearer sk-local-llm-key' http://localhost:8000/v1/models
```

### Modell testen (nach Deploy)
```bash
curl -s -H 'Authorization: Bearer sk-local-llm-key' \
  -H 'Content-Type: application/json' \
  -d '{"model": "nemotron-finetuned", "messages": [{"role": "user", "content": "Hallo, wer bist du?"}], "max_tokens": 100}' \
  http://localhost:8000/v1/chat/completions | python3 -c 'import json,sys; print(json.load(sys.stdin)["choices"][0]["message"]["content"])'
```

## Wichtige Pfade

| Pfad | Beschreibung |
|------|-------------|
| `/home/walter/llm-workspace/train_nightly.py` | Haupt-Trainings-Script |
| `/home/walter/llm-workspace/prepare_data.py` | SFT-Daten aus Rollouts aufbereiten |
| `/home/walter/llm-workspace/rollouts/` | Session-Rollouts pro Bot |
| `/home/walter/llm-workspace/checkpoints/` | LoRA-Adapter (aktuell: `current/`) |
| `/home/walter/llm-workspace/logs/nightly.log` | Haupt-Log |
| `/home/walter/llm-workspace/sources.conf` | Sync-Quellen (Bot → SSH → Pfad) |

## Erlaubte Trainings-Bots

Nur diese Bots liefern OpenClaw-Trainingsdaten (trading-bot ausgeschlossen):
`openclaw`, `red`, `blue`, `anton`

## Cron-Zeitplan

| Zeit (UTC) | Aufgabe |
|-----------|---------|
| 22:50 | Sessions vom Mac holen (rsync) |
| 23:00 | `nightly.sh`: vLLM stoppen → Training |
| 03:00 | `start_inference.sh`: Adapter deployen → vLLM starten |

## Qualitäts-Metriken

| Metrik | Ziel | Aktuell |
|--------|------|---------|
| SFT Loss | < 1.2 | 2.28 (alt) / laufend |
| SFT-Paare | > 200 | 138 |
| Token Accuracy | > 0.75 | 0.74 |

## Bekannte Probleme & Fixes

- **Thinking-Tokens in Antworten**: `/no_think` im System-Prompt → behoben
- **Zu wenig Daten**: trading-bot-Daten ausschliessen, Threshold senken → behoben
- **Hoher Loss (>2)**: Wenig Daten + 1 Epoch → 3 Epochs, mehr Daten → behoben
- **HuggingFace Timeout**: Modell ist cached, Timeout-Fehler beim Start sind harmlos
