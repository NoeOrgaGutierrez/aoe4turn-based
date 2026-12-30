# IA: rival controlado por la máquina

(Diseño de #222. Se marca por partes: **partes 1 a 5 hechas** (segundo jugador, IA económica, militar, atacante y dificultades). Depende de #220, combate.)

Un segundo jugador, controlado por la máquina, empieza en la zona 2 del mapa, crece (recolecta, construye, entrena) y
ataca la base del jugador. Para poder jugar una partida entera uno solo. Juega con **las mismas reglas** que el
jugador y **sin trampas**: solo usa lo que ve su propia niebla.

## Alcance

- Entra: de 0 a 7 rivales con IA, cada uno con su dificultad (tres en los datos), por equipos o todos contra todos (ver «Equipos» en `turnos.md`).
- No entra: multijugador en red, diplomacia, y otras victorias (la conquista llegó con #223, ver `turnos.md`).

## De 1 a 8 jugadores

- `GameState.players` lleva los bandos por orden de plaza (`SEATS`: `player`, `rival`, `p3`… `p8`) y `GameState.ai`, los que lleva
  la máquina con su dificultad. Reservas (`stocks_by`), niebla (`visions`) y memoria de la IA (`memory_of`) van por bando;
  `stocks`, `rival_stocks`, `vision` y `rival_vision` son atajos a los dos primeros.
- `GameSession.new_match` crea la partida. Al terminar el turno juega cada IA (`RivalAI.play(sesión, bando)`), por orden de plaza, con
  las mismas reglas para todas y sin ver lo que ordenan las demás más que en el mapa.
- Mientras no conoce una base ajena, marcha hacia la **zona de inicio más cercana** de quien siga en juego; así las IA también se
  atacan entre ellas y no van todas a por ti.
- Tests en `tests/test_many_players.gd` y, de lo que sabe hacer la IA, en `tests/test_rival_renovada.gd`.

## Segundo jugador (parte 1, hecha)

**Cómo está hecho** (`src/sim/`): `Unit.owner` y `Building.owner` valen `player`, `rival` o `neutral` (solo unidades).
`GameState` guarda `stocks` y `rival_stocks`, y `vision` y `rival_vision` (cada `Vision` lleva su `owner`: solo ven por
ella las unidades y edificios de su dueño); `stocks_of(owner)`, `vision_of(owner)` y `update_visions(data)` son el acceso
común. `Population.current/maximum(state, owner)` cuenta por jugador. `GameSession` lleva un parámetro final
`who` (por defecto el humano) en todas las órdenes (`order_move`, `order_gather`, `order_build`, `queue_unit`...): solo
valen sobre lo propio, y es **por donde dará órdenes la IA** de la parte 2. Guardado: versión 5 (los anteriores no se cargan).
En la parte 1 el rival está **quieto**: nadie le da órdenes, pero sí se resuelve (produce lo que se le encargue,
ve, deposita en lo suyo). Las unidades del rival y las del jugador se atacan por las reglas de combate.

- Hay dos **jugadores**: `player` (humano, zona 1) y `rival` (IA, zona 2). No hay tropas de ningún otro bando.
- Cada jugador tiene **su propio estado**: reservas de los 4 recursos (`initial_stocks`, iguales), población actual y
  máxima (el tope `population_cap` es por jugador), y **su visión**: casillas visibles, exploradas y memoria de
  edificios. Una unidad o edificio ve para su dueño, nunca para el otro.
- Cada unidad, edificio y obra lleva su `owner`. Una orden solo vale sobre lo propio; depositar, construir y
  producir solo con lo propio (un aldeano no deposita en un depósito rival). Los recursos del mapa son de todos.
- Inicio: en la zona 2 (`start_positions[1]`, espejo de la 1) el rival tiene un centro urbano, `initial_villagers`
  (3) aldeanos y `initial_scouts` (1) explorador, en las posiciones espejadas de las del jugador, con los mismos
  recursos garantizados. Mismas reservas iniciales: sin ventaja.
- **Color** (hecho): cada jugador tiene el suyo en `data/players.json` (ocho; se eligen al crear la partida. De serie, jugador azul, rival rojo anaranjado). Se aplica como el tinte de equipo a unidades, edificios y obras, y a su marca en el minimapa.
- Qué ve el jugador del rival: **solo** unidades en casillas visibles y edificios visibles o recordados en la niebla
  como se vieron (ver `mapa.md`). Nunca las reservas, órdenes ni planes del rival. Los edificios rivales
  se pueden seleccionar para ver su vida, pero sin acciones. La niebla que se dibuja es la del jugador.
- Los rivales nuevos se ven durante la animación, en cuanto una unidad propia los descubre al andar (ver `mapa.md`).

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

### Economía

**Cómo está hecho**: `RivalAI.play(sesión, bando)` da las órdenes con las funciones de la interfaz, antes de resolver. Por archivos
(`src/sim/`): `rival_ai.gd` (edades, edificios y producción), `rival_ai_trabajo.gd` (aldeanos), `rival_ai_expansion.gd` (centros
urbanos, Mercado, ruinas, aliados), `rival_ai_guerra.gd` (tropas), `rival_ai_defensas.gd` y `rival_ai_civs.gd`. Lo poco que recuerda va en
`GameState.memory_of(bando)` y se guarda con la partida. Todos los números, en `data/ai.json`. La mayoría de lo «listo» se apaga en
fácil con su parámetro a 0 (`plan_ahead` en economía, `focus` en guerra).

1. **Aldeanos**: usa el mismo reparto que el jugador (`WorkSplit`): dice cuántos quiere en cada recurso y van solos al mejor sitio, huyen
   y vuelven. Quiere `villager_target` más `villager_per_age` por edad. Los números salen de lo que piensa gastar en los `plan_turns` (12)
   turnos siguientes (tropas, edad, mejoras y edificios que quiere), mezclado al `plan_pct` (60 %) con el reparto fijo por edad
   (`share`, `share_by_age`). Cambia de recurso a uno por turno como mucho, para no perder viajes. El oro y la piedra esperan a
   `gold_after_villagers` (12) aldeanos y a tener una mina a `gather_max_distance` (14) de un depósito (oro y piedra: a tener algún puesto), y paran con `hoard_limit` (400) guardado, o lo que pida la edad siguiente.
2. **Depósitos**: en bosques y minas, cuando los aldeanos que quiere no caben en sus puestos (`WorkPosts`; reparte los que no caben en lo
   demás), junto a los árboles o minas sin cubrir. En la comida, cuando los aldeanos no tienen bastante a `patch_radius` (3) de un depósito (`patch_workers`, 2 por
   recurso), pone otro donde más haya junto y más cerca. El de madera se adelanta y se ahorra para él: sin madera no hay nada más.
3. **Granjas**: desde `farm_after_turn` (25) o sin comida silvestre a mano; una por aldeano de comida, hasta `max_farms`, y
   `farm_sites` a la vez. Con hambre van antes que las tropas.
4. **Casas**: con `house_margin` (4) de sitio, más cuantos más edificios producen a la vez. Casi sin sitio, la madera es para la casa.
5. **Edad**: desde `age<N>_turn`, con `monument_builders` (4) aldeanos y `age_min_villagers` (12), 2 más por edad. Reserva los recursos cuando
   tiene el `age_reserve_pct` (70 %) de cada uno o a los `age_patience` (40) turnos de retraso. No avanza con enemigos encima, con menos
   del `age_army_pct` (60 %) de las tropas que tocan ni si ha visto un ejército bastante mayor. De las dos ventajas elige la que va antes en `option_priority`.
6. **Explorador**: explora solo; si cae, encarga otro (`max_scouts`).

Un recurso solo cuenta si está en su niebla (`knows_resource`). Pone el depósito pegado al recurso, esté o no en su
frontera, y nunca construye en la de un enemigo.

### Expansión, comercio y aliados

- **Centros urbanos**: con `center_after_villagers` (20) aldeanos pone otro junto a la mina conocida con más recursos fuera de su frontera,
  a `center_max_distance` (45) como mucho y más cerca de él que del enemigo, hasta `max_town_centers`. Guarda
  para él la piedra y, cuando ya la tiene, la madera (en fácil no), salvo que le falten tropas, casas o un depósito. Si pierde el último, repara las
  ruinas o levanta otro.
- **Mercado**: con `market_after_villagers` (18) aldeanos. Elige la ruta conocida que más oro da por turno sin pisar frontera enemiga y
  mantiene hasta `max_traders` comerciantes; en difícil los reparte entre las rutas que dan al menos el `trade_split_pct` (70 %) de lo que da la
  mejor. Si ve soldados enemigos a `trade_danger_radius` (6) de una ruta usa otra y, sin ninguna segura, para el comercio hasta que se vayan.
  Sin destinos conocidos, también lo levanta desde la edad `exchange_market_age` (3), para intercambiar.
- **Recursos raros**: instala un comerciante en cada uno de los que conoce, primero los más cercanos y sin repetir clase, hasta `max_rares`. No va a
  los que ve en manos de un enemigo ni a los de tierra enemiga, y retira al comerciante si se acercan soldados.
- **Intercambio**: hasta `exchange_lots` lotes por turno (2; en difícil 4, en fácil 1). Compra con el oro que no guarda lo que le falta para la edad
  siguiente, para otro centro urbano o para tener `exchange_floor` (100) de comida y madera; si lo que falta es oro, vende de lo que más le sobra y se queda `exchange_keep` (300).
  No opera con el precio movido más de `exchange_price_pct` (30 %), salvo para vender lo que pasa de `exchange_over` (1000).
- **Envíos**: con un aliado, le manda de `aid_amount` (200) en 200 lo que pasa de `aid_over` (900).
- **Ruinas**: sin enemigos encima repara una por turno y quita las que no se pueden reparar.
- **Reubicar** (mongoles): lleva junto a otro recurso el depósito que se queda sin nada cerca.

### Militar (parte 3, hecha)

**Cómo está hecho** (`src/sim/rival_ai.gd`, mismos `order_*`/`queue_unit` con `who = "rival"`). Parámetros en
`data/ai.json`. En el turno, después de granjas y antes de repartir aldeanos:

- **Cuartel**: con `barracks_after_pop` (10) de población y madera para él, construye el primero junto a su centro urbano,
  desplazado 4 casillas hacia la zona del jugador (por simetría del mapa, sin ver nada). **Mientras ahorra para el primero,
  los depósitos de oro y piedra y las granjas esperan** (las casas no), porque si no la madera se gasta siempre antes de llegar a 150. El segundo
  (hasta `max_barracks`, 2) llega con `second_barracks_villagers` (18) aldeanos y no frena nada.
- **Campo de tiro**: con edad 2 y `archery_after_pop` (13) de población, construye uno (si no supera `max_archery_ranges`).
  Mientras ahorra la madera, esperan los depósitos y las granjas; al terminar, la economía vuelve a expandirse.
- **Escuadras**: todos los números de tropas de `data/ai.json` (ejército, oleadas, defensa, incursiones) cuentan **figuras en pie**
  (`Squads.men`), no escuadras, y al medir fuerzas cada escuadra vale por las figuras que le quedan. La población, en cambio, cuenta escuadras.
- **Tropas**: cada edificio militar mantiene su cola (`<edificio>_queue`) mientras haya recursos y población. Con dónde entrenar, quiere
  `army_pct` tropas por cada 100 aldeanos, y al menos `early_military_units` (2): mientras falten, van antes que los aldeanos y que
  ahorrar para la edad. Nunca pasa de `max_soldiers`.
- **Reunión**: el punto de reunión de cada cuartel está `rally_distance` (8) casillas del centro urbano hacia la zona del
  jugador.
- **Defensa**: si un enemigo **visible** está a `defend_radius` (12) o menos de un edificio suyo, los de casa van a por él repartiéndose
  los golpes (ver Ataque). Un explorador no le hace moverse. Si no hay amenaza, van a los suyos en este orden: ayudar a un aliado al que ve
  atacado y puede salvar (`help_allies`), mandar al más rápido a por tesoros a `loot_distance`, y volver a la reunión.
- **Curarse**: solo salen los que tienen el `heal_pct` de su vida; los demás esperan en su frontera, que cura. De una oleada, los que bajan del
  `hurt_pct` y no tienen a nadie encima vuelven a casa.
- **Posturas**: los de casa, a la defensiva, para no salir detrás del primero que pase; los que atacan, agresivos (en fácil, todos agresivos).
- **En apuros** (`rival_ai_apuros.gd`): cancela las obras sin empezar que tienen enemigos a `site_danger` (6) si no puede echarlos, y no pone otras
  ahí. Si va perdiendo y no puede pagar ni una tropa, cancela una mejora en cola para recuperar lo pagado.
- **A salvo**: si la mitad de sus aldeanos huye y sus tropas no pueden, los mete en el centro urbano, `shelter_turns` (6) turnos como mucho.

### Ataque

**Cómo está hecho**: `RivalAIGuerra`. Recuerda `memory_turns` (40) turnos dónde vio a cada unidad enemiga (`seen`) y, con eso, **compara
fuerzas** (`ratio`: 100 = igualados): vida y daño de cada lado, con las ventajas entre tropas, el alcance y las torres
(también los centros urbanos, que disparan igual).

- **Salir**: desde `first_attack_turn` (30), con `wave_size` tropas, más `wave_growth` por oleada anterior y `wave_per_age` por edad (tope
  `wave_max`, y al menos `wave_pct` por cada 100 aldeanos), y si cree que gana a lo que ha visto (`attack_pct`). A los
  `wave_patience` (25) turnos sin salir se conforma con menos.
  Nunca espera a más del `wave_goal_pct` (75 %) del ejército que quiere tener, y si le saca mucha ventaja a lo que recuerda del enemigo
  (`finish_pct`, el triple) sale con lo que tenga, desde dos `wave_size`: así remata en vez de dejar que se rehaga. En fácil, no.
- **Marchar**: juntos. Mientras no lo estén `together_pct` (65 %), la vanguardia espera, y si está en tierra enemiga (que desgasta) va al
  encuentro de los demás. Los refuerzos salen de `wave_size` en `wave_size`.
- **Objetivo**: solo edificios que ha visto. Primero el centro urbano (decide la partida), luego los militares y torres, y al final
  casas, granjas y depósitos; cuentan la distancia y las torres de alrededor. Sin nada conocido, va a donde vio aldeanos por última vez, a la
  zona de inicio del contrario más cercano (por simetría) o a lo que quede sin explorar junto a ella.
- **Pelear** (`engage`): da a cada enemigo los golpes justos para tumbarlo, empezando por el que más daño hace para la vida que le
  queda; los demás van al que mejor castigan. Quien dispara andando (mangudai) tira y se aparta. El asedio sigue con los edificios.
- **Retirarse**: si ha perdido más de la mitad sin ir ganando, o si lo que tiene delante le supera (`retreat_pct`). Antes, si con los que vienen
  detrás ganaría, retrocede hasta ellos. La oleada cuenta como lanzada.
- **Volver a defender**: si el centro urbano baja del `recall_hp_pct` (50 %) de su vida, o si los de casa no pueden y la oleada está más cerca de casa.
- **General y suministros** (`RivalAICivs._place_support`): los entrena en el centro urbano cuando ya tiene `support_min_men` tropas. El general no
  cuenta como tropa que lucha: él y los carros van con el centro de la vanguardia, en la casilla de una tropa que ningún enemigo alcance, o al
  punto de reunión. El kan sí lucha, porque dispara.
- **Órdenes con condición** (normal y difícil): en casa, sin amenazas a la vista, los de cuerpo a cuerpo esperan emboscados y los que disparan, a
  la defensiva. El general y los carros de suministros se retiran al 50 % de su vida (`combate.md`).
- **Incursiones** (difícil): con `raid_size` (3) jinetes en casa, salen a por el comerciante que el enemigo tenga en un recurso raro (si lo ha
  visto allí) o, si no, a por los aldeanos que ha visto, y huyen si les superan.
- **Golpes que sobran** (`RivalAIGuerra.share_spare`, con `focus`): dadas todas las órdenes, cada escuadra a la que le sobran manda los suyos a
  quien más figuras le tumban, contando lo que pegan esas figuras (ver «Golpes de una escuadra» en `combate.md`).
- **En fácil** (`focus` 0): cada tropa va al edificio más cercano, sin comparar fuerzas, repartir golpes ni esperarse.
- **`order_attack_building`** (`GameSession`): como `order_attack`, contra un edificio enemigo que ve o recuerda quien
  ordena y que no está en ruinas (rechazos: `not_found`, `not_enemy`, `unexplored`, `cannot_attack`). Los edificios
  se atacan desde una casilla adyacente (`TurnResolver._attack_building`). El ataque automático sigue sin hacer que las
  tropas del jugador y del rival ataquen edificios solas: solo lo hacen con orden .

### Dificultad (parte 5, hecha)

Tres niveles en `data/ai.json` (`difficulties`, una entrada por nivel; `default_difficulty`): `easy`, `normal` (por defecto) y `hard`.
Cada nivel solo escribe lo que cambia; lo demás es el valor común del archivo (`GameData.ai_param(clave, nivel)`).
Cambian **solo** valores de comportamiento, no las reglas ni lo que ve la IA:

| Parámetro | Fácil | Normal | Difícil |
|---|---|---|---|
| `plan_ahead` y `focus`: planear el gasto y pelear con cabeza | no | sí | sí |
| `villager_target` (+ `villager_per_age`) | 12 (+4) | 20 (+6) | 28 (+7) |
| `first_attack_turn` | 60 | 30 | 30 |
| `wave_size` (primera oleada) | 4 | 4 | 6 |
| `wave_growth` / `wave_per_age` | 1 / 0 | 2 / 4 | 3 / 6 |
| `attack_pct`: ventaja que pide para salir | no mira | 110 | 125 |
| `army_pct` | 35 | 60 | 65 |
| `max_soldiers` | 8 | 200 | 200 |
| `max_barracks` | 1 | 2 | 3 |
| `max_age` | 4 | 6 | 6 |
| `max_archery_ranges` / `max_stables` / `max_towers` | 1 / 1 / 1 | 2 / 1 / 1 | 2 / 1 / 2 |
| `max_town_centers` | 2 | 2 | 3 |
| `max_traders` | 2 | 6 | 12 |
| `max_rares`: recursos raros a la vez | 1 | 3 | 8 |
| `exchange_lots`: lotes que intercambia por turno | 1 | 2 | 4 |
| `raid_size` | 0 | 0 | 3 |
| `support_min_men`: tropas (figuras) que pide antes de un general o un carro | 8 | 12 | 8 |
| `max_wagons`: carros de suministros | 1 | 1 | 2 |
| `loot_distance`: tesoros | 20 | 40 | 55 |
| `heal_pct` / `hurt_pct` | 40 / 0 | 70 / 25 | 80 / 35 |
| `age_army_pct`: tropas que pide para avanzar | 60 | 60 | 40 |
| `react_delay`: turnos que una amenaza debe llevar a la vista antes de defender | 3 | 0 | 0 |
| `gather_pct` (recolección, %) | 100 | 100 | 120 |

Las tres usan todas las funciones del juego (Noe, 27 dic 2026); fácil, tarde, en pequeño y sin planear. Medido con partidas entre máquinas
cambiando los lados: normal arrasa a fácil, y difícil supera a normal en la mayoría.

El multiplicador de recolección del rival en **difícil** (propuesta del issue) es la única diferencia de regla: el
rival recoge un 20 % más por turno (redondeado hacia abajo: con un 15 %, de 5 en 5 no se notaba). Ve lo mismo y paga lo mismo.
Son números de partida afinables en `data/` sin tocar código. Se elige al empezar la partida con el panel «Nueva partida» (`src/ui/new_game_panel.gd`: Fácil / Normal / Difícil) o, sin él, con
`--dificultad=easy|normal|hard` en la línea de órdenes (y `JUGAR_DIFICULTAD` en `tools/jugar`). `GameSession.new_game(semilla, nivel)`
la guarda en `GameState.ai_difficulty`, que se guarda con la partida (sin ella, normal). El retraso al reaccionar usa
`ai_memory.threat_since` (turno en que empezó la amenaza actual). La recolección del rival (`TurnResolver`, también
granjas) pasa por `GameData.ai_gather`; las del jugador no cambian. Pruebas: `tests/test_ai_difficulty.gd`.

### Arqueros y jinetes (#221, hecho en las partes 1, 4 y 6)

La IA aprende cada tropa **en la misma parte** que la trae, sin trampas y con las mismas órdenes (`order_build`, `queue_unit`,
`order_attack`...). Parámetros en `data/ai.json` (nada en el código):

- **Campo de tiro** (parte 1, hecha: `_build_archery_range` y `_train_soldiers` en `src/sim/rival_ai.gd`; pruebas en `tests/test_archery_range.gd`): como el cuartel, con `archery_after_pop` (13) de población y madera para él, junto a su centro
  urbano hacia la zona del jugador (`max_archery_ranges`: fácil 1, normal y difícil 2). Mantiene `archery_queue` (1) arqueros
  en cola si hay recursos y población.
- **Establo** (parte 4, hecha: `_build_stable` en `src/sim/rival_ai.gd`; pruebas en `tests/test_stable.gd`): igual, con `stable_after_pop` (20) y `max_stables` (fácil 1, normal 1, difícil 1). Mantiene
  `stable_queue` (1) jinetes en cola. Lo coloca a 10 casillas de su centro urbano hacia el jugador. Como con el campo de tiro,
  mientras ahorra para él solo esperan los depósitos (no las granjas, para no frenar la comida). Además, con `stable_min_soldiers` (4) soldados ya vivos, los edificios militares no entrenan tropas que cuesten madera hasta tener el establo (si no, la madera nunca llega a 200). El establo entrena el primero de todos, y mientras tiene la cola vacía y solo le falta comida para un jinete (80), los demás edificios esperan (si no, la comida se gasta cada turno antes de llegar a 80). Hasta la parte 6 (`composition`) eso hace que salgan más jinetes que otras tropas.
- **Evoluciones** (`evolucion.md`; `_tech_wishes`): paga el paso siguiente de cada línea para la que tiene edificio, antes que
  las demás mejoras y empezando por la que cambia más tropas. Espera a tener `evolve_min_troops` (2) de esa línea. No cuentan
  para `max_techs`, así que también las paga en fácil. El reparto de aldeanos cuenta con la primera de la lista.
- **Composición** (parte 6, hecha: `_dominant_enemy` y `_train_soldiers` en `src/sim/rival_ai.gd`; pruebas en `tests/test_matchups.gd`):
  sin trampas, solo con lo que **ve ahora** (su niebla propia). Cuenta las tropas enemigas visibles y toma el tipo más numeroso
  (empate: la unidad de id menor). Si tiene terminado un edificio que entrena la tropa que lo vence (`GameData.weak_against`, sacado
  de `bonus` en los datos), ese edificio entrena primero y **deja de entrenar** las tropas que ese grueso vence (`strong_against`):
  contra lanceros, arqueros y no jinetes; contra arqueros, jinetes y no lanceros; contra jinetes, lanceros y no arqueros. Si no ve
  tropas enemigas, o no tiene el edificio contrario, entrena como siempre (el establo primero). Propuesta simple en vez de pesos
  (`composition`): sin parámetros nuevos; afinable si Noe quiere otra mezcla.
- **Contraataque** (parte 6): en la defensa, cada soldado libre elige entre los enemigos visibles que amenazan el que más daño
  le hace por golpe (con bonus), entre los que no están a más de 3 casillas de más que el más cercano (empate: el más cercano, id
  menor). Lanceros a por jinetes, jinetes a por arqueros, arqueros a por lanceros. Las oleadas usan lo mismo (ver Ataque).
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
- **Granjas** (japoneses): junto al centro urbano, que las mejora. No tiene herrería: cuando la querría, y si aún no tiene campamento
  minero, pone uno, a ser posible junto a oro o piedra.
- Mueve sus depósitos agotados (mongoles, ver Expansión). Pruebas: `tests/test_rival_civilizaciones.gd`.

### Defensas (#227, hechas)

Con el primer cuartel en pie y sin estar ahorrando para el campo de tiro o el establo, la IA puede construir torres y
una muralla corta con puerta. Respeta las edades y los costes mediante las mismas órdenes de construcción que el jugador.
Las coloca por simetría respecto a la base del rival, sin consultar casillas ocultas: una torre cada vez, hasta
`max_towers`; cuando tiene piedra suficiente, construye una puerta central y los tramos laterales con `build_wall_line`.
La muralla se intenta una sola vez. Parámetros comunes en `data/ai.json`: `tower_after_pop` 24, `wall_half_length` 3,
`wall_after_pop` 26, `wall_distance` 13; fácil usa media longitud 2, difícil permite 2 torres y usa media longitud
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

- Dada una partida nueva, entonces en la zona 2 hay un rival con centro urbano, 6 aldeanos, un explorador y una escuadra de garroteros, con su color,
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
  construir sus defensas usando las mismas validaciones.
- Dadas unidades y edificios del rival fuera de la vista del jugador, entonces no se dibujan (los edificios sí, recordados).

## Rendirse y la capital

- **Se rinde** (`RivalAIApuros.surrender`) si pasa `surrender_turns` turnos (la mitad si ha perdido su capital) con el enemigo en casa, con
  menos del `surrender_pct` por ciento de la fuerza que recuerda del enemigo y sin capital o con menos del `surrender_workers_pct` de los
  aldeanos que llegó a tener. Perder el ejército no basta: puede rehacerlo. Los turnos mejores descuentan. Nunca antes del turno
  `surrender_from` ni con un aliado en pie. Igual en todas las dificultades.
- **Su capital en ruinas** va antes que todo: la repara aunque haya enemigos encima, saca a los aldeanos del refugio y, si no le llega, guarda lo que cuesta.
- **La del enemigo** es su objetivo preferido: vale `CAPITAL` (30) casillas de camino más que otro centro urbano.
- La marcha rápida la aprovecha sin hacer nada: sus tropas salen y vuelven por su frontera al doble.

## Decisiones (propuestas de #222, a confirmar por Noe)

- Dificultad por defecto **normal**; difícil solo recolecta un 20 % más. Primer ataque no antes del
  turno 40 en normal (propuesta del issue).
- La IA no tiene "cerebro" aparte del estado: es una función de (estado, niebla propia, semilla), para guardar y probar fácil.
- Victoria y derrota llegaron con #223 (ver `turnos.md`). Cuándo se rinde la IA, en «Rendirse y la capital».
- Con #221 la IA usa lanceros, arqueros y jinetes (ver arriba); los pesos de composición están en `data/ai.json`. Pedido de Noe: la IA se implementa parte a parte, no al final.

## Pendiente

- No usa, a propósito: eliminar edificios (no gana nada), ni «Repetir», «Guardia» o el ejército de reunión, que ahorran clics a una persona.
- Que las IA aliadas ataquen juntas a propósito; puestos avanzados cerca del enemigo; mensajes de aviso afinados.
