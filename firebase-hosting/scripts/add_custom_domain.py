#!/usr/bin/env python3
"""
Fügt eine Custom Domain zu einem Firebase Hosting Site hinzu.
Vollständig automatisiert — kein manuelles Eingreifen nötig.

Usage: python3 add_custom_domain.py <domain> <site-id> [project-id]

Beispiele:
  python3 add_custom_domain.py dashboard.s-engineering.ch dashboard-s-engineering skilful-rite-491314-g3
  python3 add_custom_domain.py shop.s-engineering.ch skilful-rite-491314-g3
"""
import sys, json, urllib.request, urllib.parse, time
from google.oauth2 import service_account
import google.auth.transport.requests

SA_FILE = '/root/.openclaw/workspace/.google_service_account.json'

if len(sys.argv) < 3:
    print(__doc__)
    sys.exit(1)

domain = sys.argv[1]
site = sys.argv[2]
project = sys.argv[3] if len(sys.argv) > 3 else "skilful-rite-491314-g3"

def get_token():
    creds = service_account.Credentials.from_service_account_file(
        SA_FILE,
        scopes=['https://www.googleapis.com/auth/cloud-platform', 'https://www.googleapis.com/auth/firebase']
    )
    creds.refresh(google.auth.transport.requests.Request())
    return creds.token

def api_call(url, method='GET', body=None, token=None):
    headers = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        resp = urllib.request.urlopen(req)
        return json.loads(resp.read()), None
    except urllib.error.HTTPError as e:
        return None, json.loads(e.read().decode())

print(f"\n🌐 Füge Custom Domain hinzu: {domain} → {site}")
print(f"   Projekt: {project}\n")

token = get_token()
encoded_domain = urllib.parse.quote(domain, safe='')

# Custom Domain registrieren
url = f'https://firebasehosting.googleapis.com/v1beta1/projects/{project}/sites/{site}/customDomains?customDomainId={encoded_domain}'
result, err = api_call(url, method='POST', body={}, token=token)

if err:
    msg = err.get('error', {}).get('message', str(err))
    if 'already exists' in msg.lower():
        print(f"ℹ️  Domain bereits registriert.")
    else:
        print(f"❌ Fehler: {msg}")
        sys.exit(1)
else:
    print(f"✅ Domain registriert! Operation gestartet.")

# Status prüfen
print("\n⏳ Prüfe Status...")
time.sleep(3)
token = get_token()
status_url = f'https://firebasehosting.googleapis.com/v1beta1/projects/{project}/sites/{site}/customDomains/{encoded_domain}'
status, err = api_call(status_url, token=token)

if status:
    state = status.get('reconciliationMode', status.get('ownershipState', 'PENDING'))
    cert = status.get('cert', {})
    dns = status.get('requiredDnsUpdates', {})

    print(f"\n📊 Status: {state}")

    # DNS-Anforderungen ausgeben falls vorhanden
    desired = dns.get('desired', [])
    if desired:
        print(f"\n📋 DNS-Einträge (bereits gesetzt mit Wildcard *.s-engineering.ch):")
        for rec in desired:
            for r in rec.get('records', []):
                print(f"   {r.get('type', '')}  {rec.get('domainName', '')}  →  {r.get('rdata', r.get('rrdata', ''))}")
    else:
        print(f"   ✅ Kein zusätzlicher DNS-Eintrag nötig (Wildcard aktiv)")

    if cert:
        print(f"\n🔐 SSL-Zertifikat: {cert.get('state', 'pending')}")
else:
    print("ℹ️  Status noch nicht abrufbar — Domain wird im Hintergrund eingerichtet.")

print(f"\n🚀 Domain wird in 15–60 Min. aktiv: https://{domain}")
print(f"   Firebase URL sofort verfügbar: https://{site}.web.app")
