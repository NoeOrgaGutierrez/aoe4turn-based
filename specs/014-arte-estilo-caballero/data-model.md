# Data Model: 014

No cambia el estado de la partida. Entidades de arte:

- **Guía**: escena de `art/ia/iso.py` (caras de colores sobre magenta, a `SCALE = 8`×) o tira de poses de Blender. El azul marca la zona de equipo.
- **Imagen de la IA** (`--raw`): PNG grande por etapa o tira de animación; fuera del repositorio. Si existe, no se repite.
- **Sprite**: par `(rgba, máscara)` de `art/ia/pixel.py`, con alfa 0 o 255 y paleta limitada.
- **Entrada de catálogo** (`assets/art/catalog.json`, formato sin cambios): `sheet`, `frame_size`, `frames`, `directions` (1|8), `fps`, `loop`, `anchor`, `mask?`. Clave `categoria/nombre`, conservada.
- **Hoja**: PNG, filas = direcciones (orden `SpriteAnimator.DIRECTIONS`), columnas = fotogramas; `<nombre>_mask.png` opcional.
- **Muestra**: imágenes en `specs/014-arte-estilo-caballero/showcase/`; no se cargan en el juego.

Reglas: ningún fotograma vacío; salvo terreno y huella de edificios, ningún píxel opaco en el borde de su celda; alfa solo 0 o 255 y ≤ 32 colores por personaje; `anchor` dentro del fotograma; las claves existentes no desaparecen (SC-004); todo recurso externo consta en `CREDITS.md`.
