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
- Estado actual (partes 1-2 de #210): zonas de inicio y biomas; relieve y más árboles llegan en las partes 3-6.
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
  clima). Todos se pueden andar y construir igual (salvo lo que diga el relieve).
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

- Cada casilla tiene una **altura** de 0 a 2: **0 llano**, **1 colina**, **2 meseta**. Las alturas se generan por
  semilla en manchas (colinas de 6-20 casillas, mesetas más pequeñas dentro o junto a ellas) y las zonas de inicio
  y sus recursos son siempre altura 0 (llano). El agua es siempre altura 0.
- **Paso entre casillas vecinas** (8 direcciones, la regla de no cortar esquinas sigue igual): misma altura o
  **diferencia de 1 = pendiente, se cruza** (cuesta lo mismo que un paso llano; el relieve no cambia los números de
  movimiento ni de visión). **Diferencia de 2 = acantilado, no se cruza.** Una diagonal solo vale si sus dos casillas
  laterales tampoco forman acantilado con las de la diagonal (misma regla que la de esquinas bloqueadas).
- Para subir a una meseta desde el llano hay que pasar por una colina (1): el generador deja **rampas** (al menos una
  cada 24 casillas de borde de meseta) y nunca encierra una zona: todo lo que no es agua ni acantilado cerrado es
  alcanzable desde las dos zonas de inicio (test de conectividad).
- **Construir**: toda la huella debe estar a la **misma altura** (sin pendiente dentro de la huella), sin agua y
  con las demás reglas de `edificios.md`. Se puede construir en cualquier bioma y altura. Si no se puede, el juego
  dice por qué: "terreno inclinado", "agua", "no explorado", etc.
- Los recursos nunca se colocan donde queden inalcanzables: un recurso en una casilla cuya vecindad esté toda en
  acantilado se mueve o se descarta al generar.
- Las alturas no dan ventajas de visión ni de combate (la visión sigue sin bloqueo por terreno).

## Árboles (#210)

- Más árboles, por densidad de bioma (`data/biomes.json`, `tree_density`: fracción de casillas libres con árbol
  dentro de bosques/arboledas): valores iniciales pradera 0,04, bosque 0,30, desierto 0,01, nevado 0,10. Noe los
  ajustará tras probar.
- Se agrupan en **bosques y arboledas** (manchas con ruido), no uniformes. Nunca en: zonas de inicio fuera de su bosque
  garantizado, la casilla de centro urbano reservada, ni en una **banda de paso**: se garantiza que entre zonas del
  mapa (regiones de ≥ 400 casillas) quede al menos un paso libre de 2 casillas de ancho, comprobado por flood fill.
- El árbol sigue valiendo 100 de madera y bloqueando su casilla; cambia solo su aspecto según el bioma.

## Dibujo del relieve (#210)

- Cada casilla se dibuja desplazada hacia arriba `16 px × altura` y, donde la casilla de delante (abajo en pantalla) es
  más baja, se dibuja la **pared del acantilado/ladera** con el material del bioma (roca), sin huecos. Las pendientes
  (diferencia 1) se dibujan como ladera inclinada visible; los acantilados (2) como pared vertical.
- Orden de dibujo: por profundidad (`x + y`) y, a igual profundidad, por altura; edificios, recursos y unidades se
  dibujan a la altura de su casilla (una unidad que anda una pendiente sube o baja suavemente). Lo que tapa el relieve
  se trata como un edificio (unidades como silueta con contorno de color, issue #160).
- El clic sobre el mapa elige la casilla visible más alta bajo el cursor; la cámara, los límites, el minimapa
  (sigue siendo plano, con el color del bioma) y la niebla (que se desplaza igual con la altura) siguen funcionando.
- Rendimiento: el mapa se dibuja por trozos de 16×16 casillas y solo los visibles; la niebla, la ruta A* y la
  exploración automática deben mantener la resolución de turno y el dibujo fluidos en 128 × 128 (test de tiempo
  de resolución de turno con margen amplio).

## Niebla de guerra

- Cada casilla está, para el jugador, **nunca vista**, **explorada** (vista antes, sin visión ahora) o **visible**.
- Cada unidad y edificio ve en un círculo de radio `vision` (aldeano 4, explorador 8, centro urbano 8, otros
  edificios 3, obra `site_vision` 2), medido desde el centro de su casilla, sin bloqueo por terreno y recortado al mapa.
  Se recalcula al final de cada turno y, en la pantalla, en tiempo real mientras las unidades se mueven.
- Una casilla explorada nunca vuelve a nunca vista.
- Nunca vista: negro, sin recursos ni edificios (ni en el mapa ni en el HUD). Explorada: oscurecida, con el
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
- (#210) Dadas dos casillas vecinas con diferencia de altura 0 o 1, entonces se puede pasar; con 2, no, y la ruta
  rodea o usa una rampa. Una diagonal junto a un acantilado no corta la esquina.
- (#210) Dado un intento de construir con la huella en agua, con diferentes alturas o en niebla, entonces no se
  permite y se muestra el motivo; en cualquier bioma y altura uniforme, sí.
- (#210) Dado el mapa con la densidad de `data/biomes.json`, entonces hay más árboles que antes, la proporción por
  bioma se acerca a su densidad y la comprobación de pasos libres entre regiones se cumple.
- (#210) Dados la niebla, la cámara, la exploración automática y el guardado en el mapa 128 × 128 con relieve, entonces
  funcionan: guardar y cargar devuelve el mismo mapa (tamaño, bioma y altura por casilla).

## Decisiones

- (#210) Mapa 128 × 128, cuatro biomas, tres alturas y alturas solo visuales y de paso: propuestas del issue, pendientes
  de que Noe las confirme. Los datos van en `data/biomes.json` y `data/game_config.json`.
- (#210, parte 2) Los biomas no se espejan entre zonas de inicio (solo las zonas mismas son iguales); `weight` y los demás
  números de `data/biomes.json` son valores iniciales que Noe ajustará al probar. Los lagos y los recursos extra por bioma
  (más minas en el desierto) quedan fuera de esta parte; `tree_density` y `tree_kind` ya están en los datos pero se usan en la parte 5.
- (#210) La zona 2 se prepara pero no se puebla (el rival llega en otro pedido). Un guardado anterior a #210 (64 × 64,
  sin biomas ni alturas) se carga con su tamaño, como pradera llana.

- Visión circular sin bloqueo por terreno: simple y legible (spec 007, issue #23).
- La niebla se dibuja con frontera suave entre casillas y por debajo de edificios y unidades (issue #160).
