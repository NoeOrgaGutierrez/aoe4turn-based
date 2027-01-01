# Mapa, niebla de guerra y exploración

El jugador empieza en un mapa isométrico que no conoce: solo ve lo que rodea a sus unidades y edificios, y
tiene que explorarlo para encontrar recursos y sitios donde construir.

## Reglas

- Mapa de `map_width` × `map_height` casillas, en rombos isométricos de 64×32 px. La nueva partida ofrece pequeño
  (56×56), normal (72×72, opción inicial) y grande (96×96); las llamadas antiguas sin tamaño conservan el valor de
  `game_config.json`.
  La cuadrícula lógica sirve para terreno, recursos, colocar edificios y niebla; las unidades se mueven de
  casilla en casilla, en 8 direcciones y una unidad por casilla (ver `unidades.md`).
- Se genera de forma determinista a partir de la semilla. Al inicio hay un centro urbano, los aldeanos iniciales
  (`initial_villagers`, 4 grupos), un explorador (`initial_scouts`, 1), una escuadra de cuatro garroteros (`initial_troops`) y un rival en otra parte del mapa. Cada zona tiene bosque,
  bayas, oro y piedra a una distancia razonable del centro urbano.
- Terreno: hierba (varias variaciones), arena, nieve, hojarasca, agua profunda, vados y montañas. El agua profunda y
  las montañas no se pueden cruzar; los vados sí, pero no permiten construir. El bioma determina el suelo y el reparto
  de recursos.
- Recursos (`data/resources.json`): árbol 100 de madera, arbusto de bayas 100 de comida, mina de oro 800, mina de
  piedra 800. Un recurso agotado desaparece (árbol → tocón) y su sitio pasa a ser transitable. Bloquean el paso
  en su casilla entera.
- Cámara: desplazamiento y zoom dentro de los límites del mapa.

## Tipos de mapa y tamaños

- En nueva partida sale elegido **«Al azar»** (`azar`, `menu_default`): sortea el clima de uno de los demás tipos y, cada uno con su
  probabilidad (`mix`), lagos, río, cordillera y oasis. Un 30 % de esos mapas son de un solo bioma, un 40 % de dos cualesquiera
  (`biome_odds`) y el resto, los que dé el clima (Noe, 30 dic 2026: «que no tengan por qué estar todos»). También se puede elegir `continental`, `lagos`, `rios`, `montanas`, `arido` o `arena`, definidos en
  `data/map_types.json`. Sus parámetros controlan el clima, los lagos/ríos/montañas, la densidad de árboles, los oasis
  y la fauna; el mismo tipo y semilla generan el mismo mapa.
- Los tamaños elegibles son pequeño (56×56), normal (72×72, opción inicial) y grande (96×96). Las llamadas directas a `GameSession.new_game` sin tamaño
  conservan el tamaño y las zonas de inicio de `game_config.json` para compatibilidad con los menús y partidas que aún no seleccionan uno.
- **Dos mapas del mismo tipo tampoco se parecen**: la dirección del frío, el tamaño de las manchas, el bosque y los árboles se sortean
  (`spread`), los recuentos son [mín, máx] y ríos y cordilleras cruzan el mapa en cualquier dirección (pasan entre dos bases).
- `TerrainGenerator` genera relieve de agua profunda, vados y montañas según el tipo. El agua profunda y la montaña
  bloquean el paso; el vado es transitable, pero ninguno de los tres permite construir. `MapConnectivity` garantiza
  una ruta entre ambas zonas de inicio y los recursos garantizados.
- `FaunaGenerator` coloca manadas de bisontes y ciervos según `data/fauna.json` y el tipo de mapa.
  Los recursos de fauna se recolectan como comida. Qué da cada animal lo dice el
  cuadro de información (ver `interfaz.md`).

## Zonas de inicio (#210)

- Noe (30 dic 2026): «mapas mucho más aleatorios, aunque no sean justos». Cada base sale **en cualquier sitio** del mapa
  (`MapTypes.scatter`), con una separación mínima entre centros de 0,45 veces el lado con dos jugadores (menos con más jugadores, que
  además agrandan el mapa: `player_scale`, ×1,15 con 3, ×1,7 con 8) y sin que dos zonas se pisen. Números en `starts` de `map_types.json`.
- **Nada se espeja ni se iguala**: relieve, biomas, vetas, caza, tesoros, reliquias y puestos caen donde caen, y una base puede salir
  mejor que otra. En solitario hay una segunda zona, vacía.
- Cada zona (radio `radius`, 10) sale en el bioma que le toque, **sin agua ni montaña**, y lleva a 4-7 casillas del centro urbano, todos
  alcanzables: 1 bosque de 8 a 18 árboles, 5 a 9 arbustos de bayas, 1 o 2 minas de oro y 1 o 2 de piedra (`start_resources` de
  `game_config.json`), sorteados por separado para cada jugador.
- Las zonas de cada partida se guardan con ella (`GameState.starts`); un guardado anterior usa las de su tamaño (`layout` y `ring`).
- La semilla también decide el resto del mapa. Los
  bosques extra (80, de 8 a 16 árboles) no entran en las zonas de inicio ni en 2 casillas de margen.
- Estado actual (partes 1, 2 y 5 de #210): zonas de inicio, biomas y árboles; el relieve se retiró y los cimientos de edificios por bioma son la parte 6 (ver `edificios.md`).
  Los recursos garantizados se colocan a 4-7 casillas del borde del centro urbano (`NEAR_MIN`/`NEAR_MAX` del generador).
- Cada jugador **ya conoce** su zona al empezar (`start_explored`, 12 casillas alrededor del centro urbano) con sus
  recursos, para poner a trabajar a todos desde el primer turno.
- Cada base tiene ciervos cerca; los tesoros y las reliquias aumentan con los jugadores. Se comprueba que se llega andando de una base
  a todas.

## Oro y piedra por el mapa (`src/sim/mine_generator.gd`)

- Además del oro y la piedra de cada base, todos los tipos de mapa llevan **vetas repartidas por todo el mapa**, fuera de las zonas
  de inicio. Cada veta son de 1 a 3 minas pegadas de 800, del mismo recurso, con una casilla libre alrededor para trabajar y pasar.
- Hay tantas vetas de oro como de piedra, pero al azar: a un jugador le pueden caer más cerca que a otro.
- Son 12 en un mapa normal; con otro tamaño, según la superficie.
- Quedan lejos de la base: para sacarlas bien hay que poner un campamento minero al lado. La IA lo hace al agotar las de su base.
- «Cordillera» conserva además sus vetas al pie de las montañas.
- Números en `mines` de `data/game_config.json` (`count` para 72×72, `vein`, `spacing`); lo que da cada mina, en `resources.json`.

## Tesoros (`src/sim/treasures.gd`)

- Premian explorar desde el primer turno: 12 tesoros sueltos (75 de comida, 75 de madera o 50 de oro) a
  14 casillas o más de las bases, al azar.
- Junto a cada reliquia hay 150 de oro (`relic_gold`), sin nadie que lo guarde. Las reliquias son 4 (`relics` de
  `game_config.json`), a 20 casillas o más de las bases y entre sí (algo menos si no caben); recoger la reliquia misma es cosa de los alemanes (`civilizaciones.md`).
- Se lo lleva quien **pasa por encima o al lado** con cualquier unidad: al andar con la orden queda recogido en ese momento
  (`Treasures.claim`), aunque la unidad siga su camino, y los recursos llegan al acabar el turno. Si pasan los dos jugadores el
  mismo turno, a medias. En lo que se anda al resolver cuenta dónde se acaba.
- Un explorador en automático se desvía a por los que conoce a 8 casillas o menos (`ScoutExplorer`), también el del rival.
- Se ven en lo ya explorado, con el dibujo de los alijos y un rombo dorado; con el ratón encima dicen lo que dan. Al
  recogerlo, un aviso o la cámara del turno lo enseñan («Tesoro: +75 de madera»).
- Números en `treasures` de `data/game_config.json`.

## Lugares sagrados (`src/sim/holy_sites.gd`)

- Círculos de piedra repartidos por el mapa, de 3×3 casillas. Quien tenga al acabar el turno **al menos una tropa encima** cobra 12 de oro por
  turno; dan lo mismo una o nueve. No cambian la forma de ganar: son un motivo para pelear en el centro del mapa.
- Son 3 con dos jugadores y crecen con ellos (6 con cuatro). El primero, lo más cerca posible del centro; los demás, al azar, y todos lejos
  de las bases. Se despejan los árboles de alrededor. No se puede construir encima.
- Ocupan las tropas que pelean a pie, a caballo o con ruedas: ni aldeanos, ni exploradores, ni curanderos, ni aviones.
- **Disputado** (tropas de dos bandos enemigos encima), no cobra nadie. Entre aliados se reparte.
- El oro llega al acabar el turno, entra en la previsión de la barra de recursos y cuenta como ingreso en el tablero final.
- Se ven en lo ya explorado, también en el minimapa. Encima ondea la bandera de quien se **ve** que lo ocupa con el oro que cobra; el ratón
  dice para qué sirve.
- Las partidas guardadas antes de esto siguen sin lugares sagrados.
- Números en `holy_sites` de `data/game_config.json`. Cómo los usa la máquina, en `ia.md`; en tiempo real, en `tiempo_real.md`.

## Puestos comerciales

Dos por cada 2 jugadores, al azar, neutrales y visibles al descubrirlos. Son el destino de las rutas del Mercado: ver `comercio.md`.

## Biomas (#210)

- Cuatro biomas, definidos en `data/biomes.json` (nombre, terrenos, densidad de árboles, tipo de árbol, peso en el
  reparto): **pradera** (hierba, flores; árboles sueltos), **bosque** (hierba oscura y hojarasca; muchos árboles),
  **desierto** (arena, roca; pocos árboles secos y más minas) y **nevado** (nieve, hielo; pinos). El agua puede
  aparecer en cualquiera (lagos), menos dentro de las zonas de inicio.
- Reparto: ruido determinista por semilla que parte el mapa en regiones grandes (manchas de decenas de casillas, no
  casilla a casilla), también en las zonas de inicio; las fronteras entre biomas
  son irregulares y llevan **transición suave** (mezcla de 1-2 casillas en el dibujo).
- Los biomas son visuales y determinan el reparto de recursos y árboles, sin bonificaciones. El terreno sí afecta el
  paso y la construcción: agua profunda y montaña bloquean, y en vados no se puede construir.
- Cada casilla guarda su bioma (índice en `GameData.biome_ids()`: pradera 0, luego desierto, bosque y nevado por nombre)
  y su terreno (hierba 0, agua 1, arena 2, nieve 3, hojarasca 4; tierra solo se dibuja bajo las minas). Los terrenos
  y biomas están en `data/biomes.json`; el guardado incluye el bioma de cada casilla y uno anterior a #210 se carga como pradera.
- **Cómo se reparte** (`BiomeGenerator`): temperatura (frío hacia un lado sorteado, calor hacia el contrario) y humedad, con ruido en
  manchas de `biome_scale` (36) casillas por 0,5 a 1,4 según la partida. Solo usa un hash de la semilla (no gasta el RNG del generador).
- **Terreno de cada bioma**: pradera solo hierba; bosque 85 % hojarasca y 15 % hierba en parches; desierto arena; nevado nieve.
- **Dibujo**: un solo suelo continuo para todo el mapa (`GroundLayer` y `ground.gdshader`), sin losas. Cada terreno tiene
  un suelo hecho en 3D que se repite sin costuras (`ground/*`, `art/codigo/3d/terreno/suelos.gd`) y las casillas vecinas se funden
  con una frontera irregular; el centro de cada casilla es siempre de su terreno. El agua tiene playa, espuma y olas, y se
  oscurece hasta 4 casillas de la orilla; el **vado** deja ver el lecho de piedras; la **montaña** es suelo de roca con picos
  encima (altos y nevados dentro de la cordillera, bajos en el borde). Ciervos y bisontes se dibujan como tales.
  El minimapa usa el `color` de cada bioma.
- Agua, vados y montañas se generan según el tipo de mapa. `MapConnectivity` mantiene una ruta entre las bases y los
  recursos garantizados.

## Árboles (#210)

- Más árboles, por densidad de bioma (`data/biomes.json`, `tree_density`: fracción de casillas libres con árbol):
  pradera 0,04, bosque 0,30, desierto 0,01, nevado 0,10. Son valores iniciales que Noe ajustará tras probar.
- `TreeGenerator` (parte 5), por hash de la semilla (no gasta el RNG): se agrupan en **arboledas** (ruido de manchas de
  `trees.grove_scale` = 9 casillas; solo dentro de las manchas con ruido ≥ `grove_threshold` = 0,5 y con probabilidad
  `tree_density` / 0,5, así el total ronda la densidad). Hay claros y arboledas densas, no un reparto uniforme.
- Los **bosques extra** (80 grupos de 8-16) se siguen colocando, pero su ancla se acepta con probabilidad
  proporcional a la `tree_density` de su bioma (casi ninguno en el desierto).
- **Bandas de paso libres**: cada `band_spacing` (32) casillas hay una banda vertical y otra horizontal de
  `band_width` (2) casillas que ondula hasta `band_wobble` (4); forman una rejilla conectada sin árboles ni bosques extra,
  así siempre queda un paso de 2 casillas entre las regiones del mapa. Dentro de las zonas de inicio no hay bandas
  (son terreno abierto).
- Nunca hay árboles sueltos en las zonas de inicio (radio `start_radius` + 2 = 16 casillas; solo su bosque garantizado),
  ni en la casilla de centro urbano reservada, ni sobre otro recurso o edificio.
- El árbol sigue valiendo 100 de madera y bloqueando su casilla. Cada bioma tiene **seis dibujos de árbol propios**
  (elegidos por hash de la casilla, `ArtVariation.tree_art_key`): pradera `tree_0..5` (roble, haya, olmo, abedul, manzano y tilo); bosque
  `tree_forest_0..5` (robles oscuros, otoño naranja y rojo, abeto y pino); desierto `tree_desert_0..5` (acacia, árbol muerto,
  palmera, cactus, arbusto, baobab); nieve `tree_snow_0..5` (abetos y pinos con nieve, árbol muerto y arbusto nevado). Cada
  uno con sus cuatro etapas (lleno, clareado, casi pelado, tocón). Son modelos 3D (`art/codigo/3d/recursos/arboles.gd`).

## Niebla de guerra

- Cada casilla está, para el jugador, **nunca vista**, **explorada** (vista antes, sin visión ahora) o **visible**.
- Cada unidad y edificio ve en un círculo de radio `vision` (aldeano 4, explorador 8, centro urbano 8, otros
  edificios 3, obra `site_vision` 2), medido desde el centro de su casilla, sin bloqueo por terreno y recortado al mapa.
  `vision_add` suma visión por unidad o clase; la ventaja «Red de vigías» de un monumento añade 1 a todas.
  Se recalcula al final de cada turno y, en la pantalla, en tiempo real mientras las unidades se mueven.
- Una casilla explorada nunca vuelve a nunca vista.
- El borde de la niebla es un degradado irregular, no la cuadrícula. Lo no explorado no llega nunca al dibujo: ni su terreno
  asoma por el borde ni su orilla aclara el agua vecina.
- Nunca vista: negro, sin recursos ni edificios (ni en el mapa ni en el HUD). Explorada: oscurecida, con el
  terreno, los recursos y los edificios **como se vieron la última vez**, sin unidades. Visible: todo, al día.
- **El mapa que no se ha explorado no se pinta (nada de biomas ni orillas)**: el suelo, los bordes entre terrenos, las orillas
  del agua y la tierra bajo las minas solo se pintan en casillas exploradas (lo explorado no se olvida, así que se pinta
  una vez, al explorar). La niebla de lo nunca visto es opaca y lisa: no se transparenta hacia lo explorado, para que no deje
  ver el terreno real de debajo; los bordes y orillas de una casilla explorada ignoran a las vecinas nunca vistas y se
  repintan cuando estas se exploran. El minimapa solo pinta terreno de lo explorado y recursos y edificios de lo que el
  jugador recuerda (nunca los datos reales de lo que ya no ve).
- No se puede construir si alguna casilla de la huella es nunca vista. Recolectar o trabajar exige un objetivo
  visto al menos una vez. Mover a una casilla nunca vista sí se puede; la ruta usa el mapa real sin revelar nada. La exploración automática del explorador (ver `unidades.md`)
  elige sus destinos entre las casillas nunca vistas con ese mismo mapa real.
- La niebla solo se resuelve al terminar el turno (#205): dar órdenes ni previsualizarlas la cambia.
- La niebla que se dibuja es la del jugador humano. **(#222)** El rival con IA tiene **su propia niebla** (visibles,
  exploradas y memoria de edificios, con las mismas reglas) y solo decide con ella: no ve lo que no ve. Todas las
  nieblas se guardan con la partida. Las unidades y edificios del rival solo se dibujan en casillas visibles para el
  jugador (los edificios, también recordados como se vieron); nunca se dibuja la visión del rival.
- Al acabar la partida se ve todo el mapa sin niebla (ver «Pantalla final» en `interfaz.md`).

## Criterios de aceptación

- Dado el inicio de la partida, entonces solo son visibles las casillas dentro de la visión de las unidades y
  edificios iniciales, y el resto está en negro.
- Dada una casilla nunca explorada, entonces no tiene suelo, borde, orilla ni tierra de mina pintados (el mapa pintado no
  enseña biomas por fuera de lo explorado) y su niebla es opaca aunque toque casillas visibles.
- Dado un explorador que se aleja, cuando se resuelve el turno, entonces lo que deja atrás queda oscurecido con lo
  último que se vio y lo que tiene delante pasa a visible.
- Dado un edificio enemigo o un recurso agotado fuera de la vista, entonces se sigue viendo como estaba hasta que
  una unidad vuelva a verlo.
- Dado un explorador o jinete español, entonces ve una casilla más lejos que la misma unidad de otra civilización.

- (#210) Dada la misma semilla, entonces el mapa (biomas, árboles, recursos) sale idéntico; con otra, distinto.
- (#210) Dado el mapa, entonces el tamaño coincide con la opción elegida y cada zona de inicio no tiene agua ni montaña y tiene su bosque,
  bayas, oro y piedra a 4-7 casillas.
- (#210) Dado el mapa, entonces hay un camino por ruta entre las dos zonas de inicio y desde cada una a todos sus
  recursos garantizados; ningún recurso ni inicio queda encerrado.
- Dado cualquier tipo de mapa y número de jugadores, entonces hay oro y piedra por todo el mapa.
- Dada una partida nueva, entonces hay 3 lugares sagrados alcanzables a pie y fuera de las bases, y en ellos no se puede construir.
- Dada una tropa en un lugar sagrado, cuando acaba el turno, entonces su dueño cobra 12 de oro; con un enemigo también encima, nadie; un
  aldeano, un explorador o un avión no cobran (`tests/test_lugares_sagrados.gd`).
- Dadas varias partidas, entonces las bases salen en esquinas, bordes y centro, a distancias distintas, y las dos mitades no son espejo.
- (#210) Dado un intento de construir en cualquier bioma, entonces solo importan el agua, la niebla y lo ocupado.
- (#210) Dado el mapa con la densidad de `data/biomes.json`, entonces hay más árboles que antes, la proporción por
  bioma se acerca a su densidad y la comprobación de pasos libres entre regiones se cumple.
- (#210) Dados la niebla, la cámara, la exploración automática y el guardado entonces
  funcionan: guardar y cargar devuelve el mismo mapa (tamaño, bioma y terreno por casilla).

## Decisiones

- **Lugares sagrados** (Noe, 1 ene 2027): dan oro a quien tenga una tropa encima y no cambian la forma de ganar. De Claude, sin confirmar: que sean
  3 con uno en el centro, los 12 de oro, las 3×3 casillas, quién los ocupa y que disputados no den nada.
- (#210) El mapa conserva cuatro biomas y no tiene elevación escalable (Noe retiró el relieve); ahora las casillas de agua y montaña son terreno que bloquea el paso. La partida rápida usa 72×72, con opciones 56/72/96; `game_config.json` sigue siendo el tamaño de reserva para llamadas antiguas.
- (#210, parte 2) `weight` y los demás
  números de `data/biomes.json` son valores iniciales que Noe ajustará al probar. Los lagos y los recursos extra por bioma
  (más minas en el desierto) quedan fuera de esta parte; `tree_density` y `tree_kind` ya están en los datos y se usan en la parte 5.
- (#210) La zona 2 se prepara pero no se puebla (el rival llega en otro pedido). Un guardado anterior a #210 (64 × 64,
  sin biomas) se carga con su tamaño, como pradera llana.

- Visión circular sin bloqueo por terreno: simple y legible (spec 007, issue #23).
- La niebla se dibuja con frontera suave entre casillas (explorada y visible) y por debajo de edificios y unidades (issue #160); la de lo nunca visto es opaca y sin frontera suave, porque un velo semitransparente dejaría ver el terreno de debajo.

- **Visión durante la animación** (Noe, 27 dic 2026; cambia lo de #210): la niebla se abre según andan las unidades propias, así que al
  enemigo que se descubre se le ve en ese momento. Solo se abre lo que quedará explorado al acabar el turno. Lo que se deja de ver
  no se tapa, y lo que cambia en lo ya conocido (recursos, minimapa) no se actualiza, hasta que empieza el turno siguiente. Una unidad ajena se
  dibuja mientras la casilla por la que va se ve. La vista usa una copia de la visión del turno anterior (`Vision.duplicate()`) y la
  abre con `Vision.open`.

- (#222) Dado el rival, entonces su visión y su niebla son propias: una casilla que ve el rival no se revela al jugador ni al revés.
- (#222) Dada una partida nueva, entonces la zona 2 tiene el centro urbano, los aldeanos y el explorador del rival y la zona 1, los del jugador.
