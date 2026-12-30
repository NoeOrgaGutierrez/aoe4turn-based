# Mapa, niebla de guerra y exploración

El jugador empieza en un mapa isométrico que no conoce: solo ve lo que rodea a sus unidades y edificios, y
tiene que explorarlo para encontrar recursos y sitios donde construir.

## Reglas

- Mapa de `map_width` × `map_height` casillas, en rombos isométricos de 64×32 px. La nueva partida ofrece pequeño
  (56×56), normal (72×72, opción inicial) y grande (96×96); las llamadas antiguas sin tamaño conservan el valor de
  `game_config.json`.
  La cuadrícula lógica sirve para terreno, recursos, colocar edificios y niebla; las unidades se mueven de
  casilla en casilla, en 8 direcciones y una escuadra o hasta 4 civiles por casilla (ver `unidades.md`).
- Se genera de forma determinista a partir de la semilla. Al inicio hay un centro urbano, los aldeanos iniciales
  (`initial_villagers`, 6), un explorador (`initial_scouts`, 1), una escuadra de cuatro garroteros (`initial_troops`) y un rival en la zona opuesta. Cada zona tiene bosque,
  bayas, oro y piedra a una distancia razonable del centro urbano.
- Terreno: hierba (varias variaciones), arena, nieve, hojarasca, agua profunda, vados y montañas. El agua profunda y
  las montañas no se pueden cruzar; los vados sí, pero no permiten construir. El bioma determina el suelo y el reparto
  de recursos.
- Recursos (`data/resources.json`): los árboles y las minas de oro y piedra no se acaban y dan puestos de trabajo (`economia.md`); un
  arbusto de bayas trae 100 de comida. Las bayas, la caza o un hallazgo agotados desaparecen y su sitio pasa a ser transitable.
  Bloquean el paso en su casilla entera: un bosque no se puede despejar.
- Cámara: desplazamiento y zoom dentro de los límites del mapa.

## Tipos de mapa y tamaños

- En nueva partida se puede elegir `continental`, `lagos`, `rios`, `montanas`, `arido` o `arena`, definidos en
  `data/map_types.json`. Sus parámetros controlan el clima, los lagos/ríos/montañas, la densidad de árboles, los oasis
  y la fauna; el mismo tipo y semilla generan el mismo mapa.
- Los tamaños elegibles son pequeño (56×56), normal (72×72, opción inicial) y grande (96×96). Los centros de inicio
  quedan en espejo de 180° y su radio se ajusta al tamaño. Las llamadas directas a `GameSession.new_game` sin tamaño
  conservan el tamaño de `game_config.json` para compatibilidad con los menús y partidas que aún no seleccionan uno.
- `TerrainGenerator` genera relieve de agua profunda, vados y montañas según el tipo. El agua profunda y la montaña
  bloquean el paso; el vado es transitable, pero ninguno de los tres permite construir. `MapConnectivity` garantiza
  una ruta entre ambas zonas de inicio y los recursos garantizados.
- `FaunaGenerator` coloca manadas de bisontes y ciervos según `data/fauna.json` y el tipo de mapa.
  Los recursos de fauna se recolectan como comida. Qué da cada animal lo dice el
  cuadro de información (ver `interfaz.md`).

## Zonas de inicio (#210)

- Con uno o dos jugadores hay **dos zonas de inicio**, opuestas por una simetría de giro de 180° del mapa (casilla `(x, y)` ↔ `(w-1-x, h-1-y)`),
  centradas según `data/game_config.json` y ajustadas al tamaño elegido. Las separa una ruta larga.
- El jugador y el rival ocupan sus zonas con centro urbano, aldeanos y explorador. Las posiciones iniciales, reservas y
  recursos garantizados se reflejan para mantener el equilibrio.
- Cada zona (radio `start_radius`, 14) es de **pradera, sin agua**, y lleva los mismos
  recursos garantizados, en posiciones espejadas: 1 bosque (≥ 8 árboles), 1 grupo de bayas (≥ 5 arbustos), 1 mina de
  oro y 1 de piedra, entre 4 y 7 casillas del centro urbano, todos alcanzables por ruta. La zona 2 es el espejo
  exacto de la 1 (mismos números, mismas distancias), así que están equilibradas.
- La semilla también decide el resto del mapa; los bosques extra no se espejan. Los
  bosques extra (80, de 8 a 16 árboles) no entran en las zonas de inicio ni en 2 casillas de margen.
- Estado actual (partes 1, 2 y 5 de #210): zonas de inicio, biomas y árboles; el relieve se retiró y los cimientos de edificios por bioma son la parte 6 (ver `edificios.md`).
  Los recursos garantizados se colocan a 4-7 casillas del borde del centro urbano (`NEAR_MIN`/`NEAR_MAX` del generador).
- Cada jugador **ya conoce** su zona al empezar (`start_explored`, 12 casillas alrededor del centro urbano) con sus
  recursos, para poner a trabajar a todos desde el primer turno.
- **Con 3 a 8 jugadores** las zonas van en círculo, a la misma distancia del centro (`MapTypes.ring`), y el mapa crece
  (`player_scale` de `map_types.json`: ×1,15 con 3, ×1,7 con 8). Un giro no puede repetir ocho bases, así que cada zona recibe
  los mismos recursos (bosque, bayas, oro y piedra) a las mismas distancias, colocados al azar. Cada base tiene ciervos cerca; los
  tesoros y las reliquias aumentan con los jugadores. Se comprueba que se llega andando de una base a todas.

## Oro y piedra por el mapa (`src/sim/mine_generator.gd`)

- Además del oro y la piedra de cada base, todos los tipos de mapa llevan **vetas repartidas por todo el mapa**, fuera de las zonas
  de inicio. Cada veta son 2 minas pegadas (8 puestos), del mismo recurso, con una casilla libre alrededor para trabajar y pasar.
- **Reparto justo**: cada jugador tiene las mismas vetas de oro que de piedra, y tantas como los demás, más cerca de él
  que de nadie y a los mismos pasos andando de su base (±2). Con dos jugadores son espejo exacto.
- Son 12 en un mapa normal para dos (6 por jugador); con otro tamaño, según la superficie: 4 por jugador en el pequeño, 10 en el
  grande. Con más jugadores, por ejemplo, 4 por jugador con 8.
- Quedan lejos de la base: para sacarlas bien hay que poner un campamento minero al lado. La IA lo hace cuando no le bastan los puestos de su base.
- «Cordillera» conserva además sus vetas al pie de las montañas.
- Números en `mines` de `data/game_config.json` (`count` para 72×72, `vein`, `spacing`); los puestos de cada mina, en `resources.json`.

## Tesoros (`src/sim/treasures.gd`)

- Premian explorar desde el primer turno: 6 pares espejados de tesoros sueltos (75 de comida, 75 de madera o 50 de oro) a
  14-50 casillas de una base, los mismos y a la misma distancia para los dos jugadores.
- Junto a cada reliquia hay 150 de oro (`relic_gold`), sin nadie que lo guarde. Las reliquias son 2 pares espejados (`relics` de
  `game_config.json`), a 20 casillas o más de las bases y entre sí; recoger la reliquia misma es cosa de los alemanes (`civilizaciones.md`).
- Se lo lleva quien **pasa por encima o al lado** con cualquier unidad: al andar con la orden queda recogido en ese momento
  (`Treasures.claim`), aunque la unidad siga su camino, y los recursos llegan al acabar el turno. Si pasan los dos jugadores el
  mismo turno, a medias. En lo que se anda al resolver cuenta dónde se acaba.
- Un explorador en automático se desvía a por los que conoce a 8 casillas o menos (`ScoutExplorer`), también el del rival.
- Se ven en lo ya explorado, con el dibujo de los alijos y un rombo dorado; con el ratón encima dicen lo que dan. Al
  recogerlo, un aviso o la cámara del turno lo enseñan («Tesoro: +75 de madera»).
- Números en `treasures` de `data/game_config.json`.

## Puestos comerciales

Una pareja espejada por cada 2 jugadores, neutral y visible al descubrirla. Son el destino de las rutas del Mercado: ver `comercio.md`.

## Recursos raros

Ocho clases (`comercio.md`), a sorteo en cada partida. Por cada 2 jugadores: una pareja espejada de la misma clase a media distancia de las bases, un
sitio para cada lado, y otra de dos clases distintas cerca del centro, para disputárselas. Números en `rares` de `data/game_config.json`
(`Rares.place`). No cortan ningún paso y se llega a todos andando.

## Biomas (#210)

- Cuatro biomas, definidos en `data/biomes.json` (nombre, terrenos, densidad de árboles, tipo de árbol, peso en el
  reparto): **pradera** (hierba, flores; árboles sueltos), **bosque** (hierba oscura y hojarasca; muchos árboles),
  **desierto** (arena, roca; pocos árboles secos y más minas) y **nevado** (nieve, hielo; pinos). El agua puede
  aparecer en cualquiera (lagos), menos dentro de las zonas de inicio.
- Reparto: ruido determinista por semilla que parte el mapa en regiones grandes (manchas de decenas de casillas, no
  casilla a casilla). La pradera ocupa siempre las zonas de inicio y rodea al resto; las fronteras entre biomas
  son irregulares y llevan **transición suave** (mezcla de 1-2 casillas en el dibujo).
- Los biomas son visuales y determinan el reparto de recursos y árboles. En combate, la hojarasca cubre de los disparos y el vado desprotege
  (`combate.md`, «Rodear y terreno»). El terreno sí afecta el
  paso y la construcción: agua profunda y montaña bloquean, y en vados no se puede construir.
- Cada casilla guarda su bioma (índice en `GameData.biome_ids()`: pradera 0, luego desierto, bosque y nevado por nombre)
  y su terreno (hierba 0, agua 1, arena 2, nieve 3, hojarasca 4; tierra solo se dibuja bajo las minas). Los terrenos
  y biomas están en `data/biomes.json`; el guardado incluye el bioma de cada casilla y uno anterior a #210 se carga como pradera.
- **Cómo se reparte** (`BiomeGenerator`, parte 2): **todos los biomas, pradera incluida**, tienen su ruido de valores en manchas de
  `biome_scale` (36) casillas, mezclado con otro más fino que irregulariza las fronteras. Gana el de mayor puntuación
  (ruido × `weight`); con los cuatro pesos iguales (1,0) todos son igual de prioritarios. Alrededor de cada zona de inicio hay `start_margin` (8) casillas de
  pradera obligada más `start_fade` (10) de degradado suave. Solo usa un hash de la semilla (no gasta el RNG del generador).
  Resultado típico: cada bioma ronda el 25 % (más pradera por las zonas de inicio), en manchas de cientos de casillas.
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
- (#210) Dado el mapa, entonces el tamaño coincide con la opción elegida y cada zona de inicio es pradera, sin agua y tiene su bosque,
  bayas, oro y piedra a 4-7 casillas, con la zona 2 como espejo exacto de la 1.
- (#210) Dado el mapa, entonces hay un camino por ruta entre las dos zonas de inicio y desde cada una a todos sus
  recursos garantizados; ningún recurso ni inicio queda encerrado.
- Dado cualquier tipo de mapa y número de jugadores, entonces hay oro y piedra por todo el mapa, y cada jugador tiene las mismas
  vetas a las mismas distancias.
- (#210) Dado un intento de construir en cualquier bioma, entonces solo importan el agua, la niebla y lo ocupado.
- (#210) Dado el mapa con la densidad de `data/biomes.json`, entonces hay más árboles que antes, la proporción por
  bioma se acerca a su densidad y la comprobación de pasos libres entre regiones se cumple.
- (#210) Dados la niebla, la cámara, la exploración automática y el guardado entonces
  funcionan: guardar y cargar devuelve el mismo mapa (tamaño, bioma y terreno por casilla).

## Decisiones

- (#210) El mapa conserva cuatro biomas y no tiene elevación escalable (Noe retiró el relieve); ahora las casillas de agua y montaña son terreno que bloquea el paso. La partida rápida usa 72×72, con opciones 56/72/96; `game_config.json` sigue siendo el tamaño de reserva para llamadas antiguas.
- (#210, parte 2) Los biomas no se espejan entre zonas de inicio (solo las zonas mismas son iguales); `weight` y los demás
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
- (#222) Dada una partida nueva, entonces la zona 2 tiene el centro urbano, los aldeanos y el explorador del rival y la zona 1, los del jugador, en posiciones espejo.
