#!/usr/bin/env python3
"""
HA WebSocket helper.

Usage:
  HA_TOKEN=xxx python3 ha_ws.py '{"type":"config/area_registry/list"}'
  HA_TOKEN=xxx python3 ha_ws.py < commands.json   # one JSON per line

Returns: JSON pro Zeile (response per command).
"""
import asyncio, json, os, sys

try:
    import websockets
except ImportError:
    sys.stderr.write("install: pip install websockets\n")
    sys.exit(2)

HOST = os.environ.get("HA_HOST", "192.168.80.102")
PORT = int(os.environ.get("HA_PORT", "8123"))
TOKEN = os.environ.get("HA_TOKEN")
if not TOKEN:
    sys.stderr.write("ERROR: HA_TOKEN env var required\n")
    sys.exit(2)

URI = f"ws://{HOST}:{PORT}/api/websocket"


async def run(commands):
    async with websockets.connect(URI) as ws:
        # auth_required
        msg = json.loads(await ws.recv())
        if msg.get("type") != "auth_required":
            sys.stderr.write(f"unexpected: {msg}\n")
            return
        await ws.send(json.dumps({"type": "auth", "access_token": TOKEN}))
        msg = json.loads(await ws.recv())
        if msg.get("type") != "auth_ok":
            sys.stderr.write(f"AUTH FAILED: {msg}\n")
            return
        for i, cmd in enumerate(commands, start=1):
            cmd["id"] = i
            await ws.send(json.dumps(cmd))
            r = json.loads(await ws.recv())
            print(json.dumps(r))
            sys.stdout.flush()


def main():
    if len(sys.argv) > 1:
        # Argumente sind JSON-Strings
        commands = [json.loads(a) for a in sys.argv[1:]]
    else:
        # Lese von stdin (eines pro Zeile)
        commands = [json.loads(line) for line in sys.stdin if line.strip()]
    asyncio.run(run(commands))


if __name__ == "__main__":
    main()
