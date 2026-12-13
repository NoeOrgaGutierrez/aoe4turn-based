# Research: 014 Arte pixel art con IA local

> R1 a R10 son del enfoque anterior (solo Blender). Siguen vigentes R1 para las poses del aldeano, R4 y R6. R2, R3, R5,
> R7, R9 y R10 quedan sustituidos por R11–R16.

## R1. Origen de los modelos
- **Decision**: Quaternius CC0: «Modular Character Outfits - Fantasy» (Legacy), «Universal Base Characters» y «Universal Animation Library» 1 y 2, ya guardados en `art/source/quaternius/` (ver su README).
- **Rationale**: comparten el esqueleto de 65 huesos (sin retargeting), son gratuitos y CC0 (FR-017, Principio I) y traen reposo, caminar, caminar con carga, talar, cosechar y plantar.
- **Alternatives**: modelos hechos por código (rechazados por Noe en PR #95); packs de pago (coste cero); Mixamo (licencia no CC0).
- **Huecos**: no hay picar ni construir: se adaptan `TreeChopping_Loop` (pico) y `Fixing_Kneeling` (martillo). Si no queda bien, se avisa a Noe en el PR. Las manos van vacías: herramientas y cargas se modelan con `kit.py`.

## R2. Conversión a pixel art
- **Decision**: `art/pixelize.py` con numpy (incluido en Blender): render a 4× → reducción por promedio → alfa binario (umbral 0,5) → cuantización a la paleta común (20–28 colores, sin tramado) → contorno oscuro de 1 px. Ajustes en `style.py`.
- **Rationale**: es la receta de `art/reference/pixel-art-prueba.png`, ya aprobada visualmente; cumple SC-009 (opaco/transparente, ≤ 32 colores). Una paleta compartida evita parpadeo entre fotogramas.
- **Alternatives**: Pillow (no instalado en el CI); render directo a baja resolución (bordes irregulares y parpadeo); filtros externos (dependencia nueva).
- **Riesgo**: parpadeo de color entre fotogramas: la paleta es fija y común, no se calcula por imagen.

## R3. Motor de render
- **Decision**: el de `style.py` ya fusionado (Cycles CPU, pocas muestras, semilla fija); a baja resolución final el ruido desaparece al promediar.
- **Rationale**: se reaprovecha lo existente; medir el tiempo del aldeano en el runner en la historia 1.
- **Alternatives**: Eevee (necesita GPU/GL; más lento sin ella); Workbench (colores apagados).

## R4. Resolución de casilla (FR-014)
- **Decision**: casilla de **64×32** para todo el arte (decide Noe, issue #85). `TILE_SCALE = 1` como parámetro único. La hoja de muestra se genera solo a 64×32 (real y ampliada para revisar).
- **Rationale**: a 64×32 el peso se mantiene muy por debajo de 60 MB (SC-008).

## R5. Máscara de equipo
- **Decision**: segunda pasada de la 006: materiales de ropa marcados en blanco, alfa = máscara; se binariza igual que el sprite para que coincida píxel a píxel.
- **Alternatives**: recolor por tono (impreciso).

## R6. Calidad automática (FR-010, SC-009)
- **Decision**: ampliar `test_art_frames.gd`: no vacía, sin píxeles opacos en el borde (salvo terreno y huella de edificios), alfa solo 0 o 255 y ≤ 32 colores en `unit/`. La revisión visual la hace el agente con Read (FR-011).

## R7. Reproducibilidad (FR-016)
- **Decision**: `check_repro.sh` compara dos generaciones y admite < 1 % de píxeles distintos.
- **Rationale**: la spec ya no exige idénticos píxel a píxel; el arte válido es el guardado.

## R8. Retirada de `gen_us*.gd`
- **Decision**: se borra cada generador al terminar su historia, tras comprobar con grep que nada lo referencia (FR-012).

## R9. Workflow de regeneración (US5)
- **Decision**: `workflow_dispatch` que instala Blender 4.2.0, ejecuta `art/build_art.sh` y abre PR; solo se activa con todo el arte aprobado (FR-015). El bot no puede subir `.github/workflows/`: se entrega el archivo a Noe.

## R10. Edificios y recursos
- **Decision**: se decide en las historias 2 y 3: primero buscar packs CC0 de Quaternius (Medieval Village, Nature); si no valen, modelado propio con `kit.py`. Cualquier elección se registra en `CREDITS.md`.
- **Alternatives**: modelado propio siempre (más trabajo y menos coherencia con los personajes).

## R11. Modelo de IA
- **Decision**: FLUX.2 klein 4B en ComfyUI, en local.
- **Rationale**: licencia Apache 2.0, edita una imagen guía, y en la RTX 3070 (8 GB) de Noe tarda unos segundos por imagen.
- **Alternatives**: SDXL con Pixel Art XL y ControlNet (descargado, pero no se llegó a usar); Hunyuan3D (modelos 3D; su licencia excluye la Unión Europea); servicios en la nube (Noe pidió local).

## R12. Guía propia en vez de solo texto
- **Decision**: maqueta 3D por código (`iso.py`) con cámara y huella exactas, a 8× del tamaño final, que la IA redibuja.
- **Rationale**: solo con texto no se controla la huella (SC-005) ni la continuidad entre etapas de obra.

## R13. Aldeano
- **Decision**: render de cada pose con Blender, redibujado fotograma a fotograma con la misma semilla; 28 colores como máximo, comunes a todas las hojas.
- **Rationale**: con la tira entera la IA a veces añadía figuras. La paleta común evita parpadeos de color.
- **Riesgo**: pequeños cambios de detalle entre fotogramas; se revisan todas las hojas.

## R14. Color de equipo
- **Decision**: la zona de equipo se pinta de azul en la guía y en la descripción; `pixel.py` la detecta, la pasa a grises y la guarda como máscara.

## R15. Terreno
- **Decision**: textura de la IA, sin luces grandes, recortada en rombos por código; orillas según la máscara de vecinos.
- **Rationale**: los bordes de casilla tienen que encajar al píxel (FR-007).

## R16. Repetibilidad
- **Decision**: semilla fija y guías en el repositorio. Otra tarjeta u otra versión puede cambiar detalles; el arte válido es el guardado (FR-016). `check_repro.sh` no se aplica a este arte.
