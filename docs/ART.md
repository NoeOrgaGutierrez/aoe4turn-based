# Arte del juego

Todo el arte es propio y se genera por código, sin recursos de otros juegos (constitución,
principio I). Los PNG viven en `assets/art/` y se versionan; `assets/art/catalog.json` los describe.

> **Estado actual:** el arte que usa el juego es 2D y lo generan los scripts de Godot
> `art/gen_us*.gd`. Los scripts de Blender (`art/models/`) se ejecutan y son reproducibles, pero su
> resultado todavía no es válido (piezas recortadas o ausentes). **No ejecutes `art/build_art.sh`
> para subir sus cambios**: sustituiría el arte bueno. Se rehace en la feature 014 (#85).

## Regenerar

```bash
art/build_art.sh            # todos los modelos de art/models/
art/build_art.sh villager   # solo uno
art/check_repro.sh          # genera dos veces y compara los hashes de todos los PNG
```

Sin red. Si la versión de Blender no coincide con `art/BLENDER_VERSION`, el script falla.
## Reproducibilidad

El render usa semilla, cámara y luz fijas (`art/common.py`). `art/check_repro.sh` ejecuta
`art/build_art.sh` dos veces y compara el `sha256` de cada PNG; si algo difiere, falla y
muestra la diferencia.

## Añadir un modelo

1. **Script**: crea `art/models/<nombre>.py` con `CATEGORY` (carpeta de `assets/art/`),
   `STATES` (estados: fotogramas, fps, bucle) y `build(ctx)`. Usa `common.render_sheet`,
   `render_grid` (filas = direcciones) o `render_strip` (etapas) y un fotograma de 64 px de
   ancho de casilla; sigue `art/models/ui_world.py` o `effects.py` como ejemplo.
2. **Estados**: cada estado (reposo, caminar, trabajar, etapas de un recurso…) es una hoja o
   una columna; define el ancla del suelo con `anchor`. Para color de equipo, `team_mask=True`.
3. **Catálogo**: `art/build_art.sh <nombre>` escribe la entrada en `assets/art/catalog.json`
   (clave `categoría/nombre`, ordenada para que la salida sea estable). Abre el proyecto con
   `godot --headless --import` para importar los PNG.
4. **Uso en `src/ui`**: pide el recurso con `ArtCatalog` (`art.has_entry(clave)`,
   `art.get_texture(clave)`) y dibuja con `_draw_frame` en `iso_map_view.gd`. Si la entrada no
   existe, deja un dibujo procedural de reserva (así el juego arranca sin la hoja).
5. **Test de integridad**: `tests/test_art_catalog.gd` comprueba que cada entrada del catálogo
   es válida y que existen sus PNG; añade ahí el caso de tu modelo si tiene reglas propias
   (huella de edificio, etapas, etc.).
6. Ejecuta `godot --headless --import` y `godot --headless --script tests/run_tests.gd`.

## Efectos (FR-029)

`art/models/effects.py` define las hojas de polvo, astillas y chispas (categoría `effect`).
Mientras no estén generadas, `src/ui/art/world_effects.gd` dibuja una versión procedural
equivalente. En web (`OS.has_feature("web")`) se usa la mitad de partículas.

## Créditos

Registra en `CREDITS.md` cualquier recurso externo con autor, fuente y licencia.
