# Tasks: Arte pixel art a partir de modelos 3D libres (Blender)

**Input**: `specs/014-arte-estilo-caballero/` (spec.md, plan.md, research.md, data-model.md, contracts/art-pipeline.md, quickstart.md)

**Tests**: la spec exige un test automático de fotogramas (FR-010, SC-003, SC-005, SC-009) y regresión de claves (SC-004); se incluyen.

**Organización**: una fase por historia; **cada historia es un PR `implement:` distinto** (plan.md). Tras la US1 el trabajo **se detiene hasta que Noe apruebe el aldeano** (FR-005, SC-001). La resolución de casilla ya está decidida: **64×32** (plan.md, R4).

## Formato: `- [ ] T### [P?] [US?] Descripción con ruta`

## Convenciones

- Blender 4.2.0 se ejecuta de verdad (`art/build_art.sh`); si no está disponible o falla, la tarea queda pendiente y se avisa al inicio del resumen. **Prohibido** sustituirlo por dibujo 2D o por código sin ejecutar (FR-001).
- Tras generar, abrir con Read cada PNG y corregir recortes, vacíos o piezas flotando; describir lo visto en el PR (FR-011).
- Al final de cada historia: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` deben pasar (FR-013).
- Los commits referencian la tarea (`T004: ...`). Todo recurso externo nuevo se registra en `CREDITS.md` (FR-017) y solo se guarda lo usado (FR-018).
- Los parámetros de estilo (cámara, luz, paleta, contorno, colores máximos) viven solo en `art/style.py` (FR-009).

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
- [ ] T008 Añadir a `art/style.py` los parámetros de pixel art: `PALETTE_COLORS` (20–28 colores fijos, extraídos de `art/reference/pixel-art-prueba.png`), `OUTLINE_COLOR`, `MAX_COLORS=32`, `RENDER_OVERSAMPLE=4`; dejar `TILE_SCALE = 1` con comentario «decidido por Noe: 64×32» (FR-009, FR-014, data-model.md «Estilo común»)
- [ ] T009 Crear `art/pixelize.py` con `pixelize(rgba, mask, palette) -> (rgba, mask)` (numpy, sin Pillow): reducción por promedio desde `RENDER_OVERSAMPLE`×, alfa binario con umbral 0,5, cuantización a la paleta sin tramado, contorno oscuro de 1 px, binarización de la máscara coherente con el sprite (FR-001, FR-002, R2 y R5 de research.md; depende de T008)
- [ ] T010 Adaptar `art/common.py` para renderizar a `RENDER_OVERSAMPLE`× (en lugar de `SUPERSAMPLE`) y llamar a `pixelize` antes de guardar hoja y máscara; el formato del catálogo no cambia (contrato; depende de T009)
- [ ] T011 [P] Ampliar `tests/test_art_frames.gd`: en `unit/` alfa solo 0 o 255 y ≤ 32 colores distintos por personaje (SC-009, R6); mantener el resto de reglas (FR-010)
- [ ] T012 [P] Reescribir `art/check_repro.sh`: generar dos veces y comparar con numpy de Blender o `cmp` por píxel, devolviendo «OK» si difieren en < 1 % de píxeles (FR-016, R7); retirar la comparación de hashes y la lógica de «denoise solo si es reproducible» de `art/style.py` si ya no aplica

**Checkpoint**: `pixelize` y tests listos; `godot --headless --import` y tests pasan con el arte 006 aún en el juego.

---

## Phase 3: US1 — Aldeano en pixel art (P1) 🎯 MVP

**Objetivo**: aldeano campesino de proporciones normales con 11 animaciones × 8 direcciones, claves `unit/villager_<animación>` conservadas y máscara de equipo.

**Prueba independiente**: hoja de muestra revisada por Noe y partida con cada animación.

- [ ] T013 [US1] Crear `art/character.py`: monta con `bpy` ropa `Legacy` de campesino + cabeza del cuerpo base (borrando vértices cuyo hueso principal no sea `Head`/`neck_01`) + pelo desde `art/source/quaternius/`, asigna acciones de UAL1/UAL2 sin retargeting (recordar el sufijo `_Armature`), color del pelo en el material y materiales de ropa `team*` en blanco para la máscara; partir de `art/source/quaternius/ejemplo_render.py` (FR-002, R1)
- [ ] T014 [P] [US1] Modelar con `art/kit.py` herramientas y cargas sujetas al hueso de la mano: hacha, pico, martillo, cesta de bayas, azada/semillas y cargas de madera, comida, oro y piedra, en `art/models/villager_props.py` (FR-003, R1 «Huecos»)
- [ ] T015 [US1] Rehacer `art/models/villager.py` usando `character.py` y `villager_props.py`: reposo (`Idle_Loop`), caminar (`Walk_Loop`), caminar con carga ×4 (`Walk_Carry_Loop`), talar (`TreeChopping_Loop`), bayas (`Farm_Harvest`), cultivar (`Farm_PlantSeed`+`Farm_Harvest`), picar (`TreeChopping_Loop` con pico) y construir (`Fixing_Kneeling` con martillo); 8 direcciones en el orden de `SpriteAnimator.DIRECTIONS`; mismas claves, fps y bucles que el catálogo actual (FR-003, SC-004; depende de T010, T013, T014)
- [ ] T016 [US1] Crear `art/showcase.py`: hoja de muestra del aldeano (varias animaciones y direcciones) sobre el mapa del juego, **solo a 64×32**, a tamaño real y ampliado ×4 para revisar, guardada en `specs/014-arte-estilo-caballero/showcase/` (FR-004, FR-014, R4)
- [ ] T017 [US1] Ejecutar `art/build_art.sh villager` y `blender --background --python art/showcase.py`; abrir con Read cada hoja y corregir T013–T015 hasta que no haya recortes, cabezas ausentes, piezas flotando, parpadeo de color ni semitransparencias; si picar o construir no quedan bien, anotarlo para Noe (FR-011, spec «Edge Cases»)
- [ ] T018 [US1] Ejecutar `art/check_repro.sh` y los tests (`test_art_frames`, regresión de claves, determinismo) para el aldeano (SC-003, SC-004, SC-009)
- [ ] T019 [US1] Eliminar `art/gen_us3.gd` y su `.uid` tras comprobar con grep que nada los referencia; actualizar `docs/ART.md`; registrar en `CREDITS.md` los packs de Quaternius usados con autor, fuente y licencia CC0 (FR-012, FR-017)
- [ ] T020 [US1] Abrir PR `implement:` con la hoja de muestra, la descripción de lo que se ve y los puntos a decidir por Noe. **PARADA: no empezar la Phase 4 hasta su aprobación** (FR-005, SC-001)

**Checkpoint**: aldeano aprobado por Noe.

---

## Phase 4: US2 — Edificios en pixel art (P1)

**Objetivo**: seis edificios que ocupan exactamente su huella, con etapas de obra, estados de granja y color de equipo.

**Prueba independiente**: construir cada edificio y revisar huella, etapas y estados.

- [ ] T021 [US2] Evaluar packs CC0 de Quaternius (Medieval Village, Nature) para edificios y recursos; decidir por edificio entre pack y modelado propio con `kit.py`, anotar la decisión en `research.md` (R10) y guardar solo los archivos usados, registrados en `CREDITS.md` (FR-017, FR-018)
- [ ] T022 [P] [US2] Rehacer `art/models/building.py`: centro urbano (3×3), casa, aserradero, molino y campamento de minería (2×2) con etapas de obra y terminado, claves `building/<tipo>` y `building/<tipo>_anim`, máscara de equipo; huellas leídas de `data/buildings.json` (FR-006; depende de T021)
- [ ] T023 [P] [US2] Rehacer `art/models/farm.py`: granja 3×3 con `building/farm_<estado>` (sembrada, creciendo, lista, agotada) y obra (FR-006; depende de T021)
- [ ] T024 [US2] Añadir en `tests/test_art_frames.gd` la comprobación de que cada edificio ocupa exactamente su huella sin invadir casillas vecinas (SC-005, FR-010)
- [ ] T025 [US2] Ejecutar `art/build_art.sh building` y `art/build_art.sh farm`, revisar cada PNG con Read y corregir (FR-011); ejecutar `art/check_repro.sh` y los tests
- [ ] T026 [US2] Eliminar `art/gen_us2.gd` y su `.uid` (con grep previo); actualizar `docs/ART.md`; abrir PR `implement:` (FR-012)

---

## Phase 5: US3 — Terreno y recursos en pixel art (P2)

**Objetivo**: hierba, tierra, agua con orilla (16 máscaras), árbol con tocón, bayas, oro y piedra con etapas de agotamiento.

**Prueba independiente**: abrir el mapa, agotar recursos y comprobar etapas y encaje sin huecos.

- [ ] T027 [P] [US3] Rehacer `art/models/terrain.py`: hierbas, tierra y agua con 16 máscaras de orilla, sin huecos ni bordes duros entre casillas contiguas (FR-007)
- [ ] T028 [P] [US3] Rehacer `art/models/resources.py`: árbol y tocón, arbusto de bayas, oro y piedra con etapas lleno/medio/vacío (FR-007; usa la decisión de T021)
- [ ] T029 [US3] Ejecutar `art/build_art.sh terrain` y `art/build_art.sh resources`, revisar con Read, corregir; `art/check_repro.sh` y tests (FR-011)
- [ ] T030 [US3] Eliminar `art/gen_us1.gd` y su `.uid` (con grep previo); actualizar `docs/ART.md`; abrir PR `implement:` (FR-012)

---

## Phase 6: US4 — Efectos e iconos en pixel art (P2)

**Objetivo**: polvo, astillas, chispas, iconos, retratos y marcadores en el mismo estilo.

**Prueba independiente**: provocar cada efecto y revisar iconos, retratos y marcadores.

- [ ] T031 [P] [US4] Rehacer `art/models/effects.py` (polvo, astillas, chispas) (FR-008)
- [ ] T032 [P] [US4] Rehacer `art/models/icons.py`: iconos, retratos y paneles para 9-slice, con las mismas claves `ui/<nombre>` y tamaños del catálogo actual (FR-008, SC-004)
- [ ] T033 [P] [US4] Rehacer `art/models/ui_world.py` (marcadores del mundo) (FR-008)
- [ ] T034 [US4] Ejecutar `art/build_art.sh effects`, `icons` y `ui_world`, revisar con Read, corregir; `art/check_repro.sh` y tests (FR-011)
- [ ] T035 [US4] Eliminar `art/gen_us5.gd` y su `.uid` (con grep previo); actualizar `docs/ART.md`; abrir PR `implement:` (FR-012)

---

## Phase 7: US5 — Regeneración bajo demanda (P3)

**Objetivo**: workflow manual que regenera el arte y abre un PR. Solo con todo el arte aprobado (FR-015).

**Prueba independiente**: lanzarlo sin cambios abre un PR sin diferencias visibles.

- [ ] T036 [US5] Comprobar que US1–US4 están aprobadas y fusionadas; si no, no continuar (FR-015)
- [ ] T037 [US5] Escribir `specs/014-arte-estilo-caballero/art-regenerate.yml` (`workflow_dispatch`: instala Blender 4.2.0 comprobando `art/BLENDER_SHA256`, ejecuta `art/build_art.sh` y `art/check_repro.sh`, abre PR); el bot no puede subir a `.github/workflows/` (R9)
- [ ] T038 [US5] Avisar a Noe en el PR para que suba el archivo a `.github/workflows/` y documentarlo en `docs/ART.md`

---

## Phase 8: Polish

- [ ] T039 Medir el peso de la exportación web (< 60 MB) (SC-008)
- [ ] T040 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd` completos (SC-007)
- [ ] T041 Seguir `quickstart.md` y jugar unos turnos viendo cada animación, etapa y estado
- [ ] T042 Comprobar que no quedan `art/gen_us*.gd` (SC-006) y que `CREDITS.md` está al día (SC-002, FR-017)

---

## Dependencias

- Setup → Foundational (T008 → T009 → T010; T011 y T012 en paralelo) → US1 → **aprobación de Noe** → US2 → US3 → US4 → US5 → Polish.
- US1: T013 y T014 en paralelo → T015 → T016/T017 → T018 → T019 → T020.
- US2–US4 podrían ir en paralelo técnicamente, pero se entregan en orden, un PR por historia.
- Paralelos: T011/T012; T013/T014; T022/T023; T027/T028; T031–T033.

## Estrategia

MVP = Phase 1–3 (aldeano + hoja de muestra a 64×32): detenerse y esperar a Noe. Entrega incremental: un PR por historia; el arte 006 se mantiene hasta ser sustituido (juego siempre jugable).
