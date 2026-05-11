# WebSocket API — für Helpers, Areas, Devices, Live-Events

REST kann viel, aber **Helpers (input_*) anlegen, Areas/Devices verwalten, Live-Events streamen** geht nur via WebSocket.

WebSocket-URL: `ws://${HA_URL#http://}/api/websocket`

## Einfaches CLI-Pattern (websocat oder python)

### Mit `websocat` (kommt nicht im image, ggf. installieren):
```bash
echo '{"type":"auth","access_token":"'$HA_TOKEN'"}
{"id":1,"type":"config/area_registry/list"}' | \
  websocat -n1 ws://${HA_URL#http://}/api/websocket
```

### Mit Python (immer verfügbar):
```python
import asyncio, json, websockets

async def ha_ws(commands):
    uri = "ws://${HA_URL#http://}/api/websocket"
    async with websockets.connect(uri) as ws:
        # Step 1: auth_required
        await ws.recv()
        # Step 2: send auth
        await ws.send(json.dumps({"type":"auth","access_token":HA_TOKEN}))
        # Step 3: auth_ok
        await ws.recv()
        # Step 4: send commands
        results = []
        for i, cmd in enumerate(commands, start=1):
            cmd["id"] = i
            await ws.send(json.dumps(cmd))
            r = json.loads(await ws.recv())
            results.append(r)
        return results

# Usage:
results = asyncio.run(ha_ws([
    {"type": "config/area_registry/list"},
    {"type": "config/device_registry/list"},
    {"type": "input_boolean/list"}
]))
print(json.dumps(results, indent=2))
```

## Häufige WebSocket-Commands

### Areas
```json
{"type":"config/area_registry/list"}
{"type":"config/area_registry/create","name":"Wohnzimmer","aliases":["WZ"]}
{"type":"config/area_registry/update","area_id":"wohnzimmer","name":"Wohnzimmer Neu"}
{"type":"config/area_registry/delete","area_id":"wohnzimmer"}
```

### Devices (Registry-Verknüpfung)
```json
{"type":"config/device_registry/list"}
{"type":"config/device_registry/update","device_id":"abc","area_id":"wohnzimmer","name_by_user":"TV-Schalter"}
```

### Entity Registry (entity_id rename, area-zuweisung)
```json
{"type":"config/entity_registry/list"}
{"type":"config/entity_registry/update_entry",
 "entity_id":"light.unknown_xyz",
 "name":"Stehlampe Wohnzimmer",
 "icon":"mdi:floor-lamp",
 "area_id":"wohnzimmer",
 "new_entity_id":"light.stehlampe_wz"}
{"type":"config/entity_registry/remove","entity_id":"light.alt_xyz"}
```

### Helpers anlegen via WebSocket

Standard-Form für create:
```json
{"type":"input_boolean/create",
 "name":"Maintenance",
 "icon":"mdi:wrench",
 "initial":false}
```

Andere Helpers analog:
- `input_boolean/{create,update,delete}`
- `input_number/{create,update,delete}`
- `input_text/{create,update,delete}`
- `input_select/{create,update,delete}`
- `input_datetime/{create,update,delete}`
- `input_button/{create,update,delete}`
- `counter/{create,update,delete}`
- `timer/{create,update,delete}`
- `schedule/{create,update,delete}`

```json
# input_number create:
{"type":"input_number/create",
 "name":"Solar-Sollwert",
 "min":0,"max":100,"step":1,
 "unit_of_measurement":"%",
 "initial":50}

# input_select create:
{"type":"input_select/create",
 "name":"Modus",
 "options":["Tag","Nacht","Urlaub"],
 "initial":"Tag"}
```

### Lovelace Dashboards (storage-mode)

```json
{"type":"lovelace/dashboards/list"}
{"type":"lovelace/dashboards/create",
 "url_path":"mein-dashboard",
 "title":"Mein Dashboard",
 "icon":"mdi:home",
 "show_in_sidebar":true,
 "require_admin":false,
 "mode":"storage"}
{"type":"lovelace/config",
 "url_path":"mein-dashboard"}        # Liest config
{"type":"lovelace/config/save",
 "url_path":"mein-dashboard",
 "config":{"views":[{"title":"...", "cards":[...]}]}}
```

### Subscribe Live-Events

```json
{"type":"subscribe_events","event_type":"state_changed"}
{"type":"subscribe_trigger",
 "trigger":{"platform":"state","entity_id":"binary_sensor.bewegung"}}
```

Antwort: laufender Event-Stream bis `unsubscribe`.

### Statistics (langfristige Daten aus Recorder)

```json
{"type":"recorder/statistics_during_period",
 "start_time":"2026-05-01T00:00:00",
 "end_time":"2026-05-09T00:00:00",
 "statistic_ids":["sensor.energie_zaehler"],
 "period":"day"}
```

### Service-Schemas

```json
{"type":"manifest/list"}
{"type":"get_services"}
{"type":"get_states"}
{"type":"get_config"}
{"type":"validate_config"}
```

### History via WebSocket (effizienter als REST für viele entities)

```json
{"type":"history/history_during_period",
 "start_time":"2026-05-08T00:00:00",
 "end_time":"2026-05-09T00:00:00",
 "entity_ids":["sensor.t1","sensor.t2"],
 "minimal_response":true,
 "no_attributes":true}
```

### Logbook

```json
{"type":"logbook/get_events",
 "start_time":"2026-05-08T20:00:00",
 "entity_ids":["binary_sensor.bewegung_eingang"]}
```

## Helper-Bash-Wrapper für red

`scripts/ha_ws.py` (siehe scripts/) — universal command-runner. Aufruf:

```bash
python3 scripts/ha_ws.py '{"type":"input_boolean/create","name":"Urlaub","icon":"mdi:airplane"}'
```

Der Wrapper handhabt auth + parse für dich.
