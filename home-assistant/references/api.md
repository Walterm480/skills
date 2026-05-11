# Home Assistant REST API — komplett

Basis-URL: `${HA_URL}/api/`
Auth: `Authorization: Bearer $HA_TOKEN`

## Health & Info

| Method | Path | Zweck |
|--------|------|-------|
| GET | `/api/` | Health/Version |
| GET | `/api/config` | Geladene Config (Components, Time-Zone, etc.) |
| GET | `/api/discovery_info` | Discovery info |
| GET | `/api/error_log` | Plain-text error log |

## States — Lesen + Setzen

| Method | Path | Zweck |
|--------|------|-------|
| GET | `/api/states` | Liste aller entities |
| GET | `/api/states/<entity_id>` | Single entity |
| POST | `/api/states/<entity_id>` | State-Wert setzen (für sensors, input_*) |

State manuell setzen (z.B. virtuellen Sensor schreiben):
```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"state":"42","attributes":{"unit_of_measurement":"°C","friendly_name":"Mein Sensor"}}' \
  ${HA_URL}/api/states/sensor.mein_custom_sensor
```

## Services — Geräte steuern

| Method | Path |
|--------|------|
| GET | `/api/services` | Liste aller domains und services |
| POST | `/api/services/<domain>/<service>` | Service ausführen |

Standard-Body:
```json
{
  "entity_id": "light.wohnzimmer",
  "brightness_pct": 50,
  "transition": 2
}
```

Multi-target:
```json
{"entity_id": ["light.eins", "light.zwei", "switch.drei"]}
```

Ohne entity_id (z.B. `notify.persistent_notification`):
```json
{"message": "Hallo Welt", "title": "Info"}
```

## History & Logbook

| Method | Path | Zweck |
|--------|------|-------|
| GET | `/api/history/period/<timestamp>?filter_entity_id=<e>` | History bis zu 24h zurück |
| GET | `/api/logbook/<timestamp>` | Logbook events |
| GET | `/api/calendars` | Calendars list |
| GET | `/api/calendars/<entity>` | Events für Calendar |

Beispiel — Temperaturverlauf der letzten 24h:
```bash
TS=$(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%S+00:00)
curl -sH "Authorization: Bearer $HA_TOKEN" \
  "${HA_URL}/api/history/period/${TS}?filter_entity_id=sensor.aussentemperatur" | \
  jq '.[0] | length'
```

## Templates — Server-side rendern

```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"template":"{{ states(\"sensor.temperatur\") }} °C"}' \
  ${HA_URL}/api/template
```

Nützlich um Templates zu testen bevor sie in Automationen landen.

## Configuration — Schreibend (REST)

Diese Endpoints existieren für editierbare Configs (Automationen, Scripts, Scenes):

| Resource | GET (lesen) | POST (schreiben) | DELETE |
|----------|-------------|------------------|--------|
| Automationen | `/api/config/automation/config/<id>` | gleicher | gleicher |
| Scripts | `/api/config/script/config/<id>` | gleicher | gleicher |
| Scenes | `/api/config/scene/config/<id>` | gleicher | gleicher |
| Helpers | nicht via REST — siehe `websocket.md` |

Beispiel — Neue Automation anlegen:
```bash
cat > /tmp/auto.json <<JSON
{
  "alias": "Licht bei Sonnenuntergang",
  "trigger": [{"platform":"sun","event":"sunset"}],
  "action":  [{"service":"light.turn_on","target":{"entity_id":"light.wohnzimmer"}}]
}
JSON
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d @/tmp/auto.json \
  ${HA_URL}/api/config/automation/config/sunset_lights

# Reload damit aktiv:
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/services/automation/reload
```

## Reload-Services (ohne HA-Restart)

```
POST /api/services/automation/reload
POST /api/services/script/reload
POST /api/services/scene/reload
POST /api/services/group/reload
POST /api/services/template/reload
POST /api/services/notify/reload
POST /api/services/zone/reload
POST /api/services/input_boolean/reload
POST /api/services/homeassistant/reload_core_config
POST /api/services/homeassistant/restart    # Voll-Restart (5-15s)
```

## Camera Snapshots

```bash
curl -sH "Authorization: Bearer $HA_TOKEN" \
  -o /tmp/cam.jpg \
  ${HA_URL}/api/camera_proxy/camera.eingang
```

## Events feuern

```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"my_data":"value"}' \
  ${HA_URL}/api/events/my_custom_event
```

## Webhooks empfangen (extern → HA)

```bash
curl -X POST ${HA_URL}/api/webhook/<webhook_id>
# (KEIN Bearer-Token nötig!)
```

## Common Errors

| Code | Bedeutung |
|------|-----------|
| 200 | OK (mit body) |
| 201 | Created (state set) |
| 400 | Bad request (JSON falsch oder unbekannte service-keys) |
| 401 | Token fehlt oder falsch |
| 404 | entity_id existiert nicht / unknown service |
| 500 | HA-Internal — siehe error_log |
