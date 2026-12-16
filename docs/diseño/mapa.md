# Mapa, niebla de guerra y exploración

El jugador empieza en un mapa isométrico que no conoce: solo ve lo que rodea a sus unidades y edificios, y
tiene que explorarlo para encontrar recursos y sitios donde construir.

## Reglas

- Mapa de `map_width` × `map_height` casillas (**128 × 128**, `data/game_config.json`), en rombos isométricos de 64×32 px.
  La cuadrícula lógica sirve para terreno, recursos, colocar edificios y niebla; las unidades se mueven de
  casilla en casilla, en 8 direcciones y hasta 4 por casilla (ver `unidades.md`).
- Se genera de forma determinista a partir de la semilla. Al inicio hay un centro urbano del jugador, los aldeanos
  iniciales (`initial_villagers`, 3) y un explorador (`initial_scouts`, 1). Siempre hay al menos un bosque, un grupo
  de bayas, una mina de oro y una de piedra a una distancia razonable del centro urbano.
- Terreno: hierba (varias variaciones), tierra y agua con orilla; el agua no es transitable. Con #210 el terreno
  pasa a depender del bioma y de la altura (secciones siguientes).
- Recursos (`data/resources.json`): árbol 100 de madera, arbusto de bayas 100 de comida, mina de oro 800, mina de
  piedra 800. Un recurso agotado desaparece (árbol → tocón) y su sitio pasa a ser transitable. Bloquean el paso
  en su casilla entera.
- Cámara: desplazamiento y zoom dentro de los límites del mapa.

## Zonas de inicio (#210)

- Hay **dos zonas de inicio**, opuestas por una simetría de giro de 180° del mapa (casilla `(x, y)` ↔ `(w-1-x, h-1-y)`),
  centradas aprox. en `(24, 24)` y `(103, 103)` (`data/game_config.json`, `start_positions`). Distancia entre ellas
  de más de 100 casillas de ruta.
- Solo la zona 1 la usa el jugador (centro urbano, aldeanos y explorador como hoy). La zona 2 queda **vacía pero
  preparada** (su casilla de centro urbano reservada y despejada): el rival y un segundo jugador no entran en #210.
- Cada zona (radio `start_radius`, 14) es de **pradera, en terreno llano (altura 0), sin agua**, y lleva los mismos
  recursos garantizados, en posiciones espejadas: 1 bosque (≥ 8 árboles), 1 grupo de bayas (≥ 5 arbustos), 1 mina de
  oro y 1 de piedra, entre 6 y 14 casillas del centro urbano, todos alcanzables por ruta. La zona 2 es el espejo
  exacto de la 1 (mismos números, mismas distancias), así que están equilibradas.
- La semilla también decide el resto del mapa; los recursos extra (bosques, minas sueltas) no se espejan. Los
  bosques extra (80, de 8 a 16 árboles) no entran en las zonas de inicio ni en 2 casillas de margen.
- Estado actual (partes 1-3 de #210): zonas de inicio, biomas y relieve (solo visual, ver abajo); quedan los árboles (parte 5)
  y los cimientos de los edificios (parte 6). La parte 4 (reglas de paso y construcción con el relieve) se descartó.
  Los recursos garantizados se colocan a 6-14 casillas del borde del centro urbano (`NEAR_MIN`/`NEAR_MAX` del generador).

## Biomas (#210)

- Cuatro biomas, definidos en `data/biomes.json` (nombre, terrenos, densidad de árboles, tipo de árbol, peso en el
  reparto): **pradera** (hierba, flores; árboles sueltos), **bosque** (hierba oscura y hojarasca; muchos árboles),
  **desierto** (arena, roca; pocos árboles secos y más minas) y **nevado** (nieve, hielo; pinos). El agua puede
  aparecer en cualquiera (lagos), menos dentro de las zonas de inicio.
- Reparto: ruido determinista por semilla que parte el mapa en regiones grandes (manchas de decenas de casillas, no
  casilla a casilla). La pradera ocupa siempre las zonas de inicio y rodea al resto; las fronteras entre biomas
  son irregulares y llevan **transición suave** (mezcla de 1-2 casillas en el dibujo).
- Los biomas son solo visuales y de reparto de recursos y árboles: **sin efectos de juego** (ni bonificaciones ni
  clima). Todos se pueden andar y construir igual.
- Cada casilla guarda su bioma (índice en `GameData.biome_ids()`: pradera 0, luego desierto, bosque y nevado por nombre)
  y su terreno (hierba 0, agua 1, arena 2, nieve 3, hojarasca 4; tierra solo se dibuja bajo las minas). Los terrenos
  y biomas están en `data/biomes.json`; el guardado incluye el bioma de cada casilla y uno anterior a #210 se carga como pradera.
- **Cómo se reparte** (`BiomeGenerator`, parte 2): **todos los biomas, pradera incluida**, tienen su ruido de valores en manchas de
  `biome_scale` (36) casillas, mezclado con otro más fino que irregulariza las fronteras. Gana el de mayor puntuación
  (ruido × `weight`); con los cuatro pesos iguales (1,0) todos son igual de prioritarios. Alrededor de cada zona de inicio hay `start_margin` (8) casillas de
  pradera obligada más `start_fade` (10) de degradado suave. Solo usa un hash de la semilla (no gasta el RNG del generador).
  Resultado típico: cada bioma ronda el 25 % (más pradera por las zonas de inicio), en manchas de cientos de casillas.
- **Terreno de cada bioma**: pradera solo hierba; bosque 85 % hojarasca y 15 % hierba en parches; desierto arena; nevado nieve.
- **Dibujo** (parte 2): suelo con 2 variantes por terreno (`art/codigo/terreno/arena.gd`, `nieve.gd`, `hojarasca.gd`) y
  **bordes punteados** (`bordes.gd`, 15 losas por terreno según qué lados tocan): el terreno de mayor `priority`
  (hierba 0 < hojarasca 1 < arena 2 < nieve 3) se funde sobre la casilla vecina de menor prioridad, de 1 a 2 casillas.
  El minimapa usa el `color` de cada bioma.
- Aún no hay lagos: el agua solo existe si una partida la trae (la parte 2 no la genera).

## Relieve (#210)

- **El relieve es solo visual (decisión de Noe en #210):** las alturas no cambian nada del juego. Las unidades andan por
  cualquier casilla, entre cualquier par de alturas, con las mismas rutas y costes; se puede construir igual en cualquier
  casilla; no hay ventajas de visión ni de combate. Solo hacen que el mapa no se vea plano. Las alturas se generan, se guardan
  y se **dibujan** (rampas, orden, clic, cámara, niebla y minimapa).
- **Generación** (`ReliefGenerator`, solo hash de la semilla), **sutil** (pedido de Noe): solo hay **colinas** de una altura, sin mesetas ni
  paredes ni acantilados. Ruido de valores de `relief.scale` (18) casillas con `hill_threshold` 0,58; las zonas de inicio más
  `relief.start_margin` (8) casillas son llanas, con un degradado de `start_fade` (8).
- **Rampas en 8 direcciones** (casillas de suelo inclinado, no muros; `GameMap.ramp`): el suelo se define por las **esquinas** de las
  casillas. Una esquina es alta si las 4 casillas que la tocan son de colina (y se baja si no cae junto a ninguna casilla llana, así
  desaparecen las colinas de menos de 3×3). Una casilla con sus 4 esquinas altas es colina llana (altura 1); con alguna esquina alta y
  no todas es una **rampa** y `ramp` guarda la máscara de sus esquinas altas (1 noroeste, 2 noreste, 4 sureste, 8 suroeste; 1..14).
  El suelo de la rampa une sus esquinas en pendiente continua (interpolación bilineal): el suelo es continuo en todas las aristas, sin
  escalones. De ahí las **8 direcciones de subida**: 4 rectas (dos esquinas contiguas: sube hacia +x, +y, -x o -y) y 4 en diagonal
  (una sola esquina alta: sube hacia el sureste, suroeste, noroeste o noreste), con las que una colina queda **rodeada de rampas por
  todos lados**, también en sus esquinas. Además salen las esquinas entrantes (3 esquinas altas: un rincón de la colina) y las sillas
  (2 opuestas) donde las colinas tienen entrantes. Sigue siendo solo visual: se anda igual por cualquier casilla.
- Guardado: `GameMap.elevation` y `GameMap.ramp` van en el guardado; uno anterior se carga todo llano y sin rampas.

- Cada casilla tiene una **altura** de 0 a 1: **0 llano**, **1 colina** (una rampa guarda la de su lado bajo, 0). Las zonas de inicio y sus recursos son
  siempre altura 0 (llano) y el agua también.
- **Sin efecto en el juego**: el paso (A*, 8 direcciones, esquinas) y la construcción (huella libre, sin agua ni niebla) ignoran
  la altura; un edificio puede quedar sobre una pendiente y se dibuja a la altura de su
  casilla ancla (los cimientos de la parte 6 tapan lo que cuelgue). Los recursos pueden caer en colina.

## Árboles (#210)

- Más árboles, por densidad de bioma (`data/biomes.json`, `tree_density`: fracción de casillas libres con árbol
  dentro de bosques/arboledas): valores iniciales pradera 0,04, bosque 0,30, desierto 0,01, nevado 0,10. Noe los
  ajustará tras probar.
- Se agrupan en **bosques y arboledas** (manchas con ruido), no uniformes. Nunca en: zonas de inicio fuera de su bosque
  garantizado, la casilla de centro urbano reservada, ni en una **banda de paso**: se garantiza que entre zonas del
  mapa (regiones de ≥ 400 casillas) quede al menos un paso libre de 2 casillas de ancho, comprobado por flood fill.
- El árbol sigue valiendo 100 de madera y bloqueando su casilla; cambia solo su aspecto según el bioma.

## Dibujo del relieve (#210)

- Cada casilla se dibuja desplazada hacia arriba `16 px × altura` (`ReliefShape.LEVEL_PX`). El mapa se dibuja en un nodo por
  altura (llano, colina), de abajo arriba; cada nivel lleva su suelo, sus bordes de terreno y sus rampas. Pintar un nivel
  entero sobre el anterior da el orden correcto del terreno sin ordenar casilla a casilla. **No hay paredes**: el desnivel lo salva
  siempre una rampa (se quitaron las paredes y el arte `pared_*`).
- **Rampas en pantalla**: cada rampa es un suelo inclinado de 64×64 con un fotograma por máscara (14 por terreno,
  `art/codigo/lib/rampa.gd`): sus esquinas altas suben 16 px y el suelo une las esquinas en pendiente, con sombreado según hacia dónde
  mira la cuesta, curvas de nivel suaves y un pie algo más oscuro. La textura es la del suelo llano en el mismo punto, así que enlaza con
  las casillas de al lado. La altura de un punto es continua (`GameMap.height_at`, bilineal): el centro de una rampa recta queda a media
  subida (8 px), el de una esquina que sobresale a un cuarto (4 px) y el de una entrante a tres cuartos; **una unidad que la cruza sube (o
  baja) poco a poco** con la animación del movimiento, también los edificios y recursos sobre ella. Lo nunca visto se dibuja **llano y sin rampas** (colinas a ras del llano, sin arte de rampa) y se apunta como llano: ni la niebla, ni el cursor, ni una unidad que entra en ello delatan el relieve. Al descubrirse, la casilla sube a su altura y su rampa aparece. Bajo cada casilla elevada se dibuja además su mismo suelo en el llano, para que no asome el fondo si la de delante no se ha visto.
- **Orden de dibujo** de edificios, recursos y unidades: por la profundidad de su casilla a ras del llano (`x + y`) y, a igual
  profundidad, por altura; se dibujan a la altura de su casilla (el movimiento entre casillas interpola también la altura, así
  una unidad sube y baja suave las pendientes). Una unidad tapada por algo dibujado delante (un edificio) se dibuja además como
  **silueta con contorno de color** (como con los edificios, #160); el relieve no tapa unidades (16 px de colina no cubren los pies).
- **Clic**: se prueba de la colina al llano en cuartos de altura y gana la casilla cuya altura en el centro coincide con la probada, es
  decir, la visible más alta bajo el cursor.
- **Cámara**: los límites ceden por arriba lo que sube la altura máxima del mapa (16 px por nivel).
- **Niebla**: va pintada en el propio suelo (ver «Niebla de guerra»), así que sigue el relieve sin capas.
- **Minimapa**: sigue siendo plano con el color del bioma; el rectángulo de cámara ignora la altura (error de como mucho una
  casilla) y el clic en el minimapa centra la cámara a la altura de la casilla.
- Rendimiento: el suelo solo se vuelve a pintar si cambia el mapa o las minas (huella en `refresh`), no en cada cambio de estado.
  Pendiente para la parte 4 si hace falta: dibujo por trozos de 16×16 casillas; la niebla, la ruta A* y la exploración
  mantienen la resolución de turno en 128 × 128 (test de tiempo existente).

## Niebla de guerra

- Cada casilla está, para el jugador, **nunca vista**, **explorada** (vista antes, sin visión ahora) o **visible**.
- Cada unidad y edificio ve en un círculo de radio `vision` (aldeano 4, explorador 8, centro urbano 8, otros
  edificios 3, obra `site_vision` 2), medido desde el centro de su casilla, sin bloqueo por terreno y recortado al mapa.
  Se recalcula al final de cada turno y, en la pantalla, en tiempo real mientras las unidades se mueven.
- Una casilla explorada nunca vuelve a nunca vista.
- **Cómo se ve** (#210, como en los juegos con relieve: 0 A.D., Civ, Age of Empires): no hay capa de niebla encima. La
  visión se guarda en una textura de un píxel por casilla (`FogLayer`, R = conocida, G = visible) y el shader del suelo
  (`src/ui/art/terrain_fog.gdshader`) la lee en cada píxel, en la casilla de ese píxel con la altura de su capa descontada.
  Nunca vista: gris azulado muy oscuro opaco (`#171924`, también el fondo fuera del mapa). Explorada: el suelo al 55 % de
  brillo y algo apagado (45 % hacia gris); árboles y edificios recordados con su tinte oscuro. El borde se funde suave (filtrado
  lineal), siempre del lado de lo conocido: lo nunca visto es opaco hasta el límite de la casilla y no deja ver nada debajo.
- Nunca vista: sin recursos ni edificios (ni en el mapa ni en el HUD). Explorada: oscurecida, con el
  terreno, los recursos y los edificios **como se vieron la última vez**, sin unidades. Visible: todo, al día.
- No se puede construir si alguna casilla de la huella es nunca vista. Recolectar o trabajar exige un objetivo
  visto al menos una vez. Mover a una casilla nunca vista sí se puede; la ruta usa el mapa real sin revelar nada. La exploración automática del explorador (ver `unidades.md`)
  elige sus destinos entre las casillas nunca vistas con ese mismo mapa real.
- La niebla solo se resuelve al terminar el turno (#205): dar órdenes ni previsualizarlas la cambia.
- La niebla es solo del jugador humano. Su estado (exploradas, memoria y visibles) se guarda con la partida.

## Criterios de aceptación

- Dado el inicio de la partida, entonces solo son visibles las casillas dentro de la visión de las unidades y
  edificios iniciales, y el resto está en negro.
- Dado un explorador que se aleja, cuando se resuelve el turno, entonces lo que deja atrás queda oscurecido con lo
  último que se vio y lo que tiene delante pasa a visible.
- Dado un edificio enemigo o un recurso agotado fuera de la vista, entonces se sigue viendo como estaba hasta que
  una unidad vuelva a verlo.

- (#210) Dada la misma semilla, entonces el mapa (biomas, alturas, árboles, recursos) sale idéntico; con otra, distinto.
- (#210) Dado el mapa, entonces mide 128 × 128 y cada zona de inicio es pradera, llana, sin agua y tiene su bosque,
  bayas, oro y piedra a 6-14 casillas, con la zona 2 como espejo exacto de la 1.
- (#210) Dado el mapa, entonces hay un camino por ruta entre las dos zonas de inicio y desde cada una a todos sus
  recursos garantizados; ningún recurso ni inicio queda encerrado.
- (#210, parte 3) Dada una semilla, entonces hay llano, colinas y rampas, las zonas de inicio y sus recursos son llanos y sin rampa, el
  suelo es continuo en todas las aristas (ningún escalón: sin paredes), una colina cuadrada lleva las 8 direcciones de rampa, las colinas
  pequeñas desaparecen y el guardado conserva alturas y rampas; en pantalla cada casilla sube 16 px por nivel, el clic elige la casilla
  visible más alta y la niebla y la cámara siguen la altura.
- (#210) Dadas dos casillas vecinas con cualquier diferencia de altura, entonces se puede pasar igual
  que en llano, con el mismo coste de ruta.
- (#210) Dado un intento de construir en cualquier bioma y altura, entonces solo importan el agua, la niebla y lo ya ocupado,
  como siempre.
- (#210) Dado el mapa con la densidad de `data/biomes.json`, entonces hay más árboles que antes, la proporción por
  bioma se acerca a su densidad y la comprobación de pasos libres entre regiones se cumple.
- (#210) Dados la niebla, la cámara, la exploración automática y el guardado en el mapa 128 × 128 con relieve, entonces
  funcionan: guardar y cargar devuelve el mismo mapa (tamaño, bioma y altura por casilla).

## Decisiones

- (#210, parte 3) 16 px por nivel de altura; solo llano y colina, sin paredes (Noe pidió quitarlas) y con rampas por esquinas (8
  direcciones de subida, más esquinas entrantes y sillas); el minimapa se queda plano. Los umbrales de `relief` son iniciales: Noe los ajustará al probar.

- (#210) Mapa 128 × 128, cuatro biomas y tres alturas **solo visuales** (Noe lo confirmó; sin reglas de paso ni construcción).
  El resto son propuestas del issue pendientes de que Noe las confirme. Los datos van en `data/biomes.json` y `data/game_config.json`.
- (#210, parte 2) Los biomas no se espejan entre zonas de inicio (solo las zonas mismas son iguales); `weight` y los demás
  números de `data/biomes.json` son valores iniciales que Noe ajustará al probar. Los lagos y los recursos extra por bioma
  (más minas en el desierto) quedan fuera de esta parte; `tree_density` y `tree_kind` ya están en los datos pero se usan en la parte 5.
- (#210) La zona 2 se prepara pero no se puebla (el rival llega en otro pedido). Un guardado anterior a #210 (64 × 64,
  sin biomas ni alturas) se carga con su tamaño, como pradera llana.

- Visión circular sin bloqueo por terreno: simple y legible (spec 007, issue #23).
- La niebla se dibuja con frontera suave entre casillas y por debajo de edificios y unidades (issue #160).
- (#210) La niebla va pintada en el suelo con un shader, no como losas encima: con relieve, las losas por altura dejaban ver las
  colinas y las rampas sin descubrir (una capa por altura, huecos grises). Noe descartó un manto plano, nubes, pergamino y borde de
  tinta; eligió esta, la técnica habitual de los juegos con relieve. Lo nunca visto se dibuja llano para no delatar nada.

- La visión que se dibuja (sombreado de árboles y edificios recordados, niebla) se actualiza cuando acaban las animaciones del turno, no al pulsar finalizar: durante la animación la vista usa una copia de la visión del turno anterior. La copia incluye las casillas visibles (`Vision.duplicate()`): sin ellas todo parecía «explorado, sin nadie cerca» y los props se ponían grises al caminar. Nada cambia en la visión ni al finalizar ni durante la animación. Esto vale para todo lo que se ve (decisión de Noe, #210): niebla, árboles, edificios, unidades y minimapa usan la visión congelada hasta que empieza el turno siguiente. Las unidades propias se siguen dibujando aunque salgan del radio congelado (se ven caminar sobre la niebla) pero no revelan casillas nuevas; el minimapa no se repinta durante la animación.
