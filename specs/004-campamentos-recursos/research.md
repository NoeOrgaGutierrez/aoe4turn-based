# Research: Campamentos de recursos

## R1. Cómo declarar qué acepta cada edificio
- **Decisión**: campo `accepts: ["wood", ...]` en `buildings.json`; `town_center` acepta los cuatro.
- **Razón**: principio IV; FR-011 se cumple solo con datos.
- **Alternativas**: lista fija en código por `kind` (viola IV); bandera `is_depot` más tipos (redundante).

## R2. Distancia al depósito
- **Decisión**: mantener la distancia Chebyshev aldeano→huella de `_depot`; empate por id menor.
- **Razón**: el movimiento es en 8 direcciones con coste 1, así que Chebyshev es la distancia real sin obstáculos; O(edificios), sin A* y determinista (principio V).
- **Alternativas**: longitud real de ruta A* por candidato (exacta con obstáculos, pero multiplica el coste por turno y aldeano). Límite conocido: con obstáculos puede elegir un depósito algo peor. Noe puede pedir A* si lo prefiere.

## R3. Qué cuenta como depósito
- **Decisión**: `Building.complete == true` y `accepts` contiene el tipo de carga. Las obras no cuentan (FR-004, SC-003).
- **Nota**: hoy `_depot` no mira `complete` porque solo existía el centro urbano.

## R4. Sin depósito accesible (FR-008)
- **Decisión**: si no hay depósito válido, el aldeano conserva carga y orden y reintenta cada turno (hoy `_cancel`).
- **Razón**: FR-008 exige reintentar al terminar un edificio válido. Con el centro urbano en pie el caso no ocurre.

## R5. UI de construcción
- **Decisión**: el HUD crea un botón por cada tipo `buildable` (orden alfabético por id) con coste y desactivado sin recursos; el controlador guarda el tipo elegido en vez de la constante `house`.
- **Razón**: sin código por edificio (principio IV).

## R6. Valores provisionales
Coste 100 de madera, esfuerzo 4, huella 2×2, `max_builders` = `effort`, población 0. Todo en datos.
