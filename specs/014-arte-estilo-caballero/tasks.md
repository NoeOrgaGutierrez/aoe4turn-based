# Tasks: Arte pixel art con IA local

**Input**: `specs/014-arte-estilo-caballero/` (spec.md, plan.md, research.md, data-model.md, contracts/art-pipeline.md, quickstart.md)

**Tests**: la spec exige un test automático de fotogramas (FR-010, SC-003, SC-005, SC-009) y regresión de claves (SC-004); se incluyen.

**Organización**: T001–T020 son del enfoque con Blender, ya fusionado. El 2026-12-12 Noe pidió renovar todo el arte con una IA en local y sin parar en cada historia: las fases 4 a 8 se rehicieron y van en **un solo PR** (plan.md).

## Formato: `- [ ] T### [P?] [US?] Descripción con ruta`

## Convenciones

- ComfyUI y Blender se ejecutan de verdad. **Prohibido** sustituirlos por dibujo 2D o por código sin ejecutar (FR-001).
- Tras generar, abrir con Read cada PNG y corregir recortes, vacíos o piezas flotando; describir lo visto en el PR (FR-011).
- Antes del PR: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` deben pasar (FR-013).
- Los commits referencian la tarea (`T004: ...`). Todo recurso externo nuevo se registra en `CREDITS.md` (FR-017) y solo se guarda lo usado (FR-018).
- La cámara y la escala viven en `art/ia/iso.py` y la conversión a pixel art en `art/ia/pixel.py` (FR-009).

---

## Phase 1: Setup (ya hecho en el enfoque anterior, fusionado)

- [x] T001 Comprobar que `blender --version` da 4.2.0 (`art/BLENDER_VERSION`) y que Cycles en CPU renderiza headless
- [x] T002 [P] Extraer los helpers de `art/reference/knight.py` a `art/kit.py`

## Phase 2: Foundational (T003–T007 fusionados; T008–T012 nuevos y bloquean US1)

- [x] T003 `art/style.py` con cámara, casilla, luces y escala (FR-009)
- [x] T004 [P] `art/kit.py` con helpers de modelado y materiales `team*`
- [x] T005 `art/common.py` con Cycles CPU, rejilla, máscara de equipo y escritura de `assets/art/catalog.json`
- [x] T006 [P] `tests/test_art_frames.gd` (celda no vacía, sin borde opaco salvo terreno, `anchor` dentro)
- [x] T007 [P] `tests/test_art_catalog.gd` (regresión de claves, SC-004)
- [x] T008 Añadir a `art/style.py` los parámetros de pixel art: `PALETTE_COLORS` (20–28 colores fijos, extraídos de `art/reference/pixel-art-prueba.png`), `OUTLINE_COLOR`, `MAX_COLORS=32`, `RENDER_OVERSAMPLE=4`; dejar `TILE_SCALE = 1` con comentario «decidido por Noe: 64×32» (FR-009, FR-014, data-model.md «Estilo común»)
- [x] T009 Crear `art/pixelize.py` con `pixelize(rgba, mask, palette) -> (rgba, mask)` (numpy, sin Pillow): reducción por promedio desde `RENDER_OVERSAMPLE`×, alfa binario con umbral 0,5, cuantización a la paleta sin tramado, contorno oscuro de 1 px, binarización de la máscara coherente con el sprite (FR-001, FR-002, R2 y R5 de research.md; depende de T008)
- [x] T010 Adaptar `art/common.py` para renderizar a `RENDER_OVERSAMPLE`× (en lugar de `SUPERSAMPLE`) y llamar a `pixelize` antes de guardar hoja y máscara; el formato del catálogo no cambia (contrato; depende de T009)
- [x] T011 [P] Ampliar `tests/test_art_frames.gd`: en `unit/` alfa solo 0 o 255 y ≤ 32 colores distintos por personaje (SC-009, R6); mantener el resto de reglas (FR-010)
- [x] T012 [P] Reescribir `art/check_repro.sh`: generar dos veces y comparar con numpy de Blender o `cmp` por píxel, devolviendo «OK» si difieren en < 1 % de píxeles (FR-016, R7); retirar la comparación de hashes y la lógica de «denoise solo si es reproducible» de `art/style.py` si ya no aplica

**Checkpoint**: `pixelize` y tests listos; `godot --headless --import` y tests pasan con el arte 006 aún en el juego.

---

## Phase 3: US1 — Aldeano en pixel art (P1) 🎯 MVP

**Objetivo**: aldeano campesino de proporciones normales con 11 animaciones × 8 direcciones, claves `unit/villager_<animación>` conservadas y máscara de equipo.

**Prueba independiente**: hoja de muestra revisada por Noe y partida con cada animación.

- [x] T013 [US1] Crear `art/character.py`: monta con `bpy` ropa `Legacy` de campesino + cabeza del cuerpo base (borrando vértices cuyo hueso principal no sea `Head`/`neck_01`) + pelo desde `art/source/quaternius/`, asigna acciones de UAL1/UAL2 sin retargeting (recordar el sufijo `_Armature`), color del pelo en el material y materiales de ropa `team*` en blanco para la máscara; partir de `art/source/quaternius/ejemplo_render.py` (FR-002, R1)
- [x] T014 [P] [US1] Modelar con `art/kit.py` herramientas y cargas sujetas al hueso de la mano: hacha, pico, martillo, cesta de bayas, azada/semillas y cargas de madera, comida, oro y piedra, en `art/models/villager_props.py` (FR-003, R1 «Huecos»)
- [x] T015 [US1] Rehacer `art/models/villager.py` usando `character.py` y `villager_props.py`: reposo (`Idle_Loop`), caminar (`Walk_Loop`), caminar con carga ×4 (`Walk_Carry_Loop`), talar (`TreeChopping_Loop`), bayas (`Farm_Harvest`), cultivar (`Farm_PlantSeed`+`Farm_Harvest`), picar (`TreeChopping_Loop` con pico) y construir (`Fixing_Kneeling` con martillo); 8 direcciones en el orden de `SpriteAnimator.DIRECTIONS`; mismas claves, fps y bucles que el catálogo actual (FR-003, SC-004; depende de T010, T013, T014)
- [x] T016 [US1] Crear `art/showcase.py`: hoja de muestra del aldeano (varias animaciones y direcciones) sobre el mapa del juego, **solo a 64×32**, a tamaño real y ampliado ×4 para revisar, guardada en `specs/014-arte-estilo-caballero/showcase/` (FR-004, FR-014, R4)
- [x] T017 [US1] Ejecutar `art/build_art.sh villager` y `blender --background --python art/showcase.py`; abrir con Read cada hoja y corregir T013–T015 hasta que no haya recortes, cabezas ausentes, piezas flotando, parpadeo de color ni semitransparencias; si picar o construir no quedan bien, anotarlo para Noe (FR-011, spec «Edge Cases»)
- [x] T018 [US1] Ejecutar `art/check_repro.sh` y los tests (`test_art_frames`, regresión de claves, determinismo) para el aldeano (SC-003, SC-004, SC-009)
- [x] T019 [US1] Eliminar `art/gen_us3.gd` y su `.uid` tras comprobar con grep que nada los referencia; actualizar `docs/ART.md`; registrar en `CREDITS.md` los packs de Quaternius usados con autor, fuente y licencia CC0 (FR-012, FR-017)
- [x] T020 [US1] Abrir PR `implement:` con la hoja de muestra, la descripción de lo que se ve y los puntos a decidir por Noe. **PARADA: no empezar la Phase 4 hasta su aprobación** (FR-005, SC-001)

**Checkpoint**: aldeano fusionado; su dibujo se sustituye en la fase 6.

---

## Phase 4: Base de la IA local

- [x] T021 Elegir modelo según licencia y tarjeta, instalar ComfyUI en local y anotarlo en research.md R11 (FR-019)
- [x] T022 `art/ia/iso.py`: maquetas isométricas a 64×32 con la huella exacta (FR-006, FR-009)
- [x] T023 `art/ia/comfy.py`: cliente de ComfyUI en `127.0.0.1`
- [x] T024 `art/ia/pixel.py`: fondo fuera, reducción, paleta, contorno y máscara de equipo (FR-002)
- [x] T025 `art/ia/sheets.py`: hojas, catálogo, humo, banderas y aspas

## Phase 5: US2 y US3 — Edificios, terreno y recursos

- [x] T026 [US2] `art/ia/guides.py` y `art/ia/buildings.py`: centro urbano, casa, aserradero, molino y campamento minero, con tres etapas de obra y terminado (FR-006)
- [x] T027 [US2] `art/ia/nature.py`: granja con obra y estados (FR-006)
- [x] T028 [US2] `tests/test_art_frames.gd`: cada edificio queda dentro de su huella (SC-005) y el alfa es 0 o 255 también en edificios, recursos y terreno
- [x] T029 [US3] `art/ia/nature.py`: tres árboles con tocón, bayas, oro y piedra con cuatro etapas (FR-007)
- [x] T030 [US3] `art/ia/nature.py`: hierba, tierra y agua con 16 orillas (FR-007)

## Phase 6: US1 y US4 — Aldeano e iconos

- [x] T031 [US1] `art/ia/poses.py`: tiras de poses con Blender; herramientas y cargas mejor sujetas en `art/models/villager_props.py` y martillo que sube y baja al construir
- [x] T032 [US1] `art/ia/villager.py`: 11 animaciones × 8 direcciones redibujadas, con paleta común (FR-003, SC-009); se iguala el tamaño de la figura entre fotogramas y, de espaldas, se pide expresamente que no haya cara
- [x] T033 [US4] `art/ia/icons.py`: iconos, retratos y paneles con las mismas claves (FR-008, SC-004)

## Phase 7: US5 — Regeneración bajo demanda

Sin tareas: GitHub Actions no tiene tarjeta gráfica, así que esta historia no es viable tal como está escrita. Queda pendiente de que Noe decida si se descarta (FR-015, plan.md).

## Phase 8: Cierre

- [x] T035 Abrir y revisar cada hoja generada (FR-011)
- [x] T036 Eliminar `art/gen_us1.gd`, `gen_us2.gd`, `gen_us5.gd`, `art/showcase.py` y los modelos de Blender sustituidos (FR-012, SC-006)
- [x] T037 `godot --headless --import` y tests completos (SC-003, SC-004, SC-007)
- [x] T038 Partida de prueba con el arte nuevo e imágenes de muestra en `showcase/` (FR-004)
- [x] T039 Medir el paquete web del juego: 0,6 MB con todo el arte, sin contar el motor de Godot, que no cambia (SC-008)
- [x] T040 Actualizar `docs/ART.md`, `CREDITS.md`, `CLAUDE.md` y los documentos de esta spec

## Dependencias

- Fase 4 → fases 5 y 6 → fase 8. T031 → T032. T033 usa las imágenes de T026 y T027.
