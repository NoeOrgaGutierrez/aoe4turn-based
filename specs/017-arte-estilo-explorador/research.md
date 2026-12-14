# Research: Todo el arte con el estilo del explorador

No quedaban `NEEDS CLARIFICATION`. Se recogen las decisiones.

## R1. Conservar claves, tamaños y huellas
- **Decisión**: cada script declara en `hojas()` el mismo `tamano`, `ancla`, `fotogramas`, `direcciones`, `fps` y `bucle` que la entrada actual de `assets/art/catalog.json` (p. ej. casa 128×160 ancla 64,128 con 4 celdas; centro urbano 192×192; granja 192×112; recursos 64×64 y 64×96; terreno 64×32; aldeano 64×72, 8 direcciones).
- **Razón**: FR-002; el juego (`ArtCatalog`, `iso_map_view.gd`) no cambia.
- **Alternativas**: renombrar claves o ajustar tamaños: obliga a tocar código y tests.

## R2. Aldeano
- **Decisión**: `art/codigo/unidades/aldeano.gd` sobre el esqueleto de `unidad.gd`, con paleta propia (ropa de campesino, sin capa del explorador) y color de equipo en el jubón. Hojas: `idle`, `walk`, `walk_food/wood/gold/stone` (carga visible a la espalda o en brazos) y, en la historia 2, `chop`, `mine`, `build`, `berries`, `farm`, con herramienta distinta cada una. Los ciclos nuevos se añaden a `unidad.gd`.
- **Razón**: una sola descripción da la misma persona en todo; la historia 1 fija la paleta (≤ 32 colores).
- **Alternativas**: un script por hoja: duplica el diseño y rompe la coherencia.

## R3. Nivel de detalle de los edificios
- **Decisión**: la casa (historia 3) se hace a partir de `ejemplos/cabana.gd` y deja helpers en `lib/` (bloque, tejado, puerta, ventanas, barriles, matas). Los demás reutilizan esos helpers y mantienen o superan su cantidad de elementos de detalle (SC-006): antes de borrar el dibujo viejo se anotan sus elementos en la revisión.
- **Fases de obra**: 4 celdas (obra → terminado) con el suelo fijo y cada fase anticipando la siguiente (feature 016); `_anim` con 3 fotogramas.
- **Alternativas**: dibujar cada edificio desde cero sin helpers: estilos divergentes.

## R4. Iconos y retratos
- **Decisión**: el mismo script del edificio (o aldeano) emite `ui/<kind>` (24×24) y `ui/portrait_<kind>` (48×48) recortando/reduciendo su vista de mapa. Los iconos genéricos (recursos, población, cancelar, rally) y los paneles tienen scripts en `interfaz/`.
- **Razón**: FR-008, mismo dibujo en mapa y menú.
- **Alternativas**: dibujarlos aparte: se desincronizan.

## R5. Terreno y niebla
- **Decisión**: tres variantes de hierba y una de tierra con `Texturas.ruido` de semilla fija; agua de 16 fotogramas con desfase periódico para bucle sin saltos; niebla de 32 fotogramas (las orillas) con bordes recortados por código para que encajen con el terreno.
- **Razón**: FR-009 y salida determinista (`test_art_determinism`).

## R6. Coexistencia de estilos
- **Decisión**: cada PR regenera solo sus claves y su entrada de catálogo; `generar.gd` escribe solo lo suyo. El resto sigue como está.
- **Razón**: FR-011.

## R7. Sumas de edificios
- **Decisión**: tras generar un edificio, se actualizan sus entradas en `tests/data/building_checksums.json` en el mismo PR y se avisa en la descripción (FR-013, `docs/ART.md`).

## R8. Créditos y limpieza
- **Decisión**: en el último PR, `CREDITS.md` deja de citar FLUX, ComfyUI y Quaternius; `docs/ART.md` quita el párrafo del arte anterior sin script. Antes, comprobar que no queda código ni referencias a `art/ia/`.
- **Alternativas**: limpiar historia a historia: dejaría créditos falsos mientras convivan estilos.

## R9. Riesgos
- Un dibujo con ancla distinta desplaza la unidad: la validación ya comprueba pies en el ancla.
- Pérdida de detalle: se compara con las capturas anteriores y SC-006.
- Peso de la niebla (32 fotogramas): se conserva el mismo número.
