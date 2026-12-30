# Arte del juego

Todo el arte es propio, sin recursos de otros juegos (constitución, principio I). Los PNG viven en `assets/art/` y se
versionan; `assets/art/catalog.json` los describe.

El arte nuevo lo hace Claude con código Godot, **modelado en 3D** y fotografiado con luces y sombras a la hoja 2D del juego
(decisión de Noe, 26 dic 2026). Cada modelo es un script: cambiarlo es cambiar el código y volver a hacer la foto. Se va
rehaciendo todo así, civilización por civilización y edad por edad; lo que aún no se ha rehecho es pixel art 2D dibujado
con `art/codigo/lib/` y sigue valiendo (sus reglas están más abajo).

## Modelos 3D (`art/codigo/3d/`)

| Archivo | Para qué |
|---|---|
| `escalas.gd` | Proporciones de edificios y vehículos respecto a una persona |
| `taller.gd` | Piezas (bloques, vigas, cilindros, sillares, tejas una a una, paja...), materiales y fases de obra |
| `piezas.gd` | Partes de edificio que se repiten: entramado, ventanas, puertas, barriles, hogueras, huertos, coches |
| `estilo.gd` | Cómo construye cada civilización en cada edad (muros, cubiertas, huecos) y piezas grandes: naves, torres, chozas, puestos, dianas |
| `efectos/fuego.gd` | Fuego y humo animados |
| `comprimir.py` | Deja las hojas en 256 colores: pesan un tercio y se ven igual |
| `generar.gd` | Cámara, luces y sombras; escribe la hoja, la máscara y el catálogo |
| `terreno/suelos.gd` | Suelos del mapa, que se repiten cada 8 casillas sin costuras |
| `recursos/*.gd` | Árboles, yacimientos, caza y montañas |
| `maquinas.gd` | Coches, camiones, grúas y máquinas de las últimas edades |
| `efectos/aspas.gd` | Aspas del molino, que giran |
| `generar_unidades.gd` | Hojas de unidad: todas las direcciones y fotogramas en una sola foto |
| `reposo.gd` | Poses de las unidades paradas: respiración y gestos |
| `figura.gd`, `montura.gd`, `artilleria.gd` | Persona articulada (traje, armas, posturas), caballos y máquinas de guerra |
| `generar_retratos.gd` | Retratos: todas las tropas de una civilización en una foto, recortadas |
| `ropa.gd` | Colores y trajes que comparten varias civilizaciones |
| `tropa.gd`, `unidades/*.gd` | Animaciones de cada tropa y lista de tropas de cada civilización, con su traje por edad |
| `edificios/*.gd` | Un archivo por edificio y civilización, con sus seis edades. Guía: `casa_inglaterra.gd` |

```bash
G="xvfb-run -a godot --path . --rendering-driver opengl3 --script art/codigo/3d/generar.gd --"   # con pantalla, sin xvfb-run
$G casa_inglaterra age4 --vista           # solo la foto, ampliada y en azul, en .arte/ (unos 5 s)
$G casa_inglaterra age4 --vista --fases   # las cuatro fases de obra (con --dano, los tres daños)
$G casa_inglaterra                        # hojas definitivas en assets/art/ y catálogo
```

- **Medidas**: una casilla mide 1×1 (X hacia abajo a la derecha, Z hacia abajo a la izquierda, Y arriba) y el modelo va
  centrado en su huella. Se fotografía a cuatro veces el tamaño y se reduce al del juego: no hay doble resolución.
- **`hojas()`** da las claves (`building/<edificio>_<civ>_age<N>`) con su `tamano` y `ancla`, iguales para todas las de un
  mismo edificio; **`construir(T, clave, t)`** levanta el modelo con las piezas del taller (`t`, de 0 a 1, es el momento del ciclo en los efectos).
- **Fases**: un solo modelo vale para las cuatro. Antes de cada grupo de piezas, `T.parte("cimiento" | "muro" | "varas" |
  "armazon" | "techo" | "detalle" | "obra")` dice cuándo aparece; los muros a medio hacer se cortan solos y se ven huecos.
- **Recursos**: `"etapas": true` hace que los cuatro fotogramas sean `T.etapa` 0-3 (entero, a medias, casi agotado, agotado), y
  `"sombra_libre": true` deja caer la sombra fuera de la casilla. `T.lamina` hace hojas y briznas sueltas; `T.penasco`, rocas.
- **Suelos**: `"suelo": true` guarda una foto opaca. Todo se coloca con `_copias()` y se ondula con `_onda()` para que se repita.
- **Edificio de cualquier civilización**: `Estilo.hojas("barracks")` da sus claves y `Estilo.new(T, clave)` elige el estilo; `E.nave`,
  `E.torre`, `E.puerta` o `E.ventana` salen ya con los materiales de esa civilización y edad.
- **Daño**: la hoja `<clave>_dano` se genera sola a partir de `parte()`: la cubierta se agujerea, el armazón asoma y en ruinas solo
  queda el pie de los muros con escombros de los mismos materiales. Lo que no debe romperse va en `cimiento`.
- **Murallas**: `"tramos": 10` genera la hoja `<clave>_tramos` con cada pieza suelta (poste y brazos); el juego monta con ellas
  rectas, esquinas y diagonales (`VisualState.barrier_pieces`).
- **Granja**: el suelo y el cultivo van en dos hojas; `<clave>_cultivo` tiene cuatro momentos (sembrado, creciendo, listo, agotado).
- **Piezas que giran**: `T.giros` marca el eje de las aspas y el juego dibuja ahí `effect/aspas_<civ>_age<N>`.
- **Escala**: `escalas.gd` dice cuánto se estira a lo alto cada edificio al fotografiarlo y cuánto crecen los vehículos. Lo que se
  compara con una persona (un caballo, un coche) va entre `T.tamano(punto, k)` y `T.tamano()`: sale `k` veces mayor y sin estirar.
- **Otra civilización**: su estilo por edad va en `ESTILOS` de `estilo.gd` y con eso ya salen cuartel, molino, granja, etc. Aparte
  se escriben `casa_<civ>.gd`, `centro_<civ>.gd`, `monumentos_<civ>.gd` y, si quiere torre propia, `_torre_<civ>_<edad>` en
  `defensas.gd`. Claves útiles del estilo: `forma` de la cubierta ("dos", "cuatro", "mansarda", "curva", "irimoya", "ger" de
  yurta, "azotea", "cupulas"), `choza` ("cono", "caballete", "cupula", "cubo"), `vano` (ventanas y puertas), `noble` (cubierta de
  torres) y `escalon` (hastial escalonado).
- **Edificios de una sola civilización** (cabaña de caza, ovoo, escuela militar): `edificios/unicos.gd`, uno por función.
- **Unidades**: `generar_unidades.gd -- inglaterra "espadachin@walk" --vista` (sin `--vista`, hoja definitiva). Si una civilización
  no tiene hoja propia de una tropa, el juego usa la común.
- **Reposo** (`idle`): 8 poses, las mismas para todas las unidades (`reposo.gd`): 0-3 llenan el pecho, 4-5 son un gesto a un lado y 6-7 al
  otro. El catálogo lleva `"rest": "poses"` y el juego las encadena con `rest_sequence`. Lo que vuela lleva `"rest": "orbit"`: cada columna
  vira un octavo de la fila siguiente, así que la hoja entera es una vuelta de 64 rumbos y el juego mueve la unidad en círculo.
- **Retratos**: `generar_retratos.gd -- china` (con `--vista`, solo la foto; con `/dragoon_`, solo esa tropa y mucha menos memoria). Cada tropa sale en `ui/portrait_<tropa>_<civ>_age<N>`.
- **Tropa nueva**: una línea en `TROPAS` de `unidades/<civ>.gd` con su traje; cascos, escudos y armas, en `figura.gd`. Mira que el arma
  no toque el borde de la celda (`Tropa.hojas` da el tamaño según el arma).
- **Humo**: `P.humo(punto)` marca una chimenea; el juego dibuja ahí `effect/humo_claro`.
- **Peso**: `project.godot` importa las imágenes sin rellenar de color lo transparente (`fix_alpha_border`): la descarga web
  ocupa la mitad y se ve igual. GitHub no admite archivos de más de 100 MB: el juego web se publica en trozos
  (`scripts/partir_web.py`), así que ese límite ya no frena el arte, pero cada MB alarga la descarga.
- **Al terminar**: `python3 art/codigo/3d/comprimir.py assets/art/building/<hojas>.png`.
- **Color de jugador**: material `equipo`. Sale gris claro y el juego lo tiñe con la máscara.
- **Nada fuera de la huella**: ni piezas ni sombra en el suelo (se desvanece antes del borde).
- El panel de selección enseña el propio modelo como retrato: no hace falta dibujar uno aparte.
- Llevan `"render": "3d"` en el catálogo, y por eso los tests les permiten bordes y sombras suaves.
- **Bucle**: el de siempre (mira, critícate, corrige; 3 rondas como mínimo, 2 en un retoque), también en obra y dentro del
  juego con `tools/jugar` (`civilizacion inglaterra`, `edad 4`, `crear_edificio house 20 26`; con un número más, en obra). Para el mapa: `JUGAR_SEMILLA=7
  JUGAR_MAPA=rios`, `ver_mapa`, `centrar_suelo agua`, `zoom 0.5`.
- Cada edad y civilización se distingue por la **silueta y los materiales** de su arquitectura histórica, no por el color.

Lo que sigue explica cómo se pide el arte y las reglas del pixel art 2D, para retocar lo que aún no es 3D. Los apartados de
calidad, bucle de arte y qué comprobar a ojo valen para los dos.

## Desde un issue

1. Abre el issue con la etiqueta `area:arte` y pídelo como cualquier otro pedido (`docs/WORKFLOW.md`). Para un retoque, comenta `@claude ...` en el
   issue.
2. Claude escribe el script, dibuja, valida, mira el resultado ampliado, se critica y corrige hasta que no encuentra nada
   que mejorar. Todo ocurre en un solo runner, en su misma sesión: dibujar tarda segundos, así que repartirlo no ahorra nada.
3. Te avisa cuando está terminado. El PR cuenta qué vio y qué corrigió en cada ronda.
4. Con cada push que cambia hojas de `assets/art/`, *Arte · fotos* (`arte-fotos.yml`) pone en el panel del issue, debajo
   del resumen del PR, las fotos de todos los dibujos del PR (🆕 marca los del último push): la hoja ampliada con el
   color de equipo puesto (la vista en el mapa junto a una casa y un aldeano no se publica) (`art/codigo/vistas.gd`). Las imágenes se guardan en la rama `fotos-arte`, que no es parte del
   juego. Míralas ahí o pruébalo en el navegador, y escribe `/aprobar`.

## Estilo del pixel art 2D

La referencia es `art/reference/estilo-isometrico.png`. Solo guía el estilo: no se copian sus diseños.

- Pixel art a tamaño de juego, sin escalar ni suavizar: cada píxel es opaco o transparente.
- Casilla de 64×32 vista en isométrico.
- Contorno oscuro de 1 píxel por fuera y línea de sombra entre piezas. El lienzo los pone solo.
- De 3 a 5 tonos por material, con luz arriba a la izquierda: la cara izquierda clara, la derecha en sombra.
- Personas de proporciones normales, de unos 40 píxeles de alto. Como mucho, 48 colores entre todas sus animaciones.
- Edificios con textura y vida: sillares, tejas o paja, vigas, alero en sombra, chimenea, barriles, matas.
- Una zona clara con el color del jugador (capa, jubón, estandarte).

## Criterio de calidad

El código Godot debe producir modelos que parezcan diseñados, no piezas geométricas ensambladas sin intención.
Una buena silueta vale más que muchas formas pequeñas: el modelo debe identificarse a tamaño de juego, en las ocho
direcciones y junto a una casa y un aldeano.

- Unidades: cabeza, tronco, cintura, hombros, brazos y piernas con proporciones humanas normales; una pose legible;
  equipo y armas distinguibles; manos que sujetan los objetos; ropa y armadura con volumen y pliegues.
- Edificios: volumen principal, tejado o cubierta reconocible, soporte, paredes con profundidad, entradas, detalles
  culturales y de uso, y fases que compartan una misma base.
- Luz y materiales: cada material tiene una gama de 3-5 tonos; la luz conserva siempre el mismo lado; contorno de
  1 píxel, sin halos, píxeles sueltos ni zonas semitransparentes.
- Animación: cada ciclo vuelve al primer fotograma sin saltos; pies y manos siguen articulaciones; no hay miembros
  que atraviesen el cuerpo ni objetos que cambien de grosor por caer entre píxeles.
- Variantes: el arte nuevo diferencia civilización y época por silueta y piezas visibles, no solo por nombres o color.

Para cada asset nuevo haz al menos 3 rondas de crítica visual; para un retoque, 2. En cada ronda corrige primero
proporciones y silueta, después anatomía y construcción, y al final textura y contraste.

## La librería 2D (`art/codigo/`)

| Archivo | Para qué |
|---|---|
| `lib/lienzo.gd` | Volúmenes (`capsula`, `elipsoide`, `caja`, `cara`, `torno`), `marca` de un píxel, materiales, luz y contorno |
| `lib/texturas.gd` | Sillería, tejas, tablas y moteado para los materiales |
| `lib/unidad.gd` | Esqueleto, 8 direcciones y ciclos de `andar` y `reposo` para personas |
| `lib/hoja.gd` | Escribe la hoja, la máscara y el catálogo |
| `lib/validacion.gd` | Comprobaciones automáticas |
| `lib/vista.gd` | Vistas ampliadas en `.arte/` |
| `ejemplos/caminante.gd` | Guía de unidad: cópiala para empezar |
| `ejemplos/cabana.gd` | Guía de edificio |

Los assets van en `art/codigo/unidades/`, `edificios/`, `recursos/`, `terreno/` o `interfaz/`, uno por archivo. Con crear el
archivo basta: los comandos lo encuentran por su nombre.

```bash
godot --headless --script art/codigo/generar.gd -- scout        # dibuja y deja las vistas en .arte/
godot --headless --script art/codigo/validar.gd -- scout        # comprueba
godot --headless --script art/codigo/generar.gd -- --ejemplos   # vistas de los ejemplos
godot --headless --script art/codigo/validar.gd                 # todo, como en la CI
```

Cómo se describe un asset:

- `hojas()` devuelve `{"categoria/nombre": {fotogramas, fps, bucle, ...}}`. Las unidades miden 64×72 con 8 direcciones; para
  otra cosa, añade `direcciones`, `tamano` y `ancla` (mira `cabana.gd`).
- `piezas` dice cuántos píxeles debe tener como mínimo cada grupo en la dirección en que mejor se ve. Pon ahí lo que define
  al personaje (cara, capucha, mochila): si una pieza desaparece en algún fotograma, la generación falla.
- `fotograma(clave, direccion, indice)` devuelve el `Lienzo`. En una unidad, usa siempre `diestra`, `frente` y las
  articulaciones del esqueleto, nunca coordenadas de pantalla: así vale para las 8 direcciones.
- Animaciones nuevas: añade el ciclo al esqueleto en `unidad.gd` para que sirva a las demás unidades.
- Si a la librería le falta algo, amplíala en vez de apañarlo en un asset.

## Bucle de arte

Es obligatorio, también para un retoque. No basta con pasar la validación.

1. **Genera** y **valida**.
2. **Mira** con Read todas las vistas: la hoja ampliada y la de `_en_el_mapa`, donde sale junto a una casa y un aldeano.
   Compáralas con la referencia y con lo que pide el issue.
3. **Critícate** como si lo hubiera dibujado otro, con la lista de abajo. Apunta en `.arte/revision.md`:

   ```
   ## Ronda 1
   - Mal: de perfil, el palo tapa la cara (direcciones 5 y 6). → Adelantar la mano del palo.
   - Mejorable: la túnica casi no se ve bajo la capa. → Alargar el faldón 1,5 píxeles.
   ```

4. **Corrige** el script y vuelve al paso 1.

Acaba cuando la validación pasa y en la última ronda no hay nada que mejorar, con **3 rondas como mínimo para assets nuevos
y 2 para retoques**. Resume las rondas
en la descripción del PR (`.arte/` no se sube).

### Qué comprueba la validación

Por fotograma: no vacío, sin tocar el borde, sin trozos sueltos, sin semitransparencias, pies en el ancla, color de equipo
visible y solo sobre grises. Por hoja: medidas, altura estable entre fotogramas, máximo de colores, y que el PNG guardado sea
el que dibuja el script. Además, `tests/test_art_frames.gd` y `tests/test_art_catalog.gd` revisan todo el catálogo.

### Qué comprobar a ojo

Fotograma a fotograma. Un fallo se corrige; no se le pregunta a Noe si le vale.

- **Silueta**: se entiende lo que es a tamaño de juego, en las 8 direcciones. Nada importante queda tapado.
- **Proporciones**: cabeza, cuerpo y piernas de una persona normal; la misma escala que el aldeano y la casa de al lado.
- **Anatomía y objetos**: dos brazos, dos piernas, una sola herramienta, recta y en la mano. Nada flota ni atraviesa a otro.
- **Dirección**: mira hacia donde toca; la cara no se ve por detrás.
- **Movimiento**: las piernas se alternan, no hay saltos y el último fotograma enlaza con el primero.
- **Contorno y sombreado**: sin píxeles sueltos ni manchas; la luz viene siempre del mismo lado y cada material se distingue.
- **Detalle**: tan trabajado como el arte que ya hay. Una caja lisa no vale como edificio.
- **Casilla**: los pies o la base caen donde deben y el edificio no se sale de su huella.
- **Fases de un edificio**: el suelo no se mueve entre fases, cada una lleva a la siguiente y no hay nada que toque más tarde.

## Fallos vistos

Añade aquí los nuevos, con su causa y su arreglo.

| Se ve | Causa | Arreglo |
|---|---|---|
| Los ojos aparecen y desaparecen | Un volumen menor de un píxel no siempre gana el voto | `Lienzo.marca()` |
| Píxeles oscuros junto a la capucha, visto desde atrás | La cara asoma por fuera de la capucha | Hacer la cara más pequeña y dibujar los ojos solo si `frente.y > 0.1` |
| Un palo cambia de grosor al andar | Su posición cae entre dos píxeles | `Lienzo.encajar()` y material `fino` |
| Un palo tapa la cara de perfil | La mano queda a la altura del cuerpo | Adelantar el brazo que lo lleva |
| (3D) Un muro a medio hacer parece un bloque macizo | Se corta el volumen y se ve su tapa | El taller pone el suelo en sombra por dentro |
| (3D) Un velo oscuro detrás del edificio | Se medía mal el suelo sin sombra | Se mide en las esquinas de arriba de la foto |
| (3D) El humo parece bolas blancas | Esferas sólidas a tamaño de juego | `efectos/fuego.gd`: ruido que sube, pintado píxel a píxel |
| El tejado parece liso | La cara más iluminada satura en el tono claro | Texturas que oscurecen, como `Texturas.tejas` |

## Usarlo en el juego

1. Importa con `godot --headless --import`.
2. En `src/ui`, pide el recurso con `ArtCatalog` (`art.has_entry(clave)`, `art.get_texture(clave)`) y dibuja con `_draw_frame`
   en `iso_map_view.gd`. Si la entrada no existe, deja un dibujo procedural de reserva.
3. Si el modelo tiene reglas propias (huella, etapas...), añade su caso a `tests/test_art_catalog.gd`.
4. Los edificios terminados están protegidos por `tests/data/building_checksums.json`: si Noe pide redibujar uno, actualiza
   sus sumas en el mismo PR y dilo en la descripción.

`src/ui/art/world_effects.gd` dibuja por código el polvo, las astillas y las chispas. No hay hojas de efectos en el catálogo.
En web (`OS.has_feature("web")`) se usa la mitad de partículas.

## Créditos

Registra en `CREDITS.md` cualquier recurso externo con autor, fuente y licencia.
