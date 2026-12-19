#!/usr/bin/env bash
# Dirección del servidor de salas (#230) a partir de la cuenta de Cloudflare: wss://aoe4turn-based.<sub>.workers.dev
# Usa CLOUDFLARE_API_TOKEN y CLOUDFLARE_ACCOUNT_ID del entorno; no imprime el token. Sin ellos (o si falla), no
# imprime nada y sale con 0: el juego queda sin multijugador.
#   scripts/servidor_url.sh               → wss://aoe4turn-based.<sub>.workers.dev
#   scripts/servidor_url.sh --subdominio  → <sub>
set -uo pipefail
[ -n "${CLOUDFLARE_API_TOKEN:-}" ] && [ -n "${CLOUDFLARE_ACCOUNT_ID:-}" ] || exit 0
SUB=$(curl -fsS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  "https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/workers/subdomain" 2>/dev/null \
  | python3 -c 'import json,sys; print(json.load(sys.stdin).get("result",{}).get("subdomain",""))' 2>/dev/null || true)
[ -n "$SUB" ] || exit 0
if [ "${1:-}" = "--subdominio" ]; then echo "$SUB"; else echo "wss://aoe4turn-based.$SUB.workers.dev"; fi
