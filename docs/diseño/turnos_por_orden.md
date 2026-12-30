# Tropas por orden, base a la vez

## Qué es y para qué

Con todo a la vez, dos tropas que se pelean pueden irse, cruzarse o perseguirse sin alcanzarse, y el combate se ve raro (Noe, 30 dic
2026). Por eso cada bando mueve y pega en su turno: el golpe y la respuesta se ven en cuanto se da la orden y nadie más se mueve
mientras tanto. Lo de la base (aldeanos, obras, entrenamiento, comercio) sigue a la vez para todos, para no esperar.

Es la única forma de jugar (Noe, 30 dic 2026: «que no sea una opción, es como se juega»), también en línea (`multijugador.md`).

## Reglas

Una ronda (un turno del contador) va así:

1. **Tus tropas.** Cada orden de andar o de atacar se hace al darla. Una tropa anda hasta sus casillas de siempre, en uno o varios
   tramos, y pega **una vez**. Después de pegar ya no se mueve. Frenada por la zona de control de un enemigo, ya no anda, pero puede pegar.
2. **Al terminar el turno**, tus tropas acaban lo pendiente: siguen los viajes de varios turnos. Las que no han hecho nada **se
   defienden**; ninguna ataca sin que se lo mandes. Luego disparan tus torres
   y centros urbanos.
3. **Los demás bandos**, uno detrás de otro, hacen lo mismo. Los aliados juegan en el mismo turno de bando: si son personas, a la vez, y cada
   una ve al momento lo que mueve la otra; las máquinas, detrás de las personas de su equipo.
4. **La base de todos, a la vez**: aldeanos y comerciantes, obras, producción, recolección y visión, como en `turnos.md`.

**Los aldeanos y los comerciantes también andan en cuanto se les manda algo** (también a recoger, cultivar o construir), hasta sus casillas de
siempre; lo que les quede lo andan al cerrar la ronda, que es cuando recogen, descargan y construyen. Recogen lo mismo que si anduvieran
entonces. **Una unidad recién creada** sale al cerrar la ronda y se mueve en ese mismo turno que empieza.

**El golpe.** Quien recibe un golpe responde **a la vez** si es soldado y tiene al atacante a su alcance, los dos con las figuras que
tenían antes del choque: pueden caer los dos. Quien no llega (un lancero al que dispara un arquero) no responde. Se responde a cada
ataque, y responder no gasta el golpe propio. El daño, las ventajas entre tropas y el reparto de golpes
de una escuadra son los de `combate.md`.

**Defenderse** (`defend` de `data/game_config.json`). La tropa que en su turno no se mueve ni ataca se defiende: recibe un 25 % menos de
daño, también de las torres, y responde un 25 % más fuerte, hasta que vuelva a hacer algo. No hay que mandarlo. Quien dispara desde fuera
de su alcance no recibe respuesta: así se rompe una defensa. No hay posturas, guardia ni descanso.

**Apoyo** (`Support`; Noe, 30 dic 2026: que sea el «comportamiento por defecto del modo defensa»). Cuando un enemigo ataca a una unidad tuya o de
un aliado, también a un aldeano, las tropas que **se están defendiendo** y lo tienen a su alcance sin moverse le pegan también: las de cuerpo a
cuerpo, si están pegadas a él; las que tiran de lejos, si lo tienen a tiro.

- **A quien tira de lejos no se le apoya** (Claude, por lo medido abajo): un arquero al que alcanzan se las arregla solo.
- Cada una apoya **una vez por ronda** y con la **mitad de su golpe** (`support_pct` de `defend`), sin el 25 % de más de la respuesta. Va a la
  vez que el golpe y la respuesta, y no provoca otra. Si el atacante ya cae, las que no hacen falta no lo gastan.
- Los edificios atacados no reciben apoyo. Apoyar no quita la defensa.
- **Se contrarresta** disparando a los de delante desde el máximo alcance (los de detrás ya no llegan), gastándoles antes el apoyo con otra
  tropa, o atacando a quien quede apartado.
- Antes de atacar, el cuadro dice cuántas apoyan y cuánto quitan, y se marcan en rojo en el mapa. Solo las que se ven.
- La máquina lo cuenta al decidir si le compensa atacar, y sus tropas también se apoyan.

**Atacar con varias a la vez.** Van de una en una, primero las de más alcance, y paran cuando cae el enemigo: las que no han hecho
falta siguen elegidas y libres.

**La IA** juega con las mismas reglas: decide con lo que ve al empezar su turno, cuando los anteriores ya han movido, y sus
tropas atacan también con las de más alcance por delante. A las que no están en una oleada les compensa atacar a quien ven solo si, por lo
que cuesta cada una, quitan al menos `brave_pct` de cada 100 de lo que pierden (`data/ai.json`); si no, se defienden. En fácil atacan siempre.

## Órdenes que ya no valen

(Noe, 30 dic 2026: «si ya no se puede hacer, que te requiera volver a marcar que hacer».) Al empezar a mover una persona se repasan las órdenes
que le quedaban de antes (`StaleOrders.review`). Las que ya no se pueden hacer se quitan, con lo que tuvieran encolado detrás: sin
silueta, la unidad vuelve a pedir órdenes y sale un aviso en las novedades. Se quitan:

- **Atacar a una tropa** que ha caído, que ya no se ve, o que **se ha movido y este turno no se le alcanza**. Si aún se le alcanza, vale. A
  una lejana que sigue donde estaba se sigue yendo, turno tras turno. Lo mismo cuando le toca a un ataque encolado.
- **Atacar un edificio** que ha caído o ya no está ahí, y cualquier ataque en el que la tropa ni puede acercarse.
- **Un viaje** al que se le ha cortado el camino.
- **Un grupo de aldeanos** con la obra o la granja perdidas (una granja en ruinas no se cultiva), sin más recurso cerca, o sin camino a
  su sitio. Si tenía algo encolado, sigue con ello. Con la carga llena y sin depósito espera a que haya uno, como siempre.

La máquina no lo necesita: decide de nuevo cada turno.

## Cómo se usa

- El rótulo del turno dice a quién le toca: «12 · Tus tropas», «· Tropas de los otomanos», «· La base de todos».
- Clic derecho en una casilla o en un enemigo: se hace en el momento, sin mover la cámara, y se puede seguir dando órdenes sin esperar.
- Las casillas que se marcan son las que le quedan por andar a la tropa. Si ya ha pegado, la orden se guarda para el turno siguiente y lo avisa.
- El cuadro sobre un enemigo dice lo que quitará tu ataque y lo que quitará su respuesta.
- No se avisa de tropas sin órdenes si ya se han movido o han pegado, salvo que se hayan acercado y tengan a un enemigo a tiro.
- El botón «Defenderse» no cambia nada en el combate: solo hace que la tropa deje de pedir órdenes hasta que se le dé una.
- Quien se defiende lleva un escudo encima, y al pasar el ratón por un enemigo se dice cuánto le ayuda. El pronóstico ya lo cuenta.
- El ataque del rival se ve con la cámara, como siempre.

## Criterios de aceptación (`tests/test_troop_turns.gd`)

- Dada una partida contra la IA, cuando se manda mover a una tropa, entonces anda ya, y no más de sus casillas por turno.
- Dado un ataque entre dos tropas con 1 de vida, entonces caen las dos.
- Dado un arquero que dispara desde lejos, entonces el lancero no responde.
- Dada una tropa que ya ha pegado, cuando se le manda otra cosa, entonces no la hace hasta el turno siguiente.
- Dadas dos tropas contra un enemigo que cae con la primera, entonces la segunda no se mueve.
- Dado un aldeano al que se manda a por madera, entonces anda ya y recoge la misma en los mismos turnos que si anduviera al final.
- Dada una unidad recién creada, cuando se le manda andar, entonces anda en ese mismo turno.
- Dada una torre, entonces dispara una vez por ronda, en el turno de su bando.
- Dada una tropa que no hace nada en su turno, entonces recibe un 25 % menos y responde un 25 % más fuerte (`tests/test_defenderse.gd`).
- Dadas unas tropas que se defienden, cuando atacan a una de cuerpo a cuerpo o a un aldeano, suyos o de un aliado, entonces apoyan las que llegan, a
  mitad de fuerza y una vez por ronda (`tests/test_apoyo.gd`).
- Dada una tropa sin órdenes al lado de un enemigo, cuando acaba el turno, entonces no ataca.
- Dado el cuadro de pronóstico, entonces acierta el daño dado y recibido.
- Dado un ataque guardado, cuando el enemigo se va a donde no se le alcanza, entonces la tropa pide otra orden (`tests/test_stale_orders.gd`).
- Dada la misma semilla, entonces dos partidas entre máquinas son idénticas.

## ¿Es justo empezar?

Medido con 381 batallas entre ejércitos iguales llevados por la IA, la mitad empezando cada lado: gana quien mueve primero el 51 %. No
hay ventaja que compensar. Golpe y respuesta a la vez es lo que lo iguala.

## ¿Gana siempre quien se queda quieto?

No. Medido con 8 y 16 escuadras por bando, uno ataca y otro solo se defiende, cruzando cinco ejércitos (lanceros, arqueros, jinetes, lanceros y
arqueros, y los tres). Cada defensa tiene quien la gane atacando:

| Se defienden quietos | Les gana quien ataca con |
|---|---|
| Lanceros | arqueros, lanceros y arqueros, los tres |
| Arqueros | lanceros, jinetes |
| Jinetes | lanceros, arqueros, lanceros y arqueros, los tres |
| Lanceros y arqueros | arqueros, lanceros y arqueros, los tres |
| Los tres | arqueros, lanceros y arqueros, los tres |

Con un ejército igual y de un solo tipo gana quien se queda quieto, también sin apoyo; con uno mezclado, quien ataca. Si se apoyara también a los
arqueros, a los arqueros quietos no les ganaba nadie, ni bajando el apoyo al 15 %; por eso a ellos no se les apoya.

## Decisiones

- Claude (30 dic 2026), sin confirmar: el samurái desvía solo el primer ataque de cada turno, como dice su ficha, y no uno por atacante.
- Noe (30 dic 2026): probarlo con los detalles a elección de Claude; respuesta a la vez que el golpe; si dos aliados quieren mover, el
  otro ve ya lo que has movido y manda quien mueve antes.
- Noe (30 dic 2026): es la forma de jugar, no una opción; una unidad recién creada se puede mover en ese mismo turno.
- Noe (30 dic 2026): «Defenderse»; la tropa que no hace nada se defiende, en vez de atacar sola; fuera guardia, el «pasar turno» de cada
  tropa y las posturas.
- Claude (30 dic 2026), sin confirmar: a un enemigo lejano que no se ha movido se le sigue yendo sin volver a preguntar.
- Dado por bueno por Noe (30 dic 2026): después de pegar no se anda; se responde a cada ataque; las torres disparan en el turno de su bando.

## Pendiente

- «Repetir» y el resumen de combates solo guardan lo último de la ronda.
