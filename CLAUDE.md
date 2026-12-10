# Instrucciones para Claude

- Responde siempre en español.
- Lee `.specify/memory/constitution.md` antes de cualquier cambio y respétala.
- Flujo descrito en `docs/WORKFLOW.md`: SDD con Spec Kit (spec → plan → tasks → implement) y GitFlow.

## Cómo trabajar desde issues y PRs

- Cada comentario de Noe con `@claude` es una indicación. Haz solo lo que pide ese comentario y la fase
  SDD en la que está el issue (etiqueta `sdd:*`). No adelantes fases sin su aprobación.
- Ramas: crea `feature/NNN-nombre` (o `bugfix/...`) desde `develop`. Nunca hagas commit en `main` ni en
  `develop` directamente. Los PR van a `develop`.
- Fases:
  - `sdd:spec`: escribe o ajusta `specs/NNN-*/spec.md` con `/speckit-specify` o `/speckit-clarify`.
  - `sdd:plan`: genera `plan.md` con `/speckit-plan`.
  - `sdd:tasks`: genera `tasks.md` con `/speckit-tasks`.
  - `sdd:implement`: implementa las tareas con `/speckit-implement`, con tests.
- Al terminar, abre o actualiza el PR, enlaza el issue y resume en un comentario qué hiciste y qué
  falta. Si algo no está claro, pregunta en el issue en vez de suponer.
- Nunca fusiones PRs: los fusiona Noe.
- Godot está instalado como `godot`. Antes de abrir un PR con código, ejecuta
  `godot --headless --import` y los tests.
