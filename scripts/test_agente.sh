#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/run"

cat > "$TMP/bin/copilot" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$RUNNER_TEMP/args"
echo "respuesta"
exit "${COPILOT_MOCK_EXIT:-0}"
EOF
cat > "$TMP/bin/python3" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "$TMP/bin/copilot" "$TMP/bin/python3"
export PATH="$TMP/bin:$PATH"
export RUNNER_TEMP="$TMP/run" COPILOT_GITHUB_TOKEN="token-de-prueba" AGENTE_FINAL=salida
export MODELO="otro-modelo" AGENTE_OPCIONES="--model otro-modelo --fusion-tier max"
echo "petición" > "$RUNNER_TEMP/prueba-prompt.md"

"${BASH:-bash}" "$ROOT/scripts/agente.sh" prueba > "$TMP/salida"
grep -Fx -- "--model" "$RUNNER_TEMP/args" >/dev/null
grep -Fx -- "fusion" "$RUNNER_TEMP/args" >/dev/null
grep -Fx -- "--fusion-tier" "$RUNNER_TEMP/args" >/dev/null
grep -Fx -- "standard" "$RUNNER_TEMP/args" >/dev/null
grep -Fx -- "--excluded-tools" "$RUNNER_TEMP/args" >/dev/null
grep -Fx -- "task,search_code_subagent" "$RUNNER_TEMP/args" >/dev/null
test "$(grep -Fxc -- "--model" "$RUNNER_TEMP/args")" -eq 1
if grep -Fx -- "otro-modelo" "$RUNNER_TEMP/args" >/dev/null; then
  echo "El modelo no debe poder cambiarse por variables antiguas." >&2
  exit 1
fi

if "${BASH:-bash}" "$ROOT/scripts/agente.sh" prueba --model otro-modelo > "$TMP/error" 2>&1; then
  echo "Las opciones adicionales deben rechazarse." >&2
  exit 1
fi
grep -F "No se admiten opciones adicionales" "$TMP/error" >/dev/null

if COPILOT_MOCK_EXIT=1 "${BASH:-bash}" "$ROOT/scripts/agente.sh" prueba > "$TMP/error" 2>&1; then
  echo "El error de Copilot debe propagarse." >&2
  exit 1
fi

for workflow in agente-issue agente nueva-issue; do
  file="$ROOT/.github/workflows/$workflow.yml"
  grep -F "npm install -g @github/copilot@1.0.129" "$file" >/dev/null
  grep -F 'agente.sh' "$file" >/dev/null
  if grep -E 'vars\.AGENTE_(MODELO|MODELO_GRANDE|OPCIONES)' "$file" >/dev/null; then
    echo "$workflow no debe cambiar la selección de Fusion." >&2
    exit 1
  fi
done
echo "Fusion Standard: pruebas del ejecutor correctas."
