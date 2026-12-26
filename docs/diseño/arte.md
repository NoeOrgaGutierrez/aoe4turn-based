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

- Luz cálida desde arriba a la izquierda y sombra suave en el suelo, sin salirse de la huella.
- Cada modelo tiene sus cuatro fases de obra y, si hay fuego dentro, humo animado.
- Lo que una civilización aún no tiene en 3D usa el dibujo común de su edad. Un modelo propio nunca se anima con el humo de otro.
- El panel de selección enseña el modelo del edificio como retrato, con el color de su dueño.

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
- Terreno: hierba con variaciones sin repetición evidente, tierra y agua con orilla, transiciones suaves.
- Suelo de biomas (parte 2 de #210, hecho): `terrain/sand_0..1`, `snow_0..1`, `leaf_0..1` y los bordes `fringe_sand|snow|leaf`
  (15 losas según los lados que tocan; la validación acepta que cubran solo parte del rombo, pero nunca que se salgan).
- Biomas (#210): suelo propio de pradera, bosque, desierto y nevado (varias variaciones cada uno, sin repetir
  evidente) con transiciones entre ellos. Árboles con variante por bioma. Los cimientos
  de los edificios adaptan su base a cada suelo (parte 6, hecho: `terrain/foundation_meadow|desert|snow|forest`, `art/codigo/terreno/cimientos.gd`). Todo con scripts en `art/codigo/terreno/` y `art/codigo/recursos/`.
- Recursos con etapas según lo que les queda (umbrales en `data/visual_states.json`); agotados: tocón, mina vacía,
  arbusto vacío.
- Edificios que ocupan exactamente su huella, con fases de obra propias que anticipan el edificio terminado y una
  obra avanzada sin piezas en el aire.
- Orden de dibujo por profundidad: lo que está más abajo en pantalla tapa a lo de detrás. Las unidades tapadas por
  un edificio se ven como silueta con contorno del color del jugador (issue #160).
- Iconos y retratos del menú son el mismo dibujo que el del mapa. El aldeano es la misma persona en todos los
  fotogramas y se distingue del explorador a primera vista.

## Decisiones

- El arte con IA de imágenes y Blender se abandonó (14 dic 2026): ahora lo dibuja Claude con código.
- El pixel art 2D deja paso a modelos 3D hechos con código, sin doble resolución (Noe, 26 dic 2026).
