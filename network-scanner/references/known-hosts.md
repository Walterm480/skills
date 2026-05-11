# Bekannte Hosts im Netzwerk (192.168.80.x)

Zuletzt gescannt: 2026-03-26

| IP | Hostname | Dienste | Beschreibung |
|----|----------|---------|--------------|
| 192.168.80.1 | homerouter.cpe | DNS :53, HTTP :80, HTTPS :443 | Router/Gateway |
| 192.168.80.102 | MBP-von-Walter | SSH :22, n8n :5678, Home Assistant :8123 | Walters MacBook Pro |
| 192.168.80.108 | 0005CD3741DE | Telnet :23, HTTP :80, HTTPS :443, HTTP :8080 | IoT-Gerät (GoAhead-Webs) |
| 192.168.80.109 | llm2 | SSH :22, llama.cpp :8080 | LLM-Server 2 — Qwen 2.5 7B |
| 192.168.80.118 | llm | SSH :22, HTTP :80/443, Traefik :8080, vLLM :8000 | Nemotron Super 49B (Fine-Tuned) via vLLM v0.9.2 + Traefik |
| 192.168.80.120 | truenas | HTTP :80, HTTPS :443 | TrueNAS NAS |
| 192.168.80.121 | silvery | SSH :22, HTTP :80, HTTPS :443 | nginx — Funktion unbekannt |

## LLM-Server API

Beide LLM-Server sind kompatibel mit OpenAI API (llama.cpp):
- `http://192.168.80.109:8080/v1/` → Qwen 2.5 7B Instruct
- `http://192.168.80.118:8000/v1/` → Nemotron Super 49B Fine-Tuned via vLLM v0.9.2 (API-Key: sk-local-llm-key)
