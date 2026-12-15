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
- Orden de resolución dentro del turno: las unidades por id ascendente (el orden decide quién ocupa los huecos de una casilla llena); cada una se mueve y actúa (recolecta,
  deposita, construye, cultiva). Después avanzan la producción y las obras, y al final se recalcula la visión.
  Una unidad que nace en un turno puede recibir órdenes desde el siguiente.
- La resolución es determinista: el mismo estado y la misma semilla dan siempre el mismo resultado. Los desempates
  son fijos (id menor; en casillas, menor y y luego menor x).
- Todo el estado de la partida (mapa, recursos, unidades con su casilla, destino y ruta (lista de casillas), edificios, obras, colas,
  puntos de reunión, granjas, población, niebla y turno) se puede guardar y restaurar exactamente: una partida
  guardada a mitad de camino continúa idéntica.
- La simulación (`src/sim/`) no depende de escenas ni de la interfaz (constitución II); la pantalla solo lee el
  estado y envía órdenes.

## Criterios de aceptación

- (#205) Dada una unidad con una orden, cuando se pide su plan del turno siguiente, entonces el estado no cambia y,
  al terminar el turno, la unidad acaba en la última casilla del plan.

- Dados dos estados iguales con la misma semilla, cuando se resuelven N turnos, entonces son idénticos.
- Dada una partida guardada a mitad de un movimiento, cuando se carga y se resuelve el turno, entonces el
  resultado es el mismo que sin guardar.
