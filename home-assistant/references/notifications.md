# Notifications & Voice

## Notify-Service

Generische Form:
```yaml
- service: notify.<service_name>
  data:
    title: "Title"
    message: "Message text"
    target: "optional"
    data:
      <provider-specific>
```

## Mobile App (Companion App)

```yaml
- service: notify.mobile_app_<device_id>
  data:
    title: "Bewegung erkannt"
    message: "Eingang um {{ now().strftime('%H:%M') }}"
    data:
      tag: "motion-front"        # Replace existing notification with same tag
      group: "security"
      url: "/lovelace/security"  # Tap-action zur Card
      sound:
        name: "default"
        critical: 1
        volume: 1.0
      push:
        sound:
          name: default
          critical: 1
      actions:
        - action: "ARMED"
          title: "Scharf schalten"
        - action: "IGNORE"
          title: "Ignorieren"
      image: "/api/camera_proxy/camera.eingang"
```

Action-Reaktion (in Automation triggered by Event):
```yaml
- platform: event
  event_type: mobile_app_notification_action
  event_data:
    action: "ARMED"
```

## Persistent Notification (HA UI)

```yaml
- service: persistent_notification.create
  data:
    title: "Achtung"
    message: "Etwas ist passiert"
    notification_id: "alarm_low_battery"   # Damit's einzigartig ist + dismissable
```

Löschen:
```yaml
- service: persistent_notification.dismiss
  data:
    notification_id: "alarm_low_battery"
```

## Telegram

In `configuration.yaml`:
```yaml
telegram_bot:
  - platform: polling
    api_key: !secret telegram_bot_token
    allowed_chat_ids:
      - 123456789

notify:
  - name: telegram
    platform: telegram
    chat_id: 123456789
```

Service:
```yaml
- service: notify.telegram
  data:
    message: "Hallo Walter!"
    title: "Info"
    data:
      photo:
        - file: "/tmp/snapshot.jpg"
          caption: "Bewegung am Eingang"
      keyboard:
        - "/status, /lights_off"
        - "/automations"
      inline_keyboard:
        - "Licht aus:/light_off, Heizung +1:/heat_up"
```

## Email (SMTP)

```yaml
notify:
  - name: email
    platform: smtp
    server: smtp.gmail.com
    port: 587
    sender: "ha@example.com"
    encryption: starttls
    username: !secret smtp_user
    password: !secret smtp_pass
    recipient:
      - "walter@example.com"
```

```yaml
- service: notify.email
  data:
    title: "Wartung"
    message: "Heizung-Filter erinnern"
    data:
      images:
        - "/tmp/maintenance.jpg"
```

## Discord (via webhook)

```yaml
notify:
  - name: discord
    platform: discord
    token: !secret discord_token

- service: notify.discord
  data:
    message: "HA-Alert"
    target:
      - "123456789012345678"   # Channel ID
```

## Group-Notify

Mehrere Services gleichzeitig:
```yaml
notify:
  - name: alle
    platform: group
    services:
      - service: mobile_app_walter_iphone
      - service: mobile_app_walter_pad
      - service: telegram
```

## TTS (Text-to-Speech)

Auf media_player abspielen:
```yaml
- service: tts.cloud_say
  target:
    entity_id: media_player.kueche_speaker
  data:
    message: "Es klingelt jemand"
    language: "de-DE"
    options:
      voice: "ConradNeural"      # Microsoft Edge voice

- service: tts.google_translate_say   # Fallback ohne API-key
  target: {entity_id: media_player.echo_kueche}
  data:
    message: "Hallo Walter"
    language: "de"
```

Eigenes piper TTS via REST:
```yaml
rest_command:
  speak_thorsten:
    url: "http://192.168.80.205:8086/v1/audio/speech"
    method: POST
    headers:
      Content-Type: "application/json"
    payload: '{"model":"tts-1","voice":"de_DE-thorsten-medium","input":"{{ message }}"}'

# Aufruf:
- service: rest_command.speak_thorsten
  data:
    message: "Hallo aus Home Assistant"
```

## Voice Assist (HA Assist)

Setup über UI: Settings → Voice assistants. Optionen:
- **Stt**: faster-whisper (lokal), OpenAI Whisper (cloud), HA Cloud
- **Tts**: piper (lokal), MS Edge, HA Cloud, Google
- **Conversation**: HA build-in NLU oder LLM-via-Conversation-Integration

Nach Setup ist Assist via Mobile App, Web-UI (Lautsprecher-Icon), Wake Words via Wyoming-Protocol oder ESPHome-Devices nutzbar.

Conversation-Service direkt aufrufbar:
```yaml
- service: conversation.process
  data:
    text: "Schalte das Licht im Wohnzimmer an"
    agent_id: "homeassistant"          # oder "openai_conversation"
    language: "de"
```

## Wake Word + Stream-Speech via Wyoming

Wyoming-Protokoll Add-Ons:
- `wyoming-faster-whisper` (STT)
- `wyoming-piper` (TTS)
- `wyoming-openwakeword` (Wake Words)
- `wyoming-satellite` (auf ESP32-S3 ATOM Echo etc.)

Konfig: jeweils Add-On installieren, in Voice Assist konfigurieren.

## Notification Best Practices

- **Tag** verwenden für update-able notifications (sonst stapelt es sich)
- **Critical** nur wenn wirklich wichtig (Akku-Kritisch, Alarm)
- **Actions** mit eindeutigen action-IDs
- **Group-Notify** für Multi-Device
- Bei Voice: `tts_input` oder gleich Speech-Output wenn der user gerade spricht (= Echo)
