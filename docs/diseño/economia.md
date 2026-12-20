# Economía: recursos, recolección, depósitos, granjas y población

Los aldeanos recogen comida, madera, oro y piedra y la llevan a un punto de depósito; solo entonces cuenta en las
reservas, que se gastan en aldeanos y edificios. La población limita cuántas unidades se pueden tener.

## Reglas

- Reservas iniciales: 350 de comida y 200 de cada otro recurso (`initial_stocks`, `data/game_config.json`) para que
  la partida arranque con más decisiones económicas. El HUD muestra siempre las
  reservas, el turno y la población actual / máxima.
- Recolectar: el aldeano junto al recurso recoge `gather_rate` (5) por turno hasta su capacidad `carry_capacity`
  (10). Con la carga llena va solo al punto de depósito, deposita y vuelve al mismo recurso.
- Si llega con movimiento sobrante al recurso o al depósito, actúa en ese mismo turno.
- Si se le manda recolectar otro tipo con carga parcial, primero deposita lo que lleva.
- Al agotarse un recurso, los aldeanos que lo usaban buscan el siguiente del mismo tipo más cercano (en orden de id;
  empate por menor y, luego x).
- Si se agotan todos los recursos de comida conocidos y el aldeano ya ha depositado su carga, busca una granja
  terminada, no arruinada, accesible y con un puesto libre de su propietario; elige la más cercana al origen
  (distancia Chebyshev, empate por id menor). Si no hay ninguna, completa la orden y queda inactivo.
- Las reservas solo cambian al depositar.
- No hay textos flotantes en el juego (ni "+N" al recolectar, ni "N Oro" al depositar, ni "-N" de daño, ni "¡Obra terminada!"); la reserva del HUD y las animaciones ya lo muestran. Solo quedan partículas (polvo, astillas, chispas).

## Depósitos (`accepts` en `data/buildings.json`)

| Edificio | Acepta |
|---|---|
| Centro urbano | comida, madera, oro, piedra |
| Campamento maderero (`lumber_camp`) | madera |
| Molino (`mill`) | comida |
| Campamento minero (`mining_camp`) | oro y piedra |
| Misión-puerto (`mission_harbor`, España) | comida y oro |

- El aldeano lleva la carga al depósito **terminado** que acepte ese recurso y esté más cerca por ruta (empate con
  criterio determinista fijo). Si no hay ninguno accesible, conserva la carga y reintenta.
- Un depósito nuevo es solo cuestión de datos (otra lista `accepts`).
- La Misión-puerto, disponible para España desde la edad 3, también participa como depósito en cada ruta válida entre
  ella y un centro urbano. No necesita costa ni cambia el ingreso definido por `trade_route`.

## Granjas

- Edificio de 3×3 (`farm`), 60 de madera, esfuerzo 3. Se construye como cualquier edificio y en cualquier zona
  válida, sin necesidad de molino cerca. Es transitable.
- Admite un solo aldeano (`workers` 1); cualquier orden que supere el límite se rechaza con motivo. Ese aldeano
  produce `food_rate` (2) de comida por turno y la deposita en el depósito de comida más cercano.
- No se agota. Sin trabajador no produce; una granja en obra no admite trabajadores.
- Al terminar la obra, el constructor (de id menor) empieza a cultivarla solo; los demás quedan inactivos (#201).

## Población

- Población actual = unidades vivas + aldeanos en cola de producción. Máxima = suma de `population` de los
  edificios terminados (centro urbano 5, casa 5), con tope absoluto `population_cap` (200).
- Con la población llena, producir se rechaza sin cobrar y el botón se muestra desactivado con el motivo.

## Caza y rutas comerciales (#273, parte 2)

- El efecto `hunt_bounty` entrega madera cuando se agota por completo un recurso de fauna del tipo indicado. Rus
  obtiene 20 de madera al agotar un mamut; ciervos y otras fuentes no dan ese premio.
- El efecto `trade_route` activa rutas automáticas entre un centro urbano y cada depósito propio terminado que tenga
  un camino transitable de al menos 12 casillas. Por ruta y turno se obtiene 1 de oro por aldeano vivo, hasta 10
  aldeanos; no hace falta asignar órdenes ni se crea una unidad comerciante. Sin ruta válida no hay ingreso.

## Criterios de aceptación (#273, parte 2)

- Dado un mamut agotado por Rus, entonces se reciben 20 de madera una sola vez; agotar ciervos no genera el premio.
- Dada una ruta española válida con 12 aldeanos, entonces da 10 de oro en el turno; dos rutas válidas dan el ingreso
  de cada ruta, mientras que una distancia menor o un camino bloqueado no da oro.

## Criterios de aceptación

- Dado un aldeano con 10 de madera junto a un campamento maderero, cuando se resuelve el turno, entonces las
  reservas de madera suben 10 y el aldeano vuelve al árbol.
- Dado un aldeano con oro, entonces nunca deposita en un molino o en un campamento maderero.
- Dada una granja con un aldeano, cuando pasan 5 turnos, entonces ha producido 10 de comida.
- Dada la población al máximo, cuando se encarga un aldeano, entonces se rechaza y no se descuenta comida.
- Dado un aldeano que agota la comida, cuando deposita su carga, entonces empieza a cultivar en la granja libre
  más cercana; si todas están ocupadas o inaccesibles, queda inactivo.
