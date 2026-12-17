# Turnos, determinismo y guardado

El juego es por turnos: el jugador da órdenes con el tiempo parado y al pulsar "Terminar turno" se resuelven todas.

## Reglas

- Las órdenes se dan durante el turno y se ejecutan al terminarlo; las que se dan mientras se resuelve se ignoran.
- **Ver lo que va a pasar (#205):** el movimiento NO se aplica al dar la orden: todo se resuelve al pulsar "Terminar
  turno". Al seleccionar una unidad con orden, la pantalla dibuja lo que hará el turno siguiente (ver `unidades.md`,
  "Plan del turno siguiente"). No hay una simulación aparte: la previsualización ejecuta la misma resolución de esa
  unidad sobre una **copia** del estado (`TurnResolver.preview_unit`), así que el resultado es el mostrado, no
  modifica el estado real y no se guarda (constitución II).
- La visión (niebla) se recalcula solo al terminar el turno.
- **Rival con IA (#222, ver `ia.md`)**: al pulsar "Terminar turno", **antes** de resolver, la IA del rival da sus órdenes
  con las mismas funciones que la interfaz y usando solo su propia visión; después se resuelve todo a la vez (las
  unidades de los dos jugadores por id ascendente, sin ventaja para nadie en la fase de ataque). Recursos, población y
  visión son **por jugador** y la resolución calcula la visión de cada uno al final. Las órdenes del rival son
  deterministas (sin `randi()` global: RNG de la partida con su semilla) y no se ven hasta que se resuelven.
- Orden de resolución dentro del turno: las unidades por id ascendente (el orden decide quién ocupa los huecos de una casilla llena); cada una se mueve y actúa (recolecta,
  deposita, construye, cultiva). Después avanzan la producción y las obras, y al final se recalcula la visión.
  Con combate (#220) el orden es: 1) se eliminan las unidades muertas del turno anterior; 2) cada unidad (id
  ascendente) elige objetivo si está inactiva y es militar (ataque automático), se mueve y actúa; 3) **fase de ataque
  simultánea**: se calcula todo el daño con la vida de ese instante y se aplica de golpe; 4) las de vida 0 quedan
  muertas y los edificios con vida 0, en ruinas; 5) producción y obras; 6) visión. Ver `combate.md`. La orden `attack` (parte 4; también contra edificios, #222) se procesa en el paso 2: la unidad camina hacia su objetivo y, si le sobra movimiento, lo marca para la fase de ataque; el plan del turno (#205) la muestra.
  Una unidad que nace en un turno puede recibir órdenes desde el siguiente.
- La resolución es determinista: el mismo estado y la misma semilla dan siempre el mismo resultado. Los desempates
  son fijos (id menor; en casillas, menor y y luego menor x).
- Todo el estado de la partida (mapa, recursos, unidades con su casilla, destino y ruta (lista de casillas), edificios, obras, colas,
  puntos de reunión, granjas, población, vida, bando, objetivos de ataque, niebla y turno; con #222 también las reservas, población y visión de cada jugador, la dificultad y la memoria de la IA) se puede guardar y restaurar exactamente: una partida
  guardada a mitad de camino continúa idéntica.
- La simulación (`src/sim/`) no depende de escenas ni de la interfaz (constitución II); la pantalla solo lee el
  estado y envía órdenes.

## Criterios de aceptación

- (#220) Dados dos unidades que se pueden matar, cuando se resuelve el turno, entonces el resultado no depende del
  orden de id y el combate es idéntico con la misma semilla, también tras guardar y cargar a mitad.

- (#205) Dada una unidad con una orden, cuando se pide su plan del turno siguiente, entonces el estado no cambia y,
  al terminar el turno, la unidad acaba en la última casilla del plan.

- Dados dos estados iguales con la misma semilla, cuando se resuelven N turnos, entonces son idénticos.
- Dada una partida guardada a mitad de un movimiento, cuando se carga y se resuelve el turno, entonces el
  resultado es el mismo que sin guardar.

- (#222) Dado el fin de turno del jugador, cuando hay un rival, entonces la IA da sus órdenes antes de resolver y todo
  se resuelve a la vez; con la misma semilla y las mismas órdenes del jugador el resultado es idéntico, también tras
  guardar y cargar a mitad (incluida la memoria de la IA).
- (#222) Dados dos jugadores, cuando se resuelve el turno, entonces el resultado no depende de quién tiene el id menor
  en la fase de ataque y la visión de cada uno se calcula con sus propias unidades.
