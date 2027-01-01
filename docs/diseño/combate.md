# Combate: vida, ataque, daño y muerte

(Diseño de #220; se marca por partes. Es la base de todo lo militar.)

**Estado de implementación**
- ✅ Parte 1: `hp`/`attack` en `data/`, bando (`owner`), daño, muerte, ruinas, barras de vida y vida en el panel de selección.
- ✅ Parte 2: cuartel con fases de obra y vida. ✅ Parte 3: lancero (`spearman`, arte quieto y andando) y cola de
  producción del cuartel con punto de reunión. Un soldado nacido con el punto de reunión sobre un recurso va a su
  casilla (no recolecta).
- ✅ Parte 4: orden `attack` (clic derecho en un enemigo visible), objetivo en el plan del turno (#205), animación
  de golpe y de muerte del lancero (`unit/spearman_attack`, `unit/spearman_die`) y desvanecido del resto.
- ❌ Parte 5 (campamentos de saqueadores): retirada. No hay tropas neutrales en el mapa: ni saqueadores, ni lobos, ni los
  espadachines, fusileros y tanques que aparecían al avanzar de edad (Noe, 28 dic 2026: no aportaban al mundo). Las
  partidas guardadas de antes los pierden al cargarse.

- ✅ #221 parte 3: arquero atacando a distancia (`range`, solo lo que ve, colocación a su alcance también en grupos mixtos,
  flecha y animación de disparo y de caída). 
- ✅ #221 parte 6: `class`/`bonus` (triángulo lancero > jinete > arquero > lancero), jinete atacando y cayendo, tooltips «fuerte contra…»
  y la IA que elige composición y a quién ataca según lo que ve (ver «Triángulo (parte 6, hecho)»).
- ✅ #227: torres con disparo automático, murallas y puertas que afectan a las rutas, ataques a barreras que cierran
  el paso y su retirada al destruirse. La IA construye defensas según dificultad.

Unidades y edificios tienen **vida**. Las unidades con ataque pueden golpear cuerpo a cuerpo a las de otro bando
(los otros jugadores que no son aliados). El combate es determinista: cada tropa pega en el turno de su bando y
quien recibe el golpe responde a la vez (`turnos_por_orden.md`). La victoria y la derrota (#223) están en `turnos.md`. Las ventajas entre tropas (arqueros y jinetes) están diseñadas en este archivo (#221).

## Datos (constitución IV: todo en `data/`)

Cada unidad (`data/units.json`) y edificio (`data/buildings.json`) lleva `hp`; las unidades que atacan,
además `attack` (0 = no ataca). Constantes en `data/game_config.json`: `min_damage` (1) y `troop_vs_building` (0,75).

| Quién | Vida | Ataque |
|---|---|---|
| Aldeano | 12 | 3 |
| Explorador | 16 | 0 (no ataca) |
| Lancero (`spearman`) | 25 | 8 |
| Garrotero (`clubman`) | 20 | 7 |
| Centro urbano | 1000 | 6 (alcance 6) |
| Cuartel | 480 | — |
| Torre (`tower`) | 500 | 6 (alcance 6) |
| Muralla y puerta (`wall`, `gate`) | 600 | — |
| Resto de edificios | casa 300, campamentos y molino 400, granja 150 | — |

Los números son propuestas de partida, afinables en `data/` sin tocar código.

**Cuánto dura un combate.** Las tropas de tierra iguales se matan en 3-5 turnos (lancero 4, jinete 5, caballero 5) y la que tiene
ventaja gana en 2-4, porque un combate de 10 o 15 turnos es media edad. Se ajusta con la **vida**: el daño y
las mejoras de ataque no cambian. Los edificios grandes aguantan la mitad que antes: diez lanceros tardan unos 20 turnos en
tirar un centro urbano; para eso están los cañones.

## Reglas

- **Bandos**: cada unidad tiene `owner`: el jugador al que pertenece. Los que no son aliados son enemigos. No hay unidades neutrales
  (`neutral` queda solo para los puestos comerciales, ver `comercio.md`).
  Nunca se ataca a un propio.
- **Alcance**: cuerpo a cuerpo. Se ataca a una unidad en la misma casilla o en una adyacente (8 vecinas) y a un
  edificio desde una casilla adyacente a su huella (igual que el alcance de trabajar, ver `unidades.md`).
  Un ataque por unidad y turno.
- **Fórmula del daño**: `daño = floor(ataque × ventaja)`, al menos `min_damage` (enteros, sin azar). Lancero contra garrotero: 8;
  lancero contra jinete: 8 × 1,5 = 12; aldeano contra aldeano: 3.
- **No hay armadura** (Noe, 30 dic 2026: «es como una segunda vida»). Lo que aguanta una tropa es solo su vida: las que tenían armadura
  tienen más vida, calculada para que contra las tropas de su edad caigan en los mismos golpes, y las mejoras que daban armadura dan vida.
- **Contra edificios**, una tropa normal hace el 75 % de su ataque (`troop_vs_building`); el asedio y las armas pesadas, el de su
  `building_bonus` (×1,5 a ×3,5). Así se conserva que para tirar murallas y torres haga falta asedio.
- **Rasgos de las unidades propias** (`UnitTraits`, datos en `data/units.json`): `still` suma ataque, o quita daño recibido (`guard`, en %), el turno
  que la unidad no se mueve. `aura` suma a las tropas propias cercanas, sin contarse a sí misma; varias no se acumulan
  (cuenta la mayor) y con `when_attacking` solo vale el turno en que golpea. `shots` son varios disparos (cada uno
  con su ataque). `splash` hiere también a los enemigos cercanos al objetivo, nunca a los propios. `charge` es una
  carga propia que multiplica la de la civilización. `shoots_moving` apunta al primer enemigo que entra a su alcance
  mientras cumple la orden de mover, una vez por turno, y sigue su camino. `pair` suma junto a otra unidad igual. `deflect`
  reduce el primer ataque que recibe cada turno (`Unit.parried`); los disparos de torre y las respuestas no cuentan. Los demás valen
  también en la respuesta.
- **Orden `attack`** (objetivo: unidad o edificio enemigo): la unidad se acerca por la ruta más corta hasta una
  casilla de alcance y ataca **en el turno en que lo tiene a alcance** (aunque gaste todo su movimiento). Si aún no llega, sigue hacia él turno tras turno;
  tras pegar a una unidad la orden acaba y al turno siguiente se decide otra vez. Contra un edificio sigue hasta que cae. Si al empezar tu turno
  el objetivo se ha ido, la orden se quita y la tropa vuelve a pedir una (`turnos_por_orden.md`, «Órdenes que ya no valen»). Los aldeanos pueden recibir la orden pero solo si se les manda.
  Un explorador la rechaza con un motivo (`attack` 0). En un grupo mixto solo la reciben los que atacan.
  Implementada en la parte 4 (`GameSession.order_attack`, `TurnResolver._attack_unit`) solo contra **unidades**
  enemigas **visibles al ordenarla** (motivos de rechazo: `not_found`, `not_enemy`, `unexplored`, `cannot_attack`);
  los edificios enemigos se atacan con `GameSession.order_attack_building` (#222, parte 4: la unidad camina a una casilla adyacente a la huella y la orden se completa cuando el edificio queda en ruinas; solo contra edificios que el que ordena ve o recuerda). Persecución sin trampas (#243, parte 4): la unidad va
  hacia el objetivo, mientras anda, si su bando lo ve (`TurnResolver._sees`, con las posiciones del final del paso anterior) y, si
  lo pierde, a la **última casilla donde se vio** (`Order.target_pos`, ya guardada); si al llegar a ella (o al lado) no lo
  ve, la orden se completa y queda inactiva. Al matar al objetivo la
  orden se completa y la unidad queda inactiva en ese mismo momento; si el objetivo desaparece, también.
- **Golpe y respuesta a la vez** (`TurnResolver._combat`): se calculan con las figuras que tenían los dos antes del choque, así que pueden
  caer los dos. Reglas de quién responde y de «Defenderse» en `turnos_por_orden.md`. Los aldeanos y exploradores no responden.
- **Atacar es quedarse**: la unidad que ataca no gasta movimiento en otra cosa; una unidad que recibe daño no
  cambia de orden sola (los aldeanos con un enemigo a la vista cerca se van a trabajar a otro sitio al acabar el turno).
- **Nadie ataca solo**: una tropa sin órdenes se defiende. La máquina sí decide atacar a quien ve si le compensa (`TroopTurns.finish`): al
  más cercano por ruta (empate, id menor) y a los edificios solo con una orden. Sus tropas de casa tienen un **puesto** (`Unit.post`) y no
  persiguen a más de `defensive_leash` (3) casillas de él.
- **Torres (#227) y centros urbanos**: el edificio completo y no arruinado elige una unidad viva enemiga dentro de `defense.range` (6),
  usando distancia Chebyshev hasta la huella y desempate por id; dispara una vez por turno con el daño de
  `defense.attack` (6) y la ventaja que tenga. Dispara al acabar el turno de su bando, después de sus tropas.
  La resolución emite `defense_shot`; el daño cuenta para muertes y estadísticas. Los valores salen de
  `data/buildings.json`. La visibilidad del rival no limita el disparo. Se ve volar el disparo y suena, y cambia con la edad del
  dueño (`defense.shots`), sin cambiar alcance ni daño: flechas hasta la Edad del Hierro; desde la Pólvora, la torre dispara cañonazos y el
  centro urbano balas; en la Moderna, los dos disparan ráfagas de ametralladora. Las armas de fuego salen de lo alto del edificio.
- **Murallas y puertas (#227)**: bloquean rutas; las unidades propias pueden atravesar una puerta terminada, las
  enemigas no, y una puerta en obra no se abre. Si una orden de ataque no encuentra ruta por una
  barrera enemiga, la unidad golpea la barrera que cierra el camino; mover normalmente no da esa orden. Al quedar
  destruidas, muralla y puerta desaparecen inmediatamente y se recalculan las rutas.
- **Muerte**: con vida ≤ 0 la unidad queda **muerta** en el acto: ya no cuenta para casillas,
  población, visión ni objetivos, y suelta lo que lleve. Su animación de muerte se reproduce en ese mismo turno;
  al empezar el siguiente desaparece (se elimina del estado en esa resolución). Un edificio con vida 0 pasa a **ruinas**: deja
  de funcionar (sin población, depósito ni producción; la cola queda parada y se pierde) y sigue ocupando su huella
  como obstáculo, hasta que su dueño lo repara o quita las ruinas (`edificios.md`).
- Nadie se cura solo: curan el curandero (ver «Curar») y el prelado alemán. La vida se guarda con la partida.
- `charge` (#273, parte 2): la caballería francesa que recorre al menos 4 casillas antes de golpear multiplica el daño
  final del golpe por 1,25 (redondeo hacia abajo, respetando `min_damage`). Sin ese recorrido no recibe el bono; no se
  aplica a la respuesta.
- Guardado: `hp`, `owner`, objetivo de ataque, estado muerto y campamento de origen; sube la versión (los guardados
  anteriores se cargan con vida al máximo, si es factible, o no se cargan).

## Golpes de una escuadra

(Qué es una escuadra: `unidades.md`.) El número de ataque es de **una figura**, y en pantalla el ataque sale «8×4».

- Cada figura en pie da su golpe: daño = (ataque con sus ventajas, mínimo 1) × figuras. A media vida pega la mitad.
- **Golpes sobrantes** (`TurnResolver._spread_blows`): el reparto es por figuras. Si dos bastan para acabar con el enemigo, las otras dos
  pegan a otro que tengan a su alcance (y, si no hay ninguno, a un edificio enemigo a su alcance).
- **A quién van los que sobran**: se reparten solos, al que menos vida le queda. La IA normal y la difícil mandan los suyos a donde más
  ataque enemigo tumban (`Order.spare`, `RivalAIGuerra.share_spare`). El jugador puede elegirlo solo al dar la orden mientras mueven otros,
  en línea: el golpe aún no ha salido, el juego dice cuántos sobran y marca en amarillo a quién alcanza. En su turno, el golpe sale al darlo.
- El daño alrededor (`splash`) hiere también a otras figuras de la escuadra atacada, y en las de al lado a varias: como mucho las que
  dice `splash.figures`.
- Una torre o un centro urbano tiran una flecha: hacen caer como mucho las figuras que quepan en ese daño, no pegan a las cuatro.
- El prelado cura a cada figura, también en plena pelea. Nadie se cura solo.
- Las escuadras rodean al enemigo buscando cada una su casilla: si la primera línea está cogida, van por el lado (hasta 6 pasos de rodeo) o
  esperan detrás. Los tiradores disparan por encima.
- La previsión y el registro del combate cuentan figuras: «Pierdes: 2» son dos de los tuyos, no dos escuadras.

## Curar (`src/sim/healing.gd`, `cure` en `data/units.json`)

Pedido de Noe (1 ene 2027). El curandero sale del templo (`edificios.md`), va con el ejército y no ataca ni responde a los golpes.

| | Curandero (edad 2) | Monje (3) | Médico de campaña (5) |
|---|---|---|---|
| Devuelve por turno, de la vida entera de la tropa | 25 % | 35 % | 50 % |
| Vida | 18 | 26 | 42 |
| Precio | 50 comida + 25 oro | 50 comida + 35 oro | 60 comida + 50 oro |

- **Por turnos**, gasta su acción en una tropa de al lado (también en diagonal). Si está lejos, va hasta ella y, si llega, la cura ese turno.
- La vida que vuelve levanta a las figuras caídas: una escuadra de cuatro lanceros con dos en pie vuelve a tener tres o cuatro.
- **No cura a quien ha peleado** desde que acabó tu último turno, haya dado el golpe o lo haya recibido (`Unit.fought`). Hay que sacar de la
  pelea a la tropa, o esperar a que pare. Mientras, el curandero se queda a su lado.
- La orden (`heal`) sigue turno tras turno hasta que la tropa está sana. Se puede encolar con Mayús.
- Cura a tropas, aldeanos y exploradores propios y de aliados, y a otros curanderos; no a sí mismo. No cura **máquinas**: asedio, tanques ni aviones.
- El **templo no cura**: hay que llevar al curandero.
- El prelado alemán y el ingeniero siguen como estaban: curan un poco al acabar el turno a todos los que tienen cerca, peleen o no.
- En tiempo real lo hace solo: `tiempo_real.md`.
- Criterios (`tests/test_curandero.gd`): dada una tropa herida que no ha peleado, cuando un curandero de al lado la cura, entonces recupera su
  parte y vuelven figuras; dada una que ha peleado desde tu último turno, entonces no recupera nada y él espera; dada una máquina o una
  tropa sana, entonces no se puede dar la orden.

## Atacar con varias tropas

- Van de una en una, primero las de más alcance, y paran cuando cae el enemigo: las que no han hecho falta siguen elegidas y libres.
- **Los golpes no se desperdician** (`TurnResolver._spread_blows`): los que ya no hacen falta para tumbar a una unidad van a otro enemigo a
  su alcance, al que menos vida le quede, y solo si no hay ninguno, a un edificio enemigo a su alcance.
- Lo que se manda **mientras mueven otros** (en línea) se queda dado y sale en `TurnResolver.preview_side` como previsión: la silueta anda y
  pega, y sobre el enemigo se ve el daño («−16» o «Cae»).

## Ver el resultado antes de atacar

- Con tropas seleccionadas, al pasar el ratón sobre un enemigo (unidad o edificio) sale un cuadro (`CombatTip`): lo que le
  quitas y te quita por turno, en qué turno das el primer golpe si aún no llegas, en cuántos cae, cuántas tropas pierdes y si
  hay más enemigos cerca (a 6 casillas).
- El cálculo (`CombatForecast.fight`) usa las reglas del turno: bonus, carga, disparos, auras y un golpe por turno del
  objetivo al más cercano. Supone que el objetivo se queda y se defiende, y que nadie más interviene; contra un edificio, la
  distancia es en línea recta.
- Con una sola tropa o un explorador seleccionado se tiñe el suelo al que llega este turno: **azul**, o **rojo** donde un
  enemigo a la vista (o una torre conocida) le puede pegar el turno siguiente. Un aro rojo marca a los enemigos que ya tiene a
  tiro (`CombatForecast.reach`). Cuenta la zona de control.
- Nada de esto usa información de la niebla ni cambia el estado.

## Qué ve el jugador

- **Barra de vida** sobre unidades y edificios: se ve cuando la vida **no está al máximo** (y en un edificio, también al **seleccionarlo**); verde
  (>50 %), amarilla (>25 %), roja. Los muertos y las ruinas no la llevan. El panel de la selección muestra `vida/máx`.
- **Enemigos**: se distinguen por el color de su jugador; clic derecho en una unidad enemiga
  visible o un edificio enemigo visible/recordado con unidades propias seleccionadas da la orden `attack`; el cursor
  lo indica. Un edificio terminado cambia de aspecto según la vida que le queda (`damage_stages`
  de `data/visual_states.json`): hasta el 67 %, **tocado** (agujeros en la cubierta y humo); hasta el 34 %, **ardiendo** (cubierta abierta,
  muros tiznados y fuego); con vida 0, **ruinas** (muros rotos, escombros y humo). Donde no hay visión se recuerda el último daño visto.
- **Plan del turno siguiente** (#205): al seleccionar una unidad con orden `attack`, el rastro llega hasta la casilla
  desde la que atacará y se marca al objetivo con un círculo rojo y una línea desde donde acabará: continua si le
  golpeará este turno, discontinua si aún no llega. Si ya está en alcance, solo el marcado
  (`TurnResolver.preview_unit` devuelve `target: {unit_id, pos, hits}`).
- **Orden**: clic derecho sobre una unidad enemiga visible o un edificio enemigo visible/recordado con unidades
  propias seleccionadas; marcador rojo en el objetivo, cursor en cruz y "atacando" en el panel de selección (con
  "ataque N").
- Animaciones: atacar (golpe hacia el objetivo) y morir, 8 direcciones como el resto. El lancero tiene hojas propias
  (estocada de 4 fotogramas, que avanza con la fase de acción del turno y no se repite; caída hacia atrás de 5
  fotogramas que acaba tumbado con la lanza al lado). Las unidades sin hoja de golpe (aldeano) se quedan
  en su pose de reposo al golpear y se desvanecen al morir. No se muestran textos flotantes con el daño.
  El muerto muestra su caída en la animación del turno en que llega a 0 de vida y desaparece en
  cuanto acaba esa animación (en el estado sigue, sin contar para nada, hasta el turno siguiente). A los enemigos nuevos se les ve
  durante la animación, en cuanto la niebla se abre al andar (ver `mapa.md`).

## Criterios de aceptación

- Dada cualquier unidad o edificio, entonces tiene `hp` en `data/`; se ve su barra al seleccionarlo o si está dañado.
- Dado un ataque de 8, entonces el daño es 8 (6 a un edificio); nunca baja de `min_damage`.
- Dados un lancero y un garrotero enemigo en alcance, cuando se resuelve el turno, entonces los dos se golpean con la
  vida del inicio de la fase; si los dos tienen vida ≤ el daño, los dos mueren en ese turno.
- Dado un lancero con `attack` a un enemigo lejano, cuando pasan turnos, entonces se acerca y ataca hasta matarlo y
  queda inactivo; con otra orden deja de atacar.
- Dada una unidad cuyo HP llega a 0 durante un turno, entonces la animación de muerte ocurre en ese turno; deja de
  contar de inmediato y desaparece del estado al empezar el siguiente.
- Dado un edificio con vida 0, entonces queda en ruinas y deja de producir, de aportar población y de aceptar depósitos.
- Dada una unidad militar inactiva con un enemigo en su visión, cuando se resuelve el turno, entonces le ataca sola;
  un aldeano no; las órdenes existentes no se alteran.
- Dado un explorador, cuando se le ordena atacar, entonces se rechaza con un motivo y el estado no cambia.
- Dado un mapa nuevo, entonces todas las unidades son de algún jugador.
- Dado el mismo estado y semilla, entonces el combate da el mismo resultado; guardar y cargar a mitad no lo cambia.
- (#227) Dada una torre en pie y una unidad enemiga a 6 casillas o menos, entonces recibe un disparo por turno;
  la torre en obra o en ruinas no dispara, y el disparo cuenta aunque la torre caiga ese turno.
- (#227) Dada una barrera enemiga que impide atacar un edificio, entonces la unidad ataca la barrera; al destruirse,
  desaparece y vuelve a haber ruta.

## Arqueros, jinetes y ventajas entre tropas (diseño de #221; ✅ ataque a distancia del arquero (parte 3) y triángulo `class`/`bonus` (parte 6))

Tres tropas se ganan entre sí, para que elegir ejército sea una decisión. Todo son datos en `data/units.json` salvo
dos mecánicas nuevas: el **ataque a distancia** y el **bonus de daño por clase**.

### Datos nuevos (constitución IV)

Cada unidad militar lleva `class` (`spear`, `archer`, `cavalry`; el garrotero y el aldeano, `infantry`), `range`
(casillas; 1 = cuerpo a cuerpo, como hasta ahora) y `bonus` (opcional): `{"cavalry": 1.5}` = ×1,5 de ataque contra esa
clase. Constante en `data/game_config.json`: `ranged_needs_sight` (true, ver Alcance).

| Quién | Vida | Ataque | Alcance | Mov. | Coste | Turnos | Bonus |
|---|---|---|---|---|---|---|---|
| Lancero | 25 | 8 | 1 | 4 | 60 comida + 20 madera | 3 | ×1,5 contra `cavalry` |
| Arquero (`archer`) | 15 | 5 | 4 | 4 | 30 comida + 40 madera | 3 | ×1,5 contra `spear` |
| Jinete (`horseman`) | 39 | 9 | 1 | 7 | 80 comida + 60 oro | 4 | ×1,5 contra `archer` |

Son las propuestas del issue (afinables en `data/`); turnos de producción y visión (arquero 6,
jinete 6) las he puesto yo.

Triángulo: **lancero > jinete > arquero > lancero**, el mismo entre las tropas de cada edad (`evolucion.md`). Daño con bonus:
`daño = floor(ataque × bonus)`, sin azar. Ejemplos: lancero contra jinete
8×1,5 = 12; jinete contra arquero 13 (muere en 2 golpes); arquero contra lancero floor(7,5) = 7;
arquero contra jinete 5 (sin bonus); jinete contra lancero 9. Contra edificios no hay bonus.

### Cómo quedó el ataque a distancia (parte 3, hecho)

- `range` ya se lee de `data/units.json` (`GameData.attack_range`; sin `range`, 1) y `ranged_needs_sight` de `data/game_config.json`.
  Solo el arquero tiene `range` 4; `class` y `bonus` aún no existen (parte 6): el daño sigue siendo el ataque.
- Código: `TurnResolver._can_hit` / `_can_hit_building` (alcance + vista), `_firing_cells` (casillas de disparo) y `_goals_for_unit`.
  **Vista**: `_sees` mira si alguna unidad o edificio vivo del **bando** del tirador tiene la casilla en su visión (no la niebla
  guardada, que se recalcula al acabar el turno). Un compañero que ve al objetivo basta. Con los pasos de #243: en el paso 0, con
  las posiciones del inicio del turno; en los pasos 1 a N, con las del **final del paso anterior** (`_sight_pos`), así que el
  arquero que entra a alcance y a la vista en el mismo paso dispara en el siguiente.
- **Colocación**: el arquero va al **anillo exacto de su alcance** (Chebyshev = `range`) alrededor del objetivo; si no hay casilla libre
  y transitable en ese anillo, prueba el anillo de dentro (así funciona la regla de una escuadra por casilla). Con el mismo coste de ruta, la
  elección es la del buscador de rutas, así que puede acabar en una diagonal del anillo, no en línea recta. Si el objetivo está en
  alcance pero **no lo ve** (niebla), se acerca como un cuerpo a cuerpo hasta verlo y entonces dispara (el mismo turno). Contra un edificio, igual (anillo a `range` de su huella; nunca pegado si hay sitio).
- El evento `attacked` lleva `ranged: true` si el que golpea tiene `range` > 1; el animador (`TurnAnimator.active_shots`) crea de ahí
  una flecha: sale al soltar la cuerda (40 % de su golpe) y llega al final, en arco bajo, y solo se dibuja donde hay visión. Desde
  #243 (parte 2) el disparo sale en el paso en que se apuntó y vuela hacia la casilla de la víctima en ese paso.
  La barra de vida se actualiza con el estado final del turno (como el cuerpo a cuerpo), no justo al llegar la flecha.
- **Plan del turno**: `preview_unit` añade `range` al objetivo; para un arquero se dibuja un rombo tenue con su alcance centrado en el
  punto de disparo, además de la línea de ataque (que ya salía de ahí).
- Pruebas: `tests/test_ranged_combat.gd`.

### Triángulo (parte 6, hecho)

- Datos: `class` y `bonus` en `data/units.json` (tabla de arriba). `GameData.unit_class`, `bonus_vs(kind, clase)` y
  `damage_vs(kind_atacante, ataque, kind_objetivo)` = `floor(ataque × bonus)`; la usa
  `TurnResolver._combat` contra **unidades**. Contra edificios no hay bonus. Sin azar, sin campos nuevos de estado (no sube la versión).
  Garrotero, aldeano y explorador son `infantry` (sin bonus ni ventaja contra ellos).
- Consecuencia: el arquero (5) hace 7 al lancero y el lancero 12 al jinete; jinete 13 al arquero (lo mata en 2 golpes).
- Tooltip del botón de entrenar (`OrderList.matchup_text`): «Fuerte contra jinetes (×1,5). Débil contra arqueros.», sacado de los datos
  (`GameData.strong_against` / `weak_against`: «débil» = las tropas que tienen bonus contra su clase).
- Arte: jinete con golpe y caída (`unit/horseman_attack`, `unit/horseman_die`; ver `unidades.md`).
- IA: composición y contraataque según lo que ve (ver `ia.md`). Pruebas: `tests/test_matchups.gd`.

### Reglas

- **Alcance a distancia**: una unidad con `range` > 1 puede atacar a un objetivo a distancia de Chebyshev ≤ `range`
  (para un edificio, a su casilla de huella más cercana). Con `range` 1 sigue valiendo la regla de arriba.
- **Solo lo que ve**: un ataque a distancia exige que el objetivo esté en una casilla **visible** para su bando en
  ese momento (mientras anda, con lo que veía en el paso anterior: ver `turnos.md`). No dispara a ciegas contra la niebla ni contra recuerdos.
  No hay línea de visión por obstáculos (árboles, edificios no tapan): simple y fiable.
- **Sin azar**: el arquero nunca falla ni se desvía (decisión propuesta en el issue), para que el plan del turno sea fiable.
- **Sin castigo cuerpo a cuerpo**: un arquero con un enemigo pegado dispara con normalidad (sin alcance mínimo).
- **Colocarse a su alcance**: la orden `attack` lleva a cada unidad a la **primera casilla de su ruta desde la que
  alcanza al objetivo** (a `range` casillas como mucho), no a una adyacente. En un **grupo mixto**, cada uno se para
  donde le toca: los lanceros y jinetes se meten en el cuerpo a cuerpo y los arqueros se quedan detrás. Cabe la regla
  de una escuadra por casilla (si está ocupada, la más cercana con hueco que siga a su alcance).
- **Rival**: el rival con IA (`ia.md`) ya produce las tropas nuevas.
- Guardado: sin campos nuevos de estado (`class`, `range`, `bonus` son datos); no sube la versión.

### Qué ve el jugador

- **Proyectil**: al disparar el arquero se ve una **flecha** que vuela de él al objetivo durante la fase de acción
  del turno, en arco bajo, y el golpe (barra de vida, caída) se aplica al llegar. Una flecha por disparo.
- **Panel de selección**: ataque y alcance (`ataque 5 · alcance 4`); con bonus, `+50 % contra
  lanceros`. En varias unidades, el resumen por tipo ya existente.
- **Botón de producción**: el tooltip dice contra qué es fuerte y contra qué débil (p. ej. «Arquero — fuerte contra
  lanceros, débil contra jinetes. 30 comida, 40 madera»). Se genera a partir de `bonus` en los datos.
- **Plan del turno**: la línea de ataque (#205) parte del punto de disparo y, para un arquero, se marca el alcance.
- Arte: arquero (capucha verde, arco y carcaj), jinete (caballo pardo con jinete de armadura ligera y lanza corta),
  cada uno con quieto, andar, golpe/disparo y caída en 8 direcciones, retrato e iconos.

### Criterios de aceptación

- Dado un arquero y un enemigo visible a 4 casillas, cuando se resuelve el turno, entonces dispara sin acercarse más
  y se ve la flecha; a 5 casillas se acerca primero lo justo.
- Dado un enemigo a 3 casillas dentro de la niebla (no visible), cuando se ordena atacar, entonces el arquero no
  dispara hasta verlo.
- Dado un grupo con lanceros y arqueros al que se ordena atacar a un enemigo, entonces los lanceros acaban adyacentes
  y los arqueros a su alcance sin pegarse (si pueden).
- Dados lancero, jinete y arquero, entonces el daño es: lancero→jinete 11, jinete→arquero 13, arquero→lancero 6;
  y sin ventaja: arquero→jinete 4, jinete→lancero 8, lancero→arquero 7.
- Dado el mismo estado y semilla, entonces el combate con arqueros y jinetes da el mismo resultado; guardar y cargar
  a mitad no lo cambia.
- Dada una unidad de caballería francesa, cuando recorre 4 casillas antes de golpear, entonces hace ×1,25 de daño;
  con menos de 4 casillas aplica el daño normal.
- Dada una unidad nueva con `range`, `class` y `bonus` en `data/` y sin código, entonces funciona (constitución IV).

## Lo que se quitó

- **Posturas** (agresiva, defensiva y quieta), guardia y descanso: las sustituye «Defenderse» (Noe, 30 dic 2026).
- **Todo a la vez** (golpes y movimientos de todos los bandos al terminar el turno): sustituido por las tropas por orden (Noe, 30 dic 2026).
- **Avanzar atacando** (Noe, 30 dic 2026: «tampoco me cuadra mucho»). Quien se mueve no ataca por el camino.

## Decisiones (propuestas de #220, a confirmar por Noe)

- Aldeanos atacados: siguen con lo suyo hasta que el jugador los aparta o los refugia en el centro urbano con «Poner a salvo»
  (`economia.md`). No atacan.
- Los muertos solo se dibujan mientras se anima el turno en que caen y las
  ruinas de un edificio que aún tiene el dibujo antiguo se ven oscurecidas, sin escombros.
- Parte 4: el golpe se anima tras caminar (como las demás acciones); desde #243 (parte 1) golpea el mismo turno aunque
  llegue con todo el movimiento gastado (una unidad que ya estaba en alcance golpea siempre). Los muertos de otro
  bando se desvanecen en vez de caer.
- Los edificios solo reciben daño de unidades enemigas y el rival los ataca con órdenes de `attack` contra edificios (#222, parte 4).

## Pendiente

- Curar; botín de los campamentos.
