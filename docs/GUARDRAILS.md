# Barreras del flujo

El flujo de `docs/WORKFLOW.md` se apoya en checks automáticos. Si algo no cumple, el PR sale en rojo y
explica qué falta.

## 1. Check `guardia` (en cada PR a `develop`)

| Regla | Ejemplo de error |
|---|---|
| El título empieza por un tipo: `feat:`, `fix:`, `diseño:`, `docs:`, `ci:`, `chore:` | `El título debe empezar por feat:...` |
| `docs:`, `ci:` y `chore:` no cambian código del juego (`art/` y `tools/` son herramientas, no cuentan) (`src/`, `tests/`, `data/`, `assets/`, escenas) | `Un PR 'docs:' no puede cambiar código del juego` |
| `diseño:` solo cambia `docs/` (sin código del juego) y trae la lista `## Partes` | `Un PR 'diseño:' solo cambia docs/` |
| `feat:`, `fix:` y `diseño:` enlazan su issue con `Closes #N` | `La descripción debe enlazar el issue` |
| En un pedido `modo:grande`, el código llega después de fusionar el diseño (`fase:código`) | `su diseño aún no está fusionado` |
| Aviso (no bloquea): cambia `src/` o `data/` sin tocar `docs/diseño/` | ⚠️ también en el panel del issue |

Los PR de `main`, `release/*` y `hotfix/*` están exentos.

## 2. CI (`godot`, obligatorio en `develop` y `main`)

Importa el proyecto, pasa los tests en headless y valida el arte. Check `gitflow-branch-name`: cada tipo de
rama solo puede ir a su destino.

## 3. Panel del issue (un solo comentario)

Todo lo automático va a un único comentario "🧭 Panel del issue" (`scripts/panel_issue.py`) que se edita en el
sitio, sin avisar: qué está pasando, la última respuesta del agente (las anteriores, plegadas), el resumen
"📋 Revisión" de cada PR abierto (con el enlace al navegador cuando ya está publicado), las fotos del arte, el
historial y los comandos. Ni el agente ni los workflows dejan comentarios sueltos en el issue.

**Solo te avisa cuando te toca:** el panel se vuelve a publicar al final del issue (y GitHub te notifica)
cuando tienes que hacer algo: revisar un plan o un diseño, probar un PR en cuanto su prueba en el navegador
está publicada, leer una respuesta del agente, resolver un `/aprobar` que no ha podido fusionar, o tras
`/estado`. Arriba pone **🔔 Te toca:** y qué hacer.

## 4. Piloto automático

Tras fusionar una parte de un pedido grande, *Flujo · tras fusionar* marca la parte como hecha en el issue y
lanza al agente con la siguiente; con la última, cierra el issue. Si el agente termina sin abrir el PR, se
reintenta una vez; si tampoco, el panel te avisa (`/aprobar` lo vuelve a intentar). Con la etiqueta
`auto:off`, en vez de empezar solo, el panel te avisa para que escribas `/aprobar`.

## 5. Qué puede hacer el agente

El agente (GitHub Copilot CLI) puede gestionar el issue y sus PR (descripción, partes, etiquetas, cerrar) cuando lo pide la tarea. Fusionar
lo hace normalmente `/aprobar` o Noe en GitHub; el agente solo fusiona si se le pide expresamente y con los checks en
verde. Los únicos límites fijos son de seguridad (secretos, `push --force`, commits directos en `main`/`develop`,
ajustes del repo): ver `AGENTS.md`. Además, `scripts/agente.sh` le deniega esos comandos (`--deny-tool`) y quita los
tokens de lo que se publica; solo activan al agente el dueño, los miembros y los colaboradores (`@agente`).
