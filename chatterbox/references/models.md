# Chatterbox TTS — Modellvergleich & Wechsel-Anleitung

## Modellübersicht

| Modell | Größe | Sprachen | Besonderheiten | Wann nutzen |
|--------|-------|----------|----------------|-------------|
| `chatterbox-turbo` | 350M | nur Englisch | Paralinguistic Tags, schnell | Englisch + Emotionen |
| `chatterbox-multilingual` | 500M | 23 Sprachen | Voice Cloning, Deutsch | **Standard — aktuell aktiv** |
| `chatterbox` | 500M | nur Englisch | CFG & Exaggeration tuning | Englisch, volle Kontrolle |

---

## Unterstützte Sprachen (Multilingual)

`ar` `da` `de` `el` `en` `es` `fi` `fr` `he` `hi` `it` `ja` `ko` `ms` `nl` `no` `pl` `pt` `ru` `sv` `sw` `tr` `zh`

---

## Modell wechseln

### Schritt 1 — config.yaml auf Host bearbeiten

**⚠️ NICHT im Container editieren** — gemountete Datei ist `Device busy` via sed!

```bash
# SSH auf ROG
ssh walter@192.168.80.112

# Config anzeigen
cat /home/walter/sprachinterface/chatterbox-src/config.yaml

# Modell wechseln (Beispiel: zu turbo)
sed -i 's/repo_id: .*/repo_id: chatterbox-turbo/' \
  /home/walter/sprachinterface/chatterbox-src/config.yaml

# Prüfen
grep repo_id /home/walter/sprachinterface/chatterbox-src/config.yaml
```

### Schritt 2 — Container neu starten

```bash
cd /home/walter/sprachinterface && docker compose restart chatterbox
```

### Schritt 3 — Warten & prüfen

```bash
# Logs verfolgen (ca. 30-60s für Modell-Load)
docker logs chatterbox -f --tail 20

# Health-Check
curl http://192.168.80.112:8082/health
```

---

## Typische config.yaml

```yaml
repo_id: chatterbox-multilingual
language: de
device: cpu
```

**Mögliche `repo_id` Werte:**
- `chatterbox-turbo`
- `chatterbox-multilingual`
- `chatterbox`

---

## Modell-spezifische Hinweise

### chatterbox-multilingual (aktuell)

- Voice Cloning mit beliebigen WAV-Referenzen
- 23 Sprachen inklusive Deutsch
- Auf CPU etwas langsamer als Turbo
- **CUDA-Fix nötig**: Beim ersten Start auf CPU kann `torch.load` ohne `map_location='cpu'` fehlschlagen

  Fix im Container:
  ```bash
  docker exec chatterbox sed -i \
    's/torch.load(/torch.load(map_location="cpu", /g' \
    /usr/local/lib/python3.10/dist-packages/chatterbox/mtl_tts.py
  docker compose -f /home/walter/sprachinterface/docker-compose.yml restart chatterbox
  ```

### chatterbox-turbo

- Nur Englisch
- Paralinguistic Tags: `[laugh]`, `[cough]`, `[chuckle]`, `[gasp]`, `[sigh]`, `[clears throat]`
- Schnellstes Modell (350M)
- Kein `cfg_weight` Parameter nötig

### chatterbox (Basis)

- Nur Englisch
- `exaggeration`: Stärke der emotionalen Ausdruckskraft (0.0 = neutral, 1.0 = sehr ausdrucksstark)
- `cfg_weight`: Classifier-Free Guidance Stärke (höher = mehr Stimme des Referenz-Sprechers)

---

## HF Cache

Das Modell-Cache-Volume `chatterbox_hf_cache` speichert heruntergeladene Modelle persistent.  
Nach Modellwechsel lädt Docker das neue Modell beim Start automatisch nach (einmalig).

```bash
# Cache-Volume inspizieren
ssh walter@192.168.80.112 "docker volume inspect chatterbox_hf_cache"

# Cache-Nutzung
ssh walter@192.168.80.112 "docker system df -v | grep chatterbox"
```
