# Home Assistant Helpers + Lovelace UI

## Helpers — Eingabe-Entitäten

Helpers sind editierbare Werte als entities, die in Automationen genutzt werden können. Anlegbar via UI (Settings → Devices & Services → Helpers) oder YAML.

### YAML in `configuration.yaml`

```yaml
input_boolean:
  urlaub:
    name: "Urlaubsmodus"
    icon: mdi:airplane

input_number:
  ziel_temperatur:
    name: "Soll-Temperatur"
    min: 15
    max: 28
    step: 0.5
    unit_of_measurement: "°C"
    icon: mdi:thermometer
    initial: 21

input_text:
  notiz:
    name: "Notiz"
    max: 100

input_select:
  modus:
    name: "Hausmodus"
    options:
      - "Zuhause"
      - "Schlafen"
      - "Urlaub"
      - "Gäste"
    initial: "Zuhause"

input_datetime:
  weckzeit:
    name: "Weckzeit Walter"
    has_date: false
    has_time: true
    initial: "07:00:00"

input_button:
  notfall:
    name: "Notfall-Button"
    icon: mdi:alert
```

### Service-Aufrufe für Helpers

```yaml
- service: input_boolean.toggle
  target: {entity_id: input_boolean.urlaub}

- service: input_number.set_value
  target: {entity_id: input_number.ziel_temperatur}
  data: {value: 22.5}

- service: input_select.select_option
  target: {entity_id: input_select.modus}
  data: {option: "Schlafen"}

- service: input_text.set_value
  target: {entity_id: input_text.notiz}
  data: {value: "Auto-set durch Skript"}

- service: input_datetime.set_datetime
  target: {entity_id: input_datetime.weckzeit}
  data: {time: "06:30:00"}

- service: input_button.press
  target: {entity_id: input_button.notfall}
```

## Counters und Timer

```yaml
counter:
  durchgaenge_haustier:
    name: "Hund draussen heute"
    initial: 0
    step: 1
    minimum: 0
    restore: true

timer:
  kochzeit:
    name: "Kochtimer"
    duration: "00:30:00"
    restore: true
```

Services:
```yaml
- service: counter.increment
  target: {entity_id: counter.durchgaenge_haustier}
- service: timer.start
  target: {entity_id: timer.kochzeit}
- service: timer.cancel
  target: {entity_id: timer.kochzeit}
# Trigger when timer.finished:
- platform: event
  event_type: timer.finished
  event_data:
    entity_id: timer.kochzeit
```

## Groups

```yaml
group:
  alle_lichter_eg:
    name: "EG Lichter"
    entities:
      - light.wohnzimmer
      - light.kueche
      - light.flur

# Service auf alle in der Gruppe:
- service: light.turn_off
  target: {entity_id: group.alle_lichter_eg}
```

## Lovelace Dashboards

### Storage-Mode (UI-bearbeitet) vs YAML-Mode

UI-Mode: HA speichert in `.storage/lovelace`. Edit via UI, **schwer per Skript**.
YAML-Mode: `configuration.yaml`:
```yaml
lovelace:
  mode: yaml
  resources:
    - url: /local/my-card.js
      type: module
  dashboards:
    main:
      mode: yaml
      filename: lovelace/main.yaml
      title: Haupt
      icon: mdi:home
```

Dann `${HA_CONFIG_DIR:-/Users/vitali/homeassistant}/lovelace/main.yaml` editieren.

### Dashboard-Struktur

```yaml
title: Übersicht
views:
  - title: Wohnzimmer
    icon: mdi:sofa
    cards:
      - type: entities
        title: Lichter
        entities:
          - light.wohnzimmer_decken
          - light.wohnzimmer_steh
          - switch.fernseher
      - type: gauge
        entity: sensor.wohnzimmer_temperatur
        min: 15
        max: 30
        severity:
          green: 19
          yellow: 23
          red: 26
      - type: button
        entity: scene.entspannung
        name: Entspannung
        icon: mdi:weather-sunset
        tap_action:
          action: call-service
          service: scene.turn_on
          target:
            entity_id: scene.entspannung
```

### Card-Types (Stock)

| Card | Use |
|------|-----|
| `entities` | Liste von Entities |
| `entity` | Single mit Click-Action |
| `button` | Tap-action für Service-Aufruf |
| `gauge` | Tachometer (z.B. Temperatur) |
| `sensor` | History-Graph |
| `history-graph` | Mehrere entities über Zeit |
| `picture-elements` | Bild mit Click-Bereichen |
| `glance` | Compact Multi-state |
| `markdown` | Custom HTML/Templates |
| `vertical-stack`, `horizontal-stack`, `grid` | Layout |
| `conditional` | Card nur zeigen wenn Bedingung |
| `iframe` | Externe Webseite einbetten |
| `media-control` | Media-Player |
| `weather-forecast` | Wetter-Card |
| `map` | Geo-Karte mit person.* |

### Custom Cards via HACS

Beliebte: `mushroom-cards`, `mini-graph-card`, `button-card`, `auto-entities`, `apexcharts-card`.

Install via HACS, dann in Lovelace Resources eintragen.

## Scenes

```yaml
scene:
  - name: "Filmabend"
    entities:
      light.wohnzimmer_decken: 
        state: "off"
      light.wohnzimmer_steh:
        state: "on"
        brightness_pct: 20
      media_player.tv:
        state: "on"
        source: "Netflix"
      cover.rolladen:
        position: 0
```

Aktivieren:
```yaml
- service: scene.turn_on
  target: {entity_id: scene.filmabend}
  data:
    transition: 3
```

## Scripts

Scripts sind aktivierbare Sequenzen (wie eine Action-Liste ohne Trigger):

```yaml
script:
  morgen_routine:
    alias: "Morgen-Routine"
    description: "Wachwerden mit Licht und Wetter"
    sequence:
      - service: light.turn_on
        target: {entity_id: light.schlafzimmer}
        data:
          brightness_pct: 5
          transition: 1
      - delay: "00:01:00"
      - service: light.turn_on
        target: {entity_id: light.schlafzimmer}
        data:
          brightness_pct: 80
          transition: 60
      - service: tts.cloud_say
        data:
          entity_id: media_player.kueche
          message: >
            Guten Morgen Walter, draußen sind {{ states('sensor.aussentemperatur') }}°C.
```

Aufrufen:
```yaml
- service: script.morgen_routine
- service: script.turn_on
  target: {entity_id: script.morgen_routine}
```
