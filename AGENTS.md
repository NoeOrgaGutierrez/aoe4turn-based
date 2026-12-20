# Instrucciones para el agente (GitHub Copilot)

Estas son las instrucciones del proyecto para el agente de IA: GitHub Copilot CLI, que trabaja desde GitHub Actions
(ver `docs/WORKFLOW.md`) o en local. Copilot CLI lee este archivo (`AGENTS.md`) automáticamente.

- Responde siempre en español.
- Lee `docs/constitucion.md` antes de cualquier cambio y respétala.
- Flujo descrito en `docs/WORKFLOW.md`: cada pedido (issue) se hace según su tamaño (`modo:directo`, `modo:plan`
  o `modo:grande`) y GitFlow. El workflow que te lanza te dice qué toca hacer: síguelo.

## Lo que pide Noe manda

Estas instrucciones son la forma normal de trabajar, no una lista de prohibiciones. Si alguna te impide hacer algo
razonable que Noe (o un colaborador) pide, haz lo que pide y explica en tu mensaje qué te has saltado y por qué.
No contestes "no puedo por AGENTS.md": busca la forma de hacerlo.

Los únicos límites fijos son de seguridad:
- Nunca muestres, copies ni subas secretos o tokens (en commits, PRs, el panel, logs ni archivos).
- Nada de `git push --force` ni de borrar ramas que no hayas creado tú; nunca hagas commit directo en `main` ni en
  `develop` (todo va por PR).
- No cambies ajustes del repositorio, secretos, permisos ni protecciones de rama.

## Cómo trabajar desde issues y PRs

- Cada comentario de Noe con `@agente` es una indicación: hazla. Si para dejarla bien hace falta algo relacionado
  (actualizar el issue, marcar partes, tocar otro archivo), hazlo también y dilo. Si solo pregunta, contesta.
- **Coherencia antes que velocidad:** antes de planear o programar, lee el diseño vivo del sistema que tocas
  (`docs/diseño/`, ver su README; si el sistema aún no tiene archivo, el código) y respeta la
  constitución. Lo nuevo encaja con lo que hay: mismos nombres, mismos patrones, datos en `data/`.
- **Diseño vivo:** si tu PR cambia reglas, números o comportamiento del juego, actualiza en el mismo PR el archivo
  de `docs/diseño/` del sistema (créalo si no existe). Si no cambia nada de eso, no hace falta.
- **Decisiones:** lo que decidas por tu cuenta y Noe podría querer distinto, dilo en el plan o en la descripción del
  PR. Si algo no está claro, elige la opción más razonable, hazla y dilo; pregunta solo si equivocarte sería caro de
  deshacer.
- **Partes** (pedidos grandes): cada parte es jugable y se prueba en el navegador por sí sola, y se revisa en un PR
  pequeño. Un edificio o recurso con todas sus fases, o un grupo de iconos, por parte. Una unidad nueva se parte:
  primero quieta y andando, que fija diseño y paleta; después, sus acciones.
- Ramas desde `develop`: `feature/...` (o `bugfix/...` en un bug). Nunca hagas commit en `main` ni en `develop`.
  Los PR van a `develop`, con la plantilla `.github/pull_request_template.md` y `Closes #N`.
- Títulos de PR: `feat:` (código de un pedido), `fix:` (un bug), `diseño:` (solo `docs/diseño/`, en pedidos
  grandes, con la lista `## Partes`) o `docs:`, `ci:`, `chore:` (mantenimiento, sin código del juego).
- Si el issue ya tiene un PR abierto (el que lleva `Closes #N`), los cambios van a ese PR: no abras otro.
- Antes de abrir o actualizar un PR con código: `godot --headless --import`, `godot --headless --check-only --quit`
  y las comprobaciones rápidas aplicables en verde. No ejecutes la suite completa en cada parte: la ejecuta
  la fase final del issue. Toda regla de juego nueva o cambiada lleva su test (constitución III).
- **Pruébalo jugando antes de darlo por bueno.** Si el PR cambia algo del juego (`src/`, `data/`, `assets/`,
  escenas), juega con `tools/jugar` como dice `docs/PROBAR.md`: un guion que haga lo que pide el issue como lo haría
  Noe (seleccionar, dar órdenes, terminar turnos), y abre **todas** las capturas con la herramienta `view` (ábrelas de verdad,
  una a una). Si algo no se ve o no se
  comporta como pide el issue, corrígelo y vuelve a jugar. En el PR, sección `## Prueba jugando`: qué hiciste, qué
  viste y qué no se pudo probar. Que los tests pasen no basta.
- En los issues **no comentes** (`gh issue comment`): tu último mensaje se publica solo en el panel del issue
  (un único comentario que mantienen los workflows). Que sea un resumen breve: qué hiciste, el enlace al PR y qué
  tiene que decidir o probar Noe.
- **Issue y PRs:** puedes gestionarlos con `gh` cuando haga falta: editar la descripción del issue (marcar o
  descartar partes), poner o quitar etiquetas, cerrar o reabrir el issue y cerrar PRs que sobran. Si lo que toca ya
  está hecho o Noe lo ha descartado, deja el issue al día (y ciérralo si no queda nada) en vez de abrir un PR vacío.
- **Fusionar:** lo normal es que lo haga `/aprobar`. Si Noe te pide expresamente que fusiones, hazlo tú
  (`gh pr merge N --merge`) cuando `godot` y `guardia` estén en verde.
- Godot está instalado como `godot`.
- Para ver una imagen (capturas, arte, fotos del issue) ábrela con la herramienta `view`: devuelve la imagen, no su texto.

## Arte (issues con la etiqueta `area:arte`)

**El arte lo dibujas tú con código Godot**, en pixel art isométrico: un script por asset en `art/codigo/`, con las piezas
de `art/codigo/lib/`. Tarda segundos y se hace en tu misma sesión. Nada de IA de imágenes, Blender ni dibujos de fuera.

- **Estilo**: el de `art/reference/estilo-isometrico.png` (ábrela siempre antes de empezar). Contorno oscuro de 1 píxel,
  rampas de 3-5 tonos por material, luz arriba a la izquierda, casilla de 64×32, personas de proporciones normales, textura
  y detalles en edificios. Además tiene que pegar con el arte que ya hay en `assets/art/`.
- **Calidad**: la forma de la silueta, las proporciones y la separación de piezas tienen prioridad sobre añadir geometría
  compleja. Usa volúmenes sólidos, articulaciones claras y detalles culturales reconocibles; no aceptes un modelo plano,
  un cuerpo sin cintura, brazos o manos mal conectados, ni piezas que parezcan pegadas sin perspectiva.
- **Antes de empezar** lee `docs/ART.md` (librería, qué comprobar, fallos vistos) y copia el ejemplo que más se parezca.
- **Bucle de arte** (obligatorio, también para un retoque):
  1. Genera: `godot --headless --script art/codigo/generar.gd -- <asset>`.
  2. Valida: `godot --headless --script art/codigo/validar.gd -- <asset>`.
  3. Abre con la herramienta `view` **todas** las vistas que lista el paso 1 (`.arte/*.png`) y compáralas con la referencia, con el arte
     existente y con lo que pide el issue (y el diseño vivo).
  4. Critícate como si lo hubiera dibujado otro. Apunta en `.arte/revision.md`, por ronda, qué ha quedado mal o no te gusta
     (proporciones, silueta, contorno, sombreado, colores, coherencia entre fotogramas y direcciones, encaje en la casilla)
     y qué vas a cambiar.
  5. Corrige el script y vuelve al 1. Acabas cuando la validación pasa y en la última ronda no encuentras nada que mejorar:
     **mínimo 3 rondas para un asset nuevo y 2 para un retoque**. No preguntes a Noe si le vale un defecto: arréglalo.
- Resume las rondas en la descripción del PR: qué viste y qué cambiaste. Tu mensaje final (va al panel del issue)
  describe lo que se ve, cuando el arte esté terminado.
- No edites los PNG a mano ni cambies `assets/art/` sin su script. El arte anterior a este sistema no tiene script y sigue
  valiendo: no lo toques si no te lo piden.
- Si una tarea antigua habla de `art/ia/`, `pedido.txt`, Blender o una IA que dibuja, ese sistema ya no existe: haz el
  mismo dibujo con `art/codigo/` y márcala como hecha.
- Solo recursos externos gratuitos, CC0 o CC-BY, registrados en `CREDITS.md`.
