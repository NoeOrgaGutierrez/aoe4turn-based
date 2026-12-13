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
  - Los scripts de Spec Kit no deducen la feature del nombre de rama de la Action: exporta siempre
    `SPECIFY_FEATURE_DIRECTORY=specs/NNN-nombre` antes de ejecutarlos.
- Al terminar, si no existe ya un PR para tu rama, ábrelo tú con
  `gh pr create --base develop --title "<fase>: <NNN nombre>" --body "..."` usando la estructura de
  `.github/pull_request_template.md` (incluye `Closes #N`). No dejes solo el enlace para crearlo.
- Después, enlaza el issue y resume en un comentario qué hiciste y qué
  falta. Si algo no está claro, pregunta en el issue en vez de suponer.
- Nunca fusiones PRs: los fusiona Noe.

## Barreras del flujo (las comprueba el check `sdd-guard`)

- Antes de actuar, mira la etiqueta `sdd:*` del issue. Si Noe pide algo de otra fase (por ejemplo
  implementar con el issue en `sdd:plan`), **no lo hagas**: responde explicando en qué fase está, qué
  falta fusionar y el comando exacto del siguiente paso.
- Título del PR: `spec:`, `plan:`, `tasks:`, `implement:` (fases), `fix:` (bug con issue `type:bug`),
  o `docs:`, `ci:`, `chore:` (mantenimiento).
- Descripción del PR: siempre `Closes #N` (en todos los PR de fase, para que aparezcan en
  "Development" del issue; el flujo reabre el issue si quedan fases) y la ruta `specs/NNN-nombre`.
- Cada PR de fase solo toca los archivos de su fase:
  - `spec:` → `spec.md`, `checklists/`
  - `plan:` → `plan.md`, `research.md`, `data-model.md`, `quickstart.md`, `contracts/`
  - `tasks:` → `tasks.md` (y ajustes en `plan.md` o `checklists/`)
  - `implement:` / `fix:` → código, tests, datos y `tasks.md`
- Si Noe pide un cambio desde el **issue** y ya hay un PR abierto que enlaza ese issue en la fase
  actual (`gh pr list --base develop --search "#N in:body"`), **no abras otro**: haz
  `git fetch origin <rama> && git checkout <rama>`, aplica el cambio, haz push a esa rama y responde en
  el issue con lo que has cambiado. El resumen "📋 Revisión" del issue se actualiza solo.
- Noe aprueba escribiendo `/aprobar` en el issue (lo ejecuta un workflow, no tú).
- Al fusionarse un PR de fase, un workflow avanza solo la etiqueta del issue y te lanza con la
  siguiente fase (piloto automático): no cambies etiquetas tú.
- Godot está instalado como `godot`. Antes de abrir un PR con código, ejecuta
  `godot --headless --import` y los tests.

## Arte (issues con la etiqueta `area:arte`)

- El estilo es **pixel art** con personajes de proporciones normales; referencia: `art/reference/pixel-art-prueba.png`.
  El caballero de `art/reference/` es del enfoque anterior, ya descartado.
- **Todo el arte lo dibuja la IA de los runners de GitHub**, sin tarjeta gráfica (`art/ia/`, ver `docs/ART.md`). No
  planifiques ni hagas modelos en Blender como arte final: las guías son código (`art/ia/guides.py`). Tarda de una a
  varias horas, así que **no lo esperes ni la ejecutes tú**:
  1. Escribe la guía y la descripción en `art/ia/` y apunta las órdenes en `art/ia/pedido.txt`.
  2. Comprueba las guías con `python3 art/ia/trabajos.py planificar /tmp/plan` y abre las de `/tmp/plan/guias/`. Ese
     comando deja hojas provisionales en `assets/art/`: deshazlas con `git checkout -- assets/art` y borra las nuevas.
  3. Haz push con el código que no dependa del arte y abre el PR. Deja las tareas del arte sin marcar y anota en la
     descripción del PR las decisiones que Noe deba revisar. *Arte IA* dibuja, y otro Claude revisa, sube las hojas y
     borra el pedido.
  4. **No comentes en el issue**: Noe recibe un solo aviso, cuando el arte está listo para probar.
  Mientras exista `pedido.txt`, el PR queda en borrador y `/aprobar` no fusiona: no lo borres para que pase.
- **Todos los modelos de una spec se dibujan a la vez**: el piloto junta en un solo PR las historias seguidas que tienen
  una tarea con `art/ia/pedido.txt`. Al escribir `tasks.md`:
  - Cada historia que dibuja nombra `art/ia/pedido.txt` en su tarea del pedido. Ponlas seguidas.
  - Solo si una historia necesita ver antes el dibujo de otra, escribe `(depende de USn)` en el título de su fase: irá en
    el PR siguiente.
- **Historias pequeñas** (al escribir la spec y `tasks.md`): así cada modelo se revisa y se rehace por separado.
  - Un edificio o recurso con todas sus fases, o un grupo de iconos, por historia. Empieza por la más sencilla.
  - Una unidad nueva se parte: primero quieta y andando, que fija diseño, tamaño y paleta; después, cada grupo de acciones
    con esa misma paleta, con `(depende de US1)` en el título. No pidas en un mismo `pedido.txt` más de unas 100 imágenes.
- Única excepción para Blender: las **guías de pose** de los personajes (`art/ia/poses.py`), que salen de los modelos CC0 de
  `art/source/quaternius/` (lee su `README.md`). La IA dibuja encima. Si tu `pedido.txt` lleva `poses`, instálalo antes de
  comprobar las guías con `bash scripts/install-blender-ci.sh`.
- Solo recursos externos gratuitos, CC0 o CC-BY, registrados en `CREDITS.md`.
- El arte sale siempre de esas herramientas. Si fallan, deja la tarea pendiente
  y dilo al principio del resumen: **no lo sustituyas por dibujo 2D** ni por código sin ejecutar.
- Al revisar el arte, abre con Read cada imagen y corrige lo que salga recortado, vacío,
  flotando o incompleto. Describe en el issue lo que se ve.
