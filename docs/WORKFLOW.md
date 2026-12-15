# Flujo de trabajo: SDD + GitFlow + GitHub

Guía de referencia para saber qué hacer en cada momento. **Noe decide y fusiona; Claude escribe.**
Con el piloto automático (ver `docs/GUARDRAILS.md`), tras la spec cada fase arranca sola al fusionar la anterior.
Cada fase de cada funcionalidad es un PR pequeño hacia `develop`.

## Resumen rápido

| Fase | Etiqueta del issue | Qué comentas | Qué entrega Claude | Qué haces tú |
|---|---|---|---|---|
| 0. Idea | `sdd:spec` | Actions → *Nueva issue con IA* (o la plantilla *Feature (SDD)*) | Issue redactado y etiquetado | Describir qué quieres como jugador |
| 1. Spec | `sdd:spec` | `@claude ejecuta /speckit-specify para este issue` | PR con `spec.md` | Clarificar y fusionar |
| 2. Plan | `sdd:plan` | Nada: se lanza solo al fusionar la spec | PR con `plan.md` | Revisar y fusionar |
| 3. Tareas | `sdd:tasks` | Nada: se lanza solo al fusionar el plan | PR con `tasks.md` | Revisar y fusionar |
| 4. Implementación | `sdd:implement` | Nada: cada historia se lanza sola al fusionar la anterior | PR con código y tests | Probar en Godot y fusionar |
| 5. Release | — | Nada: se abre sola al cerrar el último issue del milestone | PR `release/x.y.z` → `main` | Fusionar |

## Paso a paso

### 0. Idea → Issue

**Lo más cómodo: que lo redacte Claude.** En GitHub ve a Actions → *Nueva issue con IA* → *Run workflow*,
escribe la idea como te salga y elige tipo (feature, bug, tarea, docs o "que decida Claude"), área,
prioridad, si lleva arte y la versión (opcional). Claude lee el repo y crea el issue con las secciones de la
plantilla de su tipo (en una feature: criterios de aceptación, historias, alcance y preguntas abiertas) y las
etiquetas `type:*`, `sdd:spec` (solo features), `area:*` y `prio:*`. El issue nace con su panel (ver abajo) y el comando
para el siguiente paso. Revísalo, edítalo si hace falta y sigue con el paso 1. Sirve igual para los bugs.

A mano:

1. Abre un issue con la plantilla **Feature (SDD)**; pone las etiquetas `type:feature` y `sdd:spec`.
2. Describe la funcionalidad desde el punto de vista del jugador, sin detalles técnicos.
3. Añade una etiqueta de área (`area:*`) y de prioridad (`prio:*`).

### 1. Spec (el QUÉ)

1. En el issue comenta: `@claude ejecuta /speckit-specify para este issue`.
2. Claude crea la rama `feature/NNN-nombre`, escribe `specs/NNN-nombre/spec.md` y abre un PR.
3. En el PR comenta: `@claude ejecuta /speckit-clarify. Hazme como máximo 5 preguntas con opciones y tu
   recomendación; el resto resuélvelo con valores por defecto razonables y anótalos en la spec.`
4. Responde: `@claude Q1: A, Q2: B, Q3: personalizado - ...`.
5. Repite comentarios (`@claude cambia X`) hasta que la spec te convenza y **fusiona el PR**.

### 2. Plan (el CÓMO)

1. Cambia la etiqueta del issue a `sdd:plan`.
2. Comenta: `@claude ejecuta /speckit-plan para specs/NNN-nombre`.
3. Claude abre un PR con `plan.md` (arquitectura, escenas, modelo de datos, comprobación de la
   constitución) y documentos de apoyo (`research.md`, `data-model.md`...).
4. Pide cambios con `@claude ...` y **fusiona** cuando esté bien.

### 3. Tareas

1. Cambia la etiqueta a `sdd:tasks`.
2. Comenta: `@claude ejecuta /speckit-tasks y luego /speckit-analyze`.
3. Claude abre un PR con `tasks.md`: tareas numeradas (T001, T002...) agrupadas por historia de usuario,
   y un informe de coherencia entre spec, plan y tareas.
4. Revisa que el orden y el tamaño te encajen y **fusiona**.

### 4. Implementación (una historia cada vez)

1. Cambia la etiqueta a `sdd:implement`.
2. Comenta: `@claude implementa solo la User Story 1 de specs/NNN-nombre con sus tests`.
3. Claude abre un PR con código y tests; el CI tiene que pasar.
4. Pruébalo en tu máquina:
   ```bash
   cd ~/projects/aoe4turn-based
   git fetch
   git checkout feature/NNN-nombre-us1   # la rama del PR
   godot --headless --import             # regenera la caché de clases (.godot/)
   godot                                 # ejecuta el juego
   ```
   Si salen errores `Could not find type "..."`, es que falta el paso `--import`: la carpeta `.godot/`
   no se versiona y hay que regenerarla al cambiar de rama.
5. Comenta lo que no te guste (`@claude ...`) y **fusiona** cuando esté bien.
6. Repite con la User Story 2, 3...
7. El último PR de la funcionalidad incluye `Closes #N` para cerrar el issue.

### 5. Release (automática, por milestone)

Cada versión es un **milestone** cuyo título empieza por el número (`0.2 Economía` → `0.2.0`).

1. Cuando se cierra el **último issue abierto** de un milestone, el workflow *Release · iniciar*
   crea `release/X.Y.0` desde `develop`, añade al `CHANGELOG.md` las notas generadas con los PRs
   incluidos, abre el PR `release/X.Y.0` → `main`, lanza el CI y cierra el milestone.
2. Tú revisas el PR (puedes editar el CHANGELOG en la propia rama) y **lo fusionas**.
3. El workflow *Release · publicar* crea la etiqueta `vX.Y.0` y la Release de GitHub, y abre un PR
   `main` → `develop` con auto-merge que se fusiona solo al pasar el CI.
4. `main` siempre contiene la última versión estable.

Para una release fuera de milestone: Actions → *Release · iniciar* → *Run workflow* con la versión.
Los hotfix (`hotfix/X.Y.Z` → `main`) se publican igual al fusionarse.

## Bugs

1. Abre un issue con Actions → *Nueva issue con IA* (tipo `bug`) o con la plantilla **Bug** (pasos para
   reproducir y qué debería pasar).
2. Comenta: `@claude arréglalo`.
3. Claude crea una rama `bugfix/...` y abre un PR a `develop`. Si el bug contradice la spec, se corrige el
   código; si la spec estaba mal, se actualiza primero la spec.
4. Revisas y fusionas. Un bug urgente en una versión publicada va por `hotfix/*` → `main`.

## Reglas fijas

- Solo los comentarios de Noe con `@claude` activan a Claude. **Claude nunca fusiona.**
- Un PR por fase: siempre se revisa algo pequeño.
- No se implementa nada sin spec, plan y tareas fusionados.
- Si cambias de opinión sobre algo ya fusionado, se abre un PR nuevo que actualiza primero la spec.
- Todo PR usa la plantilla, enlaza su spec e issue y pasa el CI.
- Nada de nombres, arte ni audio de otros juegos (principio I de la constitución).

## Qué va por GitHub y qué por el chat del proyecto

| GitHub (`@claude`) | Chat del proyecto con Claude |
|---|---|
| Specs, clarificaciones, planes, tareas | Problemas del entorno (WSL, Godot, herramientas) |
| Implementación y bugs | Hotfixes y releases fuera de milestone |
| Cambios pedidos en revisiones de PR | Configuración del repo (etiquetas, protección, Actions) |
| | Cuando la Action de Claude falla |

## Herramientas

| Herramienta | Uso |
|---|---|
| Godot 4.7 + GDScript | Motor del juego |
| Spec Kit (`specify`) | Spec-Driven Development: constitución, specs, planes y tareas |
| git-flow (AVH) | Ramas `main`, `develop`, `feature/*`, `bugfix/*`, `release/*`, `hotfix/*` |
| GitHub Issues + Projects | Backlog y tablero |
| GitHub Actions | CI (Godot y nombres de rama) y Claude (`.github/workflows/claude.yml`, reglas en `CLAUDE.md`) |

## Estructura del repositorio

```
.specify/          Plantillas, scripts y constitución de Spec Kit
  memory/constitution.md   Principios del proyecto (no negociables)
specs/NNN-nombre/  Una carpeta por funcionalidad
  spec.md          QUÉ y POR QUÉ (sin tecnología)
  plan.md          CÓMO (arquitectura, escenas, datos)
  tasks.md         Lista de tareas ejecutables
.github/           Plantillas de issues/PR y workflows
docs/              Documentación general (este archivo)
CLAUDE.md          Reglas que sigue Claude en GitHub
```

## Ramas (GitFlow)

| Rama | Sale de | Vuelve a | Para qué |
|---|---|---|---|
| `main` | — | — | Versiones publicadas (etiquetas `vX.Y.Z`) |
| `develop` | — | — | Integración; siempre jugable |
| `feature/*` | `develop` | `develop` | Specs, planes, tareas e implementación |
| `bugfix/*` | `develop` | `develop` | Bugs en desarrollo |
| `ci/*`, `chore/*`, `docs/*` | `develop` | `develop` | Mantenimiento (PR `ci:`, `chore:`, `docs:`; sin fase SDD) |
| `release/*` | `develop` | `main` + `develop` | Preparar una versión |
| `hotfix/*` | `main` | `main` + `develop` | Bugs urgentes en una versión publicada |

## Etiquetas

- Tipo: `type:feature`, `type:bug`, `type:task`, `type:docs`
- Fase SDD: `sdd:spec`, `sdd:plan`, `sdd:tasks`, `sdd:implement`
- Área: `area:mapa`, `area:unidades`, `area:economia`, `area:edificios`, `area:combate`, `area:ia`,
  `area:ui`, `area:turnos`
- Prioridad: `prio:alta`, `prio:media`, `prio:baja`

La configuración remota (etiquetas, tablero, protección de ramas) se aplica con `scripts/setup-github.sh`.
