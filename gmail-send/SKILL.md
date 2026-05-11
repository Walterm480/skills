---
name: gmail-send
description: Sende Emails via Gmail API mit Google OAuth. Nutze wenn du eine Email von red@s-engineering.ch senden willst.
---

# Gmail Send Skill

Sendet Emails via Gmail API mit vorhandenem OAuth-Token.

## Credentials
- OAuth Token: `/root/.openclaw/workspace/.google_oauth_token.json`
- Felder: client_id, client_secret, refresh_token

## Vorgehen
1. Access Token via refresh_token holen
2. Email als MIME-Nachricht erstellen
3. Via Gmail API senden

## Python-Code
```python
import json, urllib.request, urllib.parse, base64, email.mime.text

with open('/root/.openclaw/workspace/.google_oauth_token.json') as f:
    creds = json.load(f)

# Token holen
data = urllib.parse.urlencode({
    'client_id': creds['client_id'],
    'client_secret': creds['client_secret'],
    'refresh_token': creds['refresh_token'],
    'grant_type': 'refresh_token'
}).encode()
req = urllib.request.Request('https://oauth2.googleapis.com/token', data=data, method='POST')
with urllib.request.urlopen(req) as r:
    access_token = json.load(r)['access_token']

# Email senden
msg = email.mime.text.MIMEText("EMAIL_BODY", 'plain', 'utf-8')
msg['To'] = 'EMPFAENGER@example.com'
msg['From'] = 'red@s-engineering.ch'
msg['Subject'] = 'BETREFF'

raw = base64.urlsafe_b64encode(msg.as_bytes()).decode()
send_req = urllib.request.Request(
    'https://gmail.googleapis.com/gmail/v1/users/me/messages/send',
    data=json.dumps({'raw': raw}).encode(),
    headers={'Authorization': f'Bearer {access_token}', 'Content-Type': 'application/json'},
    method='POST'
)
with urllib.request.urlopen(send_req) as r:
    result = json.load(r)
    print('Gesendet! ID:', result.get('id'))
```
