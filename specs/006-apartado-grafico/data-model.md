# Data Model: Apartado gráfico

No hay entidades nuevas de simulación ni cambios en el guardado. Todo son datos de presentación.

## ArtEntry (`assets/art/catalog.json`)

| Campo | Tipo | Descripción |
|-------|------|-------------|
| key | String | p. ej. `building/house/complete`, `unit/villager/walk`, `resource/tree/stump` |
| sheet | String | ruta del PNG de la hoja |
| mask | String (opc.) | hoja de máscara del color de equipo |
| frame_size | [int, int] | tamaño de fotograma en px |
| frames | int | fotogramas por dirección |
| directions | int | 1 u 8 |
| fps | float | velocidad |
| loop | bool | repetición |
| anchor | [int, int] | punto de anclaje en px (pie de la casilla más baja de la huella) |

## VisualStateRules (`data/visual_states.json`)

- `resource_stages`: por tipo de recurso, umbrales sobre `remaining/amount` → etapa (`full`, `half`, `low`, `depleted`; árbol: `stump`).
- `build_stages`: umbrales de progreso (2–3 etapas) por edificio; por defecto `[0.34, 0.67]`.
- `farm_stages`: `planted`, `growing`, `ready`, `depleted`.
- `turn_animation`: `{normal: 1.5, fast: 0.5, skip: 0.0}` segundos.
- Regla de borde: un valor exactamente en un umbral pertenece siempre a la misma etapa (la de menor progreso / mayor vaciado), de forma determinista.

## Estado visual (solo cliente, no persistente)

- `TurnAnimation`: cola de pasos `{unit_id, path_points, action, effects[], popups[]}`, velocidad (`normal|fast|skip`) y tiempo.
- `OrderMarker`, `FloatingText`, `Effect`: instancias efímeras con duración.
- Preferencia de velocidad: configuración de usuario, no de la partida.

## Relaciones

Estado de `GameSession` (solo lectura) → `VisualState.stage()` → clave de `ArtCatalog` → `SpriteAnimator`. El color de equipo sale de los colores de jugador existentes.
