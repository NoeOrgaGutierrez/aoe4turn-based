# Tasks: Todo el arte con el estilo del explorador

**Input**: `specs/017-arte-estilo-explorador/` (plan.md, spec.md, research.md, data-model.md, contracts/art-sheets.md, quickstart.md)

**Tests**: no se piden tests nuevos (no hay reglas nuevas). La verificación es el **bucle de arte** (generar → validar → abrir cada vista de `.arte/` → critica en `.arte/revision.md` → corregir, mínimo 2 rondas), `validar.gd` y los tests existentes.

**Formato**: `- [ ] T### [P?] [US#] Descripción con ruta`. `[P]` = se puede hacer en paralelo (otro archivo, sin depender de tareas sin terminar).

## Reglas comunes a toda tarea de arte

- Antes de dibujar: abrir `art/reference/estilo-isometrico.png`, leer `docs/ART.md` y copiar el ejemplo más parecido de `art/codigo/ejemplos/`.
- Cada script declara en `hojas()` el mismo `tamano`, `ancla`, `fotogramas`, `direcciones`, `fps` y `bucle` que la entrada actual de `assets/art/catalog.json` (FR-002, R1). No se añaden ni quitan claves.
- Bucle de arte por asset: `godot --headless --script art/codigo/generar.gd -- <asset>` y `godot --headless --script art/codigo/validar.gd -- <asset>`; leer con Read todas las vistas de `.arte/`; apuntar la crítica por ronda en `.arte/revision.md`.
- Cierre de cada historia (cada una es un PR `implement:` propio): `godot --headless --import` y `godot --headless --script tests/run_tests.gd` en verde, y `godot --headless --script art/codigo/validar.gd` global.
- No editar PNG a mano. Resumir las rondas en la descripción del PR.

---

## Phase 1: Setup

- [x] T001 Anotar la línea base: ejecutar `godot --headless --script tests/run_tests.gd` y `godot --headless --script art/codigo/validar.gd` sobre `develop` y registrar en `.arte/revision.md` qué pasa ya antes de tocar nada
- [x] T002 [P] Volcar de `assets/art/catalog.json` las medidas (frame_size, anchor, frames, directions, fps, loop) de todas las claves de `data-model.md` a una tabla en `.arte/medidas.md`, para copiarlas en cada script

---

## Phase 2: Foundational

- [x] T003 Revisar `art/codigo/generar.gd` y `art/codigo/lib/assets.gd`: confirmar que generar un solo asset reescribe solo sus claves y su entrada de catálogo sin tocar el resto (R6, FR-011); si no, corregirlo ahí

**Checkpoint**: se puede regenerar un asset suelto sin alterar el resto del catálogo.

---

## Phase 3: User Story 1 - Aldeano quieto, andando y cargando (P1) 🎯 MVP

**Goal**: aldeano en `idle`, `walk` y `walk_food/wood/gold/stone`, 8 direcciones, mismo estilo que el explorador.

**Independent Test**: aldeano y explorador juntos en el mapa; revisar direcciones, cargas y fotogramas de andar.

- [x] T004 [US1] Crear `art/codigo/unidades/aldeano.gd` sobre `art/codigo/lib/unidad.gd` y `art/codigo/unidades/scout.gd`: paleta propia de campesino (≤ 32 colores, sin capa), color de equipo en el jubón; hojas `unit/villager_idle` y `unit/villager_walk` (64×72, ancla 32,56, 8 direcciones)
- [x] T005 [US1] Añadir en `art/codigo/unidades/aldeano.gd` las hojas `unit/villager_walk_food`, `_wood`, `_gold` y `_stone` con la carga visible y reconocible (a la espalda o en brazos)
- [x] T006 [US1] Bucle de arte (≥ 2 rondas) del aldeano junto a `scout`: comprobar que se distinguen a primera vista, que son la misma persona en todos los fotogramas y direcciones y que el color de jugador se lee; apuntar en `.arte/revision.md`
- [x] T007 [US1] Cierre: `godot --headless --import`, `godot --headless --script tests/run_tests.gd` y `validar.gd` global en verde; commit y push

**Checkpoint**: aldeano andando y cargando con el estilo nuevo; los trabajos siguen con el dibujo anterior.

---

## Phase 4: User Story 2 - Aldeano trabajando (P1)

**Goal**: `chop`, `mine`, `build`, `berries`, `farm` con la misma persona y una herramienta/gesto distinto.

**Independent Test**: aldeanos en cada trabajo comparados con el aldeano andando.

**Depende de**: US1.

- [x] T008 [US2] Añadir a `art/codigo/lib/unidad.gd` los ciclos de trabajo necesarios (golpe de hacha, picar, martillear, recoger, azadón) sin cambiar los de `scout.gd`
- [x] T009 [US2] Añadir en `art/codigo/unidades/aldeano.gd` las hojas `unit/villager_chop`, `_mine`, `_build`, `_berries` y `_farm` con las medidas del catálogo
- [x] T010 [US2] Bucle de arte (≥ 2 rondas) de los cinco trabajos junto al aldeano de US1: misma persona, trabajo reconocible a tamaño de juego; apuntar en `.arte/revision.md`
- [x] T011 [US2] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 5: User Story 3 - Casa (P2)

**Goal**: casa con 4 fases de obra, animación, icono y retrato; fija el detalle de los demás edificios.

**Independent Test**: casa junto al explorador y un aldeano; recorrer la obra fase a fase.

- [x] T012 [US3] Anotar en `.arte/revision.md` los elementos de detalle del dibujo actual de `building/house` (textura, puertas, ventanas, objetos, vegetación) antes de reemplazarlo (SC-006)
- [x] T013 [US3] Crear los helpers compartidos (bloque, tejado, puerta, ventanas, barriles, matas) en `art/codigo/lib/` a partir de `art/codigo/ejemplos/cabana.gd`
- [x] T014 [US3] Crear `art/codigo/edificios/casa.gd`: `building/house` (128×160, ancla 64,128, 4 celdas de obra de la feature 016 con el suelo fijo) y `building/house_anim` (3 fotogramas); emitir también `ui/house` (24×24) y `ui/portrait_house` (48×48) desde el mismo dibujo (R4, FR-008)
- [x] T015 [US3] Bucle de arte (≥ 2 rondas): casa junto al explorador y un aldeano; comprobar huella en `data/buildings.json` y detalle ≥ T012; apuntar en `.arte/revision.md`
- [x] T016 [US3] Actualizar las sumas de `house` en `tests/data/building_checksums.json` (FR-013) y avisarlo en el PR
- [x] T017 [US3] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 6: User Story 4 - Aserradero (P2)

**Depende de**: US3 (helpers y nivel de detalle).

- [x] T018 [US4] Anotar los elementos de detalle actuales de `building/lumber_camp` en `.arte/revision.md`
- [x] T019 [US4] Crear `art/codigo/edificios/aserradero.gd`: `building/lumber_camp` y `_anim` (128×160, ancla 64,128, 4 y 3 celdas), `ui/lumber_camp` y `ui/portrait_lumber_camp`, reutilizando los helpers de T013
- [x] T020 [US4] Bucle de arte (≥ 2 rondas) comparando con la casa (no menos detalle, se reconoce como aserradero); fases que anticipan el edificio
- [x] T021 [US4] Actualizar las sumas de `lumber_camp` en `tests/data/building_checksums.json`
- [x] T022 [US4] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 7: User Story 5 - Molino (P2)

**Depende de**: US3.

- [x] T023 [US5] Anotar los elementos de detalle actuales de `building/mill` en `.arte/revision.md`
- [x] T024 [US5] Crear `art/codigo/edificios/molino.gd`: `building/mill` y `_anim` (128×160, ancla 64,128), `ui/mill` y `ui/portrait_mill`
- [x] T025 [US5] Bucle de arte (≥ 2 rondas) comparando con la casa; fases que anticipan el edificio
- [x] T026 [US5] Actualizar las sumas de `mill` en `tests/data/building_checksums.json`
- [x] T027 [US5] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 8: User Story 6 - Campamento minero (P2)

**Depende de**: US3.

- [x] T028 [US6] Anotar los elementos de detalle actuales de `building/mining_camp` en `.arte/revision.md`
- [x] T029 [US6] Crear `art/codigo/edificios/campamento_minero.gd`: `building/mining_camp` y `_anim` (128×160, ancla 64,128), `ui/mining_camp` y `ui/portrait_mining_camp`; se ve que es de oro y de piedra con detalles dibujados en el mismo dibujo (montones de oro y de piedra), sin clave nueva en el catálogo (decisión D1 de Noe)
- [x] T030 [US6] Bucle de arte (≥ 2 rondas) comparando con la casa; fases que anticipan el edificio
- [x] T031 [US6] Actualizar las sumas de `mining_camp` en `tests/data/building_checksums.json`
- [x] T032 [US6] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 9: User Story 7 - Centro urbano (P2)

**Depende de**: US3.

- [x] T033 [US7] Anotar los elementos de detalle actuales de `building/town_center` en `.arte/revision.md`
- [x] T034 [US7] Crear `art/codigo/edificios/centro_urbano.gd`: `building/town_center` y `_anim` (192×192, ancla 96,144), `ui/town_center` y `ui/portrait_town_center`; destaca como edificio principal
- [x] T035 [US7] Bucle de arte (≥ 2 rondas) comparando con la casa; fases que anticipan el edificio
- [x] T036 [US7] Actualizar las sumas de `town_center` en `tests/data/building_checksums.json`
- [x] T037 [US7] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 10: User Story 8 - Granja (P2)

**Depende de**: US3 (al menos un edificio redibujado).

- [x] T038 [US8] Anotar los elementos de detalle actuales de `building/farm*` en `.arte/revision.md`
- [x] T039 [US8] Crear `art/codigo/edificios/granja.gd`: `building/farm` (4 celdas de obra), `farm_planted`, `farm_growing`, `farm_ready`, `farm_depleted` (192×112, ancla 96,64), `ui/farm` y `ui/portrait_farm`
- [x] T040 [US8] Bucle de arte (≥ 2 rondas): estados seguidos que se entienden sin leer; fases de obra que anticipan la granja; junto a un edificio ya redibujado
- [x] T041 [US8] Actualizar las sumas de `farm` (si existen) en `tests/data/building_checksums.json` (la granja no tiene `_anim`, así que no hay sumas que actualizar)
- [x] T042 [US8] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 11: User Story 9 - Árboles, bayas y minas (P2)

**Independiente** de las demás historias salvo el aldeano para la comparación de escala.

- [x] T043 [P] [US9] Crear `art/codigo/recursos/arboles.gd`: `resource/tree_0`, `tree_1`, `tree_2` con 4 etapas de vaciado, medidas del catálogo
- [x] T044 [P] [US9] Crear `art/codigo/recursos/bayas.gd`: `resource/berry_bush` con 4 etapas
- [x] T045 [P] [US9] Crear `art/codigo/recursos/minas.gd`: `resource/gold_mine` y `resource/stone_mine` con 4 etapas
- [x] T046 [US9] Bucle de arte (≥ 2 rondas): cada recurso lleno, a medias y casi agotado junto a un aldeano; se reconoce igual de bien que antes
- [x] T047 [US9] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 12: User Story 10 - Terreno (P3)

- [x] T048 [US10] Ampliar `art/codigo/lib/texturas.gd` si hace falta (ruido determinista de semilla fija, recorte de orillas)
- [x] T049 [P] [US10] Crear `art/codigo/terreno/hierba.gd`: `terrain/grass_0..2` (64×32, ancla 32,16)
- [x] T050 [P] [US10] Crear `art/codigo/terreno/tierra.gd`: `terrain/dirt`
- [x] T051 [P] [US10] Crear `art/codigo/terreno/agua.gd`: `terrain/water` (16 fotogramas, bucle sin saltos)
- [x] T052 [US10] Bucle de arte (≥ 2 rondas) sobre un mapa grande: sin repetición evidente, bordes encajan, agua sin saltos
- [x] T053 [US10] Cierre: import, `tests/run_tests.gd` (incluye `test_art_determinism`) y `validar.gd` global en verde; commit y push

---

## Phase 13: User Story 11 - Niebla de guerra (P3)

**Depende de**: US10 (encajar con el terreno).

- [ ] T054 [US11] Crear `art/codigo/terreno/niebla.gd`: `terrain/fog` (32 fotogramas) con bordes recortados por código
- [ ] T055 [US11] Bucle de arte (≥ 2 rondas): zonas exploradas y no exploradas, borde que encaja con el terreno
- [ ] T056 [US11] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 14: User Story 12 - Interfaz (P3)

**Depende de**: US1 (retrato del aldeano); los iconos de edificios ya salen en sus historias.

- [ ] T057 [P] [US12] Crear `art/codigo/interfaz/iconos.gd`: `ui/food`, `ui/wood`, `ui/gold`, `ui/stone`, `ui/population`, `ui/cancel`, `ui/rally` (24×24)
- [ ] T058 [P] [US12] Emitir desde `art/codigo/unidades/aldeano.gd` `ui/villager`, `ui/portrait_villager` e `icon/villager` a partir del dibujo del mapa (FR-008)
- [ ] T059 [P] [US12] Crear `art/codigo/interfaz/paneles.gd`: `ui/panel_wood` y `ui/panel_stone`
- [ ] T060 [US12] Bucle de arte (≥ 2 rondas): menú de cada edificio y del aldeano junto al mapa; textos legibles sobre los paneles
- [ ] T061 [US12] Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Phase 15: Polish (último PR)

- [ ] T062 Comprobar que no queda código ni referencias a `art/ia/` (`grep -r "art/ia" .`) y que todas las claves del catálogo salen de un script (SC-001)
- [ ] T063 [P] Quitar de `CREDITS.md` las herramientas del arte anterior (FLUX, ComfyUI, Quaternius) (FR-014)
- [ ] T064 [P] Quitar de `docs/ART.md` el párrafo del arte anterior sin script
- [ ] T065 Captura final del mapa con explorador, aldeanos, edificios, recursos y terreno para que Noe valide SC-002 y SC-003
- [ ] T066 Cierre: import, `tests/run_tests.gd` y `validar.gd` global en verde; commit y push

---

## Dependencias y orden

- Phase 1 → 2 → historias. US1 → US2. US3 antes de US4–US8. US8 tras algún edificio (US3). US9, US10 independientes; US11 tras US10; US12 tras US1.
- Cada historia = un PR; el juego arranca tras cada fusión (FR-011).

## Paralelo

- Decisión D2 de Noe: las historias se fusionan de una en una. Tras US3: US4, US5, US6, US7 y US8 pueden prepararse en paralelo (archivos distintos), pero se fusionan de una en una porque comparten `tests/data/building_checksums.json` y `assets/art/catalog.json`.
- US9, US10 y partes de US12 son independientes de los edificios.
- Dentro de US9, US10 y US12 las tareas `[P]` son scripts distintos.

## Estrategia

MVP = US1 (aldeano quieto, andando y cargando): fija diseño y paleta de las personas. Después US2, US3 (fija el detalle de edificios) y el resto por prioridad.
