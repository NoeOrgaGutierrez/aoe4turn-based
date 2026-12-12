# Data Model: 014

No cambia el estado de la partida. Entidades de arte:

- **Modelo** (fuente 3D): externo CC0 en `art/source/quaternius/` (personaje: ropa + cabeza + pelo + animaciones) o propio (`art/models/<nombre>.py` con `CATEGORY`, `STATES` y `build(ctx)`). Los materiales `team*` marcan zonas de equipo.
- **Estilo común** (`art/style.py`): cámara (`TILT_DEG=60`, `YAW_DEG=45`), `TILE_W/H` × `TILE_SCALE`, luces y, nuevos, `PALETTE_COLORS` (20–28), `OUTLINE_COLOR`, `MAX_COLORS=32` y `RENDER_OVERSAMPLE=4`.
- **Conversión** (`art/pixelize.py`): función pura `pixelize(rgba, mask, palette) -> (rgba, mask)` sobre arrays numpy.
- **Entrada de catálogo** (`assets/art/catalog.json`, formato sin cambios): `sheet`, `frame_size`, `frames`, `directions` (1|8), `fps`, `loop`, `anchor`, `mask?`. Clave `categoria/nombre`, conservada.
- **Hoja**: PNG, filas = direcciones (orden `SpriteAnimator.DIRECTIONS`), columnas = fotogramas; `<nombre>_mask.png` opcional.
- **Hoja de muestra**: PNG(s) en `specs/014-arte-estilo-caballero/showcase/` (aldeano sobre el mapa, real y ampliado, a 64×32 y 128×64); no se carga en el juego.

Reglas: ningún fotograma vacío; salvo terreno y huella de edificios, ningún píxel opaco en el borde de su celda; alfa solo 0 o 255 y ≤ 32 colores por personaje; `anchor` dentro del fotograma; las claves existentes no desaparecen (SC-004); todo recurso externo consta en `CREDITS.md`.
