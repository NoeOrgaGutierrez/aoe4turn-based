# Arte: estilo y catálogo

Todo el arte es propio y se dibuja con código (`art/codigo/`), en pixel art isométrico. Cómo se hace, la librería
y lo que se comprueba están en `docs/ART.md`; aquí, lo que tiene que cumplir.

## Reglas

- Estilo único: el de `art/reference/estilo-isometrico.png` (y el explorador). Contorno oscuro de 1 píxel, rampas
  de 3-5 tonos por material, luz arriba a la izquierda, casilla de 64×32, personas de proporciones normales.
- Cada dibujo sale de un script y pasa su validación; nada de PNG a mano ni de recursos de otros juegos. Se
  versionan las imágenes generadas, así el juego y el CI no necesitan las herramientas.
- Color de jugador en zonas concretas (ropa en unidades; puertas, paneles, vigas y remates en edificios, **sin banderas
  ni estandartes** como marca de propiedad, #273; variantes por civilización y era en `civilizaciones.md`) con máscara, sin duplicar imágenes por jugador;
  se ve claro en unidades y edificios.
- Las hojas resuelven variantes en cascada: `<clave>_<civ>_age<N>` → `<clave>_<civ>` → `<clave>_age<N>` → `<clave>`.
  La edad buscada es la mayor disponible no superior a la edad del dueño; la animación añade `_anim` después de la
  variante. La máscara sigue vinculada a cada hoja, incluido el prototipo de edificio de la parte 1 de #273.
- Centro urbano español: abrigo de piedra y pieles en Piedra, salón de adobe y paja en Bronce,
  casa fuerte con torre en Hierro, ayuntamiento porticado en Pólvora, ayuntamiento de ladrillo con reloj
  en Industrial y sede municipal de cubierta plana en Moderna. Las dos primeras representan culturas peninsulares
  anteriores a España.
- Centro urbano inglés: salón comunal británico de troncos y pieles en Piedra, casa redonda de barro
  con cubierta de paja y porche en Bronce, salón medieval de piedra con contrafuertes en Hierro,
  casa gremial Tudor de entramado y dos hastiales en Pólvora, ayuntamiento victoriano de ladrillo
  con torre de reloj en Industrial y sede de ladrillo con cámara acristalada y cubierta de cobre en
  Moderna. Las dos primeras representan culturas británicas anteriores a Inglaterra, no un reino inglés
  prehistórico. Cada variante conserva su silueta durante la obra, con cimientos, muros y estructura de cubierta.
  Las demás civilizaciones conservan sus modelos comunes.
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

- El arte con IA de imágenes y Blender se abandonó (14 dic 2026): ahora lo dibuja el agente con código.
