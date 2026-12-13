# Research: Niebla de guerra y exploración

## 1. Forma del radio de visión
- **Decision**: círculo discreto `dx²+dy² ≤ r²` sobre casillas lógicas, recortado al mapa. Para edificios, la distancia se mide desde la casilla de la huella más cercana.
- **Rationale**: simple, determinista, sin flotantes; coincide con la spec (círculo, sin línea de visión).
- **Alternatives**: Chebyshev (cuadrado, poco natural en isométrico); raycasting (YAGNI).

## 2. Cuándo se recalcula
- **Decision**: al final de `TurnResolver.resolve` (posiciones ya resueltas, antes de `turn += 1`), en `MapGenerator` al crear la partida y en `GameState.from_dict`. No se recalcula entre órdenes.
- **Rationale**: FR-003 y el caso «no revela casillas por el camino»; una llamada por turno acota el coste.
- **Alternatives**: recalcular en cada paso (revelaría el camino); recalcular al dar órdenes (exploración sin gastar turno).

## 3. Representación
- **Decision**: `explored` y `visible` como `PackedByteArray` de `w*h`. Estado = `visible ? VISIBLE : explored ? EXPLORED : UNSEEN`.
- **Rationale**: acceso O(1), 4 KB en 64×64, fácil de serializar; `visible ⊆ explored` por construcción.
- **Alternatives**: `Dictionary` por casilla (más lento y pesado).

## 4. Memoria de lo visto
- **Decision**: `seen_resources` (id → `{type, pos, remaining}`) y `seen_buildings` (id → `{kind, origin, size, complete, progress, effort}`) con la última instantánea vista. En cada `update`, toda entidad con **alguna** casilla visible actualiza su instantánea; si ya no existe en el estado y su casilla es visible, se borra; si no existe y no es visible, la memoria la conserva (FR-007). El terreno no cambia y no necesita memoria.
- **Rationale**: cubre FR-007 con datos mínimos; las entidades solo cambian por sus propios campos.
- **Alternatives**: copia del estado por casilla (duplica datos y cuesta más).

## 5. Serialización y determinismo
- **Decision**: `to_dict()["vision"] = {"explored": base64, "seen_resources": [...], "seen_buildings": [...]}`, listas ordenadas por id. `visible` no se guarda: se recalcula al cargar. Un guardado sin la clave `vision` carga con la niebla recalculada desde cero.
- **Rationale**: principio II, SC-005 y SC-006; base64 es JSON-seguro y funciona en web.
- **Alternatives**: array de ints (pesado); RLE (innecesario).

## 6. Validación de órdenes
- **Decision**: en `GameSession` y `Building.can_build`:
  - `order_move` acepta casillas nunca vistas (FR-012).
  - `order_gather`, `order_build`, `order_help_build` y `order_farm` filtran unidades con `can_work == false`; sin unidades capaces → `cannot_work`.
  - `order_gather` exige `vision.knows_resource(id)`; `order_farm` y `order_help_build` exigen un edificio conocido (`unexplored`).
  - `Building.can_build` añade `not_a_builder` y `unexplored` (cualquier casilla de huella nunca vista).
- **Rationale**: FR-010/011/012; las reglas viven en la simulación, no en la UI.
- **Nota**: `order_gather` pasa de `void` a `Dictionary {ok, reason}`, compatible hacia atrás.
- **Alternatives**: bloquear solo en la UI (viola II y permite órdenes directas).

## 7. Reasignación automática de recursos
- **Decision**: `TurnResolver._next_resource` solo considera recursos con `knows_resource(id)`.
- **Rationale**: sin esto, un aldeano con el recurso agotado iría solo a uno nunca visto, filtrando información y exploración gratuita (rompe FR-011).
- **Alternatives**: dejarlo y documentarlo.

## 8. Presentación de la niebla suave
- **Decision**: `FogLayer` (`TileMapLayer`) sobre terreno y entidades con dos niveles (negro, oscurecido) × 16 máscaras de 4 vecinos cardinales (mismo patrón que `ArtVariation.shore_mask`) para fronteras suaves. Hasta que existan las hojas de arte se usan tiles planos generados en código (efecto del mapa, no entidad; compatible con `test_no_placeholders`). Se reescribe solo al cambiar el estado.
- **Rationale**: reutiliza el patrón de orilla; coste por frame nulo.
- **Alternatives**: shader de desenfoque (no encaja con la isometría ni con la web); `_draw` de rombos (bordes duros, contradice US5).
- **Unidades**: las propias siempre son visibles; `Vision.is_visible(cell)` queda listo para ocultar enemigos en 008+.

## 9. Impacto en tests existentes
- La partida inicial tiene ahora un explorador: revisar tests que cuenten `state.units` o población inicial, `test_determinism`, `test_serialization` (clave nueva) y `test_map_generator`.
- Los tests de recolección/construcción lejos de la visión inicial usarán un helper `reveal_all(state)` en `tests/base_test.gd`; los tests de 007 prueban el comportamiento real.
- **Decision**: añadir el helper, no relajar las reglas.

## 10. Explorador por datos
- **Decision**: `scout` en `units.json`: `move_per_turn: 8`, `carry_capacity: 0`, `gather_rate` todo 0, `vision: 8`, `can_work: false`, `cost` y `train_turns` por completitud (ningún edificio lo produce). Se añaden `GameData.can_work(kind)` y `vision_radius(kind)`. `MapGenerator` crea `initial_scouts` (1) en el anillo del centro urbano tras los aldeanos. Cuenta como población.
- **Rationale**: principio IV y spec.
- **Alternatives**: clase `Scout` (innecesaria).

## 11. Arte
- **Decision**: dos historias pequeñas con `art/ia/pedido.txt`: (a) hoja de niebla (2 niveles × 16 máscaras); (b) explorador quieto y andando con la paleta del aldeano. Cada pedido muy por debajo de 100 imágenes.
- **Rationale**: CLAUDE.md (historias pequeñas; unidad nueva partida en quieta/andando).
- **Alternatives**: niebla por código (la spec pide arte IA).

## 12. Rendimiento
- **Decision**: medirlo en `test_performance.gd` (64×64, ~30 unidades y los edificios; presupuesto 2 s, SC-008).
- **Rationale**: ≈ 30 × 289 ≈ 9 k comprobaciones por turno más la memoria; trivial.
