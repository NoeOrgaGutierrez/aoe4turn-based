# Turnos, determinismo y guardado

El juego es por turnos: el jugador da órdenes con el tiempo parado y al pulsar "Terminar turno" se resuelven todas.

## Reglas

- Las órdenes se dan durante el turno y se ejecutan al terminarlo; las que se dan mientras se resuelve se ignoran.
- **Excepción (#205): el movimiento de una orden manual de mover se aplica en el momento de darla** (ver `unidades.md`,
  "Movimiento manual inmediato"): la unidad pasa ya a la casilla a la que llega este turno y la resolución no la
  vuelve a mover en ese turno.
- **Previsualización fiel (decisión de #205):** no hay una simulación aparte. La orden de mover ejecuta en la
  simulación (`src/sim/`) el mismo paso de movimiento que usa la resolución (misma función) y deja a la unidad en su
  casilla de llegada; la pantalla solo dibuja el estado. Así el resultado final es por construcción el mostrado, y
  sigue siendo determinista y guardable (constitución II). Cancelar es otra orden a la simulación que devuelve la
  unidad a su casilla de inicio de turno.
- **La visión (niebla) solo se recalcula al terminar el turno** (#205), nunca al mover ni cancelar: mover y cancelar
  no dan información.
- Al resolver, las unidades ya movidas este turno saltan solo la fase de movimiento (siguen actuando: recolectan,
  depositan, construyen, cultivan); al terminar se limpia su marca y se fija su casilla de inicio del turno siguiente.
- Orden de resolución dentro del turno: las unidades por id ascendente (el orden decide quién ocupa los huecos de una casilla llena); cada una se mueve y actúa (recolecta,
  deposita, construye, cultiva). Después avanzan la producción y las obras, y al final se recalcula la visión.
  Una unidad que nace en un turno puede recibir órdenes desde el siguiente.
- La resolución es determinista: el mismo estado y la misma semilla dan siempre el mismo resultado. Los desempates
  son fijos (id menor; en casillas, menor y y luego menor x).
- Todo el estado de la partida (casilla de inicio de turno y marca de "movida este turno" de cada unidad, mapa, recursos, unidades con su casilla, destino y ruta (lista de casillas), edificios, obras, colas,
  puntos de reunión, granjas, población, niebla y turno) se puede guardar y restaurar exactamente: una partida
  guardada a mitad de camino continúa idéntica.
- La simulación (`src/sim/`) no depende de escenas ni de la interfaz (constitución II); la pantalla solo lee el
  estado y envía órdenes.

## Criterios de aceptación

- (#205) Dada una unidad con una orden manual de mover ya dada, cuando se termina el turno, entonces acaba en la
  casilla en que se veía y no avanza más ese turno.
- (#205) Dado el mismo estado, cuando se da la orden y se resuelve, y cuando se da, se guarda, se carga y se resuelve,
  entonces el resultado es idéntico.
- (#205) Dada una unidad movida y un turno resuelto, entonces su casilla de inicio del turno siguiente es donde acabó.
- Dados dos estados iguales con la misma semilla, cuando se resuelven N turnos, entonces son idénticos.
- Dada una partida guardada a mitad de un movimiento, cuando se carga y se resuelve el turno, entonces el
  resultado es el mismo que sin guardar.
