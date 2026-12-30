# Fronteras

Cada jugador tiene un territorio alrededor de sus edificios. Ser suyo da **ventajas** (oro, curación y desgaste del enemigo), pero no
limita nada: se construye y se recoge en cualquier sitio.

(Noe, 28 dic 2026: eligió «Solo ventajas, sin conquista». El día antes los aldeanos solo recogían dentro, solo se construía dentro y los
centros urbanos se conquistaban. Lo quitó porque no poder poner un campamento maderero «justo algo fuera de la frontera» se hacía raro, y
la conquista no le convencía.)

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
- **Construir y reubicar**: donde se quiera, también en la frontera de un enemigo, con las reglas de siempre (`edificios.md`).
- **Recoger**: donde se quiera. Los aldeanos van solos a lo que tenga más cerca un depósito (`economia.md`); en la frontera de un enemigo
  solo si hay un depósito propio a `work_split.around_radius` (5) casillas, para que nadie se meta por su cuenta en su base.
- **Ampliarla**: construyendo. Igual para la máquina (ver `ia.md`).
- **Niebla**: la frontera ajena es la de los edificios que se han visto, como se vieron. No delata nada, y las ventajas
  usan esa misma frontera: lo que se ve es lo que vale.

## Ventajas del territorio

Noe, 27 dic 2026: «aplica todas las cosas que me has dicho de las fronteras». Los números son de Claude (`frontier` en
`data/game_config.json`).

- **Oro**: 1 por turno por cada `gold_cells` (600) casillas propias, contando agua y bosque: 1 al empezar y `gold_max` (3) como mucho,
  menos de lo que recoge un aldeano. (Noe: «que no te puedas subsistir con eso», «algo muy sutil».) Sale en la previsión de oro y en el
  panel del centro urbano.
- **Curación**: al acabar el turno, cada tropa que está en la frontera propia recupera el `home_heal_pct` (5 %) de su vida máxima, y al
  menos 1, también si ha peleado. Se suma a la del prelado. No a exploradores ni aldeanos, ni en la frontera de un aliado.

### Marcha rápida (`src/sim/fast_march.gd`)

- La tropa de tierra que **empieza el turno** en frontera propia o aliada, sin tropas enemigas a la vista a `fast_march.enemy_radius` (12)
  casillas, anda **el doble** ese turno al moverse o avanzar atacando. No al perseguir a un objetivo ni al atacar un edificio.
- Un ejército va junto: o todos o ninguno. No a exploradores, aldeanos, comerciantes ni aviones.
- La zona de control del enemigo la para igual (`combate.md`). La ruta y las casillas alcanzables ya la enseñan.
- Motivo: cruzar la tierra propia eran varios turnos sin decidir nada. Se guarda en `Unit.fast` al acabar cada turno.

### Desgaste

- Al acabar el turno, cada tropa que está en la frontera de un **enemigo** pierde el `frontier.attrition_pct` (4 %) de su vida máxima, y
  al menos 1. **No mata**: la deja, como poco, con 1 de vida. Empieza cuando esa tropa o su dueño ya han visto el edificio que da la frontera
  (lo que se ve es lo que vale).
- Solo a tropas de tierra de un jugador. No a exploradores, aldeanos, comerciantes ni aviones, ni en la frontera de un aliado.
- Un **carro de suministros** propio o aliado a 4 casillas lo evita (`Territory.supplied`, `unidades.md`).
- Se corta destruyendo los edificios que dan esa frontera.
- Se avisa al resolver el turno («Desgaste: 5 tropas pierden vida…») y, al seleccionar una tropa, sale junto a su vida lo que pierde o recupera por turno: «21/22 (−1)».

## Destruir un centro urbano

Queda en ruinas como cualquier otro edificio y deja de dar frontera. No cambia de dueño: el suyo puede repararlo (`edificios.md`), y quien
pierde la capital tiene unos turnos para recuperarla (`turnos.md`).

## Cómo se ve

- Una línea del color de cada jugador en el suelo y en el minimapa: la propia, entera; las demás, en lo explorado. Cambia al acabar la animación del turno.
- Al colocar un edificio, la línea enseña cómo quedaría la frontera con él.

## Cómo está hecho

- `Frontier` (`src/sim/frontier.gd`) sale de los edificios: no se guarda. `Territory`
  (`src/sim/territory.gd`) corre al final del turno, con la visión ya al día. El oro lo cobra `CivIncome`.
- `FrontierLayer` (`src/ui/frontier_layer.gd`) dibuja la línea. Tests en `tests/test_frontier.gd`.
