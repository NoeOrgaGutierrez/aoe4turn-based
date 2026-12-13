# Modelo de datos: Fases de obra propias de cada edificio

No hay datos de juego nuevos (FR-007). Solo cambia el contenido de hojas existentes.

## Hoja de edificio (`building/<kind>`)
- Una fila de **4 celdas** de `frame_size` fijo: 0 solar · 1 media obra · 2 obra avanzada · 3 terminado.
- Máscara de equipo `building/<kind>_mask` con las mismas 4 celdas.
- Catálogo: `sheet`, `mask`, `frame_size`, `anchor`, `frames`=4, `fps`, `loop`; sin cambios.

| kind | frame_size | anchor | Celdas que cambian |
|---|---|---|---|
| house | 128×160 | 64,128 | 1, 2 |
| lumber_camp | 128×160 | 64,128 | 1, 2 |
| mining_camp | 128×160 | 64,128 | 1, 2, 3 (+ `_anim`, `ui/mining_camp`, `ui/portrait_mining_camp`) |
| mill | 128×160 | 64,128 | 1, 2 |
| town_center | 192×192 | 96,144 | 1, 2 |

## Invariantes
- La celda 0 y, salvo `mining_camp`, la 3, `_anim`, icono y retrato son idénticos píxel a píxel.
- Ningún píxel opaco fuera de la celda (huella y anclaje no cambian).
- Cada fase 2 tiene estructura completa, sin piezas flotantes (revisión visual).

## Transición
solar (0) → media obra (1) → obra avanzada (2) → terminado (3), según `build_stage` de `visual_state.gd` (sin cambios).
