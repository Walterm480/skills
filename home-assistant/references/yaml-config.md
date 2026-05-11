# YAML configuration.yaml — Cookbook

Pfad auf Mac: `${HA_CONFIG_DIR:-/Users/vitali/homeassistant}/configuration.yaml`
Edit via SSH: `ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST}`

## Best Practice: Splitten in Files

```yaml
# configuration.yaml — Hauptdatei
default_config:
homeassistant:
  name: "Home"
  latitude: !secret latitude
  longitude: !secret longitude
  unit_system: metric
  time_zone: Europe/Berlin
  customize: !include customize.yaml

# Splits:
automation: !include automations.yaml
script: !include scripts.yaml
scene: !include scenes.yaml
template: !include templates.yaml
sensor: !include_dir_merge_list sensors/
binary_sensor: !include_dir_merge_list binary_sensors/

# Helper-Domains:
input_boolean: !include helpers/input_boolean.yaml
input_number: !include helpers/input_number.yaml
input_select: !include helpers/input_select.yaml
input_text: !include helpers/input_text.yaml
input_datetime: !include helpers/input_datetime.yaml
counter: !include helpers/counter.yaml
timer: !include helpers/timer.yaml
group: !include groups.yaml

# Notifications:
notify: !include_dir_list notify/

# Logger
logger:
  default: warning
  logs:
    homeassistant.components.mqtt: info
    custom_components.foo: debug
```

## Secrets

`secrets.yaml`:
```yaml
ha_token: "eyJhbGc..."
mqtt_password: "geheim"
mobile_url: "https://example.com"
```

Verwendung: `password: !secret mqtt_password`.

## Wichtige Top-Level-Domains

### `homeassistant:` — Core

```yaml
homeassistant:
  name: "Home"
  latitude: 51.5
  longitude: 7.4
  elevation: 50
  unit_system: metric
  time_zone: Europe/Berlin
  internal_url: "${HA_URL}"
  external_url: "https://ha.example.com"
  allowlist_external_dirs:
    - /tmp
    - /share
  customize:
    light.wohnzimmer:
      friendly_name: "Wohnzimmer Decke"
      icon: mdi:ceiling-light
```

### `default_config:` — Bündel an Standard-Komponenten

Empfohlen drin lassen — aktiviert automation, script, scene, history, person, mobile_app, ssdp, zeroconf, sun, ...

### `recorder:` — DB-Konfig

```yaml
recorder:
  db_url: !secret db_url        # optional, MariaDB statt SQLite
  purge_keep_days: 30
  commit_interval: 5
  exclude:
    domains:
      - sun
      - automation
    entities:
      - sensor.last_boot
    entity_globs:
      - sensor.zigbee2mqtt_*_linkquality
```

### `history:` — Was im Graph speichern (frontend, nicht DB)

```yaml
history:
  exclude:
    domains: [updater, automation]
```

### `mqtt:` — MQTT-Setup

```yaml
mqtt:
  broker: 192.168.80.50
  port: 1883
  username: !secret mqtt_user
  password: !secret mqtt_pass
  client_id: home-assistant
  discovery: true
  discovery_prefix: homeassistant

# Sensors via MQTT direkt:
mqtt:
  sensor:
    - name: "Temperatur Außen"
      state_topic: "tasmota/sensor/temp_aussen"
      unit_of_measurement: "°C"
      device_class: temperature
  switch:
    - name: "Aussenleuchte"
      command_topic: "tasmota/cmnd/aussen/POWER"
      state_topic: "tasmota/stat/aussen/POWER"
      payload_on: "ON"
      payload_off: "OFF"
```

### `sensor:` und `binary_sensor:` — Custom

```yaml
sensor:
  - platform: rest
    name: "USD Wechselkurs"
    resource: "https://api.exchangerate-api.com/v4/latest/USD"
    value_template: "{{ value_json.rates.EUR }}"
    unit_of_measurement: "EUR"
    scan_interval: 3600

  - platform: command_line
    name: "Disk Free"
    command: "df / | tail -1 | awk '{print $5}' | tr -d '%'"
    unit_of_measurement: "%"
    scan_interval: 600

  - platform: filesize
    file_paths:
      - ${HA_CONFIG_DIR:-/Users/vitali/homeassistant}/home-assistant.log

binary_sensor:
  - platform: ping
    host: 192.168.80.205
    name: "LLM Server reachable"
    count: 2
    scan_interval: 60
```

### `notify:` — Notification-Services

```yaml
notify:
  - platform: telegram
    chat_id: 123456789
  - platform: smtp
    name: email
    server: smtp.gmail.com
    port: 587
    sender: "ha@example.com"
    encryption: starttls
    username: !secret smtp_user
    password: !secret smtp_pass
    recipient: "walter@example.com"
  - platform: rest
    name: my_webhook
    resource: https://webhook.example.com/notify
    method: POST_JSON
    data: { token: "abc" }
    data_template:
      message: "{{ message }}"
```

### `command_line:` — Eigene shell-commands

```yaml
command_line:
  - sensor:
      name: "Internet Speedtest Down"
      command: "speedtest-cli --json | jq .download"
      unit_of_measurement: "Mbit/s"
      value_template: "{{ value | float(0) / 1000000 }}"
      scan_interval: 21600   # alle 6h

  - switch:
      name: "Server Reboot"
      command_on: "ssh user@server reboot"
      command_off: "echo 'no'"
```

### `shell_command:` — Aus Automationen aufrufbar

```yaml
shell_command:
  ssh_login_alarm: "logger -t ha 'SSH-login!'"
  send_curl_post: 'curl -X POST "{{ url }}" -d "{{ data }}"'

# Aufruf:
- service: shell_command.ssh_login_alarm
- service: shell_command.send_curl_post
  data:
    url: "https://example.com/hook"
    data: "x=1"
```

### `rest_command:` — Custom REST calls

```yaml
rest_command:
  send_to_n8n:
    url: "http://${HA_HOST}:5678/webhook/abc"
    method: POST
    headers:
      Content-Type: "application/json"
    payload: '{"event":"{{ event }}", "ts":"{{ now() }}"}'
```

## Validierung vor Reload

```bash
# 1. Local: HA auf Mac
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} \
  "cd ~/homeassistant && hass --script check_config -c ."

# 2. Via API:
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/services/homeassistant/check_config
```

## Reload-Strategien

| Reload | Wirkung |
|--------|---------|
| `homeassistant.reload_core_config` | configuration.yaml top-level + customize |
| `automation.reload` | automations.yaml |
| `script.reload` | scripts.yaml |
| `scene.reload` | scenes.yaml |
| `template.reload` | template-Sektion |
| `notify.reload` | notify-Services |
| `input_boolean.reload`, `input_number.reload`, ... | Helpers |
| `homeassistant.restart` | Voll-Restart (5-15s outage) |

Manche Änderungen (z.B. `recorder:`, `mqtt:` broker-config) brauchen **Voll-Restart**.
