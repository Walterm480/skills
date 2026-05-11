# Home Assistant Templates (Jinja2)

Templates werden überall eingesetzt: Automation-Conditions, Sensor-Definitionen, Notify-Messages, dynamic UI-Texte.

## Grundlagen

- **`{{ ... }}`** — gibt Wert aus
- **`{% ... %}`** — Steuer-Statement (if, for)
- **`{# Kommentar #}`**

## State-Funktionen

```jinja
{{ states('sensor.temperatur') }}                    # State als String
{{ states('sensor.temperatur') | float }}            # Als Zahl
{{ states('sensor.temperatur') | float(0) }}         # Mit Fallback
{{ state_attr('light.wohnzimmer', 'brightness') }}   # Attribut

{{ is_state('person.walter', 'home') }}              # → True/False
{{ is_state_attr('light.x', 'brightness', 255) }}    # Vergleich Attribut

{{ states.sensor.temp.last_changed }}                # ISO-Timestamp
{{ states.sensor.temp.last_updated }}
{{ relative_time(states.sensor.temp.last_changed) }} # "5 minutes ago"
```

## Time / Date

```jinja
{{ now() }}                                          # datetime
{{ now().strftime('%H:%M') }}                        # "14:35"
{{ utcnow() }}
{{ today_at('07:00') }}
{{ as_timestamp(states.sensor.x.last_changed) }}     # Unix-Timestamp
{{ (now() - states.sensor.x.last_changed).total_seconds() }}
```

## Logik / Vergleiche

```jinja
{% if states('sensor.temp')|float > 25 %}
  Es ist warm!
{% elif states('sensor.temp')|float > 18 %}
  Angenehm.
{% else %}
  Kühl!
{% endif %}
```

## Listen / Iteration

```jinja
{# Alle eingeschalteten lights: #}
{{ states.light | selectattr('state','eq','on') | map(attribute='entity_id') | list }}

{# Anzahl bewegungsmelder die aktiv sind: #}
{{ states.binary_sensor 
   | selectattr('attributes.device_class','eq','motion') 
   | selectattr('state','eq','on') 
   | list | count }}

{# Alle Räume mit Licht an: #}
{% for l in states.light if l.state == 'on' %}
  - {{ l.attributes.friendly_name }}
{% endfor %}
```

## Filter (häufig)

| Filter | Wirkung |
|--------|---------|
| `\| float` `\| int` `\| string` | Type cast |
| `\| round(2)` | Rundung |
| `\| default('-')` | Fallback wenn None |
| `\| upper` `\| lower` `\| capitalize` | Strings |
| `\| length` `\| count` | Länge |
| `\| first` `\| last` | Erste/Letzte |
| `\| sum` `\| min` `\| max` `\| avg` | Aggregate |
| `\| timestamp_local` `\| timestamp_custom('%H:%M')` | Datetime |
| `\| regex_replace('abc','xyz')` | Regex |
| `\| iif(true_val, false_val)` | Inline-If |

## Custom Templates / Sensoren

In `configuration.yaml`:
```yaml
template:
  - sensor:
      - name: "Temperatur Mittelwert"
        unique_id: "temp_avg_indoors"
        unit_of_measurement: "°C"
        state: >
          {% set vals = [
            states('sensor.temp_wohnzimmer')|float,
            states('sensor.temp_schlafzimmer')|float,
            states('sensor.temp_kueche')|float
          ] %}
          {{ (vals | sum / vals | length) | round(1) }}
        attributes:
          quelle_count: 3
```

## Binary Template Sensors

```yaml
template:
  - binary_sensor:
      - name: "Niemand zu Hause"
        unique_id: "all_away"
        state: >
          {{ is_state('person.walter','not_home') 
             and is_state('person.kind','not_home') }}
```

## Trigger-based Template (effizienter als poll)

```yaml
template:
  - trigger:
      - platform: state
        entity_id: sensor.energie_zaehler
    sensor:
      - name: "Energie aktuell delta"
        state: "{{ trigger.to_state.state | float - trigger.from_state.state | float }}"
```

## Test im UI

${HA_URL}/developer-tools/template

Oder via API:
```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"template":"{{ states.sun.sun.state }}"}' \
  ${HA_URL}/api/template
```

## Häufige Pitfalls

- **String-Vergleich vs Zahl**: `states('x') == '25'` ist String-Vergleich. Für Zahlen: `states('x') | float == 25`
- **None-Werte**: Wenn entity nicht existiert → `unknown` oder `unavailable`. Defensiv: `states('x') | float(0)`
- **Quoting**: In YAML Multi-line mit `>` oder `|` damit Quotes nicht escaped werden müssen
- **`states` vs `states()`**: `states.light.x.state` greift direkt, `states('light.x')` ist Funktion (sicherer)
