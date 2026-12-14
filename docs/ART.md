# Arte del juego

Todo el arte es propio y se genera por código, sin recursos de otros juegos (constitución,
principio I). Los PNG viven en `assets/art/` y se versionan; `assets/art/catalog.json` los describe.

El arte del mapa y de la interfaz lo dibuja una **IA abierta** que se ejecuta en los runners gratuitos de GitHub
o en un PC con tarjeta gráfica. No usa servicios de pago (feature 014, #85).

## Cómo funciona

1. **Guía**: se dibuja por código una maqueta 3D sencilla con la cámara, la casilla de 64×32 y la huella
   exactas (`art/ia/guides.py`, `nature.py`, `icons.py`). Solo las poses de los personajes usan Blender,
   con los modelos y animaciones CC0 de Quaternius (`art/ia/poses.py`, `art/models/villager.py`), y solo como guía.
2. **IA**: el motor ligero (`art/ia/ligero.py`, por defecto) redibuja la guía con Stable Diffusion 1.5 + LCM en
   CPU, con semilla fija: ~1,5 min por imagen y ~10 GB de memoria en un runner. En los personajes usa ControlNet de
   pose, una referencia del personaje por pedido (IP-Adapter, mismo aspecto en todos los fotogramas), recorte del
   fondo con rembg y rejilla de 8×8. Cada fotograma pasa una comprobación automática (vacío, cortado por el borde,
   trozos sueltos o sombra bajo los pies) y, si falla, se redibuja solo ese con otra semilla hasta que sale bien.
   FLUX.2 klein 4B en ComfyUI (`art/ia/comfy.py`) sigue disponible con `ARTE_MOTOR: flux` en `arte-ia.yml`
   (7-15 min por imagen y 16 GB + swap: los runners se caían).
3. **Pixel art**: `art/ia/pixel.py` quita el fondo, reduce a tamaño de juego, limita la paleta,
   pone el contorno y separa la máscara de color de equipo (lo que sale azul).
4. **Hojas**: `art/ia/sheets.py` escribe los PNG y `catalog.json`, y anima humo, banderas y aspas.

| Arte | Script |
|---|---|
| Edificios y etapas de obra | `art/ia/buildings.py` |
| Árboles, bayas, minas, granja, terreno | `art/ia/nature.py` |
| Iconos, retratos y paneles | `art/ia/icons.py` |
| Aldeano | `art/ia/poses.py` (Blender) y `art/ia/villager.py` |
| Explorador (quieto y andando; reutiliza las poses del aldeano) | `art/ia/scout.py` |
| Niebla de guerra (2 niveles × 16 máscaras) | `art/ia/fog.py` |
| Efectos y marcadores del mapa | dibujados por el juego (`src/ui/art/`) |

## Desde un issue, sin PC

1. Abre el issue con la etiqueta `area:arte` y sigue las fases de siempre. Para un retoque, comenta `@claude ...`
   en un issue que ya tenga PR abierto.
2. Claude prepara la guía y la descripción, apunta las órdenes en `art/ia/pedido.txt` y abre el PR, que queda
   en borrador mientras se dibuja.
3. El workflow *Arte IA* (`arte-ia.yml`) dibuja cada imagen en su propio runner, hasta 16 a la vez (`art/ia/trabajos.py`); si GitHub pierde una máquina, relanza solo lo que falló, hasta 5 intentos. Las dibuja
   sin tarjeta gráfica y monta las hojas.
4. *Arte IA · revisar* lanza a Claude, que mira cada imagen, y después a otro Claude que lo comprueba desde cero. Si algo
   falla, corrigen y se dibuja otra vez sin avisarte. Si está bien, lo suben al PR y esperan a que pasen los tests.
5. Te llega un solo aviso, cuando está listo: pruébalo en el navegador y escribe `/aprobar`, como en cualquier otra
   feature. Si algo se para, también te avisa.

Medido en un runner: de 27 a 45 minutos por imagen de edificio y 7 por una de 512×640. Con el reparto, un
edificio con sus 4 fases tarda de 35 a 50 minutos y las 416 imágenes del aldeano, unas 3 horas (estimación).
Las de más de 1,3 Mpx, como el centro urbano, se dibujan más pequeñas y se amplían: a tamaño completo no caben en la memoria.

`pedido.txt` lleva una orden por línea: el nombre de un script de `art/ia/` y sus argumentos.

```
buildings house mill
poses POSES walk
villager --poses POSES walk
icons house
```

Si el dibujo se para, **Re-run all jobs** en la ejecución sigue donde se quedó.

## Qué comprobar

En cada imagen, una a una. Un fallo se corrige; no se le pregunta a Noe si le vale.

- **General**: nada recortado, vacío ni flotando, sin manchas rosas o moradas del fondo (míralo entre vigas), sin piezas de
  más, una sola figura, la mirada y la pose correctas, misma escala y estilo que el arte existente.
- **Recorte**: en `comparar_*.png` están el dibujo, cómo queda en el juego y, en rojo, lo que se ha perdido. El rojo solo
  puede ser un borde fino de tierra: ni suelo, ni montones, ni piezas partidas.
- **Sitio**: cada objeto se apoya en algo creíble (nada de rocas sobre un tejado ni herramientas en el aire).
- **Fase**: no hay nada que toque más tarde (en media obra, ni tejado, ni puertas, ni casetas) y se ve todo lo que pide la
  spec para esa fase.
- **Conjunto**: en la hoja, todas las fases tienen el suelo del mismo tamaño, sitio y color.
- **Continuidad**: cada fase lleva a la siguiente. La piedra, los muros y la madera tienen el mismo color que en el terminado
  y ninguna parte es más alta ni más ancha que allí.

## Corregir

Busca primero la causa. Si el dibujo grande está bien y el fallo sale en el recorte, no lo redibujes: corrige
`art/ia/pixel.py` y comprueba con las imágenes de `.arte/grandes/` que las demás no empeoran. Si el fallo está en el dibujo,
corrige la guía, la descripción o la semilla en `art/ia/` solo de esa imagen. Si el fallo es nuevo, apúntalo abajo.

## Fallos vistos

Añade aquí los nuevos, con su causa y su arreglo.

| Se ve | Causa | Arreglo |
|---|---|---|
| Falta suelo o un montón sale partido | La tierra rojiza se confunde con el fondo rosa | Recorte: `mend_ground` y `_rim` en `pixel.py`; no redibujar |
| Manchas rosas entre vigas | El fondo se ve a través, teñido | Recorte: `open_gaps` en `pixel.py` |
| Una caseta o un tejado en media obra | La descripción nombra la cabaña que habrá después | Describir solo lo que se ve y negar lo demás |
| Una torre amarilla que en el terminado es gris, o más alta | «Luz cálida» tiñe la piedra y «torre» invita a alargarla | Decir el color exacto, «as tall as in the model» y no nombrar la pieza acabada |
| Puntos del color del jugador en una obra | Sombras azuladas tomadas por estandarte | Recorte: `team` solo en el terminado (`buildings.py`) |
| Rocas sobre el tejado | La IA junta el montón con lo que tiene detrás | Decir dónde está el montón y que el tejado está limpio |

## Preparar el PC (opcional)

- Tarjeta NVIDIA con 8 GB de memoria (probado en una RTX 3070) y unos 15 GB de disco.
- [ComfyUI](https://github.com/comfyanonymous/ComfyUI) escuchando en `127.0.0.1:8188`.
- Modelos, en las carpetas de ComfyUI: `flux-2-klein-4b.safetensors` (diffusion_models),
  `qwen_3_4b_fp4_flux2.safetensors` (text_encoders) y `flux2-vae.safetensors` (vae).
- Blender 4.2.0 (`art/BLENDER_VERSION`), solo para las poses del aldeano.
- Python con `numpy` y `Pillow` (el de ComfyUI sirve).

## Regenerar

`CARPETA` es cualquier carpeta fuera del repositorio. Guarda las imágenes grandes de la IA: si ya existe
una, no se repite. Para rehacer una sola, bórrala y vuelve a lanzar el script.

```bash
python art/ia/buildings.py --raw CARPETA [house mill ...]
python art/ia/nature.py --raw CARPETA [trees berry_bush gold_mine stone_mine farm terrain]
python art/ia/icons.py --raw CARPETA [house ...]   # después de los edificios: usa sus imágenes
blender --background --python art/ia/poses.py -- POSES
python art/ia/villager.py --poses POSES --raw CARPETA
```

La paleta del aldeano es común a todas sus animaciones: pídelas todas juntas para que no cambien los tonos.
Otra máquina u otra versión de ComfyUI puede cambiar detalles: **el arte válido es el que está guardado en el
repositorio**.

## Añadir un dibujo

1. Escribe su guía con `iso.Scene` (mira `art/ia/guides.py`) y su descripción en inglés.
   La zona de equipo se pinta de azul vivo.
2. Genera y **abre la imagen**: comprueba que no salga recortada, flotando o con piezas de más.
   Si falla, cambia la guía o la descripción antes que la semilla.
3. El script escribe la entrada en `assets/art/catalog.json` (clave `categoría/nombre`). Importa con
   `godot --headless --import`.
4. **Uso en `src/ui`**: pide el recurso con `ArtCatalog` (`art.has_entry(clave)`,
   `art.get_texture(clave)`) y dibuja con `_draw_frame` en `iso_map_view.gd`. Si la entrada no
   existe, deja un dibujo procedural de reserva (así el juego arranca sin la hoja).
5. **Test de integridad**: `tests/test_art_catalog.gd` comprueba que cada entrada del catálogo
   es válida y que existen sus PNG; añade ahí el caso de tu modelo si tiene reglas propias
   (huella de edificio, etapas, etc.).
6. Ejecuta `godot --headless --import` y `godot --headless --script tests/run_tests.gd`.

## Efectos (FR-029)

`src/ui/art/world_effects.gd` dibuja por código el polvo, las astillas y las chispas. No hay hojas de
efectos en el catálogo. En web (`OS.has_feature("web")`) se usa la mitad de partículas.

## Créditos

Registra en `CREDITS.md` cualquier recurso externo con autor, fuente y licencia.
