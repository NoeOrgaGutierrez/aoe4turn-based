# Arte: estilo y catálogo

Todo el arte es propio y se hace con código (`art/codigo/`). El nuevo se **modela en 3D** y se fotografía a la hoja 2D del
juego (`art/codigo/3d/`); el que queda por rehacer es pixel art 2D. Cómo se hace y lo que se comprueba está en
`docs/ART.md`; aquí, lo que tiene que cumplir.

## Arte 3D por civilización y edad

Objetivo: que cada edificio y unidad se distinga por civilización y por edad, con un acabado cercano al de un clásico de
estrategia remasterizado, al tamaño actual (casilla de 64×32). Orden: una civilización entera, edad por edad, y luego la siguiente.

| Hecho | Edades |
|---|---|
| Casa de los ingleses | Choza de pieles y ramas · casa redonda celta · casa medieval de paja · casa Tudor · casa victoriana de ladrillo · casa moderna |
| Centro urbano de los ingleses | Campamento con gran tienda y colmillos de mamut · castro con casa redonda y empalizada · salón de piedra con torre almenada · lonja Tudor con torre del reloj · ayuntamiento victoriano · centro cívico |
| Resto de edificios de los ingleses: cuartel, arquería, establo, taller, monasterio, fábrica, aeródromo, campamentos, molino, granja, torre, muralla, puerta y cinco monumentos | Todas en las que existen |
| Unidades de las ocho civilizaciones: aldeano con todos sus oficios y cargas, explorador, infantería, tiradores, caballería, pólvora, artillería, tanque, caza y sus tropas únicas | Todas en las que existen |
| Retratos de todas las tropas, por civilización y edad | Todas en las que existen |
| Todos los edificios de los franceses: tienda de caballete · granja gala · casa solariega medieval · palacete renacentista de pizarra azul · casa de mansarda · vivienda sobre pilares | Todas |
| Todos los edificios de los alemanes: choza abovedada · casa larga germánica · casa de entramado · casa gremial de hastial escalonado · casa de vecinos de ladrillo · cubos blancos de los años veinte | Todas |
| Todos los edificios de los rus: choza de huesos de mamut · casa de troncos semienterrada · isba · casa de mercader de ladrillo · casa señorial turquesa · bloque de paneles | Todas |
| Todos los edificios de los chinos: cabaña de barro del Yangshao · casa de tierra apisonada · casa Song de columnas rojas · patio Ming de teja dorada · casa de vecinos de ladrillo gris · torre de viviendas | Todas |
| Todos los edificios de los japoneses: casa de foso Jomon · casa elevada Yamato · casa señorial de madera y papel · casa de mercader de Edo · casa Meiji · vivienda moderna | Todas |
| Todos los edificios de los mongoles: tiendas de pieles · yurta de fieltro pardo · yurta imperial · yurta sobre tarima con pabellón · casa encalada de recinto · casa con yurta en el patio | Todas |
| Todos los edificios de los otomanos: casas cúbicas de adobe · casa hitita · casa selyúcida de cúpula · casa de voladizos · mansión de madera junto al agua · bloque de viviendas | Todas |
| Edificios únicos: cabaña de caza de los rus, ovoo de los mongoles y escuela militar de los otomanos | Todas |
| Mercado de las ocho civilizaciones: lonja con toldo, tres puestos y un carro (furgoneta en la edad 6) | 2 a 6 |
| Templo: ermita · iglesia · colegiata gótica (ingleses, franceses y alemanes), iglesia de troncos y de cúpulas (rus), pagoda, santuario con torii, templo de yurtas y mezquita; enfermería de ladrillo con tienda blanca; hospital con helipuerto y ambulancia. Todos con huerto de hierbas y una cruz del color del jugador | 2 a 6 |
| Curandero con zurrón y manojo de hierbas, monje con hábito y vara (cruz, aro de anillas, media luna o crines), médico de bata blanca y sanitario de casco blanco, con maletín | 2 · 3 y 4 · 5 · 6 |
| Puesto comercial neutral: gran tienda de lona a rayas con puestos y pozo | Un solo dibujo |
| Comerciante: a pie con una mula cargada y la ropa de los aldeanos de su civilización; camión en la edad 6 | 2 a 6 |
| Mapa: suelos, agua, árboles, bayas, minas, hierro, alijo, ruinas, ciervo, bisonte y montañas | Todas |

- Luz cálida desde arriba a la izquierda y sombra suave en el suelo, sin salirse de la huella.
- Cada edificio tiene cuatro fases de obra y tres de daño (tocado, ardiendo y ruinas), que salen del mismo modelo. El fuego y el
  humo son animados y los pone el juego en los puntos que marca la hoja. Cuándo se ve cada uno está en `combate.md`.
- Un estilo por civilización y edad (muros, cubiertas, puertas, ventanas) y una planta por edificio y edad.
- La muralla se dibuja por tramos que encajan en recto, en esquina y en diagonal, y la puerta sigue la dirección del muro.
- Cada tropa dispara lo que corresponde a su arma: piedra, flecha, bala con fogonazo, obús, misil, la lluvia de cohetes del nido de abejas
  o el gran bolaño de la bombarda.
- Cada civilización se viste a su manera: cascos y armaduras (láminas en Asia, malla y placas en Europa), sombreros de paja, turbantes,
  gorros de piel o cascos de pico; los vehículos modernos cambian de pintura.
- Los pendones y banderas del color del jugador son adorno; el bando se reconoce por puertas, contraventanas, toldos y remates.
- La granja enseña cómo va su cultivo (recién sembrado, creciendo, listo, agotado) y las aspas del molino giran.
- Lo que una civilización aún no tiene en 3D usa el dibujo común de su edad. Un modelo propio nunca se anima con el humo de otro.
- El panel de selección, los botones de órdenes y el aviso de producción enseñan el modelo 3D de la tropa o el edificio, con la
  civilización, la edad y el color de su dueño. Lo que aún no se puede hacer por edad se ve como será al llegar a ella.

## Escala

La medida de todo es una persona a pie: 37 píxeles, 0,95 casillas (Noe, 29 dic 2026: las murallas eran casi igual de altas que una tropa).

| Qué | Alto en la hoja, en personas |
|---|---|
| Muralla | 1,8 a 2,1 |
| Puerta de muralla | 2,2 a 2,5; por el paso cabe un jinete |
| Torre | 3 a 4,4: siempre asoma por encima de la muralla |
| Casa | 1,2 a 2,9 |
| Edificios de 3×3 | Más altos que la casa de su civilización y edad, salvo bloques de viviendas |
| Puerta de un edificio | Dos tercios: algo pequeña, como en cualquier juego de estrategia, para que quepa el edificio |
| Tanque, lanzacohetes, todoterreno y camión | Un soldado llega a la torreta o al techo de la cabina |

- La huella en casillas no cambia: los edificios crecen solo a lo alto. Los factores están en `art/codigo/3d/escalas.gd`.
- Caballos, ovejas, muñecos y coches que adornan un edificio van al tamaño de las unidades del mapa, o cerca.
- Una tropa tapada por un muro o un edificio se ve como silueta; cuenta la altura del modelo que se dibuja.

## Reglas

- Estilo del pixel art 2D: el de `art/reference/estilo-isometrico.png` (y el explorador). Contorno oscuro de 1 píxel, rampas
  de 3-5 tonos por material, luz arriba a la izquierda, casilla de 64×32, personas de proporciones normales.
- Cada dibujo sale de un script y pasa su validación; nada de PNG a mano ni de recursos de otros juegos. Se
  versionan las imágenes generadas, así el juego y el CI no necesitan las herramientas.
- Color de jugador en zonas concretas (ropa en unidades; puertas, paneles, vigas y remates en edificios, **sin banderas
  ni estandartes** como marca de propiedad, #273; variantes por civilización y era en `civilizaciones.md`) con máscara, sin duplicar imágenes por jugador;
  se ve claro en unidades y edificios.
- Las hojas resuelven variantes en cascada: `<clave>_<civ>_age<N>` → `<clave>_<civ>` → `<clave>_age<N>` → `<clave>`.
  La edad buscada es la mayor disponible no superior a la edad del dueño; la animación añade `_anim` después de la
  variante. La máscara sigue vinculada a cada hoja, incluido el prototipo de edificio de la parte 1 de #273.
- Terreno: ocho suelos continuos (`ground/hierba|tierra|arena|nieve|bosque|roca|lecho|agua`) que se funden entre sí sin
  que se vea la cuadrícula ni la repetición. Cómo se mezclan está en `mapa.md`.
- Lo que hay en el mapa se dibuja pensando en verlo entero en un portátil modesto. Los recursos y las montañas se quedan
  dibujados (`DepthLayer`) y solo se rehace la fila de lo que cambia; todos salen de una sola textura (`PropAtlas`). Nada que
  dependa del número de recursos se repite en cada fotograma.
- Seis árboles por bioma, con sombra propia. Bajo minas y edificios, tierra pisada.
- Recursos con etapas según lo que les queda (umbrales en `data/visual_states.json`); agotados: tocón, mina vacía,
  arbusto vacío.
- Edificios que ocupan exactamente su huella, con fases de obra propias que anticipan el edificio terminado y una
  obra avanzada sin piezas en el aire.
- Orden de dibujo por profundidad: lo que está más abajo en pantalla tapa a lo de detrás. Las unidades tapadas por
  un edificio se ven como silueta con contorno del color del jugador (issue #160), que no rodea la sombra.
- Iconos y retratos del menú son el mismo dibujo que el del mapa. El aldeano es la misma persona en todos los
  fotogramas y se distingue del explorador a primera vista.

## Decisiones

- El arte con IA de imágenes y Blender se abandonó (14 dic 2026): ahora lo dibuja Claude con código.
- El pixel art 2D deja paso a modelos 3D hechos con código, sin doble resolución (Noe, 26 dic 2026).
