# Home Assistant Automationen — Cookbook

Format einer Automation (YAML-Beispiel):

```yaml
alias: "Klartext-Name"
description: "Was sie tut"
trigger: [...]      # Eines oder mehr
condition: [...]    # Optional - alle müssen TRUE sein
action: [...]       # Was passieren soll
mode: single        # single | restart | queued | parallel
```

## Trigger-Typen (häufig)

### State (Geräte-Zustandsänderung)
```yaml
- platform: state
  entity_id: binary_sensor.bewegung_eingang
  to: "on"
  from: "off"
  for: "00:00:30"
```

### Time
```yaml
- platform: time
  at: "07:00:00"
- platform: time_pattern
  minutes: "/15"            # Alle 15 Min
- platform: time_pattern
  hours: "*"
  minutes: 0                # Jede volle Stunde
```

### Sun
```yaml
- platform: sun
  event: sunset
  offset: "-00:30:00"       # 30 Min vorher
```

### Numeric State
```yaml
- platform: numeric_state
  entity_id: sensor.temperatur
  above: 25
  below: 30
  for: "00:05:00"
```

### Template
```yaml
- platform: template
  value_template: "{{ is_state('person.walter', 'home') and now().hour > 21 }}"
```

### Webhook (extern → HA)
```yaml
- platform: webhook
  webhook_id: my_webhook_xyz123
  allowed_methods: ["POST"]
  local_only: false         # true = nur LAN
```

### Event (Custom Events / Bus)
```yaml
- platform: event
  event_type: ios.action_fired
  event_data:
    actionName: "Türklingel"
```

### Device
```yaml
- platform: device
  device_id: abc123def456
  domain: binary_sensor
  type: turned_on
```

### Zone (Geofence)
```yaml
- platform: zone
  entity_id: person.walter
  zone: zone.home
  event: enter              # oder leave
```

### MQTT
```yaml
- platform: mqtt
  topic: "tasmota/sensor/temperature"
  payload: "above_25"
```

## Conditions

```yaml
condition: state
entity_id: binary_sensor.alarm_armed
state: "off"
```

```yaml
condition: numeric_state
entity_id: sensor.lichtstaerke
below: 50
```

```yaml
condition: time
after: "22:00:00"
before: "06:00:00"
weekday: [mon, tue, wed]
```

```yaml
condition: sun
before: sunset
before_offset: "-01:00:00"
```

```yaml
condition: template
value_template: "{{ states('person.walter') == 'home' }}"
```

### Logical (and/or/not)
```yaml
condition:
  - condition: and
    conditions:
      - condition: state
        entity_id: binary_sensor.alarm
        state: "off"
      - condition: numeric_state
        entity_id: sensor.battery
        above: 20
```

## Action-Typen

### service (häufig)
```yaml
- service: light.turn_on
  target:
    entity_id: light.wohnzimmer
  data:
    brightness_pct: 30
    color_temp: 400
    transition: 2
```

### scene
```yaml
- service: scene.turn_on
  target:
    entity_id: scene.entspannung
```

### script
```yaml
- service: script.morgen_routine
```

### delay
```yaml
- delay: "00:00:30"
- delay:
    seconds: 30
```

### wait_template
```yaml
- wait_template: "{{ is_state('binary_sensor.bewegung','on') }}"
  timeout: "00:05:00"
  continue_on_timeout: true
```

### choose (if/elif/else)
```yaml
- choose:
    - conditions:
        - condition: state
          entity_id: binary_sensor.bewegung
          state: "on"
      sequence:
        - service: light.turn_on
          target: {entity_id: light.flur}
    - conditions:
        - condition: state
          entity_id: input_boolean.urlaub
          state: "on"
      sequence:
        - service: notify.mobile_app
  default:
    - service: persistent_notification.create
      data: {message: "Default-Fall"}
```

### repeat
```yaml
- repeat:
    count: 5
    sequence:
      - service: light.toggle
        target: {entity_id: light.tisch}
      - delay: "00:00:01"
```

### parallel
```yaml
- parallel:
    - service: light.turn_on
      target: {entity_id: light.eins}
    - service: light.turn_on
      target: {entity_id: light.zwei}
```

### variables
```yaml
- variables:
    aktuelle_temp: "{{ states('sensor.temp') | float }}"
- service: notify.mobile_app
  data:
    message: "Aktuelle Temperatur: {{ aktuelle_temp }}°C"
```

## Mode

| Mode | Verhalten bei zweitem Trigger während Run |
|------|-------------------------------------------|
| `single` (default) | ignoriert |
| `restart` | aktueller Run wird abgebrochen, neuer startet |
| `queued` | reihen sich an, max_exceeded:silent oder warning |
| `parallel` | gleichzeitig, mit `max:` cap |

## Komplettes Beispiel — JSON für REST-API

```json
{
  "alias": "Bewegungs-Licht im Flur abends",
  "description": "Licht 3 Min an wenn Bewegung nach Sonnenuntergang",
  "mode": "restart",
  "trigger": [
    {
      "platform": "state",
      "entity_id": "binary_sensor.bewegung_flur",
      "to": "on"
    }
  ],
  "condition": [
    {"condition": "sun", "after": "sunset", "after_offset": "-00:30:00"},
    {"condition": "state", "entity_id": "input_boolean.automatisches_licht", "state": "on"}
  ],
  "action": [
    {
      "service": "light.turn_on",
      "target": {"entity_id": "light.flur"},
      "data": {"brightness_pct": 70, "transition": 1}
    },
    {"delay": "00:03:00"},
    {
      "service": "light.turn_off",
      "target": {"entity_id": "light.flur"},
      "data": {"transition": 5}
    }
  ]
}
```

POST → `/api/config/automation/config/flur_motion_evening` + reload.

## Best Practices

- **Eindeutige IDs**: Snake-case, keine Sonderzeichen, einmalig pro System
- **Mode wählen**: `restart` für Bewegungslicht, `single` für tägliche Routinen, `queued` wenn Sequenzen wichtig
- **Conditions sparsam**: prüfe bei trigger schon was möglich, condition nur für komplexe AND-Logik
- **Templates testen**: `/api/template` endpoint nutzen vor Deployment
- **Safety Conditions**: Bei `service: homeassistant.restart` o.ä. immer condition `input_boolean.maintenance` einbauen
