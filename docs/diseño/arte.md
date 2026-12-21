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
  España e Inglaterra conservan sus variantes al añadir el resto.
- Las otras seis civilizaciones también tienen centro urbano propio en las seis edades, con sus fases de obra,
  animación y máscara arquitectónica. Piedra y Bronce representan las culturas precursoras de `civilizaciones.md`:

  | Civilización | Piedra | Bronce | Hierro | Pólvora | Industrial | Moderna |
  |---|---|---|---|---|---|---|
  | Rus | Abrigo de troncos y pieles a dos aguas | Izba con vestíbulo | Salón del veche con torre de madera | Prikaz blanco con torre y cubierta bulbosa | Duma ocre con pórtico y cúpula verde | Administración de ladrillo con torre acristalada de escalera |
  | EE. UU. | Casa larga de corteza | Consejo de tierra sobre plataforma | Asamblea costera de tablas con porche | Cabildo colonial de ladrillo con frontón y linterna | Ayuntamiento de frontera con parapeto y balcón | Centro cívico con torre escalonada y vestíbulo de cristal |
  | Francia | Abrigo pétreo con toldo inclinado | Salón galo de barro y paja a cuatro aguas | Casa comunal con beffroi lateral | Hôtel de ville con dos pabellones de mansarda | Mairie de piedra con lucarnas y balcón de hierro | Casa cívica con galería de cristal abovedada |
  | China | Casa semienterrada Yangshao con entrada baja | Salón Shang sobre tierra apisonada | Sala Tang-Song con ménsulas, claristorio y doble alero curvo | Administración Ming con patio y puerta cubierta | Oficina de piedra con hastiales escalonados | Sede cívica horizontal acristalada con cubierta curva |
  | Japón | Casa Jōmon de paja con varas cruzadas | Salón Yayoi sobre pilotes y escalera | Salón shinden con veranda y paneles | Jinya de enlucido blanco con entrada a dos aguas | Casa cívica giyōfū Meiji con linterna y reloj | Ayuntamiento de hormigón escalonado con lamas y cubierta verde |
  | Mongolia | Abrigo cónico de pieles con cortavientos | Ger de fieltro con cinturón y toono | Orda de doble cubierta con vestíbulo | Casa del kanato con terraza almenada y pabellón | Sede de la autonomía blanca con frisos rojos y cubierta dorada | Sede porticada con cúpula azul de cristal |

- Los centros nuevos mantienen la huella lógica de 3×3 casillas, sin cambiar costes, población ni funciones.
  Hay 48 diseños en total; los alias históricos de civilización siguen resolviéndose mediante su civilización actual.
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
