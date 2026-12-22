#!/bin/bash
# Abre la demo del POS en este Mac: http://localhost:8080
cd "$(dirname "$0")/web"
(sleep 1; open "http://localhost:8080") &
echo "Demo POS en http://localhost:8080  (cierra esta ventana para detenerla)"
python3 -m http.server 8080
