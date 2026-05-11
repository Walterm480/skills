#!/bin/bash
# explore.sh — Schnelles Datei- und Ordner-Listing
# Usage: explore.sh [pfad] [tiefe]
#   pfad  - Verzeichnis (default: /root)
#   tiefe - Suchtiefe (default: 1)

PATH_ARG="${1:-/root}"
DEPTH="${2:-1}"

echo "=== Inhalt von: $PATH_ARG (Tiefe: $DEPTH) ==="
find "$PATH_ARG" -maxdepth "$DEPTH" | sort
