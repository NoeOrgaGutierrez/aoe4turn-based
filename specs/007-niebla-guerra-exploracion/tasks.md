# Tasks: Niebla de guerra y exploración

**Input**: `specs/007-niebla-guerra-exploracion/` (plan.md, spec.md, research.md, data-model.md, contracts/game-session.md, quickstart.md)

**Tests**: obligatorios (principio III de la constitución): `tests/test_vision.gd`, `tests/test_scout.gd` y ajustes a los existentes (research §9). Se ejecutan con `godot --headless --import` y `godot --headless --script tests/run_tests.gd`.

**Organización**: tareas agrupadas por historia. Las dos historias de arte (US5a niebla, US5b explorador) son pequeñas, van seguidas y cada una tiene su tarea de `art/ia/pedido.txt`: el piloto las junta en un solo PR de arte. Las tareas de dibujo las ejecuta el workflow *Arte IA* (no se esperan ni se ejecutan a mano) y quedan sin marcar hasta que el flujo sube las hojas y borra `art/ia/pedido.txt`; `sdd-guard` falla mientras exista el pedido, no se borra a mano.

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: se puede hacer en paralelo (archivos distintos, sin dependencias pendientes)

---

## Phase 1: Setup (datos y utilidades)

- [x] T001 Añadir `vision` y `can_work` a `villager`, y la unidad `scout` (movimiento 8, `carry_capacity` 0, `gather_rate` a 0, `vision` 8, `can_work` false, `cost`, `train_turns`) en `data/units.json` (data-model «Datos»)
- [x] T002 [P] Añadir `vision` por edificio (`town_center` 8; `house`, `lumber_camp`, `mill`, `mining_camp`, `farm` 3) en `data/buildings.json`
- [x] T003 [P] Añadir `site_vision` (2) e `initial_scouts` (1) en `data/game_config.json`
- [x] T004 Añadir `vision_radius(kind)`, `site_vision()`, `can_work(kind)`, `initial_scouts()` y la validación (`vision` entero ≥ 1, `can_work` booleano, `scout.move_per_turn ≥ 2 × villager.move_per_turn`, `scout.carry_capacity == 0`, ningún edificio produce `scout`) en `src/sim/game_data.gd`; cubrirlo en `tests/test_game_data.gd` (FR-002, FR-008, SC-003)

---

## Phase 2: Foundational (núcleo `Vision`)

**⚠️ Bloquea todas las historias**

- [x] T005 Crear `src/sim/vision.gd` (`RefCounted`): `explored`/`visible` (`PackedByteArray`), `seen_resources`, `seen_buildings`, `create`, `cell_state`, `is_visible`, `is_explored`, `knows_resource`, `knows_building`, `footprint_explored`, `update(state, data)` con radio circular `dx²+dy² ≤ r²` recortado al mapa, edificio desde la casilla de huella más cercana, obra con `site_vision`; `to_dict`/`from_dict` (explored en base64, listas ordenadas por id). Campos y reglas según `data-model.md` (`Vision.explored`, `Vision.visible`, `Vision.seen_resources`, `Vision.seen_buildings`)
- [x] T006 Integrar en `src/sim/game_state.gd`: `var vision: Vision`, clave `vision` en `to_dict()`, `from_dict` la restaura y llama a `update`; un guardado sin la clave recalcula desde cero (research §5)
- [x] T007 [P] Añadir el helper `reveal_all(state)` en `tests/base_test.gd` (research §9)

**Checkpoint**: `Vision` existe y se puede serializar; aún no se llama en la partida.

---

## Phase 3: US1 — Empiezo viendo solo lo que rodea a mi gente (P1) 🎯 MVP

**Objetivo**: partida nueva con solo el entorno inicial visible; el resto en negro.

**Prueba independiente**: crear partida con semilla 42 y comprobar que solo las casillas dentro del radio de unidades y edificios iniciales son visibles (SC-001).

- [x] T008 [US1] En `src/sim/map_generator.gd`: crear `state.vision`, generar `initial_scouts` exploradores en el anillo del centro urbano tras los aldeanos y llamar a `Vision.update` al final; el anillo debe tener casillas libres para `initial_villagers + initial_scouts` (ajustar la comprobación de tamaño del anillo, hoy solo cuenta aldeanos) (FR-005, FR-009)
- [x] T009 [US1] Tests en `tests/test_vision.gd`: solo visibles las casillas dentro del radio inicial (SC-001), solapes, borde del mapa recortado, misma semilla → mismo resultado, `visible ⊆ explored`
- [x] T010 [US1] Ajustar tests existentes por el explorador inicial y la clave `vision` (`tests/test_map_generator.gd`, `tests/test_determinism.gd`, `tests/test_serialization.gd`, población inicial) y usar `reveal_all` donde recolección/construcción queden fuera de la visión inicial (research §9; FR-015)
- [x] T011 [US1] Crear `src/ui/art/fog_layer.gd` (`TileMapLayer`) con tiles planos generados en código para negro y oscurecido, máscara de 4 vecinos cardinales como `ArtVariation.shore_mask`, reescrita solo al cambiar el estado (research §8); añadirla a `src/ui/iso_map_view.gd`
- [x] T012 [US1] En `src/ui/iso_map_view.gd` y `src/ui/hud.gd`: no dibujar ni listar recursos y edificios de casillas nunca vistas (FR-006); leer la visión del estado al terminar la animación del turno (contrato «Señales y turno»)

**Checkpoint**: la partida nueva se ve en negro salvo el entorno inicial; tests verdes.

---

## Phase 4: US2 — Explorar descubre el mapa y deja memoria (P1)

**Objetivo**: recalcular al final de cada turno, mantener lo explorado y recordar lo visto.

**Prueba independiente**: mover una unidad a una zona nueva y volver: pasa a visible, luego a explorada, nunca a nunca vista (SC-002).

- [x] T013 [US2] Llamar a `Vision.update` al final de `TurnResolver.resolve` (posiciones ya resueltas, antes de `turn += 1`) en `src/sim/turn_resolver.gd`; implementar en `vision.gd` la memoria (instantánea de recursos y edificios con alguna casilla visible; borrado si desaparece estando visible; conservación si no es visible) (FR-003, FR-004, FR-007)
- [x] T014 [US2] Tests en `tests/test_vision.gd`: descubrir y alejarse (SC-002, nunca se pierde lo explorado), recurso agotado fuera de vista conservado en memoria, obra que avanza se actualiza al volver a verla, obra cancelada o unidad perdida (exploración se mantiene), guardar/cargar (SC-005), misma semilla y órdenes → mismo `explored` por turno (SC-006)
- [x] T015 [US2] En `src/ui/iso_map_view.gd`: dibujar recursos y edificios desde `seen_resources`/`seen_buildings` donde no hay visión actual, sin dibujar unidades ahí (FR-007); en `src/ui/selection_controller.gd`: no seleccionar lo desconocido

**Checkpoint**: explorar y recordar funciona de extremo a extremo con niebla de tonos planos.

---

## Phase 5: US3 — Un explorador rápido para descubrir el mapa (P1)

**Objetivo**: el explorador se mueve más, ve más lejos y no hace tareas económicas.

**Prueba independiente**: hay un explorador inicial, recorre ≥ 2× casillas por turno que un aldeano y rechaza las órdenes económicas (SC-003).

- [x] T016 [US3] En `src/game_session.gd`: `order_gather`, `order_build`, `order_help_build` y `order_farm` filtran unidades con `can_work == false` (sin capaces → `cannot_work`; las capaces de la selección reciben la orden); el depósito automático no aplica al explorador; `order_gather` devuelve `{ok, reason}` (contrato)
- [x] T017 [US3] En `src/sim/building.gd`: `can_build` añade `not_a_builder` (unidad sin `can_work`) tras las comprobaciones actuales
- [x] T018 [P] [US3] En `src/ui/hud.gd` y `src/ui/selection_controller.gd`: el explorador se muestra distinto del aldeano y solo ofrece el movimiento (FR-010); mostrar el motivo de rechazo `cannot_work`
- [x] T019 [US3] Tests en `tests/test_scout.gd`: un explorador inicial, movimiento ≥ 2× aldeano, descubre al final del turno el radio de su posición final, rechaza recolectar/construir/trabajar/depositar con `cannot_work` sin cambiar el estado, cuenta como población (SC-003)

**Checkpoint**: US1–US3 completas; MVP jugable.

---

## Phase 6: US4 — Las órdenes respetan lo que sé del mapa (P2)

**Objetivo**: no construir ni recolectar a ciegas, pero sí explorar.

**Prueba independiente**: construir sobre casillas nunca vistas se rechaza y mover a una casilla nunca vista se acepta (SC-004).

- [x] T020 [US4] En `src/sim/building.gd` y `src/game_session.gd`: `can_build` devuelve `unexplored` si alguna casilla de la huella es nunca vista (tras `out_of_bounds`), sin gastar recursos; `order_gather` exige `knows_resource`; `order_farm` y `order_help_build` exigen edificio conocido (`unexplored`); `set_rally_point` con id desconocido se trata como casilla (FR-011, FR-012)
- [x] T021 [US4] En `src/sim/turn_resolver.gd`: `_next_resource` solo considera recursos con `knows_resource(id)` (research §7)
- [x] T022 [US4] Tests en `tests/test_scout.gd`: construir en zona nunca vista rechazado con `unexplored` y sin gasto, moverse a nunca vista aceptado sin revelar el camino, recolectar recurso desconocido rechazado, recurso explorado sin visión aceptado y reglas de agotado de 004 al llegar, `_next_resource` no elige recursos no vistos (SC-004)
- [x] T023 [P] [US4] Test de rendimiento en `tests/test_performance.gd`: turno 64×64 con ~30 unidades y los edificios < 2 s con niebla (SC-008)

**Checkpoint**: reglas completas con niebla de tonos planos; todos los tests pasan.

---

## Phase 7: US5a — Arte de la niebla (P3)

**Objetivo**: hoja de niebla con frontera suave (2 niveles × 16 máscaras).

**Prueba independiente**: captura del mapa con las tres clases de casilla; la frontera no parece rombos aislados.

- [ ] T024 [US5a] Escribir la guía y la descripción de la hoja de niebla en `art/ia/` (`guides.py`/`sheets.py`) y su entrada en `art/ia/pedido.txt`; comprobar las guías con `python3 art/ia/trabajos.py planificar /tmp/plan`, abrir las de `/tmp/plan/guias/` y deshacer lo provisional con `git checkout -- assets/art` (borrar lo nuevo)
- [ ] T025 [US5a] Adaptar `src/ui/art/fog_layer.gd` y `src/ui/art/art_catalog.gd` para cargar la hoja de niebla cuando exista, conservando los tonos planos como alternativa mientras no esté; ajustar `tests/test_art_catalog.gd` (FR-016). **No depende del dibujo para el código**
- [ ] T026 [US5a] (Arte IA) Dibujar la hoja de niebla, revisarla y subirla a `assets/art/`; el flujo borra `art/ia/pedido.txt` (no marcar a mano)

---

## Phase 8: US5b — Arte del explorador (P3)

**Objetivo**: explorador quieto y andando, misma paleta que el aldeano y color de equipo visible.

**Prueba independiente**: captura del explorador quieto y andando coherente con el aldeano.

- [ ] T027 [US5b] Escribir la guía y la descripción del explorador (quieto y andando, paleta del aldeano de 014) en `art/ia/` y su entrada en el mismo `art/ia/pedido.txt` (muy por debajo de 100 imágenes); comprobar guías con `python3 art/ia/trabajos.py planificar /tmp/plan` y deshacer lo provisional con `git checkout -- assets/art`. Si el pedido lleva `poses`, instalar Blender antes con `bash scripts/install-blender-ci.sh`
- [ ] T028 [US5b] Registrar el explorador en `src/ui/art/art_catalog.gd` y `src/ui/art/visual_state.gd` (kind `scout`, fotogramas quieto y andando, color de equipo) y ajustar `tests/test_art_catalog.gd`, `tests/test_art_frames.gd` y `tests/test_no_placeholders.gd`
- [ ] T029 [US5b] (Arte IA) Dibujar el explorador, revisarlo y subirlo a `assets/art/`; el flujo borra `art/ia/pedido.txt` (no marcar a mano)

---

## Phase 9: Polish

- [ ] T030 [P] Actualizar `docs/` si procede (nueva unidad y niebla) y confirmar en `CREDITS.md` que no hay recursos externos nuevos
- [ ] T031 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd` y validar el `quickstart.md` (manual tras las historias de arte), incluida SC-007 (descubrir un tercio del mapa con el explorador en menos de 15 turnos; comprobación manual, no test automático) y la lectura visual de las tres clases de casilla

---

## Dependencias y orden

- Phase 1 → Phase 2 → US1 → US2 → US3 → US4 → US5a → US5b → Polish.
- US1 y US2 comparten `vision.gd` y `iso_map_view.gd`; US3 y US4 comparten `game_session.gd` y `building.gd` (no en paralelo entre ellas).
- US5a y US5b solo dependen del código previo y entre sí no: van seguidas para que un solo PR de arte dibuje ambas con un único `pedido.txt`.
- Paralelo: T002/T003, T007, T018, T023, T030.

## Estrategia

- **MVP**: Setup + Foundational + US1 + US2 + US3 (explorar con niebla de tonos planos).
- Entrega incremental: US4 (reglas), después el arte (US5a y US5b), que no bloquea la jugabilidad.
