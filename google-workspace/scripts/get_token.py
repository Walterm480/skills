#!/usr/bin/env python3
"""
Holt einen OAuth2 Bearer Token für die Google Admin Directory API
via Service Account + Domain-Wide Delegation.

Voraussetzung:
  - ~/.openclaw/workspace/.google_service_account.json (Service Account Key)
  - ~/.openclaw/workspace/.google_admin_email (Admin-E-Mail für Impersonation)
  - pip install google-auth
"""

import sys
import os
import json

try:
    from google.oauth2 import service_account
except ImportError:
    print("FEHLER: google-auth nicht installiert. Bitte ausführen:", file=sys.stderr)
    print("  pip install google-auth", file=sys.stderr)
    sys.exit(1)

SERVICE_ACCOUNT_FILE = os.path.expanduser("~/.openclaw/workspace/.google_service_account.json")
ADMIN_EMAIL_FILE = os.path.expanduser("~/.openclaw/workspace/.google_admin_email")
SCOPES = ["https://www.googleapis.com/auth/admin.directory.user"]

# Service Account Key prüfen
if not os.path.exists(SERVICE_ACCOUNT_FILE):
    print(f"FEHLER: Service Account Key nicht gefunden: {SERVICE_ACCOUNT_FILE}", file=sys.stderr)
    print("Bitte Service Account JSON von Google Cloud Console herunterladen und dort speichern.", file=sys.stderr)
    sys.exit(1)

# Admin-E-Mail laden
if not os.path.exists(ADMIN_EMAIL_FILE):
    print(f"FEHLER: Admin-E-Mail nicht gefunden: {ADMIN_EMAIL_FILE}", file=sys.stderr)
    print("Bitte Admin-E-Mail speichern: echo 'admin@example.com' > ~/.openclaw/workspace/.google_admin_email", file=sys.stderr)
    sys.exit(1)

with open(ADMIN_EMAIL_FILE) as f:
    admin_email = f.read().strip()

# Credentials erstellen
credentials = service_account.Credentials.from_service_account_file(
    SERVICE_ACCOUNT_FILE,
    scopes=SCOPES
).with_subject(admin_email)

# Token holen
import google.auth.transport.requests
request = google.auth.transport.requests.Request()
credentials.refresh(request)

print(credentials.token)
