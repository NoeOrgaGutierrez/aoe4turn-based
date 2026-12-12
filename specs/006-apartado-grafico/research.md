# Research: Apartado gráfico

## R1. Herramienta de generación del arte
- **Decisión**: Blender en `--background` con scripts Python propios (`art/`), partiendo de `knight.py`/`compose.py` de `caballero-procedural`.
- **Justificación**: cámara ortográfica, luces y materiales comunes dan coherencia (FR-002); render reproducible con versión y semilla fijadas (FR-003).
- **Alternativas**: dibujo procedural en GDScript (sin volumen, luz incoherente); pixel art a mano (viola FR-001); arte de terceros (viola la constitución I).
- **Riesgo**: la reproducibilidad bit a bit depende de la versión de Blender y del motor. Se fija versión, semilla y CPU, y se compara por hash. **A revisar por Noe**: EEVEE/Workbench (rápido, determinista) frente a Cycles (más fiel, más lento). Propuesta: EEVEE/Workbench con biseles y sombras suaves.

## R2. Tamaño de casilla y escala
- **Decisión**: 64×32 (proyección 2:1); sprites renderizados a 2× y reducidos para nitidez; escala común en `art/common.py`.
- **Alternativa**: 128×64 (más detalle, más peso en web).

## R3. Formato de salida
- **Decisión**: una hoja PNG por modelo y estado (filas = direcciones, columnas = fotogramas) + `catalog.json` (anclaje, tamaño de fotograma, fps, bucle). Atlas por categoría.
- **Alternativa**: un PNG por fotograma (muchos recursos); `SpriteFrames .tres` generados (más acoplado al editor; se reevalúa en tasks).

## R4. Color de equipo
- **Decisión**: máscara en escala de grises por hoja y `ShaderMaterial` canvas_item que mezcla el color del jugador; válido en el renderer de compatibilidad web.
- **Alternativas**: hojas por jugador (más peso); tinte global (pierde legibilidad).

## R5. Orden de profundidad
- **Decisión**: `y_sort_enabled`, origen del nodo en la parte inferior de la huella; edificios multicasilla anclados a su casilla más baja (FR-012).
- **Alternativa**: ordenar a mano por `x+y` (reimplementa lo que Godot ya hace).

## R6. Animación de turno
- **Decisión**: `TurnAnimator` interpola por casilla desde los eventos de `turn_resolved`; todas las unidades a la vez; duración por defecto 1,5 s (normal), 0,5 s (rápida), 0 s (saltar), en `data/visual_states.json`. Rutas de distinta longitud: velocidad constante con tope de duración total (a confirmar en tasks).
- **Alternativa**: animar por jugador (descartada en la spec).

## R7. Terreno y transiciones
- **Decisión**: 3 variaciones de hierba elegidas con hash determinista de (semilla, x, y), tierra y agua con orilla; transiciones por máscara de vecinos (autotile). Se mantiene `TileMapLayer` isométrico (constitución).
- **Alternativa**: terrenos nativos de Godot (`terrain sets`); se evaluará en implementación.

## R8. Rendimiento web y tamaño
- **Decisión**: atlas compactos, PNG sin pérdida, efectos reducibles en web; medir fps y tamaño del build. Presupuesto <60 MB (SC-008).

## R9. Flujo manual de regeneración
- **Decisión**: `workflow_dispatch` que instala Blender, ejecuta `art/build_art.sh` y abre un PR `chore:` con los cambios en `assets/art/`.
