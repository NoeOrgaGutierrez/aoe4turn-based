# Data Model: 014

No cambia el estado de la partida. Entidades de arte:

- **Modelo** (`art/models/<nombre>.py`): `CATEGORY`, `STATES` y `build(ctx)`. Piezas con bisel, materiales (`team*` marca zonas de equipo) y articulaciones.
- **Estilo común** (`art/style.py`): `TILT_DEG=60`, `YAW_DEG=45`, `TILE_W/H` × `TILE_SCALE`, luces, paleta.
- **Entrada de catálogo** (`assets/art/catalog.json`, formato sin cambios): `sheet`, `frame_size`, `frames`, `directions` (1|8), `fps`, `loop`, `anchor`, `mask?`. Clave `categoria/nombre`, conservada.
- **Hoja**: PNG, filas = direcciones (orden `SpriteAnimator.DIRECTIONS`), columnas = fotogramas; `<nombre>_mask.png` opcional.
- **Hoja de muestra**: imagen comparativa aldeano/caballero en la carpeta de la spec (no se carga en el juego).

Reglas: ningún fotograma vacío; salvo `terrain/`, ningún píxel opaco en el borde de su celda; `anchor` dentro del fotograma; las claves existentes no desaparecen (SC-004).
