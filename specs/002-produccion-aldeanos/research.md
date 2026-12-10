# Research: Producir aldeanos en el centro urbano

Sin `NEEDS CLARIFICATION` pendientes: los valores por defecto de la spec (sección *Clarifications*) se
adoptan tal cual. Aquí se fijan las decisiones técnicas.

## Dónde vive la cola

- **Decisión**: la cola (`queue`) y el punto de reunión (`rally`) son campos de `Building`.
- **Razón**: son estado del edificio; así se serializan con `Building.to_dict()` sin tocar `GameState`
  (FR-012) y se generaliza a otros edificios productores sin código nuevo.
- **Alternativas**: clase `ProductionQueue` aparte (más archivos sin ganancia, YAGNI); cola en `GameState` (desacopla del edificio y complica el guardado).

## Representación del encargo

- **Decisión**: cada encargo es un `Dictionary` `{unit_kind: String, cost: Dictionary, remaining: int}`; `queue` es un `Array` ordenado.
- **Razón**: serializable directamente; el reembolso usa el coste pagado (no el actual de los datos), así un cambio de equilibrio no descuadra reservas (SC-002).
- **Alternativas**: clase `Order`-like `QueueItem` (innecesaria hoy).

## Momento de avance y aparición

- **Decisión**: `TurnResolver.resolve` ejecuta `_produce` **después** de procesar todas las unidades y **antes** de `turn += 1`. Solo se decrementa `remaining` del primer encargo (`remaining = max(remaining-1, 0)`); cuando llega a 0 se intenta la aparición en esa misma resolución.
- **Razón**: cumple la spec: encargado en el turno N con T=2, aparece al resolverse N+1 (2 resoluciones). Al aparecer después de mover, la casilla se decide con el estado final del movimiento (FR-014), y el nacido no se procesa hasta el turno siguiente (FR-013).
- **Consecuencia**: si `remaining` ya es 0 pero no hay casilla libre, en la siguiente resolución se reintenta sin perder progreso (FR-008).
- **Alternativas**: producir antes de mover (el nacido actuaría en su turno de nacimiento; contradice la spec).

## Casilla de aparición determinista

- **Decisión**: candidatas = `Building.adjacent_cells()` que cumplan `map.is_walkable(p)` y no estén en `occupied`. Se elige la de menor distancia Chebyshev al punto de reunión (si es un recurso, a su casilla); sin punto de reunión, la de menor y y luego menor x. Empate: menor y, luego menor x.
- **Razón**: determinista sin azar y reutiliza `adjacent_cells()` de 001. La distancia Chebyshev es coherente con el movimiento en 8 direcciones.
- **Alternativas**: usar `Pathfinder.nearest_free` (puede devolver casillas no adyacentes al edificio).

## Orden inicial del nacido

- **Decisión**: al aparecer se crea el `Order` con las mismas clases de 001: si `rally` apunta a un recurso existente → `TYPE_GATHER` (`target_resource_id`, `target_pos`, `resource_type`); si el recurso ya no existe, se usa el del mismo tipo más cercano al `target_pos` guardado con la lógica de `_next_resource`, y si no hay ninguno, sin orden; si `rally` es una casilla → `TYPE_MOVE` hacia `nearest_free` de esa casilla; sin `rally` → sin orden (inactivo).
- **Razón**: reutiliza el resolutor existente (ya reencamina al agotarse un recurso) y no duplica reglas.
- **Para ello**: `rally` guarda `{pos, resource_id, resource_type}`; `resource_id = -1` si es casilla. Se extrae/expone `_next_resource` para poder reutilizarlo con un `Order` temporal.

## Pago, reembolso y validación

- **Decisión**: la validación vive en `GameSession` (puerta de entrada) pero las reglas en funciones estáticas de sim (`Building.can_queue(state, data, kind)`/`queue_unit`/`cancel`), de modo que los tests no necesitan la sesión. Rechazos: partida en resolución, tipo no producible, cola llena, reservas insuficientes (todas las claves de `cost`).
- **Razón**: principio II (reglas sin UI) y III (testeables en headless).
- **Cancelación**: se elimina por índice y se devuelve `cost` íntegro a `state.stocks`. Si era el primero, el siguiente empieza con su propio `remaining` completo (ya lo tiene al encolarse).

## Datos

- **Decisión**: `units.json` → `villager.cost = {"food": 50}`, `villager.train_turns = 2`; `buildings.json` → `town_center.produces = ["villager"]`, `town_center.queue_capacity = 5`. `GameData` valida: coste con tipos de recurso conocidos y cantidades > 0, `train_turns` > 0, `queue_capacity` > 0, `produces` ⊆ unidades.
- **Razón**: principio IV; cumple FR-011.

## UI

- **Decisión**: el panel (`building_panel`) es un `Control` que escucha `state_changed` y se redibuja: botón "Aldeano — 50 comida" (desactivado con comida < coste, cola llena o `is_resolving`, mostrando el motivo), lista de la cola con turnos restantes y botón de cancelar por elemento. `SelectionController` pasa a admitir la selección de un edificio (mutuamente excluyente con la de unidades); clic derecho con el edificio seleccionado → `set_rally_point`. `IsoMapView` dibuja el resaltado y el marcador del punto de reunión solo mientras esté seleccionado.
- **Razón**: la UI solo lee estado y envía órdenes (principio II).
- **Alternativas**: atajos de teclado para encargar (fuera de alcance; el criterio de aceptación pide botón).

## Tests (framework)

- **Decisión**: se mantiene el runner propio de 001; sin addons.
- **Razón**: ya cumple CI headless; cambiarlo no aporta a esta feature.
