#!/usr/bin/env bash
# Configura el repo de GitHub para el flujo de pedidos (docs/WORKFLOW.md) + GitFlow. Requiere `gh auth login`
# con los scopes repo y project (gh auth refresh -s project).
set -euo pipefail
REPO="${REPO:-NoeOrgaGutierrez/aoe4turn-based}"
OWNER="${REPO%%/*}"

label() { gh label create "$1" --repo "$REPO" --color "$2" --description "$3" --force; }

# Tipo
label "type:feature" 1f883d "Nueva funcionalidad"
label "type:bug"     d73a4a "Algo no funciona"
label "type:task"    0e8a16 "Tarea de una spec"
label "type:docs"    0075ca "Documentación"
# Tamaño del pedido y en qué está (la fase la pone el flujo)
label "modo:directo"  5319e7 "Tamaño del pedido: un PR"
label "modo:plan"     5319e7 "Tamaño del pedido: plan corto y luego un PR"
label "modo:grande"   5319e7 "Tamaño del pedido: diseño y un PR por parte"
label "fase:plan"     c5def5 "Plan propuesto, esperando /aprobar"
label "fase:diseño"   bfd4f2 "Escribiendo el diseño"
label "fase:código"   7e9ce8 "Implementando"
label "fase:cierre"   d93f0b "Última fase del issue: ejecuta la suite completa"
label "auto:off"      ededed "El agente no empieza solo la siguiente parte"
# Área
for a in mapa unidades economia edificios combate ia ui turnos; do
  label "area:$a" fbca04 "Área: $a"
done
# Prioridad
label "prio:alta"  b60205 "Prioridad alta"
label "prio:media" e99695 "Prioridad media"
label "prio:baja"  f9d0c4 "Prioridad baja"

# Tablero de Projects (necesita el scope "project": gh auth refresh -s project)
if PROJECTS=$(gh project list --owner "$OWNER" --format json -q '.projects[].title' 2>/dev/null); then
  if ! grep -qx "AoE4 Turn-Based" <<<"$PROJECTS"; then
    NUM=$(gh project create --owner "$OWNER" --title "AoE4 Turn-Based" --format json -q .number)
    gh project link "$NUM" --owner "$OWNER" --repo "$REPO"
    echo "Proyecto creado (#$NUM). Añade las columnas Spec/Plan/Tasks/En curso/Review/Hecho en el campo Status desde la web."
  fi
else
  echo "AVISO: sin permiso de Projects. Ejecuta 'gh auth refresh -s project' y vuelve a lanzar el script."
fi

# Rama por defecto develop y protección de main/develop
gh repo edit "$REPO" --default-branch develop --delete-branch-on-merge
for b in main develop; do
  gh api -X PUT "repos/$REPO/branches/$b/protection" --input - <<'JSON'
{
  "required_status_checks": {"strict": true, "contexts": ["godot"]},
  "enforce_admins": false,
  "required_pull_request_reviews": null,
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
done
echo "Listo."
