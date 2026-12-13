# Barreras del flujo

Para no perderse ni saltarse pasos, el repositorio impone el flujo de `docs/WORKFLOW.md` con checks
automáticos. Si algo no cumple, el PR sale en rojo y explica qué falta.

## 1. Check `sdd-guard` (en cada PR a `develop`)

| Regla | Ejemplo de error |
|---|---|
| El título empieza por un tipo: `spec:`, `plan:`, `tasks:`, `implement:`, `fix:`, `docs:`, `ci:`, `chore:` | `El título debe empezar por spec:, plan:...` |
| Solo `implement:` y `fix:` pueden cambiar código del juego (`src/`, `tests/`, `data/`, escenas) | `Un PR 'plan:' no puede cambiar código del juego` |
| Los PR de fase enlazan su issue con `Closes #N` (así salen en "Development" del issue) | `La descripción debe enlazar el issue` |
| El tipo del PR coincide con la fase del issue (`sdd:*`) | `El issue #18 no está en la fase sdd:implement` |
| La fase anterior ya está fusionada en `develop` (spec → plan → tasks → implement) | `Falta specs/002-.../plan.md en develop` |
| Cada PR de fase solo toca los archivos de su fase | `Un PR 'spec:' solo debe cambiar los archivos de su fase` |
| `fix:` enlaza un issue con `type:bug` | `Un PR 'fix:' debe enlazar un issue con la etiqueta type:bug` |

`docs:`, `ci:` y `chore:` no necesitan issue, pero tampoco pueden tocar código del juego.
Los PR de `main`, `release/*` y `hotfix/*` están exentos.

## 2. Piloto automático (al fusionar un PR de fase)

El workflow `sdd-next-step` cambia la etiqueta del issue a la siguiente fase y **lanza a Claude
directamente** con el siguiente paso: spec → plan → tareas → User Story 1 → User Story 2 → …
(lee `tasks.md` para saber qué historia toca; las que dibujan modelos van juntas en un PR y se dibujan a la vez). Claude abre el PR y comenta en el issue un resumen.

Tu único trabajo es **revisar y fusionar** (o pedir cambios con `@claude ...` en el PR). Fusionar es la
validación: nada avanza sin tu merge.

- Para la primera fase (spec) sigue haciendo falta `@claude ejecuta /speckit-specify para este issue`.
- Si Claude termina sin abrir el PR, se reintenta una vez. Si tampoco lo abre, el run sale en rojo y deja
  un aviso en el issue con la forma de relanzarlo.
- Para pausarlo en un issue, ponle la etiqueta `auto:off`: entonces solo se comenta el comando a usar.

## 3. Todo desde el issue

No hace falta abrir los `.md` ni el PR:

- **Resumen en el issue:** cada PR de fase publica en su issue un comentario "📋 Revisión" con el
  contenido completo (spec, plan, tareas o archivos cambiados y cómo probarlo). Se actualiza solo con
  cada cambio del PR.
- **`@claude <cambio>`** en el issue: si hay un PR abierto de la fase actual, Claude corrige ese mismo PR.
- **`/aprobar`** en el issue: fusiona el PR abierto del issue (si el CI está en verde) y arranca la
  siguiente fase. Con varios PR abiertos, `/aprobar N`.
- **`/estado`**: fase actual, PR abierto con sus checks y progreso de tareas.

## 4. Claude respeta la fase

`CLAUDE.md` le indica que compruebe la etiqueta `sdd:*` antes de actuar y que, si se le pide algo de
otra fase, conteste qué falta en lugar de hacerlo.

## 5. GitFlow

- Check `gitflow-branch-name`: cada tipo de rama solo puede ir a su destino.
- `main` y `develop` protegidas: sin force push y con CI obligatorio.

## Hacerlo obligatorio

Para que un PR en rojo **no se pueda fusionar**, añade `sdd-guard` a los checks requeridos de `develop`:
Settings → Branches → regla de `develop` → *Require status checks* → añadir `sdd-guard`
(y `gitflow-branch-name`).
