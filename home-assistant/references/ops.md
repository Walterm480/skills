# Operations: Logs, Diagnose, Backups, Updates

## Logs

### Voll-Log (HA error_log)
```bash
curl -sH "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/error_log | tail -200
```

### Per Integration filtern
```bash
curl -sH "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/error_log | grep -i "automation\|template\|hue"
```

### Logger-Levels per Service ändern (live, ohne Restart)
```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"level":"debug","domain":"my_component"}' \
  ${HA_URL}/api/services/logger/set_level
```

### Log-File direkt (SSH)
```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} \
  'tail -100 ~/homeassistant/home-assistant.log'
```

## Logbook (was ist passiert)

Letzte 6h:
```bash
TS=$(date -u -d '6 hours ago' +%Y-%m-%dT%H:%M:%S+00:00)
curl -sH "Authorization: Bearer $HA_TOKEN" \
  "${HA_URL}/api/logbook/${TS}" | jq -r '.[] | "\(.when) | \(.entity_id // "-") | \(.message // .name)"'
```

## Service-Status (Container)

```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} 'docker ps | grep -i homeassistant'
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} 'docker logs --tail 50 homeassistant'
```

## Backups (Container-Stil)

```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} '
  cd ~/homeassistant
  tar czf ~/ha-backup-$(date +%Y%m%d).tar.gz \
    --exclude=home-assistant_v2.db \
    --exclude=home-assistant.log* \
    --exclude=.storage/auth \
    .
  ls -la ~/ha-backup-*.tar.gz | tail -3
'
```

Wiederherstellen:
```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} '
  docker stop homeassistant
  cd ~/homeassistant
  tar xzf ~/ha-backup-20260509.tar.gz
  docker start homeassistant
'
```

## DB-Bereinigung (recorder)

Bei DB-Wachstum problematisch (Grenze ~5GB SQLite):
```yaml
# configuration.yaml — purge älter als X Tage
recorder:
  purge_keep_days: 30
  auto_purge: true
  auto_repack: true
```

Manuell:
```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"keep_days":7,"repack":true}' \
  ${HA_URL}/api/services/recorder/purge
```

## HA-Update

### Container-Stil (Mac)
```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} '
  cd ~/homeassistant
  docker pull homeassistant/home-assistant:stable
  docker stop homeassistant
  docker rm homeassistant
  docker run -d \
    --name homeassistant \
    --restart=unless-stopped \
    --privileged \
    -v ~/homeassistant:/config \
    -v /etc/localtime:/etc/localtime:ro \
    --network host \
    homeassistant/home-assistant:stable
'
```

### Version prüfen
```bash
curl -sH "Authorization: Bearer $HA_TOKEN" ${HA_URL}/api/config | jq .version
```

## Diagnose-Befehle (häufig)

### Tote Entitäten finden (state=unavailable)
```bash
curl -sH "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/states | \
  jq -r '.[] | select(.state=="unavailable") | .entity_id'
```

### State älter als X Stunden
```bash
curl -sH "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/states | \
  jq -r '.[] | select((now - (.last_updated|fromdate)) > 86400) | .entity_id'
```

### Performance-Metriken
```bash
# Wartezeit pro automation
curl -sH "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/states | \
  jq -r '.[] | select(.entity_id | startswith("automation.")) | "\(.entity_id) last:\(.attributes.last_triggered)"'
```

### Memory-Profil HA-Container
```bash
ssh -i ~/.ssh/id_vllm_to_mac ${HA_SSH_USER}@${HA_HOST} \
  'docker stats homeassistant --no-stream'
```

## Notification an Walter wenn HA down

Externe Watchdog (z.B. von red selbst aus):
```bash
# Diese Funktion könnte ein Skill periodisch laufen lassen:
RESPONSE=$(curl -sf -m 10 -H "Authorization: Bearer $HA_TOKEN" \
  ${HA_URL}/api/ 2>&1)
if [ $? -ne 0 ]; then
    # Telegram alarm via red selbst
    echo "HA UNREACHABLE: $RESPONSE"
fi
```

## Fix-Strategien bei häufigen Problemen

| Symptom | Quick-Check | Fix |
|---------|-------------|-----|
| Automation triggert nicht | logbook + state-history der trigger-entity | Conditions check, mode (single+running) |
| Template gibt `None` | `/developer-tools/template` testen | `\| default()` verwenden |
| Mobile-App-Notify still | mobile_app entity online? | Re-pair in App |
| HA hängt bei Boot | log via SSH `tail -F home-assistant.log` | Recovery-Mode `safe_mode` |
| MQTT-Sensor offline | mosquitto-Broker logs | Broker neu starten |
| Helper kann nicht angelegt werden | exists schon? | `input_boolean.reload` und retry |
| YAML-Syntax-Error | `check_config` API | YAML-Lint, Spaces statt Tabs |
