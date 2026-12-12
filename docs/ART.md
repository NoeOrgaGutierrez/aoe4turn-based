# Arte del juego

Todo el arte es propio y se genera por código con **Blender** (versión fijada en
`art/BLENDER_VERSION`), sin recursos de Age of Empires ni de otros juegos comerciales
(constitución, principio I). Los PNG resultantes viven en `assets/art/` y se versionan; el
catálogo `assets/art/catalog.json` los describe. Algunas hojas (iconos y paneles de la
interfaz) se generan sin Blender con `art/gen_us*.gd`.

## Regenerar

```bash
art/build_art.sh            # todos los modelos de art/models/
art/build_art.sh villager   # solo uno
art/check_repro.sh          # genera dos veces y compara los hashes de todos los PNG
```

Sin red. Si la versión de Blender no coincide con `art/BLENDER_VERSION`, el script falla.
En GitHub: Actions → **Arte · regenerar** (`workflow_dispatch`) instala Blender, ejecuta
`art/check_repro.sh` y abre un PR `chore:` con los cambios de `assets/art/`.

> Pendiente: el borrador del workflow está en `art/art-regenerate.yml.pendiente` y hay que
> moverlo a `.github/workflows/art-regenerate.yml` (el bot no puede crear workflows).

## Reproducibilidad

El render usa semilla, cámara y luz fijas (`art/common.py`). `art/check_repro.sh` ejecuta
`art/build_art.sh` dos veces y compara el `sha256` de cada PNG; si algo difiere, falla y
muestra la diferencia. El workflow lo ejecuta antes de abrir el PR.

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
