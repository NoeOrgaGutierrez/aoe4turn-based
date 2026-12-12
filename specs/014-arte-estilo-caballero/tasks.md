# Tasks: Arte con el estilo del caballero (Blender)

**Input**: `specs/014-arte-estilo-caballero/` (spec.md, plan.md, research.md, data-model.md, contracts/art-pipeline.md, quickstart.md)

**Tests**: la spec exige un test automático de fotogramas (FR-010) y regresión de claves (SC-004); se incluyen.

**Organización**: una fase por historia; **cada historia es un PR `implement:` distinto** (plan.md). Tras la US1 el trabajo **se detiene hasta que Noe apruebe el aldeano** (FR-005, SC-001).

## Formato: `- [ ] T### [P?] [US?] Descripción con ruta`

## Convenciones

- Blender 4.2.0 se ejecuta de verdad (`art/build_art.sh`); si no está disponible o falla, la tarea queda pendiente y se avisa al inicio del resumen. **Prohibido** sustituirlo por dibujo 2D (FR-001).
- Tras generar, abrir con Read cada PNG y corregir recortes, vacíos o piezas flotando; describir lo visto en el PR (FR-011).
- Al final de cada historia: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` deben pasar (FR-013).
- Los commits referencian la tarea (`T004: ...`).

---

## Phase 1: Setup

- [x] T001 Comprobar que `blender --version` da 4.2.0 (`art/BLENDER_VERSION`) y registrar en el PR que Cycles en CPU renderiza headless en el entorno y cuánto tarda por imagen (R1 de research.md)
- [x] T002 [P] Leer `art/reference/knight.py`, `art/reference/compose.py` y `art/reference/caballero.jpg` y listar los helpers a extraer (bisel, materiales, luces) en comentarios de cabecera de `art/kit.py`

---

## Phase 2: Foundational (bloquea todas las historias)

- [x] T003 Crear `art/style.py` con cámara (`TILT_DEG=60`, `YAW_DEG=45`), `TILE_W/H`, `TILE_SCALE`, luces (sol, relleno, contorno), escala y paleta (FR-009, data-model.md «Estilo común»)
- [x] T004 [P] Crear `art/kit.py` con helpers de modelado extraídos de `art/reference/knight.py`: cubo/cilindro con bisel, materiales (incl. `team*` blanco para máscara), articulaciones (FR-002)
- [x] T005 Adaptar `art/common.py` para usar `art/style.py`, pasar a Cycles en CPU con los ajustes de `art/reference/knight.py` (semilla fija; denoise solo si el resultado es reproducible, R1), mantener rejilla, máscara de equipo (R4) y escritura de `assets/art/catalog.json` con formato sin cambios (depende de T003, T004)
- [x] T006 [P] Crear `tests/test_art_frames.gd` que recorre `assets/art/catalog.json` y comprueba por celda: no vacía y, salvo `terrain/`, sin píxeles opacos en el borde; `anchor` dentro del fotograma (FR-010, data-model.md «Reglas»); iconos y paneles de `ui/` pueden ocupar toda su celda: ver decisión D2 pendiente de Noe; registrarlo en `tests/run_tests.gd`
- [x] T007 [P] Añadir test de regresión de claves en `tests/test_art_catalog.gd`: las claves de catálogo actuales (lista fija en el test) siguen existiendo (SC-004, contrato)
- [x] T008 Actualizar `art/check_repro.sh` para ejecutar la generación dos veces y comparar hashes de PNG, devolviendo «OK» o fallo (FR-016, SC-009)

**Checkpoint**: estilo común y tests listos.

---

## Phase 3: US1 — Aldeano con el estilo del caballero (P1) 🎯 MVP

**Objetivo**: aldeano completo con 11 animaciones × 8 direcciones, claves `unit/villager_<animación>` y máscara de equipo.

**Prueba independiente**: hoja de muestra revisada por Noe y partida con cada animación.

- [x] T009 [US1] Rehacer `art/models/villager.py`: cabeza, pelo, túnica (máscara `team*`), brazos, piernas, calzado, con biseles y articulaciones; animaciones reposo, caminar, talar, bayas, picar, construir, cultivar y caminar con carga (madera, comida, oro, piedra), 8 direcciones en orden `SpriteAnimator.DIRECTIONS` (FR-002, FR-003)
- [x] T010 [US1] Crear `art/showcase.py` que genera la hoja de muestra (aldeano en varias direcciones/animaciones junto al caballero de `art/reference/`) **a 64×32 y a 128×64** y la guarda en `specs/014-arte-estilo-caballero/showcase/` (FR-004, FR-014)
- [x] T011 [US1] Ejecutar `art/build_art.sh villager` y `blender --background --python art/showcase.py`; abrir con Read cada hoja y corregir T009 hasta que no haya recortes, cabezas ausentes ni piezas flotando (FR-011)
- [ ] T012 [US1] Ejecutar `art/check_repro.sh` y los tests (`test_art_frames`, regresión de claves, determinismo) para el aldeano (SC-003, SC-004, SC-009)
  - Nota: tests (`test_art_frames`, claves, determinismo) pasan; `art/check_repro.sh` aún falla por diferencias de unos pocos píxeles entre ejecuciones de Cycles (ver PR).
- [x] T013 [US1] Eliminar `art/gen_us3.gd` y su `.uid` (aldeano) tras comprobar con grep que nada lo referencia; actualizar `docs/ART.md` y `CREDITS.md` (FR-012, FR-017)
- [x] T014 [US1] Abrir PR `implement:` con la hoja de muestra, descripción de lo que se ve y la **decisión pendiente de resolución para Noe**. **PARADA: no empezar la Phase 4 hasta su aprobación** (FR-005)

**Checkpoint**: aldeano aprobado por Noe y resolución decidida (`TILE_SCALE` en `art/style.py`).

---

## Phase 4: US2 — Edificios (P1)

**Objetivo**: seis edificios que ocupan exactamente su huella, con etapas de obra, estados de granja y color de equipo.

**Prueba independiente**: construir cada edificio y revisar huella, etapas y estados.

- [ ] T015 [P] [US2] Rehacer `art/models/building.py`: centro urbano (3×3), casa, aserradero, molino y campamento de minería (2×2) con etapas de obra y terminado, `building/<tipo>` y `building/<tipo>_anim`, máscara de equipo; huellas desde `data/buildings.json` (FR-006)
- [ ] T016 [P] [US2] Rehacer `art/models/farm.py`: granja 3×3 con `building/farm_<estado>` (sembrada, creciendo, lista, agotada) y obra (FR-006)
- [ ] T017 [US2] Añadir en `tests/test_art_frames.gd` la comprobación de que cada edificio ocupa su huella sin invadir vecinas (SC-005; depende de T006)
- [ ] T018 [US2] Ejecutar `art/build_art.sh building` y `art/build_art.sh farm`, revisar cada PNG con Read y corregir (FR-011); ejecutar `art/check_repro.sh` y tests
- [ ] T019 [US2] Eliminar `art/gen_us2.gd` y su `.uid`; actualizar `docs/ART.md`; abrir PR `implement:` (FR-012)

---

## Phase 5: US3 — Terreno y recursos (P2)

**Objetivo**: hierba, tierra, agua con orilla (16 máscaras), árbol con tocón, bayas, oro y piedra con etapas de agotamiento.

**Prueba independiente**: abrir el mapa, agotar recursos y comprobar etapas y encaje sin huecos.

- [ ] T020 [P] [US3] Rehacer `art/models/terrain.py`: hierbas, tierra, agua con 16 máscaras de orilla, sin huecos ni bordes duros (FR-007)
- [ ] T021 [P] [US3] Rehacer `art/models/resources.py`: árbol y tocón, arbusto de bayas, oro y piedra con etapas lleno/medio/vacío (FR-007)
- [ ] T022 [US3] Ejecutar `art/build_art.sh terrain` y `art/build_art.sh resources`, revisar con Read, corregir; `art/check_repro.sh` y tests
- [ ] T023 [US3] Eliminar `art/gen_us1.gd` y su `.uid`; actualizar `docs/ART.md`; abrir PR `implement:` (FR-012)

---

## Phase 6: US4 — Efectos e iconos (P2)

**Objetivo**: polvo, astillas, chispas, iconos, retratos y marcadores en el nuevo estilo.

**Prueba independiente**: provocar cada efecto y revisar iconos, retratos y marcadores.

- [ ] T024 [P] [US4] Rehacer `art/models/effects.py` (polvo, astillas, chispas) (FR-008)
- [ ] T025 [P] [US4] Rehacer `art/models/icons.py`: iconos 24×24, retratos 48×48 y paneles 48×48 para 9-slice, claves `ui/<nombre>` (FR-008)
- [ ] T026 [P] [US4] Rehacer `art/models/ui_world.py` (marcadores del mundo) (FR-008)
- [ ] T027 [US4] Ejecutar `art/build_art.sh effects|icons|ui_world`, revisar con Read, corregir; `art/check_repro.sh` y tests
- [ ] T028 [US4] Eliminar `art/gen_us5.gd` y su `.uid`; actualizar `docs/ART.md`; abrir PR `implement:` (FR-012)

---

## Phase 7: US5 — Regeneración bajo demanda (P3)

**Objetivo**: workflow manual que regenera el arte y abre un PR. Solo con todo el arte aprobado (FR-015).

**Prueba independiente**: lanzarlo sin cambios produce arte idéntico.

- [ ] T029 [US5] Comprobar que US1–US4 están aprobadas y fusionadas; si no, no continuar (FR-015)
- [ ] T030 [US5] Escribir `art-regenerate.yml` (`workflow_dispatch`: instala Blender 4.2.0, ejecuta `art/build_art.sh` y `art/check_repro.sh`, abre PR) en `specs/014-arte-estilo-caballero/art-regenerate.yml` (el bot no puede subir `.github/workflows/`, R7)
- [ ] T031 [US5] Avisar a Noe en el PR para que suba el archivo a `.github/workflows/` y documentarlo en `docs/ART.md`

---

## Phase 8: Polish

- [ ] T032 Medir el peso de la exportación web (< 60 MB) (SC-008)
- [ ] T033 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd` completos (SC-007)
- [ ] T034 Seguir `quickstart.md` y jugar unos turnos viendo cada animación, etapa y estado
- [ ] T035 Comprobar que no quedan `art/gen_us*.gd` (SC-006) y que `CREDITS.md` está al día (FR-017)

---

## Dependencias

- Setup → Foundational → US1 → **aprobación de Noe** → US2 → US3 → US4 → US5 → Polish.
- US2–US4 podrían ir en paralelo técnicamente, pero se entregan en orden, un PR por historia.
- Paralelos: T002; T004 y T006/T007; T015/T016; T020/T021; T024–T026.

## Estrategia

MVP = Phase 1–3 (aldeano + hoja de muestra), detenerse y esperar a Noe. Entrega incremental: un PR por historia; el arte 006 se mantiene hasta ser sustituido (juego siempre jugable).
