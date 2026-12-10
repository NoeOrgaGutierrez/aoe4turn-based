# Research: Escenario inicial y recolección básica

## Framework de tests
- **Decisión**: runner propio mínimo (`extends SceneTree`) que descubre `tests/test_*.gd` y ejecuta métodos `test_*`.
- **Razón**: cero dependencias, funciona en headless y CI, evita incompatibilidades con Godot 4.7 (principio V).
- **Alternativas**: GUT (MIT) y gdUnit4 (MIT): más completos, pero son addons que hay que justificar y verificar contra 4.7; se pueden adoptar más adelante si el runner se queda corto.

## Formato de datos
- **Decisión**: JSON en `data/`, cargado por `GameData`.
- **Razón**: legible, sin lógica, editable y utilizable en tests sin importar recursos; igual en web.
- **Alternativas**: Resources `.tres` (más acoplados al editor).

## Mapa isométrico
- **Decisión**: la lógica usa coordenadas cuadradas `Vector2i`; la vista usa `TileMapLayer` con `TILE_SHAPE_ISOMETRIC` y convierte con `map_to_local`/`local_to_map`.
- **Razón**: cumple la constitución; la simulación no conoce la proyección.
- **Alternativas**: coordenadas isométricas en la lógica (rechazado por complicar caminos y tests).

## Pathfinding
- **Decisión**: A* propio sobre la cuadrícula, 8 direcciones, coste 1 por paso (Chebyshev), sin cortar esquinas en diagonal entre dos bloqueos; desempates deterministas (orden fijo de vecinos, menor y y luego x).
- **Razón**: `AStarGrid2D` es válido, pero el desempate y la reserva de casillas deben controlarse; un A* pequeño es fácil de testear.
- **Alternativas**: `AStarGrid2D` de Godot (se puede usar internamente si respeta el orden determinista; decisión final en implementación, con test de determinismo).

## Resolución de turno simultánea
- **Decisión**: por turno, procesar aldeanos en orden de id; cada uno gasta hasta 4 pasos de movimiento; las casillas ocupadas se reservan en ese orden (gana el id menor; el otro se redirige a la casilla libre más cercana a su destino). Tras llegar con movimiento sobrante se recolecta/deposita en el mismo turno. Un aldeano mueve y actúa en un único bucle de estados (`MOVING`, `GATHERING`, `RETURNING`, `IDLE`).
- **Razón**: cubre las clarificaciones 1–5 y FR-014/FR-016.

## Aleatoriedad
- **Decisión**: `RandomNumberGenerator` con semilla guardada en `GameState`, usado solo en la generación del mapa; la resolución de turnos no usa azar (así es determinista por construcción).

## Generación del mapa
- **Decisión**: generador con semilla que coloca centro urbano cerca del centro, y luego bosque (≥8 árboles contiguos), bayas (≥5), mina de oro y de piedra (800) a ≤10 casillas del borde del centro urbano; el resto del mapa se rellena con bosques extra. Valida y reintenta con la misma secuencia de semilla.
- **Razón**: FR-003 garantizado por construcción y con test.

## Presentación y arte
- **Decisión**: formas/colores provisionales generados por código o tiles simples propios (CC0), sin recursos de terceros.
- **Razón**: principio I; se sustituirán por arte propio más adelante.

## Web
- **Decisión**: sin hilos ni APIs nativas; entrada con ratón y teclado.
