# IA: rival controlado por la máquina

(Diseño de #222. Se marca por partes: **partes 1 a 5 hechas** (segundo jugador, IA económica, militar, atacante y dificultades). Depende de #220, combate.)

Un segundo jugador, controlado por la máquina, empieza en la zona 2 del mapa, crece (recolecta, construye, entrena) y
ataca la base del jugador. Para poder jugar una partida entera uno solo. Juega con **las mismas reglas** que el
jugador y **sin trampas**: solo usa lo que ve su propia niebla.

## Alcance

- Entra: de 0 a 7 rivales con IA, cada uno con su dificultad (tres en los datos), por equipos o todos contra todos (ver «Equipos» en `turnos.md`).
- No entra: que la IA ayude a su aliado, multijugador en red, diplomacia, y otras victorias (la conquista llegó con #223, ver `turnos.md`).

## De 1 a 8 jugadores

- `GameState.players` lleva los bandos por orden de plaza (`SEATS`: `player`, `rival`, `p3`… `p8`) y `GameState.ai`, los que lleva
  la máquina con su dificultad. Reservas (`stocks_by`), niebla (`visions`) y memoria de la IA (`memory_of`) van por bando;
  `stocks`, `rival_stocks`, `vision` y `rival_vision` son atajos a los dos primeros.
- `GameSession.new_match` crea la partida. Al terminar el turno juega cada IA (`RivalAI.play(sesión, bando)`), por orden de plaza, con
  las mismas reglas para todas y sin ver lo que ordenan las demás más que en el mapa.
- Mientras no conoce una base ajena, marcha hacia la **zona de inicio más cercana** de quien siga en juego; así las IA también se
  atacan entre ellas y no van todas a por ti.
- Tests en `tests/test_many_players.gd`.

## Segundo jugador (parte 1, hecha)

**Cómo está hecho** (`src/sim/`): `Unit.owner` y `Building.owner` valen `player`, `rival` o `neutral` (solo unidades).
`GameState` guarda `stocks` y `rival_stocks`, y `vision` y `rival_vision` (cada `Vision` lleva su `owner`: solo ven por
ella las unidades y edificios de su dueño); `stocks_of(owner)`, `vision_of(owner)` y `update_visions(data)` son el acceso
común. `Population.current/maximum(state, owner)` cuenta por jugador. `GameSession` lleva un parámetro final
`who` (por defecto el humano) en todas las órdenes (`order_move`, `order_gather`, `order_build`, `queue_unit`...): solo
valen sobre lo propio, y es **por donde dará órdenes la IA** de la parte 2. Guardado: versión 5 (los anteriores no se cargan).
En la parte 1 el rival está **quieto**: nadie le da órdenes, pero sí se resuelve (produce lo que se le encargue,
ve, deposita en lo suyo). Los saqueadores y las unidades del rival se atacan entre sí y al jugador por las reglas de combate.

- Hay dos **jugadores**: `player` (humano, zona 1) y `rival` (IA, zona 2). Los saqueadores siguen siendo `neutral`
  (no son jugador: no tienen reservas, población ni visión propia). Son enemigos entre sí los tres bandos.
- Cada jugador tiene **su propio estado**: reservas de los 4 recursos (`initial_stocks`, iguales), población actual y
  máxima (el tope `population_cap` es por jugador), y **su visión**: casillas visibles, exploradas y memoria de
  edificios. Una unidad o edificio ve para su dueño, nunca para el otro.
- Cada unidad, edificio y obra lleva su `owner`. Una orden solo vale sobre lo propio; depositar, construir y
  producir solo con lo propio (un aldeano no deposita en un depósito rival). Los recursos del mapa son de todos.
- Inicio: en la zona 2 (`start_positions[1]`, espejo de la 1) el rival tiene un centro urbano, `initial_villagers`
  (3) aldeanos y `initial_scouts` (1) explorador, en las posiciones espejadas de las del jugador, con los mismos
  recursos garantizados. Mismas reservas iniciales: sin ventaja.
- **Color** (hecho): cada jugador tiene el suyo en `data/players.json` (ocho; se eligen al crear la partida. De serie, jugador azul, rival rojo anaranjado distinto del
  rojo de los saqueadores). Se aplica como el tinte de equipo a unidades, edificios y obras, y a su marca en el minimapa.
- Qué ve el jugador del rival: **solo** unidades en casillas visibles y edificios visibles o recordados en la niebla
  como se vieron (ver `mapa.md`). Nunca las reservas, órdenes ni planes del rival. Los edificios rivales
  se pueden seleccionar para ver su vida, pero sin acciones. La niebla que se dibuja es la del jugador.
- La visión congelada durante la animación (#210) sigue igual: los rivales nuevos se ven al empezar el turno siguiente.

## Cómo piensa la IA

- **Con qué**: con lo que se veía al empezar el turno, no con lo que el jugador ya ha andado en él (ver `turnos.md`).
- **Cuándo**: cuando el jugador pulsa "Terminar turno", y **antes** de resolver, la IA da sus órdenes y después se
  resuelve todo a la vez (ver `turnos.md`). Las órdenes del rival se aplican como las del jugador, y no se ven antes.
- **Dónde vive**: `src/sim/` (constitución II), sin escenas. Es una función del estado: `(estado del rival, su
  visión, semilla, turno) → lista de órdenes`. Solo emite órdenes con las **mismas funciones que usa la interfaz**
  (`order_move`, `order_gather`, `order_build`, `queue_unit`, `order_attack`...), así que las reglas (costes,
  población, alcance, niebla, motivos de rechazo) las aplica el juego, no la IA. Una orden rechazada se descarta.
- **Sin trampas**: lee solo reservas propias, sus unidades y edificios, y la niebla del rival (casillas visibles y
  memoria). No conoce dónde está el jugador hasta que lo ve o lo encuentra explorando. La IA no recolecta más rápido,
  ni cuesta menos, ni ve más (ni siquiera en difícil: ver Dificultad).
- **Determinista**: sin `randi()` global; si necesita azar usa el RNG de la partida con la semilla (misma semilla y
  mismas órdenes del jugador → mismas órdenes del rival). Desempates fijos: id menor, luego y menor, luego x menor.
  Su memoria (qué ha planeado, oleada en marcha, última base enemiga vista) se **guarda con la partida**.
- **Coste**: a lo sumo una pasada por sus unidades y edificios por turno, sin búsquedas globales repetidas (las rutas
  ya las calcula el resolvedor). No hay límite de tiempo, pero no debe notarse al terminar el turno en el navegador.

### Economía (parte 2, hecha)

**Cómo está hecho**: `src/sim/rival_ai.gd` (`RivalAI.play(session)`). `GameSession.end_turn` la llama antes de resolver
(si `rival_ai_enabled`, por defecto sí; los tests de reglas ajenas la apagan). Usa solo `order_*`/`queue_unit` con
`who = "rival"`. **No guarda memoria**: todo sale del estado (qué obras hay, qué ordena cada aldeano), así que guardar y
cargar no cambia lo que hace. Parámetros en `data/ai.json`. Cada turno, en este orden (con sus reservas; si no llega, espera):

0. **Edad**: desde el turno `age<N>_turn` levanta el monumento de la edad siguiente (hasta `max_age`) con una de sus dos
   ventajas y `monument_builders` (4) aldeanos. Antes pide `age_min_villagers` (12) aldeanos, y 2 más por cada edad
   siguiente. Si solo le faltan recursos, los reserva cuando ya tiene el `age_reserve_pct` (70 %) de cada uno, o a los
   `age_patience` (40) turnos de retraso; nunca con enemigos encima ni, desde la edad 3, si le falta ejército.
1. **Aldeanos**: el centro urbano tiene siempre uno en cola hasta `villager_target` (20) aldeanos (vivos + en cola).
2. **Casas**: si población máxima − actual ≤ `house_margin` (4), no hay otra casa en obra y hay madera, construye una.
   Con sitio para 2 o menos y sin casa en obras, la madera es para la casa: esperan los demás edificios y los segundos
   depósitos, y la ayudan a levantar también los que recogen. En el tope de población no hace más.
   Hueco: la casilla más cercana al centro urbano (empate y menor, x menor), dentro de `build_radius` (14), explorada y
   con una casilla libre alrededor para pasar. El constructor es el aldeano más cercano (inactivo antes que ocupado;
   nunca uno que construye otra obra).
3. **Constructores**: cada obra recibe hasta `builders_per_site` (2) aldeanos inactivos, los más cercanos.
4. **Depósitos**: para madera, comida, oro y piedra (los de reparto > 0), si el recurso **conocido** más cercano al centro
   urbano queda a más de `deposit_distance` (6) del depósito propio más cercano, construye el campamento que lo acepta
   (maderero, molino, minero) pegado a ese recurso; al terminar, los constructores recolectan solos (`auto_work`). El primero de comida y el de madera
   van antes que nada: mientras no puede pagarlos esperan las demás obras y la edad. Los de oro y piedra esperan a tener
   `gold_after_villagers` aldeanos.
5. **Granjas**: la "fase de granjas" empieza en `farm_after_turn` (25) o cuando no queda comida silvestre conocida pasados
   `farm_wait_turns` (10, para que el explorador encuentre bayas). Entonces construye granjas (una a la vez, junto al
   molino o al centro urbano) hasta tantas como aldeanos de comida objetivo (`share.food`, máx. `max_farms` 8).
6. **Reparto de aldeanos inactivos**: reparto objetivo `share` (comida 45 / madera 50 / oro 5 / piedra 0; el oro solo con
   `gold_after_villagers` (12) aldeanos). Cada inactivo va al recurso con más déficit que **se pueda conseguir**: comida =
   granja libre (`order_farm`) o bayas conocidas; los demás, el recurso conocido más cercano al centro urbano. De los
   ocupados cambia uno por turno, sin carga, del recurso que sobra al que falta. El oro y la piedra dejan de recogerse con
   `hoard_limit` (400) guardado, o lo que pida la edad siguiente si es más. Cuando ya puede cultivar no va a por comida a
   más de `mill_max_distance` (24) casillas.
7. **Explorador**: exploración automática continua.

Un recurso solo cuenta si está en la memoria de la niebla del rival (`knows_resource`): al empezar solo conoce lo que ve
(las bayas, el oro y la piedra de su zona quedan a ~14 casillas), así que al principio sus aldeanos construyen la primera
casa y esperan a que el explorador descubra árboles. Sin trampas por construcción, y las validaciones son las del juego
(`order_build` rechaza falta de recursos, huella ocupada o sin explorar...).

**Coste**: una pasada por sus unidades y edificios por orden; los picos (~0,1-0,3 s en headless) vienen de validar y calcular
la ruta al colocar una obra (`Building.can_build`), no de la IA; solo en turnos en que construye.

### Militar (parte 3, hecha)

**Cómo está hecho** (`src/sim/rival_ai.gd`, mismos `order_*`/`queue_unit` con `who = "rival"`; sin memoria propia). Parámetros en
`data/ai.json`. En el turno, después de granjas y antes de repartir aldeanos:

- **Cuartel**: con `barracks_after_pop` (11) de población y madera para él, construye el primero junto a su centro urbano,
  desplazado 4 casillas hacia la zona del jugador (por simetría del mapa, sin ver nada). **Mientras ahorra para el primero,
  los depósitos de oro y piedra y las granjas esperan** (las casas no), porque si no la madera se gasta siempre antes de llegar a 150. El segundo
  (hasta `max_barracks`, 2) llega con `second_barracks_villagers` (18) aldeanos y no frena nada.
- **Campo de tiro**: con edad 2 y `archery_after_pop` (14) de población, construye uno (si no supera `max_archery_ranges`).
  Mientras ahorra la madera, esperan los depósitos y las granjas; al terminar, la economía vuelve a expandirse.
- **Tropas**: cada cuartel terminado mantiene `barracks_queue` (2) unidades en cola mientras haya recursos y población.
  Con dónde entrenar, quiere `army_pct` (35) tropas por cada 100 aldeanos, y al menos `early_military_units` (2): mientras
  falten, van antes que los aldeanos y que ahorrar para la edad. Nunca pasa de `max_soldiers`.
- **Reunión**: el punto de reunión de cada cuartel está `rally_distance` (8) casillas del centro urbano hacia la zona del
  jugador.
- **Defensa**: si un enemigo **visible** para el rival (jugador o saqueador) está a `defend_radius` (12) o menos de cualquier
  edificio suyo, los soldados **inactivos** reciben `order_attack` sobre el que más cerca esté de ellos (el más cercano a su
  base si empatan); los que ya tienen orden no se tocan, y los aldeanos no luchan. Sin amenazas, los inactivos a más de 3
  casillas de la reunión vuelven a ella. Sin soldados, no hace nada.
- **Ajuste de economía** (necesario para poder pagar soldados): cuando hay granjas libres y menos comida que el reparto
  objetivo, un recolector del recurso más sobrado (madera/oro/piedra) pasa a cultivar, uno por turno.

En simulaciones en normal con las ocho civilizaciones, las primeras tropas llegan entre los turnos 45 y 60, y en el turno
120 tiene entre 6 y 20 tropas. El turno 30 es el mínimo para una oleada, que sale al reunir `wave_size` tropas; cada
oleada posterior necesita `wave_growth` más.

### Ataque (parte 4, hecha)

**Cómo está hecho** (`RivalAI._attack_waves`, parámetros en `data/ai.json`). Es lo único que guarda memoria: `GameState.ai_memory`
(`wave_active`, `wave_ids`, `wave_start`, `wave_number`), que se guarda con la partida.

- **Oleadas**: desde el turno `first_attack_turn` (30), si el rival tiene al menos `wave_size` (4 en normal) + `wave_growth` (1) × oleadas ya
  lanzadas soldados vivos, **todos** salen en una oleada (la lista de sus ids queda en la memoria). Después de la
  oleada, la siguiente necesita 1 soldado más.
- **Objetivo**: los edificios del jugador **que el rival ha visto** (su memoria de niebla; los que sabe en ruinas no
  cuentan). Cada soldado va al más cercano a él, con `order_attack_building`. Sin ninguno conocido, la oleada **marcha
  a la zona 1** (junto a `start_positions[0]`, 3 casillas antes, por simetría del mapa) con órdenes de mover, y el explorador sigue buscando.
  Solo vuelve si la mitad llega a la casilla objetivo; así la oleada se acerca lo suficiente para descubrir la base. No ataca lo que no ha visto.
- **Combate**: en marcha o atacando un edificio, un soldado libre (o que ataca un edificio con un enemigo a 3 casillas o
  menos) pasa a atacar a la unidad **visible** enemiga más cercana a `engage_radius` (8) o menos; si no hay unidades a
  la vista, sigue con los edificios. Un edificio en ruinas completa la orden y el soldado elige el siguiente.
- **Refuerzos**: con una oleada en marcha, cuando esperan en la base `wave_size` tropas y no hay amenazas, salen a unirse.
- **Retirada**: con menos de la mitad de los soldados con los que salió, los que quedan vuelven a la reunión, la oleada
  termina (cuenta como lanzada) y hay que reunir la siguiente.
- **Defensa**: los soldados de una oleada en marcha **no** defienden la base (solo los de reunión y los nuevos, ver
  Militar), salvo que el centro urbano esté a menos de `recall_hp_pct` (50 %) de su vida: entonces se les deja libres y
  la defensa los usa.
- **`order_attack_building`** (`GameSession`): como `order_attack`, contra un edificio enemigo que ve o recuerda quien
  ordena y que no está en ruinas (rechazos: `not_found`, `not_enemy`, `unexplored`, `cannot_attack`). Los edificios
  se atacan desde una casilla adyacente (`TurnResolver._attack_building`). El ataque automático sigue sin hacer que las
  tropas del jugador y del rival ataquen edificios solas: solo lo hacen con orden (y los saqueadores, como antes).

### Dificultad (parte 5, hecha)

Tres niveles en `data/ai.json` (`difficulties`, una entrada por nivel; `default_difficulty`): `easy`, `normal` (por defecto) y `hard`.
Cada nivel solo escribe lo que cambia; lo demás es el valor común del archivo (`GameData.ai_param(clave, nivel)`).
Cambian **solo** valores de comportamiento, no las reglas ni lo que ve la IA:

| Parámetro | Fácil | Normal | Difícil |
|---|---|---|---|
| `villager_target` | 12 | 20 | 28 |
| `first_attack_turn` | 60 | 30 | 30 |
| `wave_size` (primera oleada) | 4 | 4 | 6 |
| `wave_growth` | 1 | 1 | 2 |
| `army_pct` | 35 | 35 | 45 |
| `max_soldiers` | 8 | 200 | 200 |
| `max_barracks` | 1 | 2 | 3 |
| `react_delay`: turnos que una amenaza debe llevar a la vista antes de defender | 3 | 0 | 0 |
| `gather_pct` (recolección, %) | 100 | 100 | 115 |

El multiplicador de recolección del rival en **difícil** (propuesta del issue) es la única diferencia de regla: el
rival recoge un 15 % más por turno (redondeado hacia abajo, mínimo la tasa base). Ve lo mismo y paga lo mismo.
Son números de partida afinables en `data/` sin tocar código. Se elige al empezar la partida con el panel «Nueva partida» (`src/ui/new_game_panel.gd`: Fácil / Normal / Difícil) o, sin él, con
`--dificultad=easy|normal|hard` en la línea de órdenes (y `JUGAR_DIFICULTAD` en `tools/jugar`). `GameSession.new_game(semilla, nivel)`
la guarda en `GameState.ai_difficulty`, que se guarda con la partida (sin ella, normal). El retraso al reaccionar usa
`ai_memory.threat_since` (turno en que empezó la amenaza actual). La recolección del rival (`TurnResolver`, también
granjas) pasa por `GameData.ai_gather`; las del jugador no cambian. Pruebas: `tests/test_ai_difficulty.gd`.

### Arqueros y jinetes (#221, hecho en las partes 1, 4 y 6)

La IA aprende cada tropa **en la misma parte** que la trae, sin trampas y con las mismas órdenes (`order_build`, `queue_unit`,
`order_attack`...). Parámetros en `data/ai.json` (nada en el código):

- **Campo de tiro** (parte 1, hecha: `_build_archery_range` y `_train_soldiers` en `src/sim/rival_ai.gd`; pruebas en `tests/test_archery_range.gd`): como el cuartel, con `archery_after_pop` (14) de población y madera para él, junto a su centro
  urbano hacia la zona del jugador (`max_archery_ranges`: fácil 0, normal 1, difícil 2). Mantiene `archery_queue` (1) arqueros
  en cola si hay recursos y población.
- **Establo** (parte 4, hecha: `_build_stable` en `src/sim/rival_ai.gd`; pruebas en `tests/test_stable.gd`): igual, con `stable_after_pop` (20) y `max_stables` (fácil 0, normal 1, difícil 1). Mantiene
  `stable_queue` (1) jinetes en cola. Lo coloca a 10 casillas de su centro urbano hacia el jugador. Como con el campo de tiro,
  mientras ahorra para él solo esperan los depósitos (no las granjas, para no frenar la comida). Además, con `stable_min_soldiers` (4) soldados ya vivos, los edificios militares no entrenan tropas que cuesten madera hasta tener el establo (si no, la madera nunca llega a 200). El establo entrena el primero de todos, y mientras tiene la cola vacía y solo le falta comida para un jinete (80), los demás edificios esperan (si no, la comida se gasta cada turno antes de llegar a 80). Hasta la parte 6 (`composition`) eso hace que salgan más jinetes que otras tropas.
- **Composición** (parte 6, hecha: `_dominant_enemy` y `_train_soldiers` en `src/sim/rival_ai.gd`; pruebas en `tests/test_matchups.gd`):
  sin trampas, solo con lo que **ve ahora** (su niebla propia). Cuenta las tropas enemigas visibles y toma el tipo más numeroso
  (empate: la unidad de id menor). Si tiene terminado un edificio que entrena la tropa que lo vence (`GameData.weak_against`, sacado
  de `bonus` en los datos), ese edificio entrena primero y **deja de entrenar** las tropas que ese grueso vence (`strong_against`):
  contra lanceros, arqueros y no jinetes; contra arqueros, jinetes y no lanceros; contra jinetes, lanceros y no arqueros. Si no ve
  tropas enemigas, o no tiene el edificio contrario, entrena como siempre (el establo primero). Propuesta simple en vez de pesos
  (`composition`): sin parámetros nuevos; afinable si Noe quiere otra mezcla.
- **Contraataque** (parte 6): en la defensa, cada soldado libre elige entre los enemigos visibles que amenazan el que más daño
  le hace por golpe (con bonus), entre los que no están a más de 3 casillas de más que el más cercano (empate: el más cercano, id
  menor). Lanceros a por jinetes, jinetes a por arqueros, arqueros a por lanceros. Las oleadas siguen eligiendo el enemigo
  más cercano.
- **Oleadas y defensa**: los arqueros y jinetes cuentan como soldados para `wave_size` y la retirada. Las órdenes de ataque
  son las mismas: el resolvedor coloca a cada uno a su alcance (arqueros a distancia). Los arqueros no se
  quedan pegados a un enemigo si pueden dispararle; el resto de reglas de la parte 4 no cambia.
- **Ahorro**: como con el primer cuartel, mientras ahorra para el campo de tiro (parte 1: solo esperan los depósitos; las granjas no, para no frenar la comida) o el establo esperan depósitos y granjas, pero
  nunca las casas ni los aldeanos hasta `villager_target`.
- **Pruebas** (en cada parte): la IA construye y entrena la tropa nueva con la semilla de prueba; mismas órdenes con la misma
  semilla; el contraataque cambia con lo que ve y no con lo que no ve. Se actualiza `ia.md` en cada parte.

### Lo propio de cada civilización (hecho)

**Cómo está hecho**: `src/sim/rival_ai_civs.gd`, parte de `RivalAI`. No pregunta por la civilización: mira las reglas que
tengan sus edificios y unidades en `data/`. Empieza con `support_after_villagers` (10) aldeanos y el primer cuartel puesto.

- **Cabaña de caza** (rus): hasta `max_lodges` (2), junto al árbol con más árboles alrededor cerca de la base.
- **Ovoo** (mongoles): junto a la veta de piedra conocida más cercana. Enciende la **producción doble** solo mientras le
  sobran piedra, `double_min_stock` (160) de comida y la mitad de madera. Entrena un **kan**, que va con las oleadas.
- **Escuela militar** (otomanos): enseña la tropa que más falta según los pesos de la composición.
- **Funcionarios** (chinos): los cuatro, cada uno donde cobra a más edificios que no pagan ya a otro.
- **Prelados** (alemanes): hasta `max_prelates` (2), donde más aldeanos recogen cerca de la base. Con `relic_party` (4)
  tropas, y sin oleada en marcha, estas limpian el campamento de la **reliquia** conocida más cercana (hasta
  `relic_max_distance`, 60) y esperan allí a que un prelado la recoja; hasta entonces no sale otra oleada.
- **Granjas** (japoneses): junto al centro urbano, que las mejora. No construye herrería si ya tiene campamento minero.
- No mueve edificios (mongoles). Pruebas: `tests/test_rival_civilizaciones.gd`.

### Defensas (#227, hechas)

Con el primer cuartel en pie y sin estar ahorrando para el campo de tiro o el establo, la IA puede construir torres y
una muralla corta con puerta. Respeta las edades y los costes mediante las mismas órdenes de construcción que el jugador.
Las coloca por simetría respecto a la base del rival, sin consultar casillas ocultas: una torre cada vez, hasta
`max_towers`; cuando tiene piedra suficiente, construye una puerta central y los tramos laterales con `build_wall_line`.
La muralla se intenta una sola vez. Parámetros comunes en `data/ai.json`: `tower_after_pop` 24, `wall_half_length` 3,
`wall_after_pop` 26, `wall_distance` 13; fácil desactiva torres y muralla, difícil permite 2 torres y usa media longitud
4. `stone_share` aumenta el porcentaje de piedra en difícil desde el primer cuartel, para que las defensas no dependan de los recursos
iniciales. Pruebas: `tests/test_rival_ai_defensas.gd`.

## Datos (constitución IV)

- `data/players.json`: jugadores (`player`, `rival`) con `color` y zona de inicio (índice en `start_positions`).
- `data/ai.json`: parámetros de comportamiento por dificultad (arriba) y comunes (`house_margin`, `build_radius`,
  `deposit_distance`, `defend_radius`, `builders_per_site`, `max_towers`, `tower_after_pop`, `wall_half_length`,
  `wall_after_pop`, `wall_distance`, `stone_share`...). Ninguna constante de la IA va en el código.

## Qué ve el jugador

- El HUD del jugador (reparto de aldeanos por recurso, "inactivos" y el salto al siguiente inactivo) cuenta **solo sus
  aldeanos**, nunca los del rival.

- El rival aparece con su color; sus unidades y edificios solo en casillas visibles (o recordados, los edificios).
- No hay panel ni mensajes del rival: se nota por lo que se ve. Un aviso discreto en el HUD cuando una oleada rival
  entra en la visión del jugador ("¡Enemigos!", con el sitio para centrar la cámara) como ayuda, no como trampa:
  solo dispara con unidades que el jugador ya ve.
- Al terminar el turno la resolución es la misma: sin esperas visibles de la IA.

## Criterios de aceptación

- Dada una partida nueva, entonces en la zona 2 hay un rival con centro urbano, 6 aldeanos, un explorador y dos garroteros, con su color,
  y las reservas iniciales iguales a las del jugador.
- Dados dos jugadores, entonces recursos, población, visión y niebla son propios de cada uno: lo que ve uno no lo ve el otro,
  y gastar o depositar de uno no cambia al otro.
- Dado el fin de turno del jugador, entonces la IA da sus órdenes antes de resolver y todas se resuelven a la vez.
- Dada la IA sin jugador (solo turnos), cuando pasan 30 turnos, entonces tiene más aldeanos, casas, depósito, granjas o
  recolecta (parte 2, probado en `tests/test_rival_ai.gd`) y ha construido un cuartel (parte 3).
  La oleada de la parte 4 se prueba en `tests/test_rival_attack.gd` (118 turnos sin jugador: llega a dañar el centro urbano).
- Dado el rival, entonces las órdenes que da pasan por las mismas validaciones que las del jugador (costes, población,
  alcance, niebla): ninguna orden "imposible" modifica el estado.
- Dado un rival sin ver nada del jugador, entonces no manda a sus unidades hacia la base del jugador con conocimiento
  del mapa (solo explora o marcha hacia la zona 1 por simetría, ver Ataque); sus decisiones no cambian si se cambia lo
  que hay fuera de su visión (test: mismo rival, distinto jugador oculto, mismas órdenes).
- Dado un ejército de `wave_size` soldados después de `first_attack_turn`, entonces la oleada marcha y ataca la base del jugador.
- Dado un enemigo visible dentro de `defend_radius` de un edificio del rival, entonces sus soldados lo atacan.
- Dados N turnos sin jugador (p. ej. 80 en normal), entonces el rival crece y su primera oleada llega a atacar a la base del jugador.
- Dado el mismo estado y semilla, entonces la IA da las mismas órdenes; guardar y cargar a mitad no cambia lo que hace después.
- Dadas las tres dificultades, entonces los parámetros salen de `data/ai.json` y solo difícil recolecta más.
- (#227) Dada una partida normal o difícil con suficiente población, piedra y un cuartel, entonces la IA intenta
  construir sus defensas usando las mismas validaciones; fácil no las construye.
- Dadas unidades y edificios del rival fuera de la vista del jugador, entonces no se dibujan (los edificios sí, recordados).

## Decisiones (propuestas de #222, a confirmar por Noe)

- Dificultad por defecto **normal**; difícil solo recolecta un 15 % más (propuesta del issue). Primer ataque no antes del
  turno 40 en normal (propuesta del issue).
- La IA no tiene "cerebro" aparte del estado: es una función de (estado, niebla propia, semilla), para guardar y probar fácil.
- Victoria y derrota llegaron con #223 (ver `turnos.md`). La IA nunca se rinde.
- Los saqueadores no son un jugador: por simplicidad (YAGNI) siguen siendo un bando neutral sin reservas.
- Con #221 la IA usa lanceros, arqueros y jinetes (ver arriba); los pesos de composición están en `data/ai.json`. Pedido de Noe: la IA se implementa parte a parte, no al final.

## Pendiente

- Más de un rival; tecnologías; rival que reconstruye tras un ataque; refugio de aldeanos; mensajes de aviso afinados.
