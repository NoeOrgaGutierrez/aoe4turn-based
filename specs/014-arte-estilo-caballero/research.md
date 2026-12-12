# Research: 014 Arte con el estilo del caballero

## R1. Motor de render
- **Decision** (Noe, 2026-12-12): Cycles en CPU, con los ajustes de `art/reference/knight.py` (denoise OpenImageDenoise, `max_bounces` 6, vista Standard) y semilla fija. Sol + relleno + luz de contorno.
- **Rationale**: el caballero usa materiales y luces; Workbench (actual) da colores apagados y sin volumen. Cycles es el motor del caballero aprobado y no necesita GPU. En un runner de GitHub, con el caballero a 512 px, Cycles (32 muestras) tarda unos 16 s por imagen y Eevee unos 25 s.
- **Alternatives**: Eevee (más lento sin GPU y aspecto distinto al caballero); seguir con Workbench (no logra el estilo); render externo (dependencia nueva).
- **A validar** en la historia 1: que dos renders den PNG idénticos con denoise (`art/check_repro.sh`); si no, quitar el denoise y subir muestras. Medir también el tiempo total del aldeano en el runner y ajustar muestras.

## R2. Resolución de casilla (FR-014)
- **Decision (propuesta)**: render al doble, casilla 128×64, mostrado a escala 0,5. Parámetro único `TILE_SCALE`.
- **Rationale**: a 64×32 el aldeano mide ~40 px y pierde detalle. `assets/` pesa hoy ~1 MB, lejos de 60 MB.
- **Alternatives**: mantener 64×32 (más ligero, menos detalle). **Decide Noe** con la hoja de muestra.

## R3. Estilo común
- **Decision**: `art/style.py` (cámara 60°/45°, luces, escala 1 casilla = 1 m, paleta) y `art/kit.py` (helpers de `knight.py`: cubo/cilindro con bisel, materiales).
- **Alternatives**: copiar helpers por modelo (deriva de estilo).

## R4. Máscara de equipo
- **Decision**: se mantiene la segunda pasada de la 006 (materiales `team*` en blanco, alfa = máscara).
- **Alternatives**: recolor por tono como `compose.py` (impreciso).

## R5. Calidad automática (FR-010)
- **Decision**: test GDScript que recorre el catálogo y comprueba por celda: no vacía y, salvo `terrain/`, sin píxeles opacos en el borde. La revisión visual la hace el agente con Read (FR-011).

## R6. Retirada de `gen_us*.gd`
- **Decision**: se borra cada generador al terminar su historia, tras comprobar que ningún test lo referencia.

## R7. Workflow de regeneración (US5)
- **Decision**: `workflow_dispatch` que instala Blender 4.2.0, ejecuta `art/build_art.sh` y abre PR. El bot no puede subir `.github/workflows/`: se entrega el archivo a Noe.
