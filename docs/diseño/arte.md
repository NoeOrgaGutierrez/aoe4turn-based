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
  Estos edificios son ahora los volúmenes principales de conjuntos urbanos, no edificios aislados.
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
- Los 48 centros son **recintos compuestos**: edificio principal, dependencia separada, pabellón o cobertizo
  auxiliar y patio/plaza accesible visualmente. Todo pertenece al mismo centro urbano, sin nuevos edificios lógicos.
  Se recompone la escala y posición de la arquitectura; no basta con pegar objetos al edificio anterior.
  Las plantas cambian por cultura y época: patios en L, diagonales, laterales, longitudinales y abiertos.
  Las construcciones permanecen dentro de las 3×3 casillas; los elementos decorativos no alteran rutas ni producción.
  El patio y las entradas no quedan ocultos por los volúmenes auxiliares; no se rellena toda la parcela de tejados.
  Los dibujos no llevan suelo de parcela; la huella se delimita mediante el suelo del mapa adaptado al bioma.

  | Cultura | Dependencias y vida del recinto a través de las edades |
  |---|---|
  | España | Secaderos y hogar → granero de paja → lonja y plaza → arcadas y fuente → archivo de teja → pabellón acristalado, pérgola y jardín |
  | Inglaterra | Secadero y refugio → choza redonda → mercado cubierto → dependencia Tudor → archivo de ladrillo y verja → ala municipal y galería acristalada |
  | Rus | Almacén de troncos → granero elevado → torre separada y reunión del veche → guardia enlucida → archivo con cobre → servicios de ladrillo y cristal |
  | EE. UU. | Cobertizo de corteza → granero y reunión comunal → salón de tablas → archivo colonial → porche y mercado de frontera → servicios acristalados, marquesina y plaza |
  | Francia | Refugios de piel → cobertizo de paja → lonja/mercado → arcada y galería → pabellón de mansarda y fuente → invernadero y espacio cívico |
  | China | Granero y hogar → almacén de tierra → pabellones de alero y galería roja → alas y entrada cubierta del patio → oficina-tienda → pabellón acristalado, galería y agua |
  | Japón | Almacén elevado → palafito → pabellón abierto y estanque → puerta del recinto administrativo → archivo y pabellón Meiji → lamas, estanque y jardín |
  | Mongolia | Abrigo auxiliar y secadero → ger y corral → ger de servicio y recinto de asamblea → dependencias de tierra → pabellones de autonomía → pabellones azules y plaza de reunión |

  Cimientos, muros y estructuras de cubierta anticipan todos los volúmenes; la decoración acabada aparece al terminar.
  El color del dueño sigue en puertas/paneles, nunca banderas. Hogares, agua y luces aportan actividad visible
  también cuando la arquitectura principal no tiene chimenea.
- Casa de los cazadores peninsulares (Piedra): abrigo circular de piedra y piel, con hogar y secadero dentro de
  su huella de 2×2. Incluye solar, muro bajo, armazón y construcción terminada, además del fuego animado.
- Casa peninsular de Bronce: vivienda rectangular de adobe y cubierta de paja, con hogar y tinajas; conserva
  la huella de 2×2 y fases de cimiento, muros, estructura y edificio terminado.
- Casa peninsular de Hierro: vivienda medieval de cal y piedra con tejado de teja, cobertizo y chimenea
  animada, en la misma huella y con cuatro fases de construcción.
- Casa española de Pólvora: vivienda de cal con galería porticada, contraventanas y chimenea animada, en la
  misma huella y con cuatro fases.
- Casa española industrial: vivienda de ladrillo, balcón de hierro y taller anejo, con chimenea animada
  y cuatro fases.
- Casa española moderna: vivienda de azotea con panel solar, pérgola y jardinera, con indicador luminoso
  animado y cuatro fases.
- Casa británica de Piedra: refugio alargado de troncos y cubierta de pieles con hogar animado y secadero,
  sin suelo incorporado y con cuatro fases.
- Casa britana de Bronce: vivienda redonda de barro y paja con entrada cubierta, hogar y pequeño cercado,
  con cuatro fases y fuego animado.
- Casa inglesa de Hierro: vivienda medieval de entramado con paja, chimenea y cobertizo lateral. Tiene cuatro
  fases y humo animado.
- Casa inglesa Tudor: vivienda con piso volado y tienda cubierta junto a ella, tejado de teja, chimenea
  animada y cuatro fases.
- Casa victoriana: vivienda de ladrillo con mirador, tejado de pizarra y anexo de servicio, con cuatro fases
  y humo animado.
- Casa británica moderna: vivienda de ladrillo con panel solar, invernadero acristalado y jardinera,
  con cuatro fases e indicador luminoso animado.
- Casa de los cazadores del bosque oriental: refugio de troncos y piel con leñera y hogar animado,
  con cuatro fases.
- Casa de las tribus eslavas: vivienda de troncos con cubierta de paja, granero elevado y hogar animado.
  Tiene cuatro fases.
- Izba de la Rus medieval: vivienda de troncos y cubierta de tablas con pórtico, cobertizo y chimenea
  animada. Tiene cuatro fases.
- Casa de Moscovia: vivienda de troncos, tejado de teja, galería y taller cubierto, con chimenea animada
  y cuatro fases.
- Casa rusa industrial: vivienda de madera y tejado de chapa con pórtico, baño de troncos y chimenea
  animada; tiene cuatro fases.
- Casa rusa moderna: bloque de paneles con balcones acristalados, pabellón de patio y jardinera;
  tiene cuatro fases e indicador luminoso animado.
- Casa de los pueblos de los bosques orientales de Norteamérica (Piedra): vivienda alargada de corteza
  con secadero y hogar animado, en cuatro fases. Se usa provisionalmente para las edades posteriores
  de EE. UU.; Francia, China, Japón y Mongolia conservan la casa genérica.
- Terreno: hierba con variaciones sin repetición evidente, tierra y agua con orilla, transiciones suaves.
- Suelo de biomas (parte 2 de #210, hecho): `terrain/sand_0..1`, `snow_0..1`, `leaf_0..1` y los bordes `fringe_sand|snow|leaf`
  (15 losas según los lados que tocan; la validación acepta que cubran solo parte del rombo, pero nunca que se salgan).
- Biomas (#210): suelo propio de pradera, bosque, desierto y nevado (varias variaciones cada uno, sin repetir
  evidente) con transiciones entre ellos. Árboles con variante por bioma. La huella de cada edificio se distingue
  con suelo pisado del bioma: tierra marrón en pradera, tierra oscura en bosque, arena en desierto y nieve
  compactada en terreno nevado. Las granjas conservan sus bancales.
  Los recursos se generan con scripts en `art/codigo/terreno/` y `art/codigo/recursos/`.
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
