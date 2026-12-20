# Épocas, civilizaciones y contenido por edad

Diseño de #224 (épocas), #226 (mejoras), #227 (torres y murallas) y del pedido de rehacer el juego como una partida
"de la prehistoria a la edad moderna". Lo escribió el agente por encargo de Noe ("piénsalo tú como experto en
estrategia isométrica"): todo lo de aquí son **propuestas razonadas**; Noe las ajusta al probar. Los números viven en
`data/` (constitución IV): cambiarlos no pide código.

## Qué es y para qué

Cada jugador empieza en la **Edad de Piedra** y gasta recursos en el centro urbano para **avanzar de edad**. Cada edad
desbloquea edificios, tropas y mejoras, y cambia el aspecto del centro urbano. Se elige una **civilización** (bonos
propios) y un **tipo de mapa**. El mapa también "madura" con la edad más alta de la partida: en la prehistoria hay
mamuts y lobos; más tarde, ruinas, bandidos y alijos. La partida es más corta que antes (mapa más pequeño, más ritmo).

## Edades (`data/ages.json`)

| # | Id | Nombre | Se desbloquea |
|---|---|---|---|
| 1 | `stone` | Edad de Piedra | Centro urbano, choza (`house`), campamentos, molino, cuartel (garrotero, hondero) |
| 2 | `bronze` | Edad del Bronce | Granja, campo de tiro, establo, forja; lancero, arquero, jinete |
| 3 | `iron` | Edad del Hierro | Torre, muralla, puerta; espadachín, ballestero, caballero |
| 4 | `gunpowder` | Edad de la Pólvora | Taller de asedio; mosquetero, cañón |
| 5 | `industrial` | Edad Industrial | Fusilero, artillería |
| 6 | `modern` | Edad Moderna | Fábrica, aeródromo; soldado, tanque, caza |

Avanzar (acción del centro urbano, en su cola; **el centro urbano no produce mientras investiga** y se puede cancelar
devolviendo el coste):

| A la edad | Coste | Turnos | Requisito (edificios terminados de edad ≥ la actual, sin casas, granjas ni muros) |
|---|---|---|---|
| 2 Bronce | 150 comida + 75 madera | 4 | 2 |
| 3 Hierro | 500 comida + 300 oro | 6 | 2 |
| 4 Pólvora | 700 comida + 500 oro + 200 piedra | 8 | 2 |
| 5 Industrial | 900 comida + 700 oro + 400 piedra | 10 | 2 |
| 6 Moderna | 1200 comida + 1000 oro + 600 piedra | 12 | 2 |

- Todo (edificio, unidad, mejora) lleva `age` en sus datos (1 si falta). Lo bloqueado se ve desactivado con el motivo
  «Requiere Edad del Bronce».
- El HUD muestra la edad y la civilización. Al seleccionar el centro urbano, la acción «Avanzar a…» muestra coste,
  duración y requisitos; durante la investigación la cola muestra el progreso y permite cancelar con reembolso.
- Al terminar el avance se avisa y el centro urbano cambia de dibujo. El rival avanza con las mismas reglas.
- Clave de arte por edad: `ArtCatalog` busca `<clave>_age<N>` (la mayor N ≤ edad del dueño, desde 2) y, si no existe,
  `<clave>`. Así `building/town_center_age2..6` y `building/house_age2..6` son opcionales y no piden código.
- El centro urbano pasa del salón de la Edad del Bronce a una fortaleza (Hierro), un bastión artillado (Pólvora),
  una fábrica (Industrial) y un puesto de mando con radar y helipuerto (Moderna).

## Unidades (`data/units.json`)

Clases (`class`): `infantry`, `spear`, `archer`, `cavalry` (ya existen) y nuevas `gun`, `siege`, `armor`, `air`.
Ventajas (`bonus`, multiplicador del ataque contra una clase): lancero ×1,5 caballería; arquero ×1,5 lancero; jinete ×1,5
arquero; (nuevas) mosquetero/fusilero/soldado `gun` ×1,3 caballería; soldado ×1,5 `armor` y `air`; cañón/artillería
`siege` ×3 contra edificios (`building_bonus`); tanque ×1,5 `gun` y `siege`; caza ×1,5 `armor` y `siege`, ×0,7 contra `gun`.

| Id | Nombre | Edad | Edificio | Clase | Vida | Atq | Arm | Alc | Mov | Coste | Turnos | Vis |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `villager` | Aldeano | 1 | centro urbano | infantry | 25 | 3 | 0 | 1 | 4 | 50 comida | 2 | 4 |
| `scout` | Explorador | — (solo inicial) | — | cavalry | 30 | 0 | 0 | 1 | 8 | — | — | 8 |
| `clubman` | Garrotero | 1 | cuartel | infantry | 40 | 7 | 0 | 1 | 4 | 40 comida + 15 madera | 2 | 4 |
| `slinger` | Hondero | 1 | cuartel | archer | 24 | 4 | 0 | 3 | 4 | 25 comida + 25 madera | 2 | 5 |
| `spearman` | Lancero | 2 | cuartel | spear | 45 | 8 | 1 | 1 | 4 | 60 comida + 20 madera | 3 | 5 |
| `archer` | Arquero | 2 | campo de tiro | archer | 30 | 5 | 0 | 4 | 4 | 30 comida + 40 madera | 3 | 6 |
| `horseman` | Jinete | 2 | establo | cavalry | 100 | 9 | 1 | 1 | 7 | 80 comida + 60 oro | 4 | 6 |
| `swordsman` | Espadachín | 3 | cuartel | infantry | 70 | 11 | 2 | 1 | 4 | 70 comida + 40 oro | 3 | 5 |
| `crossbowman` | Ballestero | 3 | campo de tiro | archer | 38 | 8 | 1 | 5 | 4 | 40 comida + 50 madera + 20 oro | 3 | 6 |
| `knight` | Caballero | 3 | establo | cavalry | 150 | 12 | 3 | 1 | 7 | 90 comida + 90 oro | 4 | 6 |
| `musketeer` | Mosquetero | 4 | cuartel | gun | 60 | 16 | 1 | 5 | 4 | 60 comida + 60 oro | 3 | 6 |
| `cannon` | Cañón | 4 | taller de asedio | siege | 80 | 30 | 0 | 7 | 3 | 100 madera + 120 oro | 5 | 6 |
| `rifleman` | Fusilero | 5 | cuartel | gun | 80 | 20 | 2 | 6 | 4 | 60 comida + 70 oro | 3 | 6 |
| `artillery` | Artillería | 5 | taller de asedio | siege | 110 | 40 | 1 | 9 | 3 | 120 madera + 160 oro | 5 | 7 |
| `soldier` | Soldado | 6 | cuartel | gun | 110 | 26 | 3 | 6 | 5 | 70 comida + 80 oro | 3 | 7 |
| `tank` | Tanque | 6 | fábrica | armor | 320 | 34 | 6 | 5 | 6 | 150 oro + 100 piedra | 6 | 6 |
| `fighter` | Caza | 6 | aeródromo | air | 120 | 22 | 2 | 3 | 12 | 120 oro + 60 piedra | 5 | 9 |
| `raider` | Saqueador | neutral | — | infantry | 40 | 6 | 0 | 1 | 4 | — | — | 5 |
| `wolf` | Lobo | neutral | — | infantry | 30 | 7 | 0 | 1 | 6 | — | — | 5 |

- `replaced_by`: un edificio de producción solo ofrece la mejor tropa de cada "hueco" cuando ya hay una posterior:
  garrotero → espadachín → soldado (hueco cuerpo a cuerpo); hondero → arquero (en el campo de tiro) → ballestero;
  lancero → mosquetero → fusilero (hueco de pica y pólvora); jinete → caballero; cañón → artillería. Así cada edificio
  muestra pocos botones.
- El caza **vuela**: se mueve en línea recta ignorando agua, montañas, edificios y recursos, y puede acabar sobre
  ellos; solo lo golpean con `range` ≥ 2 o `bonus` contra `air`. El tanque no cruza agua ni montaña.
- Las tropas nuevas sin dibujo propio usan temporalmente el de otra (`"sprite"` en los datos, como ya hace el arquero).

## Edificios (`data/buildings.json`)

| Id | Nombre | Edad | Huella | Coste | Esfuerzo | Notas |
|---|---|---|---|---|---|---|
| `town_center` | Centro urbano | 1 | 3×3 | inicial | — | Aldeanos y avance de edad; vida 2000 |
| `house` | Choza / Casa | 1 | 2×2 | 50 madera | 6 | +5 población |
| `lumber_camp`, `mill`, `mining_camp` | Campamentos y molino | 1 | 2×2 | 100 madera | 4 | Depósitos (como hoy) |
| `barracks` | Cuartel | 1 | 3×3 | 150 madera | 8 | Garrotero, hondero, lancero, espadachín, mosquetero, fusilero, soldado |
| `farm` | Granja | 2 | 3×3 | 60 madera | 3 | Como hoy |
| `archery_range` | Campo de tiro | 2 | 3×3 | 150 madera | 8 | Arquero, ballestero |
| `stable` | Establo | 2 | 3×3 | 200 madera | 10 | Jinete, caballero |
| `blacksmith` | Forja | 2 | 3×3 | 150 madera + 50 oro | 8 | Mejoras militares (#226) |
| `tower` | Torre | 3 | 2×2 | 125 piedra + 50 madera | 8 | Dispara sola: alcance 6, ataque 6, visión 8, vida 600, armadura 5 (#227) |
| `wall` | Muralla | 3 | 1×1 | 5 piedra | 1 | Bloquea; une con vecinas en 8 direcciones; vida 400, armadura 8 |
| `gate` | Puerta | 3 | 1×1 | 30 piedra | 2 | Solo pasan las unidades del dueño |
| `siege_workshop` | Taller de asedio | 4 | 3×3 | 200 madera + 100 oro | 10 | Cañón, artillería |
| `factory` | Fábrica | 6 | 3×3 | 250 piedra + 200 oro | 12 | Tanque |
| `airfield` | Aeródromo | 6 | 3×3 | 250 piedra + 250 oro | 12 | Caza |

## Civilizaciones (`data/civilizations.json`)

Cada jugador elige una (el rival, al azar entre las otras, o la que se le pida). Nombres y bonos propios (principio I).
El bono es una lista de efectos del mismo tipo que las mejoras (ver más abajo).

| Id | Nombre | Idea | Bonos |
|---|---|---|---|
| `valle` | Tribus del Valle | Economía | +15 % de comida recolectada; los aldeanos cargan +2; casas +1 población |
| `norte` | Clanes del Norte | Infantería | Infantería y lanceros +10 % de vida y −10 % de coste; edificios militares −10 % de madera |
| `dunas` | Sultanato de las Dunas | Movilidad y oro | Caballería +1 de movimiento y −15 % de coste; +15 % de oro recolectado |
| `costa` | Liga de la Costa | Ingeniería | Edificios −15 % de coste y +20 % de vida; avanzar de edad −10 % de turnos; torres y murallas −20 % |

La civilización se guarda con la partida, se muestra en el HUD y en el panel de nueva partida.

> **En revisión (#273):** estas cuatro se sustituirán por ocho civilizaciones históricas; ver `civilizaciones.md`
> (los ids antiguos se migrarán al cargar partidas). Hasta entonces, manda esta tabla y el código.

## Efectos y mejoras (`data/techs.json`, #226)

Un **efecto** es `{"type": ..., "target": ..., "value": ...}`. Tipos: `gather_mult` (por recurso o `all`), `carry_add`,
`stat_mult` / `stat_add` (por `kind` o `class`: `hp`, `attack`, `armor`, `move`, `range`), `cost_mult` (por `kind`,
`class` o `building`), `train_mult`, `build_hp_mult`, `population_add` (por casa), `age_time_mult`. Los efectos de la
civilización, de las mejoras investigadas y de la edad se suman (multiplicadores se multiplican) en `Modifiers`
(`src/sim/modifiers.gd`). Una mejora terminada se aplica a las unidades actuales y a las futuras, no se repite y se
guarda con la partida. Se investigan en la **misma cola** que la producción del edificio.

| Id | Edificio | Edad | Coste | Turnos | Efecto |
|---|---|---|---|---|---|
| `wood_axes` / `wood_saw` | campamento maderero | 1 / 3 | 100 madera / 200 madera + 100 oro | 3 / 4 | Madera recolectada ×1,2 (acumula) |
| `mining_picks` / `mining_drills` | campamento minero | 1 / 3 | 100 madera / 200 madera + 100 oro | 3 / 4 | Oro y piedra ×1,2 |
| `plough` / `irrigation` | molino | 2 / 3 | 100 comida + 50 madera / 200 comida + 100 oro | 3 / 4 | Granjas y bayas ×1,2 |
| `baskets` | centro urbano | 1 | 100 comida | 3 | Aldeanos cargan +5 |
| `melee_1` / `melee_2` | forja | 2 / 4 | 150 comida + 50 oro / 300 comida + 150 oro | 4 / 5 | `infantry`, `spear`, `cavalry` +1 ataque |
| `ranged_1` / `ranged_2` | forja | 2 / 4 | 150 madera + 50 oro / 300 madera + 150 oro | 4 / 5 | `archer` y `gun` +1 ataque |
| `armor_1` / `armor_2` | forja | 2 / 4 | 150 comida + 100 oro / 300 comida + 200 oro | 4 / 5 | Todas las unidades terrestres +1 armadura |

## Mundo por edades (`data/world.json`)

- **Edad 1 (desde el inicio)**: manadas de **mamuts** (`mammoth`, 600 de comida) y **ciervos** (`deer`, 150), además
  de guaridas de lobos neutrales junto a algunas manadas. Los campamentos iniciales llevan saqueadores.
- **Edad 2**: aparecen pares equilibrados de **ruinas** (`ruins`, 150 de oro).
- **Edad 3**: aparecen **vetas de hierro** (`iron_vein`, 900 de oro) y grupos neutrales de **espadachines**.
- **Edad 4**: aparecen **alijos** (`cache`, 200 unidades de comida, madera, oro o piedra).
- **Edad 5-6**: llegan grupos neutrales de **fusileros** y **tanques**, respectivamente.
- El avance de cualquiera de los dos jugadores activa cada evento una sola vez. Las posiciones se eligen de forma
  determinista con la semilla, por pares en espejo, lejos de las zonas de inicio y fuera de la niebla ya explorada por
  ambos; los recursos no bloquean pasos estrechos. Los eventos realizados se guardan con la partida.

## Terreno y tipos de mapa (`data/map_types.json`, `data/biomes.json`)

- Terrenos nuevos: **agua profunda** (no transitable, con orilla), **vado** (agua poco profunda: se cruza pero no se
  construye) y **montaña** (no transitable, con minas cerca). Los biomas actuales se mantienen.
- Tipos de mapa (se elige al crear la partida; `continental` por defecto):

| Id | Nombre | Qué es |
|---|---|---|
| `continental` | Continental | Praderas, bosques, desierto y nieve en manchas, con algún lago |
| `lagos` | Tierra de lagos | Muchos lagos que obligan a rodear; vados escasos |
| `rios` | Dos ríos | Un río entre las dos bases con 2-3 vados: cuellos de botella |
| `montanas` | Cordillera | Cadenas de montañas con pasos |
| `arido` | Árido | Casi todo desierto, con oasis (agua) y menos árboles |
| `arena` | Arena abierta | Sin obstáculos: partidas rápidas |

- Tamaños: **pequeño** 56×56, **normal** 72×72 (por defecto), **grande** 96×96; zonas de inicio en espejo (giro de 180°).
  Siempre hay camino por ruta entre las bases y a sus recursos garantizados (con vados si hace falta).

## Ritmo

Objetivos: primer contacto entre bases hacia el turno 12-15; primera oleada de la IA normal hacia el turno 70-80; que en
los 5 primeros turnos el jugador siempre tenga algo útil que hacer; que terminar turno y actualizar el pronóstico del
HUD tarde menos de un segundo con 100 unidades (medido en `tests/test_performance.gd`). Los números de `data/` se
ajustan con simulaciones sin pantalla.

## Criterios de aceptación

- Dada una partida nueva, entonces el jugador está en la Edad de Piedra y el HUD muestra la edad y la civilización.
- Dado el centro urbano con recursos y requisitos, cuando investiga el avance, entonces durante sus turnos no produce,
  al terminar sube la edad (y el dibujo) y se desbloquea lo de la edad; cancelar devuelve el coste.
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
- Granjas desde la Edad de Bronce: en la prehistoria se come de bayas y caza (mamuts, ciervos).
- Efectos de civilización, mejoras y edad con un mismo motor (`Modifiers`) para que añadir una civilización o una
  mejora sea solo datos.
- Las tropas de edades altas se pueden hacer sin haber hecho las anteriores; las antiguas dejan de ofrecerse solo si
  hay una `replaced_by` disponible.
