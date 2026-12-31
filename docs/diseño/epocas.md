# Épocas, civilizaciones y contenido por edad

Diseño de #224 (épocas), #226 (mejoras), #227 (torres y murallas) y del pedido de rehacer el juego como una partida
"de la prehistoria a la edad moderna". Lo escribió el agente por encargo de Noe ("piénsalo tú como experto en
estrategia isométrica"): todo lo de aquí son **propuestas razonadas**; Noe las ajusta al probar. Los números viven en
`data/` (constitución IV): cambiarlos no pide código.

## Qué es y para qué

Cada jugador empieza en la **Edad de Piedra** y construye monumentos para **avanzar de edad**. Cada edad
desbloquea edificios, tropas y mejoras, y cambia el aspecto del centro urbano. Se elige una **civilización** (bonos
propios) y un **tipo de mapa**. El mapa también "madura" con la edad más alta de la partida: en la prehistoria hay
bisontes y ciervos; más tarde, ruinas, más minas de oro y alijos. La partida es más corta que antes (mapa más pequeño, más ritmo).

## Edades (`data/ages.json`)

| # | Id | Nombre | Se desbloquea |
|---|---|---|---|
| 1 | `stone` | Edad de Piedra | Centro urbano, choza (`house`), campamentos, molino, cuartel (garrotero, hondero) |
| 2 | `bronze` | Edad del Bronce | Granja, campo de tiro, establo, forja; lancero, arquero, jinete |
| 3 | `iron` | Edad del Hierro | Torre, muralla, puerta, taller de asedio; espadachín, ballestero, caballero, catapulta (cada línea, pagando su evolución) |
| 4 | `gunpowder` | Edad de la Pólvora | Mosquetero, alabardero, coracero, cañón |
| 5 | `industrial` | Edad Industrial | Fusilero, ametrallador, dragón, artillería |
| 6 | `modern` | Edad Moderna | Aeródromo; soldado, anticarro, tanque, lanzacohetes, caza |

Para avanzar, los aldeanos levantan un **monumento** y se elige una de sus dos ventajas (reglas, nombres y ventajas en
`civilizaciones.md`). El esfuerzo son aldeano-turnos: 12 son tres turnos con un grupo de cuatro.

| A la edad | Coste | Esfuerzo |
|---|---|---|
| 2 Bronce | 150 comida + 75 madera | 12 |
| 3 Hierro | 350 comida + 210 oro | 18 |
| 4 Pólvora | 490 comida + 350 oro + 140 piedra | 24 |
| 5 Industrial | 630 comida + 490 oro + 280 piedra | 30 |
| 6 Moderna | 840 comida + 700 oro + 420 piedra | 36 |

- Todo (edificio, unidad, mejora) lleva `age` en sus datos (1 si falta). Los **edificios y unidades de edades
  más avanzadas no salen** en los menús hasta llegar a su edad (Noe, 27 dic 2026). Una mejora bloqueada sí se ve,
  desactivada y con el motivo «Requiere Edad del Bronce».
- El HUD muestra la edad y la civilización. El menú de construir, que sale al seleccionar aldeanos, empieza por el botón «Avanzar de era» (icono
  `ui/advance_age`, dorado cuando ya se puede pagar; ya no está en el centro urbano), que abre una ventana (`MonumentPanel`) con los dos monumentos, uno al lado del otro: dibujo, ventaja, coste y trabajo. Al elegir uno se coloca
  en el mapa. Sin recursos la ventana también se abre, con «Construir» apagado. En la última edad el botón no sale. La obra enseña su progreso.
- Al terminar el avance se avisa y el centro urbano cambia de dibujo. El rival avanza con las mismas reglas.
- Clave de arte por edad: `ArtCatalog` busca `<clave>_age<N>` (la mayor N ≤ edad del dueño, desde 2) y, si no existe,
  `<clave>`. Así `building/town_center_age2..6` y `building/house_age2..6` son opcionales y no piden código.
- El centro urbano pasa del salón de la Edad del Bronce a una fortaleza (Hierro), un bastión artillado (Pólvora),
  una fábrica (Industrial) y un puesto de mando con radar y helipuerto (Moderna).

## Unidades (`data/units.json`)

Clases (`class`): `infantry`, `spear`, `archer`, `cavalry` (ya existen) y nuevas `gun`, `siege`, `armor` (los tanques), `air`.
Ventajas (`bonus`, multiplicador del ataque contra una clase): el triángulo de `evolucion.md`; soldado ×1,5 `air`; asedio ×3
contra edificios (`building_bonus`); tanque ×1,5 `gun`, `archer` y `siege`; caza ×1,5 `armor` y `siege`, ×0,7 contra `gun`.

| Id | Nombre | Edad | Edificio | Clase | Vida | Atq | Alc | Mov | Coste | Turnos | Vis |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `villager` | Aldeano | 1 | centro urbano | infantry | 12 | 3 | 1 | 4 | 50 comida | 4 el grupo | 4 |
| `scout` | Explorador | 1 | centro urbano | infantry | 16 | 0 | 1 | 8 | 80 comida | 3 | 8 |
| `clubman` | Garrotero | 1 | cuartel | infantry | 20 | 7 | 1 | 4 | 40 comida + 15 madera | 2 | 4 |
| `slinger` | Hondero | 1 | cuartel | archer | 12 | 4 | 3 | 4 | 25 comida + 25 madera | 2 | 5 |
| `spearman` | Lancero | 2 | cuartel | spear | 25 | 8 | 1 | 4 | 60 comida + 20 madera | 3 | 5 |
| `archer` | Arquero | 2 | campo de tiro | archer | 15 | 5 | 4 | 4 | 30 comida + 40 madera | 3 | 6 |
| `horseman` | Jinete | 2 | establo | cavalry | 39 | 9 | 1 | 7 | 80 comida + 60 oro | 4 | 6 |
| `swordsman` | Espadachín | 3 | cuartel | spear | 37 | 11 | 1 | 4 | 70 comida + 40 oro | 3 | 5 |
| `crossbowman` | Ballestero | 3 | campo de tiro | archer | 21 | 8 | 5 | 4 | 40 comida + 50 madera + 20 oro | 3 | 6 |
| `knight` | Caballero | 3 | establo | cavalry | 52 | 12 | 1 | 7 | 90 comida + 90 oro | 4 | 6 |
| `catapult` | Catapulta | 3 | taller de asedio | siege | 34 | 16 (×3,5 a edificios) | 7 | 3 | 120 madera + 60 oro | 5 | 6 |
| `musketeer` | Mosquetero | 4 | campo de tiro | gun | 36 | 16 | 5 | 4 | 60 comida + 60 oro | 3 | 6 |
| `halberdier` | Alabardero | 4 | cuartel | spear | 49 | 16 | 1 | 4 | 75 comida + 45 oro | 3 | 5 |
| `cuirassier` | Coracero | 4 | establo | cavalry | 60 | 17 | 1 | 7 | 100 comida + 110 oro | 4 | 6 |
| `cannon` | Cañón | 4 | taller de asedio | siege | 40 | 30 | 7 | 3 | 100 madera + 120 oro | 5 | 6 |
| `rifleman` | Fusilero | 5 | campo de tiro | gun | 50 | 20 | 6 | 4 | 60 comida + 70 oro | 3 | 6 |
| `machine_gunner` | Ametrallador | 5 | cuartel | spear | 59 | 20 | 4 | 4 | 80 comida + 70 oro | 3 | 6 |
| `dragoon` | Dragón | 5 | establo | cavalry | 69 | 19 | 3 | 7 | 100 comida + 130 oro | 4 | 6 |
| `artillery` | Artillería | 5 | taller de asedio | siege | 58 | 40 | 9 | 3 | 120 madera + 160 oro | 5 | 7 |
| `soldier` | Soldado | 6 | campo de tiro | gun | 70 | 26 | 6 | 5 | 70 comida + 80 oro | 3 | 7 |
| `anti_tank` | Anticarro | 6 | cuartel | spear | 64 | 24 | 6 | 5 | 70 comida + 100 oro | 3 | 7 |
| `rocket_launcher` | Lanzacohetes | 6 | taller de asedio | siege | 72 | 48 | 10 | 4 | 140 madera + 200 oro | 5 | 7 |
| `tank` | Tanque | 6 | establo | armor | 145 | 34 | 5 | 6 | 150 oro + 100 piedra | 6 | 6 |
| `fighter` | Caza | 6 | aeródromo | air | 64 | 22 | 3 | 12 | 120 oro + 60 piedra | 5 | 9 |

- Qué entrena cada edificio y cómo pasa una tropa a la siguiente (`replaced_by`) está en `evolucion.md`.
- El caza **vuela**: se mueve en línea recta ignorando agua, montañas, edificios y recursos, y puede acabar sobre
  ellos; solo lo golpean con `range` ≥ 2 o `bonus` contra `air`. El tanque no cruza agua ni montaña.
- Las tropas nuevas sin dibujo propio usan temporalmente el de otra (`"sprite"` en los datos, como ya hace el arquero).

## Edificios (`data/buildings.json`)

| Id | Nombre | Edad | Huella | Coste | Esfuerzo | Notas |
|---|---|---|---|---|---|---|
| `town_center` | Centro urbano | 1 (más, en la 2) | 3×3 | el primero, inicial; los demás, 300 madera + 200 piedra | 16 | Aldeanos y avance de edad; vida 1000 |
| `house` | Choza / Casa | 1 | 2×2 | 50 madera | 6 | +5 población |
| `lumber_camp`, `mill`, `mining_camp` | Campamentos y molino | 1 | 2×2 (molino, 3×3) | 100 madera | 4 | Depósitos (como hoy) |
| `barracks` | Cuartel | 1 | 3×3 | 150 madera | 8 | Línea cuerpo a cuerpo y honderos |
| `farm` | Granja | 2 | 3×3 | 60 madera | 3 | Como hoy |
| `archery_range` | Campo de tiro | 2 | 3×3 | 150 madera | 8 | Línea de tiradores |
| `stable` | Establo | 2 | 3×3 | 200 madera | 10 | Línea de caballería |
| `blacksmith` | Forja | 2 | 3×3 | 150 madera + 50 oro | 8 | Mejoras de ataque y vida (#226). Los japoneses no la tienen |
| `tower` | Torre | 3 | 2×2 | 125 piedra + 50 madera | 8 | Dispara sola: alcance 6, ataque 6, visión 8, vida 500 (#227) |
| `wall` | Muralla | 3 | 1×1 | 5 piedra | 1 | Bloquea; une con vecinas en 8 direcciones; vida 600 |
| `gate` | Puerta | 3 | 1×1 | 30 piedra | 2 | Solo pasan las unidades del dueño |
| `siege_workshop` | Taller de asedio | 3 | 3×3 | 200 madera + 100 oro | 10 | Línea de asedio |
| `factory` | Fábrica | – | 3×3 | – | – | Ya no se construye; solo queda en partidas guardadas |
| `airfield` | Aeródromo | 6 | 3×3 | 250 piedra + 250 oro | 12 | Caza |

## Civilizaciones (`data/civilizations.json`)

El catálogo actual tiene ocho civilizaciones seleccionables, culturas por edad y bonos implementados con los efectos que
ya conoce `Modifiers`; el selector, la migración de partidas y el HUD se describen en `civilizaciones.md` (#273).
`valle`, `norte`, `dunas` y `costa` solo permanecen como alias de guardados anteriores y no aparecen en el selector.

## Efectos y mejoras (`data/techs.json`, #226)

Un **efecto** es `{"type": ..., "target": ..., "value": ...}`. Tipos: `gather_mult` (por recurso o `all`), `carry_add`,
`stat_mult` / `stat_add` (por `kind` o `class`: `hp`, `attack`, `move`, `range`), `cost_mult` (por `kind`,
`class` o `building`), `train_mult`, `build_hp_mult`, `population_add` (por casa), `age_time_mult`; desde la parte 2
de #273 también `vision_add`, `production_slot`, `charge`, `hunt_bounty`, `trade_route`, `relocate`, `dynasty_choice`,
`hunt_levels`, `queue_haste`, `double_production`, `alarm`, `farm_ring`, `works_as`, `relics` y `viziers` (reglas específicas en `civilizaciones.md`). Los efectos de la civilización, de las mejoras investigadas y de la edad
se suman (multiplicadores se multiplican) en `Modifiers` (`src/sim/modifiers.gd`). Una mejora terminada se aplica a
las unidades actuales y a las futuras, no se repite y se guarda con la partida. Se investigan en la **misma cola** que
la producción del edificio.

| Id | Edificio | Edad | Coste | Turnos | Efecto |
|---|---|---|---|---|---|
| `wood_axes` / `wood_saw` | campamento maderero | 1 / 3 | 100 madera / 200 madera + 100 oro | 3 / 4 | Madera recolectada ×1,2 (acumula) |
| `mining_picks` / `mining_drills` | campamento minero | 1 / 3 | 100 madera / 200 madera + 100 oro | 3 / 4 | Oro y piedra ×1,2 |
| `plough` / `irrigation` | molino | 2 / 3 | 100 comida + 50 madera / 200 comida + 100 oro | 3 / 4 | Granjas y bayas ×1,2 |
| `baskets` | centro urbano | 1 | 100 comida | 3 | Aldeanos cargan +5 |
| `melee_1` / `melee_2` | forja | 2 / 4 | 150 comida + 50 oro / 300 comida + 150 oro | 4 / 5 | `infantry`, `spear`, `cavalry` +1 ataque |
| `ranged_1` / `ranged_2` | forja | 2 / 4 | 150 madera + 50 oro / 300 madera + 150 oro | 4 / 5 | `archer` y `gun` +1 ataque |
| `armor_1` / `armor_2` | forja | 2 / 4 | 150 comida + 100 oro / 300 comida + 200 oro | 4 / 5 | «Tropas curtidas» y «Tropas veteranas»: todas las unidades terrestres +10 % de vida cada una (los ids son de cuando había armadura; se quedan por las partidas guardadas) |

## Mundo por edades (`data/world.json`)

- **Edad 1 (desde el inicio)**: manadas de **bisontes** (`bison`, 600 de comida) y **ciervos** (`deer`, 150). Los
  bisontes sustituyen a los mamuts, que no cuadraban en la edad moderna (Noe, 28 dic 2026).
- **Edad 2**: aparecen seis **ruinas** (`ruins`, 150 de oro).
- **Edad 3**: aparecen seis **minas de oro** más, iguales que las demás (800 de oro). Antes se llamaban «vetas de
  hierro» y despistaban, porque el hierro no es un recurso (Noe, 31 dic 2026). El evento conserva su id
  (`age3_iron_veins`) para que las partidas guardadas no lo repitan.
- **Edad 4**: aparecen **alijos** (`cache`, 200 unidades de comida, madera, oro o piedra).
- No aparecen tropas neutrales en ninguna edad.
- El avance de cualquiera de los dos jugadores activa cada evento una sola vez. Las posiciones se eligen de forma
  determinista con la semilla, al azar, lejos de las zonas de inicio y fuera de la niebla ya explorada por
  ambos; los recursos no bloquean pasos estrechos. Los eventos realizados se guardan con la partida.

## Terreno y tipos de mapa (`data/map_types.json`, `data/biomes.json`)

- Terrenos nuevos: **agua profunda** (no transitable, con orilla), **vado** (agua poco profunda: se cruza pero no se
  construye) y **montaña** (no transitable, con minas cerca). Los biomas actuales se mantienen.
- Tipos de mapa (se elige al crear la partida; «Al azar» por defecto):

| Id | Nombre | Qué es |
|---|---|---|
| `azar` | Al azar | Uno, dos o todos los biomas; clima, lagos, ríos, montañas y oasis sorteados en cada partida |
| `continental` | Continental | Praderas, bosques, desierto y nieve en manchas, con algún lago |
| `lagos` | Tierra de lagos | Muchos lagos que obligan a rodear; vados escasos |
| `rios` | Dos ríos | Un río entre las dos bases con 2-3 vados: cuellos de botella |
| `montanas` | Cordillera | Cadenas de montañas con pasos |
| `arido` | Árido | Casi todo desierto, con oasis (agua) y menos árboles |
| `arena` | Arena abierta | Sin obstáculos: partidas rápidas |

- Tamaños: **pequeño** 56×56, **normal** 72×72 (por defecto), **grande** 96×96; zonas de inicio al azar (`mapa.md`).
  Siempre hay camino por ruta entre las bases y a sus recursos garantizados (con vados si hace falta).

## Ritmo

Objetivos: primer contacto entre bases hacia el turno 12-15; primera oleada de la IA normal hacia el turno 70-80; que en
los 5 primeros turnos el jugador siempre tenga algo útil que hacer; que terminar turno y actualizar el pronóstico del
HUD tarde menos de un segundo con 100 unidades (medido en `tests/test_performance.gd`). Los números de `data/` se
ajustan con simulaciones sin pantalla.

## Criterios de aceptación

- Dada una partida nueva, entonces el jugador está en la Edad de Piedra y el HUD muestra la edad y la civilización.
- Dado un aldeano y recursos, cuando termina el monumento de la edad siguiente, entonces sube la edad (y el dibujo), se
  desbloquea lo de la edad y se gana la ventaja elegida; el centro urbano sigue produciendo mientras se construye.
- Dado un edificio o tropa de una edad posterior, entonces su botón está desactivado con «Requiere Edad del …».
- Dado el bono de una civilización o una mejora, entonces cambia exactamente el número que dice (con test por efecto).
- Dado un tipo de mapa y una semilla, entonces el mapa es idéntico siempre, tiene camino entre bases y recursos y
  respeta el tamaño elegido.
- Dado que cualquiera de los jugadores alcanza una edad, entonces el evento de esa edad aparece una sola vez, en casillas
  aún desconocidas y con las posiciones simétricas definidas por `data/world.json`; guardar y cargar no lo repite.
- Dado un caza, entonces cruza agua, montañas y edificios; dado un tanque o una unidad de tierra, no.

## Decisiones

- Seis edades en lugar de las cuatro propuestas en #224: Noe pidió ir "de la prehistoria a la edad moderna con cazas y
  tanques". Los nombres propuestos en #224 (Asentamiento, Villa, Reino, Imperio) se descartan.
- Granjas desde la Edad de Bronce: en la prehistoria se come de bayas y caza (bisontes, ciervos).
- Efectos de civilización, mejoras y edad con un mismo motor (`Modifiers`) para que añadir una civilización o una
  mejora sea solo datos.
- Las tropas de edades altas se pueden hacer sin haber hecho las anteriores; las antiguas dejan de ofrecerse solo si
  hay una `replaced_by` disponible.
