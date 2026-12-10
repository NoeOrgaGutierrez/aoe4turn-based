# Data Model: Producir aldeanos en el centro urbano

Amplía el modelo de `specs/001-escenario-inicial/data-model.md`. Solo se describen los cambios.

## Datos de contenido (JSON)

### `data/units.json` → `villager` (campos nuevos)

| Campo | Tipo | Valor | Validación |
|-------|------|-------|------------|
| `cost` | `Dictionary` tipo-recurso → `int` | `{"food": 50}` | claves ∈ `GameData.RESOURCE_TYPES`, valores > 0, no vacío |
| `train_turns` | `int` | `2` | > 0 |

### `data/buildings.json` → `town_center` (campos nuevos)

| Campo | Tipo | Valor | Validación |
|-------|------|-------|------------|
| `produces` | `Array[String]` | `["villager"]` | cada elemento existe en `units.json` |
| `queue_capacity` | `int` | `5` | > 0 |

### `GameData` (accesores nuevos)

`unit_cost(kind) -> Dictionary`, `train_turns(kind) -> int`, `queue_capacity(building_kind) -> int`,
`can_produce(building_kind, unit_kind) -> bool`.

## Entidades de estado

### Building (campos nuevos)

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `queue` | `Array[Dictionary]` | Cola ordenada; el elemento 0 es el que se está produciendo. Vacía por defecto. |
| `rally` | `Dictionary` | Punto de reunión; `{}` si no hay. |

**Encargo** (elemento de `queue`):

| Clave | Tipo | Descripción |
|-------|------|-------------|
| `unit_kind` | `String` | Tipo de unidad (`"villager"`). |
| `cost` | `Dictionary` | Coste realmente pagado (copia); base del reembolso. |
| `remaining` | `int` | Resoluciones de turno que faltan; empieza en `train_turns`. Solo decrece el elemento 0. |

**Punto de reunión** (`rally`):

| Clave | Tipo | Descripción |
|-------|------|-------------|
| `pos` | `[int, int]` | Casilla fijada, o casilla del recurso. |
| `resource_id` | `int` | Id del recurso, o `-1` si es una casilla. |
| `resource_type` | `String` | Tipo del recurso (`""` si es casilla); permite buscar el más cercano si se agota. |

### Serialización

`Building.to_dict()` añade `"queue": [{"unit_kind", "cost", "remaining"}…]` y `"rally": {…}`;
`from_dict` los lee con valores por defecto (`[]`, `{}`) para aceptar partidas guardadas de 001.

## Reglas y validaciones

| Regla | Origen |
|-------|--------|
| Encargar exige: partida no en resolución, `can_produce`, `queue.size() < queue_capacity`, `stocks[t] >= cost[t]` para todo `t`. | FR-003, FR-004 |
| Al encargar: `stocks[t] -= cost[t]`; se añade `{unit_kind, cost, remaining = train_turns}` al final. | FR-003 |
| Cancelar (índice válido, no en resolución): se quita el encargo y `stocks[t] += cost[t]`. | FR-005, SC-002 |
| Resolución: si `queue` no está vacía y `queue[0].remaining > 0` → `remaining -= 1`. Si `queue[0].remaining == 0` → intentar aparición. | FR-006, FR-008 |
| Aparición: casilla caminable, libre y adyacente al edificio; elección determinista (ver `research.md`). Sin casilla → no se saca el encargo ni se pierde progreso. | FR-007, FR-008, FR-014 |
| Al aparecer: nuevo `Unit.create(state.new_id(), kind, cell, data)`, se saca el encargo de la cola y se asigna la orden derivada de `rally`. | FR-010 |
| Fijar `rally`: sobre recurso → `{pos, resource_id, resource_type}`; sobre casilla no transitable → se redirige con `Pathfinder.nearest_free` (empate y→x). | FR-009, spec 001 |

## Transiciones del encargo

```text
(encargado) ──resolución──▶ remaining-1 … ──remaining==0 + casilla libre──▶ (aparece, sale de la cola)
     │                                   └──remaining==0 sin casilla──▶ (espera, reintenta)
     └──cancelar──▶ (reembolso íntegro, sale de la cola)
```

## Eventos nuevos (para animar la UI)

| Evento | Campos | Cuándo |
|--------|--------|--------|
| `spawned` | `unit_id`, `building_id`, `pos` | aparece un aldeano |
