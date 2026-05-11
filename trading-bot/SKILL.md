---
name: trading-bot
description: Verwalte den Trading Bot (OpenClaw-basiert, auf 192.168.80.102). Verwende diesen Skill wenn der Benutzer den Trading Bot starten, stoppen, konfigurieren, debuggen oder dessen Logs/Performance einsehen möchte. Auch für Fragen zu Strategien, API-Keys oder dem Docker-Setup des Trading Bots.
---

# Trading Bot

## Infrastruktur

- **Host**: `192.168.80.102` (MBP-von-Walter) oder eigener Container
- **Docker Image**: `trading-bot-openclaw:latest`
- **Docker Compose**: `/home/walter/trading-bot/docker-compose.yml` (auf 192.168.80.118)
- **Workspace**: `/home/walter/trading-bot/` (auf jeweiligem Host)

## SSH-Zugriff

```bash
# Via vLLM-Server zu Mac
sshpass -p 'walteristda' ssh -o StrictHostKeyChecking=no \
  -i /home/walter/.ssh/id_vllm_to_tradingbot walter@192.168.80.102 "BEFEHL"
```

## Container-Verwaltung

```bash
# Status
docker ps | grep trading-bot

# Starten
docker compose -f /home/walter/trading-bot/docker-compose.yml up -d

# Stoppen
docker compose -f /home/walter/trading-bot/docker-compose.yml stop

# Logs
docker logs trading-bot --tail 50 -f
```

## Wichtig: Trainingsdaten

Trading-Bot Sessions werden **nicht** für das Nemotron Fine-Tuning verwendet (andere Domäne, Englisch, andere Persona). Nur OpenClaw/Red/Blue/Anton werden trainiert.

## Stripe Sandbox

Walter hat Stripe Sandbox eingerichtet für zukünftige Web-Projekte (nicht direkt Trading).
Details in USER.md.
