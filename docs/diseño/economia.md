# Economía: recursos, recolección, depósitos, granjas y población

Los aldeanos recogen comida, madera, oro y piedra y la llevan a un punto de depósito; solo entonces cuenta en las
reservas, que se gastan en aldeanos y edificios. La población limita cuántas unidades se pueden tener.

## Reglas

- Reservas iniciales: 350 de comida y 200 de cada otro recurso (`initial_stocks`, `data/game_config.json`) para que
  la partida arranque con más decisiones económicas. El HUD muestra siempre las
  reservas, el turno y la población actual / máxima.
- Recolectar: el aldeano junto al recurso recoge `gather_rate` por turno (6 de comida, 5 de lo demás) hasta llenar
  `carry_capacity` (10). El turno que la llena se recoge entero, aunque pase un poco de 10: así las mejoras de recogida
  (+20 %...) se notan siempre. Con la carga llena va solo al punto de depósito, deposita y vuelve al mismo recurso.
- Si llega con movimiento sobrante al recurso o al depósito, actúa en ese mismo turno.
- Si se le manda recolectar otro tipo con carga parcial, primero deposita lo que lleva.
- Al agotarse un recurso (bayas, caza, hallazgos), los aldeanos que lo usaban y no son autónomos (los de la IA) buscan el siguiente del mismo tipo más cercano (en orden de id;
  empate por menor y, luego x).
- Si se agotan todos los recursos de comida conocidos y el aldeano ya ha depositado su carga, busca una granja
  terminada, no arruinada, accesible y con un puesto libre de su propietario; elige la más cercana al origen
  (distancia Chebyshev, empate por id menor). Si no hay ninguna, completa la orden y queda inactivo.
- Las reservas solo cambian al depositar.
- No hay textos flotantes en el juego (ni "+N" al recolectar, ni "N Oro" al depositar, ni "-N" de daño, ni "¡Obra terminada!"); la reserva del HUD y las animaciones ya lo muestran. Solo quedan partículas (polvo, astillas, chispas).

## Puestos: bosques y minas sin fin (`src/sim/work_posts.gd`)

- **Los árboles y las minas no se acaban** (`endless` en `data/resources.json`; Noe, 29 dic 2026, como en Rise of Nations). Sí se acaban
  las bayas, la caza y los hallazgos (ruinas con oro, alijos); las vetas de hierro, no.
- **Cada depósito tiene puestos** según lo que cubre a su alrededor (`gather_reach`: 5 casillas, el centro urbano 8): 1 aldeano por cada 2
  árboles y 4 por mina (`posts_pct`), con un tope de 10 por recurso (`posts_max`). Una obra o unas ruinas no dan puestos.
- Un árbol o una mina cuenta solo para el depósito más cercano: dos campamentos juntos no suman el doble. Para crecer hay que ocupar más sitios.
- Solo se trabaja donde hay puestos, así que un bosque sin depósito al lado no lo tala nadie. Se empieza con los del centro urbano.
- En un hallazgo que se agota caben `per_resource` (3) y no hace falta depósito al lado. La comida no tiene tope.
- **Sin puesto** (cae un campamento): pasan solos a los puestos libres del mismo recurso; si no hay, a otro recurso con sitio, y vuelven cuando
  haya. Parados, con aviso, solo si no hay sitio en ninguna parte.
- **Panel**: «madera 8/12» son los aldeanos que quieres y los puestos; en naranja si aún no trabajan todos. Al tope, el + se apaga y dice qué
  construir. Al elegir un depósito se ve «6/10» y se marca lo que cubre; al colocarlo, los puestos que daría ahí.
- La opción «Recursos» de la partida cambia los puestos (y su tope) en vez de lo que trae cada árbol.

## Aldeanos autónomos

- El jugador **no selecciona ni manda** a los aldeanos: dice cuántos quiere en cada recurso (− y + del HUD) y cuántos en cada
  obra, y van solos (`src/sim/work_split.gd`). Se aplica al resolver cada turno, al tocar un botón y al colocar una obra.
- **Los que faltan se crean solos.** Si pide más de los que hay, cada centro urbano encarga uno (nunca dos a la vez, para no
  gastar toda la comida) y lo paga; al nacer va a lo que más falta. Si el número baja y ya no hace falta, el encargo se anula y se
  devuelve la comida. El centro urbano ya no tiene el botón de entrenar aldeanos.
- **Parar la producción**: el botón «Parar aldeanos» de la fila de población deja de crear aldeanos hasta que se pulse otra vez
  («Crear aldeanos»). Al pararla se anula el que esté encargado y se devuelve la comida. Los números siguen repartiendo a los que
  hay; los que mueran no se reponen. Al reanudarla se encargan los que falten. Se guarda con la partida.
- Al empezar, los números son los aldeanos que hay, repartidos según `work_split.weights` (`data/game_config.json`).
- Al bajar un número, ese aldeano pasa a donde falte alguien o espera sin trabajo; el siguiente `+` lo usa antes de crear otro.
  Mientras espere, el turno no termina (`turnos.md`).
- **Qué sitio eligen**: el recurso conocido al que se llega, con menos pasos andando
  hasta un depósito que lo acepte (`distance_weight`, 20 por paso); después cuenta lo que tarda el aldeano en ir (1 por casilla).
  Lo que hay alrededor del depósito (`around_radius` 5, hasta `around_max` 12) solo desempata: un bosque nunca gana a un árbol
  pegado al campamento. Vale igual para comida, madera, oro y piedra, y al agotarse un recurso se elige el siguiente así.
- **Cuántos en cada recurso**: hasta `per_resource` (3) sin más; cada uno de más cuenta como un paso más de distancia
  (`crowd_weight`, 20). Así se reparten por un bosque, pero en una mina suelta junto al centro urbano se quedan todos los que
  quepan (hasta sus puestos) en vez de irse a otra lejana.
- **Las granjas, antes que otra comida**: mientras haya una granja libre, los de comida van a ella (la que esté mejor), también
  los que ya recogían bayas o caza. Solo los que no caben en las granjas sacan comida de otro sitio.
- Al acabar un depósito, quienes lo han construido se quedan en lo que tenga más cerca, si hacen falta en ese recurso.
- Al acabar cada turno, hasta `moves_per_turn` (5) por recurso se pasan a un sitio mejor si gana `move_gain` (40: dos pasos por
  viaje, descontando el paseo) o más: así se aprovecha un campamento nuevo.
- **Peligro**: no van a un sitio con un enemigo a la vista a `danger_radius` (6), ni si el viaje al depósito o el camino hasta allí
  pasa cerca de él; si aparece uno, se van a otro. A una obra con un enemigo cerca tampoco va nadie hasta que se vaya.
- Si cerca no queda sitio, van al más cercano a un depósito de los que se han **descubierto**, por lejos que esté. En la frontera de un
  enemigo, solo si hay un depósito propio al lado (`fronteras.md`).
- Si no se conoce ninguno, ayudan mientras tanto en otro recurso, sale un aviso al empezar el turno y el panel lo sigue
  diciendo («Sin comida: haz granjas»). Vuelven solos en cuanto haya sitio. Hasta que se baje el número, el turno no termina (`turnos.md`).
- **Obras**: al colocar un edificio se dice cuántos aldeanos van (`Building.crew`), de 1 (lo que sale siempre) a los
  turnos de trabajo que cuesta (`max_builders`). Van antes los que no hacen nada y luego los más cercanos; si cae uno, va otro. Se cambia con la obra
  seleccionada. Al terminar vuelven a lo que falte. En una muralla se reparten por la línea.
- La IA manda a los suyos con sus propias reglas (`ia.md`).

## Huir (`src/sim/flee.gd`)

- Los aldeanos **huyen solos** (Noe, 27 dic 2026): al acabar el turno, quien tenga una tropa enemiga a la vista a `danger_radius`
  (6; si dispara más lejos, su alcance + 1), una torre enemiga conocida a tiro, o acabe de recibir un golpe aunque no vea de quién,
  deja lo que hace (también las obras) y el turno siguiente corre a su paso, 4 casillas. No se mete en el centro urbano.
- Va a la casilla que más lo aleja de todos los enemigos, hasta `flee_margin` (4) de sobra, y mejor cuanto más cerca de un centro
  urbano propio sin enemigos. Conserva la carga. Acorralado, se queda quieto.
- Mientras siga en peligro, sigue huyendo. Fuera de él, trabaja en un sitio seguro si lo hay o espera, y vuelve a lo suyo cuando el
  enemigo se va. Los números por recurso y por obra no cambian. El panel dice cuántos huyen y cuántos esperan.
- Los turnos son simultáneos: un enemigo rápido puede alcanzarlos igualmente. «Poner a salvo» manda sobre la huida. La IA no huye.

## Ponerse a salvo (`src/sim/refuge.gd`)

- El centro urbano (`shelters` en `data/buildings.json`) tiene el botón **Poner a salvo**: todos los aldeanos del jugador, también
  los que construyen, dejan lo que hacen y van al centro urbano en pie más cercano. Los que nacen con el aviso dado van también.
- Entran al acabar el turno en que llegan a la puerta, **después de los golpes**: por el camino y en la puerta aún les pueden pegar.
  Si llevaban carga, la dejan. No hay límite de sitio.
- Dentro (`Building.inside`) no están en el mapa: ni trabajan, ni dan visión, ni les pueden atacar. Cuentan en la población y no se
  encargan otros en su lugar. No añaden defensa al edificio ni se curan.
- El mismo botón pasa a **Volver al trabajo**: los de camino vuelven ya; los de dentro salen al resolver el turno y se ponen en
  marcha en él, con los mismos números por recurso y por obra.
- Si el centro urbano cae, salen vivos junto a las ruinas y van a otro; si no queda ninguno, se acaba el aviso.
- Con el aviso dado no se pueden colocar obras. La IA no lo usa todavía.

## Depósitos (`accepts` en `data/buildings.json`)

| Edificio | Acepta |
|---|---|
| Centro urbano | comida, madera, oro, piedra |
| Campamento maderero (`lumber_camp`) | madera |
| Molino (`mill`) | comida |
| Campamento minero (`mining_camp`) | oro y piedra |

- El aldeano lleva la carga al depósito **terminado** que acepte ese recurso y esté más cerca por ruta (empate con
  criterio determinista fijo). Si no hay ninguno accesible, conserva la carga y reintenta.
- Un depósito nuevo es solo cuestión de datos (otra lista `accepts`).

## Granjas

- Edificio de 3×3 (`farm`), 60 de madera, esfuerzo 3. Se construye como cualquier edificio y en cualquier zona
  válida, sin necesidad de molino cerca. Es transitable.
- Admite un solo aldeano (`workers` 1); cualquier orden que supere el límite se rechaza con motivo. Ese aldeano
  produce `food_rate` (5) de comida por turno, lo mismo que rinde un leñador, y la deposita en el depósito de comida más cercano.
- No se agota. Sin trabajador no produce; una granja en obra no admite trabajadores.
- Al terminar la obra, el constructor (de id menor) empieza a cultivarla solo; los demás quedan inactivos (#201).

## Población

- Población actual = unidades vivas + aldeanos en cola de producción. Máxima = suma de `population` de los
  edificios terminados (centro urbano 10, casa 5), con tope absoluto `population_cap` (100).
- Con la población llena, producir se rechaza sin cobrar y el botón se muestra desactivado con el motivo.

## Caza y rutas comerciales (#273, parte 2)

- El efecto `hunt_bounty` entrega oro cuando se agota por completo un recurso de fauna del tipo indicado. Rus
  obtiene 60 al agotar un bisonte y 15 al agotar un ciervo, y ese oro sube su recolección de comida por niveles.
- Al terminar el turno se cobran los ingresos propios (`CivIncome`): cabaña de caza (rus), funcionario (chinos) y
  ovoo (mongoles). Reglas y números en `civilizaciones.md`.
- El efecto `trade_route` activa rutas automáticas entre un centro urbano y cada depósito propio terminado que tenga
  un camino transitable de al menos 12 casillas. Por ruta y turno se obtiene 1 de oro por aldeano vivo, hasta 10
  aldeanos; no hace falta asignar órdenes ni se crea una unidad comerciante. Sin ruta válida no hay ingreso.

## Criterios de aceptación (#273, parte 2)

- Dado un bisonte agotado por Rus, entonces se reciben 60 de oro una sola vez y suben 60 los puntos de caza.
- Dada una ruta española válida con 12 aldeanos, entonces da 10 de oro en el turno; dos rutas válidas dan el ingreso
  de cada ruta, mientras que una distancia menor o un camino bloqueado no da oro.

## Criterios de aceptación

- Dado un aldeano con 10 de madera junto a un campamento maderero, cuando se resuelve el turno, entonces las
  reservas de madera suben 10 y el aldeano vuelve al árbol.
- Dado un aldeano con oro, entonces nunca deposita en un molino o en un campamento maderero.
- Dada una granja con un aldeano, cuando pasan 5 turnos, entonces ha producido 25 de comida.
- Dada la población al máximo, cuando se encarga un aldeano, entonces se rechaza y no se descuenta comida.
- Dado un aldeano que agota la comida, cuando deposita su carga, entonces empieza a cultivar en la granja libre
  más cercana; si todas están ocupadas o inaccesibles, queda inactivo.
