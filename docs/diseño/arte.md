# Arte: estilo y catálogo

Todo el arte es propio y se dibuja con código (`art/codigo/`), en pixel art isométrico. Cómo se hace, la librería
y lo que se comprueba están en `docs/ART.md`; aquí, lo que tiene que cumplir.

## Reglas

- Estilo único: el de `art/reference/estilo-isometrico.png` (y el explorador). Contorno oscuro de 1 píxel, rampas
  de 3-5 tonos por material, luz arriba a la izquierda, casilla de 64×32, personas de proporciones normales.
- Cada dibujo sale de un script y pasa su validación; nada de PNG a mano ni de recursos de otros juegos. Se
  versionan las imágenes generadas, así el juego y el CI no necesitan las herramientas.
- Color de jugador en zonas concretas (ropa, tejados, banderas) con máscara, sin duplicar imágenes por jugador;
  se ve claro en unidades y edificios.
- Terreno: hierba con variaciones sin repetición evidente, tierra y agua con orilla, transiciones suaves.
- Suelo de biomas (parte 2 de #210, hecho): `terrain/sand_0..1`, `snow_0..1`, `leaf_0..1` y los bordes `fringe_sand|snow|leaf`
  (15 losas según los lados que tocan; la validación acepta que cubran solo parte del rombo, pero nunca que se salgan).
- Paredes del relieve (parte 3 de #210, hecho): `terrain/pared_grass|sand|snow|leaf` (un asset cada una, `art/codigo/terreno/pared_*.gd`
  sobre `art/codigo/lib/pared.gd`): 15 losas de 64×32 por terreno que cubren la banda de 16 px bajo las dos aristas inferiores de una
  casilla elevada. Fotograma `tipo_SW * 4 + tipo_SE - 1`, con tipo 0 nada, 1 ladera (suelo inclinado del terreno), 2 acantilado
  (parte alta, con labio de suelo) y 3 base del acantilado (contorno oscuro). Un desnivel de 2 pone una losa de tipo 2 y otra
  de tipo 3 debajo. Sillares de roca de 8 px y texturas periódicas a lo largo de la cara (enlazan con la casilla vecina); cara
  izquierda a la luz, derecha en sombra. La validación comprueba la banda y un test la cruza con `ReliefShape`.
- Biomas y relieve (#210): suelo propio de pradera, bosque, desierto y nevado (varias variaciones cada uno, sin repetir
  evidente) con transiciones entre ellos; losas de ladera y paredes de acantilado con material de roca por bioma,
  que casan con la casilla de 64×32 sin huecos; altura de 16 px por nivel. Árboles con variante por bioma. Los cimientos
  de los edificios adaptan su base a cada suelo. Todo con scripts en `art/codigo/terreno/` y `art/codigo/recursos/`.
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
- Rampas del relieve (#210): `terrain/rampa_{grass,sand,snow,leaf}` (`art/codigo/lib/rampa.gd`), 4 fotogramas de 64×64 por terreno (uno por sentido de subida); la textura es la de la losa llana remuestreada sobre un plano que sube 16 px.
