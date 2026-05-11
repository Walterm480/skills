# Add-Ons, Integrationen, HACS

## Setup-Variante prüfen

```bash
# Welcher HA-Stil?
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} 'ls ${HA_CONFIG_DIR:-/Users/vitali/homeassistant}/'
```

- **HA OS (Supervisor)**: Hat `/config/`, Add-Ons via Supervisor-API verwaltbar
- **HA Container** (typisch auf Mac): Kein Supervisor — Custom Components über `custom_components/`-Ordner

Walter's Setup ist vermutlich **Container**. Add-Ons im klassischen Sinn gibt's da NICHT, aber:
- Custom Components in `${HA_CONFIG_DIR:-/Users/vitali/homeassistant}/custom_components/`
- Externe Services als eigene Container starten (z.B. piper, whisper, mosquitto, zigbee2mqtt)

## Integrationen via UI

UI-Pfad: Settings → Devices & Services → Add Integration

Häufige Integrationen die wichtig sind zu kennen:
- `mqtt` — für Zigbee2MQTT, Tasmota, ESPHome
- `mobile_app` — Companion Apps
- `homekit` — Apple Home bridge nach drauf
- `google_assistant`, `alexa`
- `cloud` (Nabu Casa) — Remote-Zugriff + TTS
- `radarr`, `sonarr` — Media monitoring
- `sun`, `weather`, `forecast` — Wetter
- `template` — Custom sensors (siehe templates.md)
- `rest` — REST-API als Sensor
- `command_line` — Shell als Sensor
- `mqtt_statestream` — Alle states nach MQTT publishen

## Integration via UI installieren — geht das per Skript?

REST-API hat keinen direkten "install integration"-endpoint. Aber **WebSocket** für config_entries:

```python
# Alle Config-Entries anzeigen
{"type":"config_entries/get"}

# Neue Config-Entry initiieren (start flow)
{"type":"config_entries/flow/init",
 "handler":"hue",
 "show_advanced_options":true}

# Schritte durchgehen
{"type":"config_entries/flow/configure",
 "flow_id":"<flow_id from init>",
 "user_input":{"host":"192.168.80.50"}}
```

Komplex — UI ist meist einfacher. Für rein YAML-konfigurierte Integrationen direkt `configuration.yaml` editieren + reload.

## HACS — Home Assistant Community Store

HACS bietet Custom Components, Lovelace Cards, Themes, AppDaemon-Apps die nicht im Core sind.

### Installieren (HA Container, einmalig)

```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST}
cd ${HA_CONFIG_DIR:-/Users/vitali/homeassistant}
wget -O - https://get.hacs.xyz | bash -
# Restart HA
```

Dann GitHub-Token einrichten (HACS → Setup → Authorize via GitHub OAuth).

### Häufige HACS-Pakete

| Paket | Was |
|-------|-----|
| `mushroom-cards` | Schöne Lovelace-Cards |
| `mini-graph-card` | Kompakte Graphs |
| `auto-entities` | Auto-generierte Entity-Listen |
| `apexcharts-card` | Erweiterte Graphs |
| `button-card` | Custom Buttons |
| `card-mod` | CSS-Modifications |
| `frigate-hass-integration` | Frigate-NVR |
| `local_tuya` | Tuya Smart-Devices lokal (kein Cloud) |
| `xiaomi_miot` | Xiaomi-Devices erweitert |
| `pyscript` | Python statt YAML für Automationen |
| `node-red-companion` | NodeRED Bridge |

### Custom Component manuell (ohne HACS)

```bash
mkdir -p ${HA_CONFIG_DIR:-/Users/vitali/homeassistant}/custom_components/my_component
# Dateien dort: __init__.py, manifest.json, sensor.py, etc.
# Restart HA
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/services/homeassistant/restart
```

## Externe Services als HA-fähige Container

Häufige Pattern: HA + extra service auf gleichem oder separatem Host.

### Mosquitto (MQTT-Broker)
```yaml
services:
  mosquitto:
    image: eclipse-mosquitto:latest
    ports: ["1883:1883"]
    volumes:
      - ./mosquitto/config:/mosquitto/config
      - ./mosquitto/data:/mosquitto/data
```

### Zigbee2MQTT
```yaml
services:
  z2m:
    image: koenkk/zigbee2mqtt:latest
    devices: ["/dev/ttyUSB0:/dev/ttyACM0"]
    ports: ["8089:8080"]
    environment:
      MQTT_SERVER: "mqtt://192.168.80.50"
```

### ESPHome Dashboard
```yaml
services:
  esphome:
    image: esphome/esphome:latest
    ports: ["6052:6052"]
    privileged: true
    network_mode: host
```

### Frigate (NVR mit Object Detection)
```yaml
services:
  frigate:
    image: ghcr.io/blakeblackshear/frigate:stable
    ports: ["5000:5000"]
    devices:
      - /dev/bus/usb     # Coral USB
    shm_size: 1g
    volumes:
      - ./frigate/config.yml:/config/config.yml
      - ./frigate/storage:/media/frigate
```

## Diagnostic-Endpoints im laufenden HA

| URL | Zweck |
|-----|-------|
| ${HA_URL}/config/integrations | Integrationen-UI |
| ${HA_URL}/config/devices | Devices |
| ${HA_URL}/config/entities | Entities mit Search |
| ${HA_URL}/config/areas | Areas |
| ${HA_URL}/config/automation | Automation Editor |
| ${HA_URL}/config/script | Script Editor |
| ${HA_URL}/config/scene | Scene Editor |
| ${HA_URL}/config/server_control | Restart, Reload, Backup |
| ${HA_URL}/developer-tools/template | Template Tester |
| ${HA_URL}/developer-tools/state | Direct State Editor |
| ${HA_URL}/developer-tools/service | Service Tester |
| ${HA_URL}/developer-tools/event | Event Listener |
| ${HA_URL}/developer-tools/yaml | Reload Subsysteme |

## Restart vs Reload entscheiden

Reload reicht meistens wenn:
- automations/scripts/scenes/templates editiert
- Helpers angelegt
- Notify-services geändert (input/scene/script reload)

Restart braucht's bei:
- Integration neu installiert (custom_components hinzugefügt)
- Recorder/MQTT-Broker-Konfig geändert
- HA-Version Update
- Crash / hängender component
