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
- En los issues **no comentes** (`gh issue comment`): tu último mensaje se publica solo en el panel del issue
  (un único comentario que mantienen los workflows). Que sea un resumen breve de qué hiciste, el enlace al PR
  y qué falta. Si algo no está claro, pregunta ahí en vez de suponer.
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

**El arte lo dibujas tú con código Godot**, en pixel art isométrico: un script por asset en `art/codigo/`, con las piezas
de `art/codigo/lib/`. Tarda segundos y se hace en tu misma sesión. Nada de IA de imágenes, Blender ni dibujos de fuera.

- **Estilo**: el de `art/reference/estilo-isometrico.png` (ábrela siempre antes de empezar). Contorno oscuro de 1 píxel,
  rampas de 3-5 tonos por material, luz arriba a la izquierda, casilla de 64×32, personas de proporciones normales, textura
  y detalles en edificios. Además tiene que pegar con el arte que ya hay en `assets/art/`.
- **Antes de empezar** lee `docs/ART.md` (librería, qué comprobar, fallos vistos) y copia el ejemplo que más se parezca.
- **Bucle de arte** (obligatorio, también para un retoque):
  1. Genera: `godot --headless --script art/codigo/generar.gd -- <asset>`.
  2. Valida: `godot --headless --script art/codigo/validar.gd -- <asset>`.
  3. Abre con Read **todas** las vistas que lista el paso 1 (`.arte/*.png`) y compáralas con la referencia, con el arte
     existente y con lo que pide la spec.
  4. Critícate como si lo hubiera dibujado otro. Apunta en `.arte/revision.md`, por ronda, qué ha quedado mal o no te gusta
     (proporciones, silueta, contorno, sombreado, colores, coherencia entre fotogramas y direcciones, encaje en la casilla)
     y qué vas a cambiar.
  5. Corrige el script y vuelve al 1. Acabas cuando la validación pasa y en la última ronda no encuentras nada que mejorar:
     **mínimo 2 rondas**. No preguntes a Noe si le vale un defecto: arréglalo.
- Resume las rondas en la descripción del PR: qué viste y qué cambiaste. Tu mensaje final (va al panel del issue)
  describe lo que se ve, cuando el arte esté terminado.
- No edites los PNG a mano ni cambies `assets/art/` sin su script. El arte anterior a este sistema no tiene script y sigue
  valiendo: no lo toques si no te lo piden.
- Si una tarea antigua habla de `art/ia/`, `pedido.txt`, Blender o una IA que dibuja, ese sistema ya no existe: haz el
  mismo dibujo con `art/codigo/` y márcala como hecha.
- **Historias pequeñas** (al escribir la spec y `tasks.md`): un edificio o recurso con todas sus fases, o un grupo de iconos,
  por historia. Una unidad nueva se parte: primero quieta y andando, que fija diseño y paleta; después, sus acciones.
- Solo recursos externos gratuitos, CC0 o CC-BY, registrados en `CREDITS.md`.
