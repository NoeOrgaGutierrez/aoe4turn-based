# Research: Movimiento libre de unidades

No quedan `NEEDS CLARIFICATION`. Cada decisión: qué, por qué y alternativas.

## 1. Representación de la posición
- **Decisión**: `Vector2` en unidades de casilla (el centro de la casilla (x,y) es (x+0.5, y+0.5)), redondeado a 1/1000 tras cada paso.
- **Razón**: simple, serializable en JSON, y el redondeo evita derivas distintas entre guardar/cargar y entre plataformas.
- **Alternativas**: enteros en milésimas (determinismo perfecto pero obliga a convertir en toda la UI); rejilla fina como única representación (la unidad "salta" entre subceldas, contradice FR-001).

## 2. Navegación
- **Decisión**: A* de 8 vecinos sobre rejilla fina 4×4 por casilla (dato `nav_subdivision`), coste euclídeo, desempates por índice; suavizado por línea de visión con barrido de círculo.
- **Razón**: reutiliza el A* y el heap actuales; resuelve huecos de ≥ diámetro; sin dependencias.
- **Alternativas**: `NavigationServer2D` de Godot (depende del motor/nodos, viola principio II y determinismo); visibility graph sobre esquinas de obstáculos (rutas exactas, más código y casos límite); flow fields (innecesario con pocas unidades).

## 3. Forma de los obstáculos y paso garantizado
- **Decisión**: edificio = huella reducida `obstacle_inset` por lado (≥ `radius`); recurso = círculo de radio `resource_radius`; agua = casilla completa; granjas no bloquean.
- **Razón**: con inset ≥ radius, dos edificios contiguos dejan un paso ≥ 2·inset ≥ diámetro (FR-008, SC-002). Coincide con el arte, que ya separa los edificios.
- **Alternativas**: huella completa (paredes infranqueables, rechazado por Noe); polígonos isométricos del sprite (acopla simulación a arte).

## 4. Colisión entre unidades
- **Decisión**: orden de id; avance hasta contacto; una replanificación por turno con las demás unidades como obstáculos circulares; si no hay rodeo, esperar. Destino ocupado → punto libre más cercano.
- **Razón**: determinista, termina siempre (cada unidad avanza o espera), cubre SC-004 con grupos de 20.
- **Alternativas**: separación tipo boids/RVO (no determinista simple, más complejo); reservar subceldas (parece rejilla visible).

## 5. Alcance de acción
- **Decisión**: dato `reach` (0,6 casillas inicial) medido al borde real del objetivo; el aldeano camina al punto libre más cercano a ese borde.
- **Razón**: sustituye "casilla adyacente" sin cambiar las reglas de recolectar/depositar/construir/cultivar.
- **Alternativas**: seguir exigiendo casilla adyacente (rompe el movimiento libre).

## 6. Niebla de guerra
- **Decisión**: casilla visible si la distancia euclídea del centro de casilla a la posición real ≤ visión; la visión base sigue en casillas.
- **Razón**: coherente con posiciones continuas; el spec 007 usaba Chebyshev, se actualiza (FR-019).
- **Alternativas**: redondear la posición a casilla y usar lo anterior (sigue visible un "salto" al explorar).

## 7. Guardado
- **Decisión**: subir la versión de guardado; migrar `pos` entero a centro de casilla y vaciar `path`/ordenes de movimiento se conservan.
- **Razón**: no romper partidas guardadas existentes (FR-018).

## 8. Animación en la UI
- **Decisión**: `moved` incluye waypoints continuos; `turn_animator` interpola por longitud de arco a velocidad constante.
- **Razón**: sprite sin saltos (FR-013); la UI solo lee el evento (principio II).

## 8b. Niebla en tiempo real
- **Decisión**: la UI descubre la niebla frame a frame con la posición interpolada (misma función pura de visibilidad que la simulación); la simulación no cambia: sigue resolviendo el turno completo y el estado explorado final coincide con el de la animación.
- **Razón**: el jugador ve cómo se abre el mapa mientras la unidad camina (petición en el issue) sin meter lógica de juego en la UI ni romper el determinismo.
- **Alternativas**: resolver el movimiento paso a paso en la simulación (rompe el modelo por turnos); descubrir solo al final (rechazado por Noe).
- **Nota**: si se quiere como requisito de usuario, falta un FR en `spec.md` (fase spec); aquí solo se refleja el diseño.

## 9. Constitución
- **Decisión**: enmienda **MINOR** (1.1.0) porque modifica una restricción técnica, no un principio.
- **Alternativa**: MAJOR si se considerara redefinir un principio; no es el caso. A confirmar por Noe.

## 10. Orden de entrega
Según el spec: (1) posición continua + movimiento a un punto + enmienda; (2) `nav_grid` con obstáculos y huecos;
(3) colisión entre unidades; (4) acciones, guardado, niebla y animación definitiva. El juego arranca tras cada PR
(principio V); en la historia 1 se mantienen los obstáculos como casillas completas hasta la 2.
