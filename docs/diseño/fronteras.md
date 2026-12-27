# Fronteras y conquista

Cada jugador tiene un territorio alrededor de sus edificios, como en Rise of Nations. Sus aldeanos solo recogen ahí. Para tener más
recursos hay que construir más o conquistar centros urbanos enemigos.

(Noe, 27 dic 2026: «que los aldeanos solo busquen recursos en los que están en tu frontera», «conquistar centros urbanos enemigos o
construir tú más» y «todos los edificios deben hacer que tu frontera se expanda, pero el centro urbano es el que más». Ese mismo día,
por la tarde, pidió el desgaste y «tampoco me gusta que pueda crear edificios fuera de la frontera».)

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
- **Construir y reubicar**: solo dentro de la frontera propia o de la de un aliado, con la huella entera. En la de un enemigo, nada. En
  tierra de nadie, solo un **centro urbano** (`outside_frontier` en `data/buildings.json`): con él se funda otra base.
- **Ampliarla**: construyendo cerca del borde, que se va alejando, fundando centros urbanos o conquistándolos.
- **Sin ningún centro urbano en pie** se recoge y se construye también en tierra de nadie, para poder rehacerse.
- Las ruinas propias se reparan aunque hayan quedado fuera.
- Igual para la máquina (ver `ia.md`).
- **Niebla**: la frontera ajena es la de los edificios que se han visto, como se vieron. No delata nada, y las reglas de arriba
  usan esa misma frontera: lo que se ve es lo que vale.

## Ventajas del territorio

Noe, 27 dic 2026: «aplica todas las cosas que me has dicho de las fronteras». Los números son de Claude (`frontier` en
`data/game_config.json`).

- **Oro**: 1 por turno por cada `gold_cells` (600) casillas propias, contando agua y bosque: 1 al empezar y `gold_max` (3) como mucho,
  menos de lo que recoge un aldeano. (Noe: «que no te puedas subsistir con eso», «algo muy sutil».) Sale en la previsión de oro y en el
  panel del centro urbano.
- **Curación**: al acabar el turno, cada tropa que está en la frontera propia recupera el `home_heal_pct` (5 %) de su vida máxima, y al
  menos 1, también si ha peleado. Se suma a la del prelado. No a exploradores ni aldeanos, ni en la frontera de un aliado.

### Desgaste

- Al acabar el turno, cada tropa que está en la frontera de un **enemigo** pierde el `frontier.attrition_pct` (4 %) de su vida máxima, y
  al menos 1. **No mata**: la deja, como poco, con 1 de vida. Empieza cuando esa tropa o su dueño ya han visto el edificio que da la frontera
  (lo que se ve es lo que vale).
- Solo a tropas de tierra de un jugador. No a exploradores, aldeanos, comerciantes, saqueadores ni aviones, ni en la frontera de un aliado.
- Conquistar el centro urbano lo corta: el terreno pasa a ser propio.
- Se avisa al resolver el turno («Desgaste: 5 tropas pierden vida…») y, al seleccionar una tropa, sale junto a su vida lo que pierde o recupera por turno: «21/22 (−1)».

## Conquistar un centro urbano

- Un centro urbano (`capturable`) que se queda sin vida pasa, al acabar el turno, a quien tenga **tropas de tierra pegadas a él**, si no
  queda ninguna del dueño ni de sus aliados. Los aldeanos no conquistan, y las tropas que disparan de lejos tampoco.
- Sin nadie al lado queda en ruinas, y se conquista el turno en que llegue una tropa.
- Mientras su dueño repara las ruinas es una obra: hay que volver a derribarla para conquistarla.
- Queda con la mitad de su vida (`frontier.capture_hp_pct`), sin cola y a nombre del nuevo dueño: le da frontera, población y aldeanos.
- Si había aldeanos a salvo dentro, salen antes.
- **Con él pasa toda su ciudad** (Noe, 27 dic 2026: como en Rise of Nations, los edificios asociados al centro urbano son de quien lo
  conquista). Son los del perdedor a los que llega la frontera de ese centro (14 casillas, y 2 más por edad) y que no tienen más cerca
  otro centro urbano suyo: esos siguen con él, y también los que quedan más lejos.
  - Pasan en el mismo turno, con la vida que tuvieran, sin cola: casas, granjas, campamentos, cuarteles, torres, murallas y puertas.
  - Sirven al nuevo dueño para todo: población, depósito, frontera y entrenar sus propias tropas. Las torres le defienden.
  - Los exclusivos de una civilización conservan su dibujo. Un monumento da su frontera, pero ni la edad ni la ventaja.
  - Las ruinas pasan como ruinas. Las obras a medias se cancelan (se devuelve lo pagado si no habían empezado).
  - Las tropas y los aldeanos no cambian de bando. Lo que esperaba en un mercado para un aliado vuelve a quien lo mandaba.
- Quien pierde el último sigue en juego mientras le queden aldeanos (ver `turnos.md`).

## Cómo se ve

- Una línea del color de cada jugador en el suelo y en el minimapa: la propia, entera; las demás, en lo explorado. Cambia al acabar la animación del turno.
- Al colocar un edificio, la línea enseña cómo quedaría la frontera con él.
- La conquista sale en la cámara del turno, en el parte de combates y en un aviso.

## Cómo está hecho

- `Frontier` (`src/sim/frontier.gd`) sale de los edificios: no se guarda. `Conquest` (`src/sim/conquest.gd`) corre tras los golpes y
  `Territory` (`src/sim/territory.gd`), al final del turno, con la visión ya al día. El oro lo cobra `CivIncome`.
- `FrontierLayer` (`src/ui/frontier_layer.gd`) dibuja la línea. Tests en `tests/test_frontier.gd` y
  `tests/test_city_capture.gd`. `Conquest.city_of` dice qué edificios van con cada centro; el evento `captured` los trae en `city`.

## Pendiente

- La máquina conquista si sus tropas tumban un centro urbano, y amplía su frontera con más centros urbanos (ver `ia.md`).
