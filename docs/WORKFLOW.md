# Flujo de trabajo: pedidos según su tamaño + GitFlow + GitHub

Guía de referencia para saber qué hacer en cada momento. **Noe decide y prueba; el agente hace** (fusionar lo hace `/aprobar`, o el agente si se lo pides).
El agente es **GitHub Copilot CLI** (`copilot`) ejecutándose dentro de GitHub Actions con tu suscripción de Copilot
(configuración en [«Configuración inicial con Copilot»](#configuración-inicial-con-copilot)).
Cada pedido es un issue. Según su tamaño, el agente lo hace directamente, con un plan corto antes o con un diseño
y varias partes. Todo se sigue desde el **panel del issue** (un único comentario que se actualiza solo y solo
avisa cuando te toca hacer algo).

## Resumen rápido

| Modo (`modo:*`) | Para qué | Qué hace el agente | Qué haces tú |
|---|---|---|---|
| `directo` | Bugs, retoques, cosas pequeñas sin dudas | PR con el cambio y sus tests | Probar en el navegador y `/aprobar` (o `@agente` y qué cambiar) |
| `plan` | Algo nuevo de tamaño normal | 1) Plan corto en el panel, sin PR. 2) Con tu `/aprobar`, el PR | Corregir el plan con `@agente` y `/aprobar`; después probar y `/aprobar` |
| `grande` | Una mecánica o sistema nuevo | 1) PR `diseño:` con el diseño vivo y la lista de partes. 2) Un PR por parte, una tras otra | Revisar el diseño y `/aprobar`; después probar cada parte y `/aprobar` |

**Modelo.** En `grande` el agente usa el modelo de la variable `AGENTE_MODELO_GRANDE` (por defecto `claude-opus-5.5`):
en el diseño, en cada parte y en los `@agente` dentro de sus PRs. Los demás modos usan `AGENTE_MODELO`; si está
vacía, no se pasa modelo y elige el que Copilot CLI tenga por defecto. *Nueva issue con IA* redacta siempre con el
modelo grande, sea cual sea el modo del issue. Para cambiar de modelo basta cambiar la variable (Settings → Secrets
and variables → Actions → Variables); los nombres válidos son los que lista `copilot` con `/model`. Cada
ejecución gasta solicitudes premium de tu cuota de Copilot (los modelos grandes, más).

Si el issue no tiene `modo:*`, el agente lo decide al crearlo (con *Nueva issue con IA*) o usa `directo` para
los bugs y `plan` para lo demás. Puedes cambiar la etiqueta cuando quieras antes de que empiece.

## Pedir algo

**Lo más cómodo:** Actions → *Nueva issue con IA* → *Run workflow*. Escribe la idea como te salga y elige
tipo, área, prioridad, arte, modo (o "que decida el agente") y si quieres que **empiece ya**. El agente redacta
el issue con la plantilla de su tipo y sus etiquetas, y:
- con "empezar: sí", se pone a trabajar enseguida;
- con "empezar: no", el panel te avisa para que lo revises; escribe `/aprobar` cuando te convenza.

**A mano:** abre un issue con una plantilla (*Pedido*, *Bug*, *Tarea*), ponle si quieres `modo:*` y escribe
`/aprobar` (o `@agente` con instrucciones).

## Qué puedes escribir en el issue

- **`/aprobar`**: das el visto bueno a lo que tengas delante.
  - Sin nada empezado → el agente empieza.
  - Con un plan propuesto → el plan se copia a la descripción del issue (`## Plan aprobado`) y el agente lo implementa.
  - Con un PR abierto → lo fusiona (si el CI está en verde) y sigue con lo siguiente (la parte siguiente o
    cerrar el issue). Con varios PR abiertos, `/aprobar N`.
- **`@agente <lo que quieras>`**: cambia el plan, el diseño o el PR abierto, o contesta una pregunta. La
  respuesta aparece en el panel (si lo escribes en un PR, contesta en el propio PR).
- **`/estado`**: trae el panel al final con el modo, la fase, el PR abierto con sus checks y las partes hechas.

También puedes fusionar el PR desde GitHub: el flujo sigue igual.

> `@agente` es la palabra de activación y no `@copilot` a propósito: `@copilot` en un comentario despierta además
> al agente de nube nativo de GitHub y habría dos respuestas. Si prefieres otra palabra, mira
> `.github/workflows/agente.yml` (arriba del todo explica qué cambiar).

## Cómo guías al agente

- **Antes del código:** en `plan` corriges el plan; en `grande`, el diseño y la lista de partes (que también
  puedes editar a mano en la descripción del issue: reordenar, quitar o añadir `- [ ]`).
- **Sobre el resultado:** pruebas cada PR en el navegador (el enlace está en el panel) y pides cambios con
  `@agente`. El agente retoca el mismo PR.
- **Decisiones:** cada plan y cada PR dicen qué ha decidido el agente por su cuenta, para que lo revises.
- **Piloto automático:** tras fusionar una parte, el agente empieza solo la siguiente. Con la etiqueta `auto:off`
  espera a tu `/aprobar`.
- **Reglas del proyecto:** el agente lee `AGENTS.md` (y `.github/copilot-instructions.md`, que remite a él) en
  cada ejecución. Si quieres cambiar cómo trabaja, cámbialo ahí.

## Coherencia (para no programar a lo loco)

- **Constitución** (`docs/constitucion.md`): originalidad, reglas separadas de la presentación,
  reglas con tests, contenido como datos, incremental y simple.
- **Diseño vivo** (`docs/diseño/`): un archivo por sistema del juego con sus reglas, números y criterios.
  El agente lo lee antes de planear y lo actualiza en el mismo PR cuando cambia algo. Si un PR cambia el juego
  sin tocarlo, el panel lo marca con ⚠️.
- **Tests y CI** en cada PR; `develop` siempre jugable.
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

- Solo los comentarios con `@agente` de Noe o de un colaborador del repo (dueño, miembro o colaborador) activan al agente (lo mismo con `/aprobar`, `/estado` y "Nueva issue con IA"). El agente fusiona solo si se lo pides expresamente; lo normal es `/aprobar`.
- Todo PR usa la plantilla, enlaza su issue con `Closes #N` y pasa el CI.
- Nada de nombres, arte ni audio de otros juegos (principio I de la constitución).
- El agente no puede cambiar ajustes del repositorio, secretos, permisos ni protecciones de rama, ni hacer `push --force`
  ni commits directos en `main`/`develop`: está en `AGENTS.md` y además `scripts/agente.sh` le deniega esos comandos
  (`--deny-tool`). Esas denegaciones son una defensa extra, no una garantía: lo que de verdad limita al agente son los
  permisos del token que le das (por eso, pocos permisos y solo en este repo).
- Los PR de forks no los toca el agente.

## Workflows

| Workflow | Qué hace |
|---|---|
| `agente-issue.yml` (*Agente · pedido*) | El agente trabaja en un issue según su modo y fase (reutilizable; también se lanza a mano con Run workflow) |
| `agente.yml` (*Agente*) | `@agente` en un issue (llama al anterior) o en un PR (retoca el PR y contesta en él) |
| `comandos.yml` | `/aprobar` y `/estado` |
| `flujo-fusion.yml` | Tras fusionar: siguiente parte o cerrar el issue |
| `panel-resumen.yml` | Resumen 📋 de cada PR en el panel del issue |
| `arte-fotos.yml` | Fotos del arte del PR en el panel |
| `web-preview.yml` | Versión jugable de cada PR en GitHub Pages |
| `guard.yml` | Comprueba título, issue enlazado y diseño aprobado en los pedidos grandes |
| `ci.yml` | Tests de Godot y nombres de rama |
| `nueva-issue.yml` | Issue redactado por el agente |
| `release-start.yml`, `release-finish.yml` | Releases |

`scripts/agente.sh` es el que ejecuta `copilot` en los tres workflows del agente: lee el prompt de un archivo, guarda
la respuesta final (para el panel o el PR) y la transcripción de la sesión (se sube como artefacto del run,
`transcripcion-…`, 7 días) y borra de ambas cualquier token que se haya colado.

## Configuración inicial con Copilot

Una sola vez (los workflows `issue_comment`, `issues` y `workflow_dispatch` se ejecutan desde la rama por defecto,
`develop`: no funcionan hasta que este cambio esté fusionado en ella).

1. **Suscripción:** hace falta una cuenta con Copilot activo (la tuya, la que ha pagado la suscripción). Si el modelo que
   quieres (por defecto `claude-opus-5.5` en `grande`) no está en tu plan, cambia la variable `AGENTE_MODELO_GRANDE`
   por uno que sí.
2. **Crear el token de Copilot:** entra en <https://github.com/settings/personal-access-tokens/new> (token
   *fine-grained*; los `ghp_` clásicos no valen para Copilot CLI) y rellena:
   - *Resource owner*: tu cuenta (la que paga Copilot). *Repository access*: *Only select repositories* →
     `NoeOrgaGutierrez/aoe4turn-based`.
   - *Account permissions* → **Copilot Requests** (es el único permiso que necesita Copilot).
   - Si vas a usar **un solo token** para todo, añade además en *Repository permissions*: **Contents**, **Issues** y
     **Pull requests** en *Read and write*, y **Actions** en *Read-only*. Así el agente puede hacer `git push`,
     abrir PRs y leer los checks, y los PRs que abra lanzan el CI (con el token por defecto de Actions no lo harían).
   - Caducidad: la que prefieras (apúntate cuándo toca renovarlo).
3. **Guardarlo como secreto:** repositorio → Settings → Secrets and variables → Actions → *New repository secret* →
   nombre **`COPILOT_GITHUB_TOKEN`**, valor el token. Nunca lo pegues en un issue, un PR ni un archivo.
4. **Token para git y `gh` (opcional):** los workflows usan, por este orden, el secreto `AGENTE_GH_TOKEN`, el antiguo
   `CLAUDE_GH_TOKEN` (si lo conservas: ya tiene permisos de repo), el propio `COPILOT_GITHUB_TOKEN` y, por último, el
   token del workflow. Si tu `COPILOT_GITHUB_TOKEN` solo tiene *Copilot Requests*, crea otro token con los permisos de
   repo del paso 2 y guárdalo como `AGENTE_GH_TOKEN` (o deja `CLAUDE_GH_TOKEN`).
5. **Modelos (opcional):** Settings → Secrets and variables → Actions → pestaña *Variables*:
   - `AGENTE_MODELO`: modelo de los pedidos `directo` y `plan` y de los `@agente` en PRs normales. Vacía o sin crear =
     el que elija Copilot CLI.
   - `AGENTE_MODELO_GRANDE`: modelo de `modo:grande` y de *Nueva issue con IA*. Por defecto `claude-opus-5.5`.
   - `AGENTE_OPCIONES`: opciones extra de `copilot` (p. ej. `--effort high`).
6. **Probarlo:** Actions → *Agente · pedido* → *Run workflow* → rama `develop`, el número de un issue de prueba (con
   `modo:directo` y algo pequeño) y "Qué pides" vacío. El run sube la transcripción como artefacto
   (`transcripcion-issue-N`) y el resultado aparece en el panel del issue. Si falla con
   «Falta el secreto COPILOT_GITHUB_TOKEN» o un error de autenticación, revisa los pasos 2 y 3.
7. **Retirar lo de Claude:** cuando todo funcione, borra el secreto `CLAUDE_CODE_OAUTH_TOKEN` (y `CLAUDE_GH_TOKEN` si lo
   has sustituido por `AGENTE_GH_TOKEN`) en Settings → Secrets and variables → Actions.

El agente no puede cambiar estos ajustes ni los secretos: si falta algo, lo ves en el run y lo configuras tú.

**Alternativa nativa de GitHub:** también puedes asignar un issue a **Copilot** (el agente de nube de GitHub, desde
*Assignees* o escribiendo `@copilot` en un issue o PR), que trabaja por su cuenta y abre un PR. Este flujo usa
**Copilot CLI** dentro de Actions porque así conserva el panel del issue, los modos `directo`/`plan`/`grande`, `/aprobar`,
las partes y el piloto automático. Puedes usar los dos, pero no mezcles ambos sobre el mismo issue a la vez (por eso la
palabra de activación es `@agente`, no `@copilot`).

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
- `auto:off`: el agente no empieza solo la siguiente parte
- Área: `area:mapa`, `area:unidades`, `area:economia`, `area:edificios`, `area:combate`, `area:ia`,
  `area:ui`, `area:turnos`, `area:arte`
- Prioridad: `prio:alta`, `prio:media`, `prio:baja`

La configuración remota (etiquetas, tablero) se aplica con `scripts/setup-github.sh`.
