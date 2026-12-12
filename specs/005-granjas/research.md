# Investigación: Granjas

## R1. Dónde modelar la granja

- **Decisión**: `Building` con campos de datos nuevos (`place_near`, `food_rate`, `workers`), sin subclase.
- **Razón**: 004 ya demostró que un edificio nuevo es solo datos; la obra, el pago, la cancelación y la huella ya funcionan (principio V).
- **Alternativas**: subclase `Farm` o un `ResourceNode` "granja" con cantidad infinita. Descartadas: más código y serialización duplicada; un `ResourceNode` bloquea casillas de otra forma y está pensado para agotarse.

## R2. Límite de un trabajador

- **Decisión**: derivarlo de las órdenes: ocupante = aldeano con orden `granja` activa y `target_building_id == granja`. `GameSession.order_farm` rechaza con `farm_occupied` si ya hay `workers` distintos del solicitante. El límite sale de `workers` en datos.
- **Razón**: sin estado duplicado que pueda desincronizarse al cambiar de orden (la granja queda libre sola, FR-006 / US3-3); mismo patrón que `site_full` de 003.
- **Alternativas**: campo `worker_id` en `Building` (hay que limpiarlo al cambiar de orden y al restaurar la partida).

## R3. Dónde trabaja el aldeano

- **Decisión**: en una casilla adyacente a la huella (`Building.adjacent_cells`), igual que constructores y depósito. La huella 3×3 queda bloqueada desde que se ordena la obra (`rebuild_occupancy`, ya existente).
- **Razón**: reutiliza `_walk`, `is_adjacent` y la lógica de `_build_walk`; evita tocar el mapa de bloqueo y el pathfinder.
- **Alternativas**: huella transitable para el cultivador; exigiría excepciones por unidad en `is_walkable`. Se pospone.

## R4. Ciclo de producción y depósito

- **Decisión**: `_farm_unit` por turno: (1) si lleva carga que no es comida, la deposita antes (bloque de depósito de `_gather_unit` extraído a una función común); (2) camina al borde; (3) una vez adyacente, produce `min(food_rate, capacidad − carga)` (una vez por turno, como la recolección); (4) con la carga llena va al `_depot` más cercano que acepte comida, deposita y regresa.
- **Razón**: conserva el contrato de 004 (sin depósito válido conserva carga y orden y reintenta); la comida depositada coincide exactamente con la producida (SC-005).
- **Alternativas**: depositar cada turno sin viajar: rompe la mecánica de molino y el equilibrio.

## R5. Regla de colocación junto a molino o centro urbano

- **Decisión**: nueva razón `not_near_dropoff` en `Building.can_build`: debe existir un edificio **terminado** de tipo en `place_near` cuya huella toque la huella nueva (distancia Chebyshev entre rectángulos ≤ 1, incluye diagonales). Se evalúa tras las comprobaciones de límites y bloqueo existentes; no gasta madera.
- **Razón**: datos (`place_near`) en lugar de nombres fijos en código (principio IV); el solape ya se descarta por `blocked`.
- **Alternativas**: exigir que el vecino acepte comida (`accepts` contiene `food`): equivalente hoy, pero acopla la colocación al depósito; la spec nombra molino o centro urbano.

## R6. HUD

- **Decisión**: la granja aparece sola en la lista de 004 (`buildable_kinds`). Clic derecho con aldeano(s) seleccionados sobre una granja terminada llama a `order_farm`. Dos tonos propios para libre y ocupada; la obra usa la barra existente. Textos de rechazo para `not_near_dropoff`, `farm_occupied` y `not_a_farm`.
- **Razón**: cambio mínimo de interfaz (SC-007).

## R7. Rendimiento y determinismo

- **Decisión**: sin azar; el orden por id ascendente de `resolve` ya es determinista. `_farm_unit` solo añade un `_depot` por viaje. Cubierto por `test_performance.gd` y `test_determinism.gd`.
