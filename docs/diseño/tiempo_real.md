# Modo en tiempo real (RTS)

## Qué es y para qué

Al crear una partida se elige **Por turnos** o **Tiempo real (RTS)** (Noe, 31 dic 2026). En tiempo real nadie termina turnos: el tiempo corre
solo para todos. Es el mismo juego: mismas civilizaciones, eras, edificios, tropas, costes, mapas y opciones. El modo por turnos no cambia
en nada. Se juega contra máquinas, con amigos en línea o solo mirando a las máquinas.

## Reglas (`data/rts.json`)

- El tiempo va en **pulsos** de una décima. Todo lo que los datos cuentan «por turno» vale por `turn_ticks` = 80 pulsos: **8 segundos**.
  Una casa de 3 turnos son 24 s, y así con obras, entrenamiento, mejoras, monumentos y comercio. La pantalla lo enseña en segundos.
- **Andar**: una casilla cuesta `cell_ticks` / movimiento de la tropa (nunca menos de `min_cell_ticks`); en diagonal, 1,4 veces más. Andando se
  puede cruzar con otras; al pararse, **1 unidad, 1 casilla**.
- **Trabajar**: se recoge y se construye cada `work_ticks` (2 s) la parte que toca de lo de un turno.
- **Pegar**: una tropa pega cada `strike_ticks` (1,5 s) el `strike_pct` (25 %) de lo que pega en un turno; torres y centros urbanos, cada 2 s
  el 35 %. Los golpes de un pulso caen a la vez. El desvío del samurái vuelve cada 4,5 s.
- **Tropas paradas**: se defienden solas de lo que ven, sin alejarse más de `leash` (9) casillas, y vuelven a su sitio. Con «Defenderse» no se
  mueven. Los aldeanos del jugador no huyen ni pelean solos, como por turnos.
- **Curar** (`RtsHealing`): el curandero que no tiene órdenes atiende solo al herido más cercano, a `tend_radius` (8) casillas de su sitio, y
  luego vuelve. Cura cada `cure_ticks` (2 s) la parte que toca de lo de un turno (`combate.md`). Se para si esa tropa está peleando: si ha dado
  o recibido un golpe en los últimos `rest_ticks` (5 s). Dos curanderos se reparten los heridos. Con «Defenderse» solo cura a los de al lado,
  y con «Atacar al avanzar» va curando por el camino. Con clic derecho en un herido se queda con él hasta que está sano.
- **Lugares sagrados** (`mapa.md`): el oro de un turno entra poco a poco, cada `work_ticks` (2 s) la parte que toca, mientras la tropa siga encima:
  12 de oro cada 8 s. Lo que entra por minuto los cuenta.
- **Atacar al avanzar** (Ctrl y clic derecho, o su botón): van al sitio peleando con quien se cruza y, al llegar, contra los edificios
  que haya cerca. Solo existe en este modo: sin turnos no se puede dar cada golpe a mano.
- **Guardar**: en cualquier momento; se guarda sola cada `autosave_turns` (8) turnos, 64 s. La lista de guardados dice «Tiempo real» y su reloj.

## Cómo se usa

- Junto al minimapa: reloj, pausa (Espacio). En pausa se pueden dar órdenes. El menú también para el juego.
- Donde estaba «Terminar turno» queda el aviso de aldeanos parados; con Intro se va al siguiente grupo.
- Junto a cada recurso, lo que entra por minuto. En el tablero final, «Minuto a minuto».
- No sale la previsión del combate al apuntar: era para decidir golpe a golpe.

## Máquinas (`ai` en `data/rts.json`)

La economía, los edificios y las mejoras los decide la misma cabeza que por turnos (`RivalAI`), una vez por turno de 8 s y repartida en pulsos
para que no haya parones. Las tropas las lleva `RtsWar` (oleadas, retirada, defensa, incursiones, ayudar a aliados, tesoros).

| | Fácil | Normal | Difícil | Diablo |
|---|---|---|---|---|
| Piensa en sus tropas cada | 8 s | 4 s | 2,5 s | 1 s |
| Dirige los golpes en la pelea | no | no | cada 1 s | cada 0,3 s, y los que disparan se apartan |
| Recoge | 85 % | 100 % | 120 % | 135 % |
| Primer ataque | tarde | algo más tarde que por turnos | igual | igual, y solo con ventaja clara |

Ninguna ve más de lo que ve su niebla. `set` cambia, solo en este modo, números de `ai.json`.
Se mide con `tools/equilibrio/rts.gd` (partidas entre máquinas, con las mismas semillas y los bandos cambiados).

## En línea (`src/red/juego_rts.gd`)

- Las órdenes no se hacen al darlas: van al servidor, que las numera, y se hacen en todas las pantallas en el mismo pulso (unas décimas
  después). El servidor es el de siempre, sin cambios: para él son jugadas como las demás.
- Una de las pantallas (la primera plaza conectada) lleva el reloj: cada `pulse_ms` manda un «pulso» que dice hasta dónde se puede jugar.
  Las demás no pasan de ahí. Si se calla 3 s, lo lleva la siguiente.
- Cada 4 s todas mandan una suma de control. Si no coinciden, se avisa y se puede volver a cargar. Con ella se sabe también quién va
  atrasado: el reloj lo espera, hasta 30 s.
- La pausa vale para todos y la quita cualquiera. Si alguien se desconecta se para sola; los demás pueden seguir sin él, y al volver se pone
  al día desde la copia de su navegador.
- Cada hora de partida son unas 14 400 jugadas de reloj y 900 sumas por persona (tope del servidor: 200 000 por partida).

## Código

`GameState.rts` (`Rts`) solo existe en estas partidas. `src/sim/rts.gd` (pulso, andar, trabajar, producir), `rts_combat.gd`, `rts_body.gd`
(lo que lleva cada unidad), `rts_healing.gd` (curanderos), `rts_ai.gd` y `rts_war.gd`; `src/rts_session.gd` (la sesión); `src/ui/rts_*.gd` (mapa, animación y barra).
Mismo estado y mismas órdenes en los mismos pulsos dan la misma partida; al empezar cada turno de 80 pulsos las máquinas olvidan lo que
llevaban a medias, así que cargar ahí sigue igual que si no se hubiera cargado.

## Criterios de aceptación (`tests/test_rts.gd`, `tests/test_rts_net.gd`)

- Dado un panel de nueva partida, cuando no se toca nada, entonces la partida es por turnos y su guardado no lleva nada nuevo.
- Dada una orden de mover, cuando pasan los pulsos, entonces la tropa se ve entre dos casillas y al parar no comparte la suya.
- Dadas dos partidas con la misma semilla y órdenes, o una guardada y cargada, entonces siguen iguales pulso a pulso.
- Dadas dos pantallas en línea con retraso, un corte y una pausa, entonces acaban con las mismas sumas.
- Dado un curandero parado y un herido cerca que no pelea, cuando pasan unos segundos, entonces va a él y lo cura; si pelea, espera
  (`tests/test_curandero.gd`).
- Dada una tropa en un lugar sagrado, cuando pasan 8 s, entonces su dueño ha cobrado 12 de oro (`tests/test_lugares_sagrados.gd`).
- Dada una máquina de cualquier dificultad, cuando pasan 2 minutos y medio, entonces crece, construye y tiene trabajando a su gente.

## Decisiones

- Con línea desde la primera versión (Noe, 31 dic 2026, tarjeta).
- Siempre a la misma velocidad: hubo un botón de ×0,5 a ×3 y Noe lo quitó (31 dic 2026).
- El curandero cura solo (Noe, 1 ene 2027); de Claude, los 5 s sin golpes, las 8 casillas y que se repartan los heridos.
- De Claude, sin confirmar: 8 s por turno de los datos; pausa; tropas paradas que se defienden; «Atacar al avanzar» solo aquí;
  la pausa en línea la pone y la quita cualquiera; sin previsión de combate; los números de las máquinas.
