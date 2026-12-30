# Tropas por orden, base a la vez (de prueba)

## Qué es y para qué

Con todo a la vez, dos tropas que se pelean pueden irse, cruzarse o perseguirse sin alcanzarse, y el combate se ve raro (Noe, 30 dic
2026). Con esta opción cada bando mueve y pega en su turno: el golpe y la respuesta se ven en cuanto se da la orden y nadie más se mueve
mientras tanto. Lo de la base (aldeanos, obras, entrenamiento, comercio) sigue a la vez para todos, para no esperar.

Es una prueba: se elige en «Nueva partida» (`turns` = `by_side`). Sin elegirla, el juego es el de siempre.

## Reglas

Una ronda (un turno del contador) va así:

1. **Tus tropas.** Cada orden de andar o de atacar se hace al darla. Una tropa anda hasta sus casillas de siempre, en uno o varios
   tramos, y pega **una vez**. Después de pegar ya no se mueve. Frenada por la zona de control de un enemigo, ya no anda, pero puede pegar.
2. **Al terminar el turno**, tus tropas acaban lo pendiente: siguen los viajes de varios turnos; las que no han recibido órdenes atacan a
   quien vean, según su postura; y las que se han movido y tienen a un enemigo a tiro le pegan sin moverse. Luego disparan tus torres
   y centros urbanos.
3. **Los demás bandos**, uno detrás de otro, hacen lo mismo. Los aliados juegan seguidos, en el mismo turno de bando, y cada uno ve ya lo
   que ha movido el anterior.
4. **La base de todos, a la vez**: aldeanos y comerciantes, obras, producción, recolección y visión, como en `turnos.md`.

**El golpe.** Quien recibe un golpe responde **a la vez** si es soldado y tiene al atacante a su alcance, los dos con las figuras que
tenían antes del choque: pueden caer los dos. Quien no llega (un lancero al que dispara un arquero) no responde. Se responde a cada
ataque, tenga la postura que tenga, y responder no gasta el golpe propio. El daño, las ventajas entre tropas y el reparto de golpes
de una escuadra son los de `combate.md`.

**Atacar con varias a la vez.** Van de una en una, primero las de más alcance, y paran cuando cae el enemigo: las que no han hecho
falta siguen elegidas y libres.

**La IA** juega con las mismas reglas: decide con lo que ve al empezar su turno, cuando los anteriores ya han movido, y sus
tropas atacan también con las de más alcance por delante.

## Cómo se usa

- El rótulo del turno dice a quién le toca: «Turno 12 · Tus tropas», «· Tropas de los otomanos», «· La base de todos».
- Clic derecho en una casilla o en un enemigo: se hace en el momento, sin mover la cámara, y se puede seguir dando órdenes sin esperar.
- Las casillas que se marcan son las que le quedan por andar a la tropa. Si ya ha pegado, la orden se guarda para el turno siguiente y lo avisa.
- El cuadro sobre un enemigo dice lo que quitará tu ataque y lo que quitará su respuesta.
- No se avisa de tropas sin órdenes si ya se han movido o han pegado.
- El ataque del rival se ve con la cámara, como siempre.

## Criterios de aceptación (`tests/test_troop_turns.gd`)

- Dada una partida sin la opción, cuando se manda mover a una tropa, entonces no se mueve hasta acabar el turno.
- Dada la opción, cuando se manda mover a una tropa, entonces anda ya, y no más de sus casillas por turno.
- Dado un ataque entre dos tropas con 1 de vida, entonces caen las dos.
- Dado un arquero que dispara desde lejos, entonces el lancero no responde.
- Dada una tropa que ya ha pegado, cuando se le manda otra cosa, entonces no la hace hasta el turno siguiente.
- Dadas dos tropas contra un enemigo que cae con la primera, entonces la segunda no se mueve.
- Dada una torre, entonces dispara una vez por ronda, en el turno de su bando.
- Dado el cuadro de pronóstico, entonces acierta el daño dado y recibido.
- Dada la misma semilla, entonces dos partidas entre máquinas son idénticas.

## ¿Es justo empezar?

Medido con 381 batallas entre ejércitos iguales llevados por la IA, la mitad empezando cada lado: gana quien mueve primero el 51 %. No
hay ventaja que compensar. Golpe y respuesta a la vez es lo que lo iguala.

## Decisiones

- Noe (30 dic 2026): probarlo con los detalles a elección de Claude; respuesta a la vez que el golpe; si dos aliados quieren mover, el
  otro ve ya lo que has movido y manda quien mueve antes.
- De Claude, sin confirmar: después de pegar no se anda; las tropas sueltas atacan solas al terminar el turno; se responde a cada
  ataque; las torres disparan en el turno de su bando.

## Pendiente

- En línea: el servidor cierra el turno cuando llegan las órdenes de todos y tendría que pasar las de cada bando al momento. Entre aliados
  a la vez, la casilla es de la primera orden que llega; la otra tropa ni se mueve ni gasta movimiento, y su dueño recibe un aviso.
- «Repetir» y el resumen de combates solo guardan lo último de la ronda.
