# Data Model: Escenario inicial y recolección básica

Todas las entidades viven en `src/sim/` (`RefCounted`) y implementan `to_dict()` / `from_dict()`.

## GameState (Partida)
- `turn: int` (empieza en 1), `seed: int`, `map: GameMap`, `player: Player`, `next_id: int`.

## GameMap
- `width`, `height: int` (64×64). `terrain: PackedInt32Array` (0 = hierba transitable, 1 = agua no transitable).
- Ocupación derivada: recursos, edificios y unidades. Casilla transitable = terreno transitable y sin recurso ni edificio.

## ResourceNode
- `id`, `type` (`food|wood|gold|stone`), `pos: Vector2i`, `remaining: int`. Se elimina al llegar a 0 (FR-013).

## Player
- `stocks: {food, wood, gold, stone}` (200 iniciales), `unit_ids`, `building_ids`.

## Building (centro urbano)
- `id`, `kind`, `origin: Vector2i`, `size: Vector2i` (3×3). Punto de depósito desde cualquier casilla adyacente.

## Unit (Aldeano)
- `id`, `kind`, `pos`, `order: Order`, `path: Array[Vector2i]`, `carry_type`, `carry_amount`.
- Parámetros desde datos: `move_per_turn` (4), `carry_capacity` (10), `gather_rate` por tipo (5).
- Estado interno: `MOVING_TO_TARGET`, `GATHERING`, `RETURNING`, `DEPOSITING`, `IDLE`.

## Order
- `type` (`move|gather`), `target_pos`, `target_resource_id`, `status` (`pending|in_progress|completed|cancelled`).

## Reglas de validación y transiciones
- Dos unidades nunca comparten casilla al terminar el turno (FR-014).
- Extracción por turno = min(tasa, hueco de carga, restante).
- Una unidad lleva un solo tipo de recurso; cambiar de tipo con carga parcial → depositar primero.
- Recurso agotado → siguiente del mismo tipo más cercano (empate: menor y, luego x); si no hay, depositar y `IDLE`.
- Sin ruta → orden `cancelled`, unidad `IDLE`.
- Las reservas solo cambian al depositar (FR-012).
