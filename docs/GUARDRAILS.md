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
(lee `tasks.md` para saber qué historia toca; las que dibujan modelos van juntas en un PR y se dibujan a la vez). Claude abre el PR y su resumen aparece en el panel del issue.

Tu único trabajo es **revisar y fusionar** (o pedir cambios con `@claude ...` en el PR). Fusionar es la
validación: nada avanza sin tu merge.

- Para la primera fase (spec) sigue haciendo falta `@claude ejecuta /speckit-specify para este issue`.
- Si Claude termina sin abrir el PR, se reintenta una vez. Si tampoco lo abre, el run sale en rojo y el
  panel del issue te avisa con la forma de relanzarlo.
- Para pausarlo en un issue, ponle la etiqueta `auto:off`: entonces el panel te avisa con el comando a usar.

## 3. Todo desde el issue

No hace falta abrir los `.md` ni el PR:

- **Panel del issue (un solo comentario):** todo lo automático va a un único comentario "🧭 Panel del
  issue" (`scripts/panel_issue.py`) que se edita en el sitio, sin avisar: qué está pasando ahora, la
  última respuesta de Claude (las anteriores, plegadas), el resumen "📋 Revisión" de cada PR abierto
  (spec, plan, tareas o archivos cambiados y cómo probarlo, con el enlace al navegador cuando ya está
  publicado), las fotos del arte, el historial de fusiones y los comandos. Ni Claude ni los workflows
  dejan comentarios sueltos en el issue.
- **Solo te avisa cuando te toca:** el panel se borra y se vuelve a publicar al final del issue (y GitHub
  te notifica) cuando tienes que hacer algo: revisar un PR de spec, plan o tareas en cuanto Claude
  termina; probar un PR de código en cuanto su prueba en el navegador está publicada; leer una respuesta
  de Claude; resolver un `/aprobar` que no ha podido fusionar; o tras `/estado`. Arriba del todo pone
  **🔔 Te toca:** y qué hacer.
- **`@claude <cambio>`** en el issue: si hay un PR abierto de la fase actual, Claude corrige ese mismo PR.
- **`/aprobar`** en el issue: fusiona el PR abierto del issue (si el CI está en verde) y arranca la
  siguiente fase. Con varios PR abiertos, `/aprobar N`.
- **`/estado`**: trae el panel al final con la fase actual, el PR abierto con sus checks y el progreso de tareas.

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
