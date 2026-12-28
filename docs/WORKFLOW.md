# Flujo de trabajo: pedidos según su tamaño + GitFlow + GitHub

Guía de referencia para saber qué hacer en cada momento. **Noe decide y prueba; Claude hace** (fusionar lo hace `/aprobar`, o Claude si se lo pides).
Cada pedido es un issue. Según su tamaño, Claude lo hace directamente, con un plan corto antes o con un diseño
y varias partes. Todo se sigue desde el **panel del issue** (un único comentario que se actualiza solo y solo
avisa cuando te toca hacer algo).

## Resumen rápido

| Modo (`modo:*`) | Para qué | Qué hace Claude | Qué haces tú |
|---|---|---|---|
| `directo` | Bugs, retoques, cosas pequeñas sin dudas | PR con el cambio y sus tests | Probar en el navegador y `/aprobar` (o `@claude` y qué cambiar) |
| `plan` | Algo nuevo de tamaño normal | 1) Plan corto en el panel, sin PR. 2) Con tu `/aprobar`, el PR | Corregir el plan con `@claude` y `/aprobar`; después probar y `/aprobar` |
| `grande` | Una mecánica o sistema nuevo | 1) PR `diseño:` con el diseño vivo y la lista de partes. 2) Un PR por parte, una tras otra | Revisar el diseño y `/aprobar`; después probar cada parte y `/aprobar` |

En `grande`, Claude trabaja siempre con **Opus 5.5** (`claude-opus-5-5`): en el diseño, en cada parte, y en los
`@claude` dentro de sus PRs. Los demás modos usan el modelo por defecto. *Nueva issue con IA* redacta siempre con
Opus 5.5, sea cual sea el modo.

Si el issue no tiene `modo:*`, Claude lo decide al crearlo (con *Nueva issue con IA*) o usa `directo` para
los bugs y `plan` para lo demás. Puedes cambiar la etiqueta cuando quieras antes de que empiece.

## Pedir algo

**Lo más cómodo:** Actions → *Nueva issue con IA* → *Run workflow*. Escribe la idea como te salga y elige
tipo, área, prioridad, arte, modo (o "que decida Claude") y si quieres que **empiece ya**. Claude redacta
el issue con la plantilla de su tipo y sus etiquetas, y:
- con "empezar: sí", se pone a trabajar enseguida;
- con "empezar: no", el panel te avisa para que lo revises; escribe `/aprobar` cuando te convenza.

**A mano:** abre un issue con una plantilla (*Pedido*, *Bug*, *Tarea*), ponle si quieres `modo:*` y escribe
`/aprobar` (o `@claude` con instrucciones).

## Qué puedes escribir en el issue

- **`/aprobar`**: das el visto bueno a lo que tengas delante.
  - Sin nada empezado → Claude empieza.
  - Con un plan propuesto → el plan se copia a la descripción del issue (`## Plan aprobado`) y Claude lo implementa.
  - Con un PR abierto → lo fusiona (si el CI está en verde) y sigue con lo siguiente (la parte siguiente o
    cerrar el issue). Con varios PR abiertos, `/aprobar N`.
- **`@claude <lo que quieras>`**: cambia el plan, el diseño o el PR abierto, o contesta una pregunta. La
  respuesta aparece en el panel.
- **`/estado`**: trae el panel al final con el modo, la fase, el PR abierto con sus checks y las partes hechas.

También puedes fusionar el PR desde GitHub: el flujo sigue igual.

## Cómo guías a Claude

- **Antes del código:** en `plan` corriges el plan; en `grande`, el diseño y la lista de partes (que también
  puedes editar a mano en la descripción del issue: reordenar, quitar o añadir `- [ ]`).
- **Sobre el resultado:** pruebas cada PR en el navegador (el enlace está en el panel) y pides cambios con
  `@claude`. Claude retoca el mismo PR.
- **Decisiones:** cada plan y cada PR dicen qué ha decidido Claude por su cuenta, para que lo revises.
- **Piloto automático:** tras fusionar una parte, Claude empieza sola la siguiente. Con la etiqueta `auto:off`
  espera a tu `/aprobar`.

## Coherencia (para no programar a lo loco)

- **Constitución** (`docs/constitucion.md`): originalidad, reglas separadas de la presentación,
  reglas con tests, contenido como datos, incremental y simple.
- **Diseño vivo** (`docs/diseño/`): un archivo por sistema del juego con sus reglas, números y criterios.
  Claude lo lee antes de planear y lo actualiza en el mismo PR cuando cambia algo. Si un PR cambia el juego
  sin tocarlo, el panel lo marca con ⚠️.
- **Tests y CI**: las partes provisionales usan comprobaciones rápidas de importación, scripts y arte; la suite completa
  de Godot se ejecuta solo en la fase final del issue (`fase:cierre`). Un PR directo es la fase final. En un pedido
  grande, solo la última parte queda marcada para el cierre y ejecuta toda la suite antes de fusionarse.
  `develop` siempre queda jugable.
- **Partes jugables:** en los pedidos grandes, cada parte se puede probar en el navegador por sí sola.

Lo que decían las specs del flujo anterior está ahora en `docs/diseño/` (las specs siguen en el historial de git).

## Probar en tu máquina

El panel trae el comando para la rama del PR. Si salen errores `Could not find type "..."`, falta
`godot --headless --import` (la carpeta `.godot/` no se versiona).

## Release (automática, por milestone)

Cada versión es un **milestone** cuyo título empieza por el número (`0.2 Economía` → `0.2.0`).

1. Cuando se cierra el **último issue abierto** de un milestone, *Release · iniciar* crea `release/X.Y.0`
   desde `develop`, añade al `CHANGELOG.md` las notas de los PRs incluidos, abre el PR `release/X.Y.0` →
   `main` y cierra el milestone.
2. Revisas el PR (puedes editar el CHANGELOG en la propia rama) y **lo fusionas**.
3. *Release · publicar* crea la etiqueta `vX.Y.0` y la Release de GitHub, y abre el PR `main` → `develop`,
   que se fusiona a mano.

Para una release fuera de milestone: Actions → *Release · iniciar* → *Run workflow* con la versión.
Los hotfix (`hotfix/X.Y.Z` → `main`) se publican igual al fusionarse.

## Reglas fijas

- Solo los comentarios con `@claude` de Noe o de un colaborador del repo activan a Claude (lo mismo con `/aprobar`, `/estado` y "Nueva issue con IA"). Claude fusiona solo si se lo pides expresamente; lo normal es `/aprobar`.
- Todo PR usa la plantilla, enlaza su issue con `Closes #N` y pasa el CI.
- Nada de nombres, arte ni audio de otros juegos (principio I de la constitución).

## Workflows

| Workflow | Qué hace |
|---|---|
| `claude-issue.yml` (*Claude · pedido*) | Claude trabaja en un issue según su modo y fase |
| `claude.yml` | `@claude` en un issue (llama al anterior) o en un PR (retoca el PR) |
| `comandos.yml` | `/aprobar` y `/estado` |
| `flujo-fusion.yml` | Tras fusionar: siguiente parte o cerrar el issue |
| `panel-resumen.yml` | Resumen 📋 de cada PR en el panel del issue |
| `arte-fotos.yml` | Fotos del arte del PR en el panel |
| `web-preview.yml` | Versión jugable de cada PR en GitHub Pages, en trozos (`scripts/partir_web.py`) porque GitHub no admite archivos de más de 100 MB; borra las de los PR que ya no están abiertos |
| `guard.yml` | Comprueba título, issue enlazado y diseño aprobado en los pedidos grandes |
| `ci.yml` | Tests de Godot y nombres de rama |
| `nueva-issue.yml` | Issue redactado por Claude |
| `release-start.yml`, `release-finish.yml` | Releases |

## Configuración inicial con Claude

Los secretos van en Settings → Secrets and variables → Actions. Nunca los pegues en un issue, un PR ni un archivo.

1. **App de Claude:** <https://github.com/apps/claude> instalada en este repositorio.
2. **`CLAUDE_CODE_OAUTH_TOKEN`** (obligatorio): en una terminal con Claude Code, ejecuta `claude setup-token`, aprueba en
   el navegador y copia el token que sale en la terminal (no se guarda en ningún sitio). Usa tu suscripción de Claude y
   dura un año.
3. **`CLAUDE_GH_TOKEN`** (recomendado): el token de la app caduca a la hora y las tareas largas fallaban al hacer push.
   Crea un token *fine-grained* en <https://github.com/settings/personal-access-tokens/new>, solo para este repositorio,
   con **Contents**, **Issues** y **Pull requests** en *Read and write* y **Actions** en *Read-only*. Si no existe, se usa
   el token de la app.
4. **Probarlo:** Actions → *Claude · pedido* → *Run workflow* con el número de un issue de prueba, o `@claude` en él.

## Ramas (GitFlow)

| Rama | Sale de | Vuelve a | Para qué |
|---|---|---|---|
| `main` | — | — | Versiones publicadas (etiquetas `vX.Y.Z`) |
| `develop` | — | — | Integración; siempre jugable |
| `feature/*` | `develop` | `develop` | Pedidos: diseño y código |
| `bugfix/*` | `develop` | `develop` | Bugs en desarrollo |
| `ci/*`, `chore/*`, `docs/*` | `develop` | `develop` | Mantenimiento (PR `ci:`, `chore:`, `docs:`) |
| `release/*` | `develop` | `main` + `develop` | Preparar una versión |
| `hotfix/*` | `main` | `main` + `develop` | Bugs urgentes en una versión publicada |

## Etiquetas

- Tipo: `type:feature`, `type:bug`, `type:task`, `type:docs`
- Tamaño: `modo:directo`, `modo:plan`, `modo:grande`
- En qué está (la pone el flujo): `fase:plan`, `fase:diseño`, `fase:código`
- `auto:off`: Claude no empieza sola la siguiente parte
- `fase:cierre`: marca el último PR de un issue; su CI ejecuta toda la suite de tests
- Área: `area:mapa`, `area:unidades`, `area:economia`, `area:edificios`, `area:combate`, `area:ia`,
  `area:ui`, `area:turnos`, `area:arte`
- Prioridad: `prio:alta`, `prio:media`, `prio:baja`

La configuración remota (etiquetas, tablero) se aplica con `scripts/setup-github.sh`.
