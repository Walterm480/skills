#!/bin/bash
# Schnell-Deploy für Firebase Hosting
# Usage: ./deploy.sh [projekt-pfad] [projekt-id]

PROJECT_DIR="${1:-/root/.openclaw/workspace/s-engineering-website}"
PROJECT_ID="${2:-skilful-rite-491314-g3}"
SA_FILE="/root/.openclaw/workspace/.google_service_account.json"

echo "🚀 Deploye $PROJECT_DIR nach Firebase ($PROJECT_ID)..."

cd "$PROJECT_DIR" || { echo "Fehler: Verzeichnis nicht gefunden: $PROJECT_DIR"; exit 1; }

GOOGLE_APPLICATION_CREDENTIALS="$SA_FILE" \
  firebase deploy --only hosting --project "$PROJECT_ID" 2>&1

echo ""
echo "✅ Live unter: https://${PROJECT_ID}.web.app"
