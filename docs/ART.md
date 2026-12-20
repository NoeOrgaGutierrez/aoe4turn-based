# Arte del juego

Todo el arte es propio, sin recursos de otros juegos (constitución, principio I). Los PNG viven en `assets/art/` y se
versionan; `assets/art/catalog.json` los describe.

El arte nuevo lo **dibuja el agente con código Godot**, en pixel art isométrico. Cada asset es un script que lo describe con
piezas sencillas; al ejecutarlo salen la hoja, la máscara de color de equipo y su entrada del catálogo en un par de
segundos. Como todos los fotogramas salen de la misma descripción, el personaje es idéntico en todos.

## Desde un issue

1. Abre el issue con la etiqueta `area:arte` y pídelo como cualquier otro pedido (`docs/WORKFLOW.md`). Para un retoque, comenta `@agente ...` en el
   issue.
2. El agente escribe el script, dibuja, valida, mira el resultado ampliado, se critica y corrige hasta que no encuentra nada
   que mejorar. Todo ocurre en un solo runner, en su misma sesión: dibujar tarda segundos, así que repartirlo no ahorra nada.
3. Te avisa cuando está terminado. El PR cuenta qué vio y qué corrigió en cada ronda.
4. Con cada push que cambia hojas de `assets/art/`, *Arte · fotos* (`arte-fotos.yml`) pone en el panel del issue, debajo
   del resumen del PR, las fotos de todos los dibujos del PR (🆕 marca los del último push): la hoja ampliada con el
   color de equipo puesto (la vista en el mapa junto a una casa y un aldeano no se publica) (`art/codigo/vistas.gd`). Las imágenes se guardan en la rama `fotos-arte`, que no es parte del
   juego. Míralas ahí o pruébalo en el navegador, y escribe `/aprobar`.

## Estilo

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

## La librería (`art/codigo/`)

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
