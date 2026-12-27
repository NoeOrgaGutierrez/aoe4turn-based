# Fronteras y conquista

Cada jugador tiene un territorio alrededor de sus edificios, como en Rise of Nations. Sus aldeanos solo recogen ahí. Para tener más
recursos hay que construir más o conquistar centros urbanos enemigos.

(Noe, 27 dic 2026: «que los aldeanos solo busquen recursos en los que están en tu frontera», «conquistar centros urbanos enemigos o
construir tú más» y «todos los edificios deben hacer que tu frontera se expanda, pero el centro urbano es el que más».)

## Reglas

- **Todos los edificios terminados y en pie dan frontera** hasta `frontier` casillas de su huella (`data/buildings.json`; sin él,
  `frontier.default` de `data/game_config.json`). Las obras y las ruinas no dan.

| Edificio | Casillas |
|---|---|
| Centro urbano | 14, y 2 más por cada edad (24 en la sexta) |
| Monumento | 8 |
| Campamentos, molino, cuartel, campo de tiro, establo, torre y mercado | 6 |
| Casa y los demás | 5 |
| Granja | 3 |
| Muralla y puerta | 1 |

- **Entre dos jugadores**, la casilla es de quien llega con más fuerza (casillas de su edificio menos la distancia; empate, el
  edificio más antiguo). Una casa en el borde no le quita terreno a un centro urbano.
- Los **puestos comerciales** no son de nadie: no dan frontera. Los comerciantes cruzan todas las fronteras (`comercio.md`).
- **Recoger**: los aldeanos solo van a recursos de su frontera, también al agotarse el suyo, y dejan el que quede fuera. Las
  granjas se cultivan siempre. Si no queda nada de un recurso dentro, sale el aviso y el panel lo dice.
- **Ampliarla**: se construye también en tierra de nadie. Un campamento junto a un bosque lejano hace suyo ese bosque.
- **No se construye ni se reubica en la frontera de un enemigo.** En la de un aliado, sí.
- **Sin ningún centro urbano en pie**, los aldeanos recogen también en tierra de nadie, para poder rehacerse.
- Igual para la máquina: no recoge fuera de su frontera ni pone depósitos en la ajena; si lo más cercano queda fuera, pone un campamento.
- **Niebla**: la frontera ajena es la de los edificios que se han visto, como se vieron. No delata nada, y las reglas de arriba
  usan esa misma frontera: lo que se ve es lo que vale.

## Conquistar un centro urbano

- Un centro urbano (`capturable`) que se queda sin vida pasa, al acabar el turno, a quien tenga **tropas de tierra pegadas a él**, si no
  queda ninguna del dueño ni de sus aliados. Los aldeanos no conquistan, y las tropas que disparan de lejos tampoco.
- Sin nadie al lado queda en ruinas, y se conquista el turno en que llegue una tropa.
- Mientras su dueño repara las ruinas es una obra: hay que volver a derribarla para conquistarla.
- Queda con la mitad de su vida (`frontier.capture_hp_pct`), sin cola y a nombre del nuevo dueño: le da frontera, población y aldeanos.
- Si había aldeanos a salvo dentro, salen antes. Los demás edificios del perdedor siguen siendo suyos.
- Quien pierde el último sigue en juego mientras le queden aldeanos (ver `turnos.md`).

## Cómo se ve

- Una línea del color de cada jugador en el suelo y en el minimapa: la propia, entera; las demás, en lo explorado. Cambia al acabar la animación del turno.
- Al colocar un edificio, la línea enseña cómo quedaría la frontera con él.
- La conquista sale en la cámara del turno, en el parte de combates y en un aviso.

## Cómo está hecho

- `Frontier` (`src/sim/frontier.gd`) sale de los edificios: no se guarda. `Conquest` (`src/sim/conquest.gd`) corre tras los golpes.
- `FrontierLayer` (`src/ui/frontier_layer.gd`) dibuja la línea. Tests en `tests/test_frontier.gd`.

## Pendiente

- La máquina conquista si sus tropas tumban un centro urbano, pero aún no construye más centros urbanos para ampliar la frontera.
