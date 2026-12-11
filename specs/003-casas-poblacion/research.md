# Research: Casas y límite de población

Sin `NEEDS CLARIFICATION` pendientes: los valores por defecto están en la sección Clarifications de la spec (a confirmar por Noe).

## 1. Representación de la obra
- **Decisión**: la casa es un `Building` (`kind: "house"`) con `progress`, `effort` y `complete`. Una obra es una casa con `complete == false`.
- **Razón**: ya ocupa casillas (`GameMap.rebuild_occupancy`), se serializa y tiene `adjacent_cells()`; cumple "la obra ocupa las 4 casillas desde que se ordena" sin código extra (principio V).
- **Alternativas**: clase `Construction` separada (duplica ocupación y serialización); convertir obra→edificio al terminar (más transiciones y ids nuevos).

## 2. Población
- **Decisión**: función pura `Population.current(state)` = unidades vivas + longitud de todas las colas; `Population.maximum(state, data)` = min(tope, suma de `population` de edificios con `complete`). No se guarda en el estado.
- **Razón**: sin estado duplicado no hay desincronización al cancelar o cargar partida (FR-013). El hueco se reserva al encargar porque la cola ya cuenta.
- **Alternativas**: contador persistido (riesgo de desajuste); contar en el resolutor (la UI no podría leerlo).

## 3. Bloqueo de producción
- **Decisión**: `Building.can_queue` devuelve el motivo `population_cap` cuando `current >= maximum`, antes de comprobar recursos y sin descontarlos (SC-002). El paso de producción del resolutor no cambia: lo ya encolado conserva su hueco.
- **Alternativas**: bloquear en el resolutor (los recursos ya estarían pagados).

## 4. Orden `build` y avance de progreso
- **Decisión**: `Order.TYPE_BUILD` con `target_building_id`. Cada aldeano con orden build camina (`_walk`) a una casilla adyacente a la huella. Después de mover a todos, `_build` suma 1 por cada aldeano adyacente con orden activa sobre esa obra (por id ascendente, hasta `max_builders`). Al llegar a `effort` se marca `complete`, las órdenes build de esa obra pasan a `completed` y los aldeanos quedan inactivos. Un aldeano que llega y queda adyacente aporta en ese mismo turno (igual que recolectar). `_build` va antes de `_produce`; la población máxima nueva se usa desde el turno siguiente, porque las órdenes no se aceptan durante la resolución.
- **Razón**: da ⌈E/N⌉ turnos exactos (SC-003) y respeta el orden por id (FR-014).
- **Alternativas**: contar al asignar (no refleja aldeanos aún en camino); aportar solo desde el turno siguiente a llegar (alarga el tiempo sin que la spec lo pida).

## 5. Colocación y huella 2×2
- **Decisión**: la casilla pulsada es la esquina superior izquierda (`origin`). Válida si las 4 casillas están en el mapa, son transitables (`GameMap.is_walkable` ya excluye recursos y edificios), sin unidad encima, y el aldeano tiene ruta a una casilla adyacente. Motivos de rechazo: `out_of_bounds`, `blocked`, `unit_in_the_way`, `unreachable`, `no_resources`, `resolving`.
- **Razón**: las órdenes se aplican de inmediato en `GameSession`, así que dos obras solapadas se resuelven por orden de emisión y la segunda se rechaza sin gastar madera (caso límite de la spec).
- **Alternativas**: reservar casillas hasta resolver (innecesario).

## 6. Cancelación y reembolso
- **Decisión**: `cancel_construction(id)` solo sobre obras (`complete == false`). Con `progress == 0` reembolsa el coste de datos; con progreso no reembolsa. En ambos casos borra el edificio, libera las casillas y pone `cancelled` en las órdenes build asociadas.
- **Razón**: coste constante en datos; no hace falta guardar lo pagado (YAGNI).
- **Alternativa**: guardar `paid` en la obra (más robusto ante cambios de datos entre guardado y carga; descartado por ahora).

## 7. Tope absoluto y UI
- **Decisión**: `population_cap` (200) en `game_config.json`. HUD muestra `actual/máximo`; el botón del centro urbano se desactiva con el texto de la spec. Construir por encima del tope está permitido, con aviso en la UI.

## 8. Pregunta abierta para Noe
- El escenario inicial tiene 6 aldeanos (`initial_villagers`) y la población máxima inicial es 5: la Assumption de la spec exige que el inicial no supere el máximo. **Propuesta**: bajar `initial_villagers` a 3 (coherente con el ejemplo "3/5" de la spec) o subir la población base. Se decide en este plan: `initial_villagers = 3`, ajustable como dato; los tests que asumen 6 se actualizan en implementación.
