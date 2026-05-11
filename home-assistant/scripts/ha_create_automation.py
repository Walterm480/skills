#!/usr/bin/env python3
"""
Schnell eine Automation aus YAML/JSON-Datei anlegen oder updaten.

Usage:
  HA_TOKEN=xxx python3 ha_create_automation.py my_id /path/to/automation.yaml
  HA_TOKEN=xxx python3 ha_create_automation.py my_id /path/to/automation.json

Was es tut:
  1. Konvertiert YAML→JSON wenn nötig
  2. POST /api/config/automation/config/<id>
  3. Reload automation
"""
import json, os, sys, urllib.request

HOST = os.environ.get("HA_HOST", "192.168.80.102")
PORT = int(os.environ.get("HA_PORT", "8123"))
TOKEN = os.environ.get("HA_TOKEN")
if not TOKEN:
    sys.stderr.write("ERROR: HA_TOKEN env var required\n")
    sys.exit(2)


def read_input(path):
    text = open(path).read()
    if path.endswith((".yaml", ".yml")):
        try:
            import yaml
        except ImportError:
            sys.stderr.write("install: pip install pyyaml\n"); sys.exit(2)
        return yaml.safe_load(text)
    return json.loads(text)


def call(method, path, body=None):
    url = f"http://{HOST}:{PORT}{path}"
    data = json.dumps(body).encode() if body else None
    req = urllib.request.Request(
        url, data=data, method=method,
        headers={"Authorization": f"Bearer {TOKEN}",
                 "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=15) as r:
        return r.status, r.read().decode()


def main():
    if len(sys.argv) != 3:
        sys.stderr.write(f"usage: {sys.argv[0]} <automation_id> <path>\n")
        sys.exit(2)
    aid, path = sys.argv[1], sys.argv[2]
    cfg = read_input(path)
    print(f"[1] Posting automation '{aid}'...")
    status, body = call("POST", f"/api/config/automation/config/{aid}", cfg)
    print(f"    HTTP {status}: {body[:200]}")
    print(f"[2] Reloading automations...")
    status, body = call("POST", "/api/services/automation/reload")
    print(f"    HTTP {status}")
    print(f"[3] Verifying...")
    status, body = call("GET", f"/api/states/automation.{aid}")
    print(f"    state: {body[:200]}")


if __name__ == "__main__":
    main()
