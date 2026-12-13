# Tasks: Fases de obra propias de cada edificio

**Input**: `specs/016-fases-obra-edificios/` (spec.md, plan.md, research.md, data-model.md, contracts/art-sheets.md, quickstart.md)

**Tests**: la spec exige que los edificios terminados queden idénticos píxel a píxel (FR-004, SC-003): se incluye un test de «mismos píxeles» (R3). No hay reglas de juego nuevas (FR-007).

**Organización**: una historia = un PR, en el orden casa, aserradero, campamento minero; molino y centro urbano van juntos en el último PR, con un solo `pedido.txt` (FR-009). Las tareas de **dibujo** las ejecuta el workflow *Arte IA* (no se esperan ni se ejecutan a mano): quedan sin marcar hasta que el flujo sube las hojas y borra `art/ia/pedido.txt`.

## Formato: `- [ ] T### [P?] [US?] Descripción con ruta`

## Convenciones

- Prohibido sustituir el arte de IA por dibujo 2D o por código sin ejecutar (FR-008).
- Comprobar las guías con `python3 art/ia/trabajos.py planificar /tmp/plan`, abrir `/tmp/plan/guias/` y luego `git checkout -- assets/art` y borrar lo nuevo.
- Al revisar el arte, abrir con Read cada imagen y corregir recortes, vacíos o piezas flotando; describir lo visto en el issue (SC-002).
- Antes de cada PR con código: `godot --headless --import` y `godot --headless --script tests/run_tests.gd`.
- `sdd-guard` falla mientras exista `art/ia/pedido.txt`; no se borra a mano.
- Todas las casillas de una historia quedan marcadas en su PR antes de fusionar (el piloto automático relanza la primera fase con casillas sin marcar); las de dibujo las marca la revisión del arte al subir las hojas. La aprobación de Noe (`/aprobar`) y las pruebas manuales no llevan casilla.
- Todo recurso externo nuevo, solo gratuito, se registra en `CREDITS.md` (FR-008).

---

## Phase 1: US1 — Casa (P1) 🎯 MVP

**Objetivo**: media obra con zócalo de piedra y entramado a media altura; obra avanzada con muros de entramado y armazón del tejado a dos aguas, sin cubierta.

**Prueba independiente**: ver fases 1 y 2 de una casa sin texto y comparar con la terminada; test de «mismos píxeles» en verde.

**Preparación (va con la casa, en el mismo PR)**: modo `--obra`, guías propias y test de «mismos píxeles».

- [x] T001 Calcular y guardar en `tests/data/building_checksums.json` la suma de verificación (celda 3, máscara, `_anim`, icono `ui/<kind>` y retrato `ui/portrait_<kind>`) de house, lumber_camp, mill y town_center, y de `mining_camp` solo la huella (alfa de la base) y el estandarte (máscara), desde el estado actual de `develop` (R3)
- [x] T002 Añadir el modo `--obra` a `art/ia/buildings.py`: lee la hoja y la máscara actuales de `assets/art/building/<kind>.png`, sustituye solo las celdas 1 y 2 y reescribe ambas; conserva celda 0, celda 3 y `_anim` (R2, FR-004, FR-006)
- [x] T003 Añadir a `art/ia/buildings.py` la opción `--terminado` (solo con `--obra` y `mining_camp`): rehace además la celda 3, monta `_anim` desde ella y deja los PNG listos para que `icons.py mining_camp` genere icono y retrato sin IA extra (R2, FR-010; depende de T002)
- [x] T004 [P] Hacer que `art/ia/guides.py` permita guías de fase 1 y 2 propias por edificio sin pasar por `_site`, compartiendo solo `_posts` y el solar (plan «Diseño por historia»)
- [x] T005 [P] Crear `tests/test_building_phases.gd` con la comprobación de «mismos píxeles» contra `tests/data/building_checksums.json` (T001) y que ningún píxel opaco de las celdas 1 y 2 salga de la celda (data-model «Invariantes»); registrarlo en `tests/run_tests.gd` si hace falta (R3, FR-004, SC-003)
- [x] T006 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd`: todo pasa con el arte actual (depende de T001–T005)

**Casa**:

- [x] T007 [US1] Escribir en `art/ia/guides.py` las guías de fase 1 y 2 de `house` (plan, fila 1)
- [x] T008 [US1] Escribir en `art/ia/buildings.py` las descripciones de fase 1 y 2 de `house`, con entramado de madera y sin caseta de piedra (FR-001, FR-002)
- [x] T009 [US1] Escribir `art/ia/pedido.txt` con `buildings --obra house`, comprobar las guías con `trabajos.py planificar /tmp/plan` y deshacer lo provisional con `git checkout -- assets/art` (quickstart 1)
- [x] T010 [US1] Push, abrir el PR `implement:` con el aviso de que el arte está en camino (CLAUDE.md, Arte)
- [x] T011 [US1] (flujo *Arte IA*) Dibujar `assets/art/building/house.png` y `house_mask.png` celdas 1 y 2; revisar cada imagen con Read y subir las hojas (FR-001, FR-003, SC-002)
- [x] T012 [US1] Tras la subida de las hojas, confirmar que `godot --headless --script tests/run_tests.gd` pasa

> Aprobación: Noe aprueba con `/aprobar` en el issue (SC-004) después; no es una casilla.

**Checkpoint**: casa entregada; las lecciones se aplican a las historias siguientes.

---

## Phase 2: US2 — Aserradero (P2)

**Objetivo**: postes gruesos y troncos en la media obra; armazón del tejado del cobertizo completo en la avanzada, sin muros de piedra.

**Prueba independiente**: construir un aserradero y ver sus fases 1 y 2.

- [x] T013 [P] [US2] Guías de fase 1 y 2 de `lumber_camp` en `art/ia/guides.py`
- [x] T014 [P] [US2] Descripciones de fase 1 y 2 de `lumber_camp` en `art/ia/buildings.py`
- [x] T015 [US2] `art/ia/pedido.txt` con `buildings --obra lumber_camp`, comprobar guías y deshacer lo provisional
- [x] T016 [US2] Push y PR `implement:`, aviso de arte en camino
- [x] T017 [US2] (flujo *Arte IA*) Dibujar y subir `assets/art/building/lumber_camp.png` y `lumber_camp_mask.png` celdas 1 y 2; revisar con Read
- [x] T018 [US2] Tests en verde tras subir las hojas

> Aprobación: Noe aprueba con `/aprobar` en el issue (SC-004) después; no es una casilla.

---

## Phase 3: US3 — Campamento minero (P3)

**Objetivo**: muros bajos de piedra con montones de piedra y luego cerchas completas; terminado con oro y piedra equilibrados (FR-010).

**Prueba independiente**: ver fases 1 y 2, el edificio terminado, su animación, icono y retrato.

- [x] T019 [P] [US3] Guías de fase 1, 2 y 3 de `mining_camp` en `art/ia/guides.py` (fase 3: montón y vagoneta de oro y de piedra de tamaño parecido; conserva caseta, huella y estandarte, R6)
- [x] T020 [P] [US3] Descripciones de fase 1, 2 y 3 de `mining_camp` en `art/ia/buildings.py`, con los colores `GOLD` y `ROCK`
- [x] T021 [US3] `art/ia/pedido.txt` con `buildings --obra --terminado mining_camp` e `icons mining_camp` (3 imágenes), comprobar guías y deshacer lo provisional
- [x] T022 [US3] Push y PR `implement:`, aviso de arte en camino
- [x] T023 [US3] (flujo *Arte IA*) Dibujar y subir `building/mining_camp.png`, `_mask.png`, `_anim`, `ui/mining_camp` y `ui/portrait_mining_camp`; revisar con Read, que oro y piedra pesen parecido (SC-005)
- [x] T024 [US3] Tests en verde tras subir las hojas (huella y estandarte conservados)

> Aprobación: Noe aprueba con `/aprobar` en el issue (SC-004) después; no es una casilla.

---

## Phase 4: US4 — Molino (P4)

**Objetivo**: base circular de piedra que sube; torre redonda a media altura con armazón cónico.

**Prueba independiente**: construir un molino y ver sus fases 1 y 2.

- [ ] T025 [P] [US4] Guías de fase 1 y 2 de `mill` en `art/ia/guides.py`
- [ ] T026 [P] [US4] Descripciones de fase 1 y 2 de `mill` en `art/ia/buildings.py`
- [ ] T027 [US4] `art/ia/pedido.txt` con `buildings --obra mill`, comprobar guías y deshacer lo provisional
- [ ] T028 [US4] Push y PR `implement:`, aviso de arte en camino
- [ ] T029 [US4] (flujo *Arte IA*) Dibujar y subir `assets/art/building/mill.png` y `mill_mask.png` celdas 1 y 2; revisar con Read
- [ ] T030 [US4] Tests en verde tras subir las hojas

> Aprobación: Noe aprueba con `/aprobar` en el issue (SC-004) después; no es una casilla.

---

## Phase 5: US5 — Centro urbano (P5)

**Objetivo**: planta ancha con muros bajos y arranque de torre; luego planta casi cerrada y torre a medias, sin ser más alta que ancha.

**Prueba independiente**: construir un centro urbano y ver sus fases 1 y 2, nítidas como el resto.

- [ ] T031 [P] [US5] Guías de fase 1 y 2 de `town_center` en `art/ia/guides.py`
- [ ] T032 [P] [US5] Descripciones de fase 1 y 2 de `town_center` en `art/ia/buildings.py`
- [ ] T033 [US5] `art/ia/pedido.txt` con `buildings --obra town_center` (se dibuja reducido y se amplía, R4), comprobar guías y deshacer lo provisional
- [ ] T034 [US5] Push y PR `implement:`, aviso de arte en camino
- [ ] T035 [US5] (flujo *Arte IA*) Dibujar y subir `assets/art/building/town_center.png` y `town_center_mask.png` celdas 1 y 2; revisar con Read y comprobar nitidez pixel art
- [ ] T036 [US5] Tests en verde tras subir las hojas

> Aprobación: Noe aprueba con `/aprobar` en el issue (SC-004) después; no es una casilla.

- [ ] T037 [US5] Confirmar que `CREDITS.md` no necesita cambios y que no queda `art/ia/pedido.txt` tras la subida de las hojas

**Nota final: comprobaciones manuales (sin casillas; las hacen personas)**

- SC-001: prueba informal con las fases de los cinco edificios mezcladas y sin texto; anotar el resultado en el issue #108.
- Recorrido en el juego (paso 4 de `quickstart.md`) con los cinco edificios: solar → media obra → obra avanzada → terminado, sin salto de forma entre fases.

---

## Dependencias

- La preparación (T001–T006, código y test) va al principio de la Phase 1 (casa) y es un solo PR con ella; las historias 2 a 5 solo añaden guías, descripciones, pedido y arte.
- FR-007 (no cambiar reglas ni datos) se cumple por construcción: ninguna tarea toca `scripts/`, `data/` ni reglas; se comprueba con los tests existentes en T006 y en cada «Tests en verde».
- Dentro de la Phase 1: T001 → T005 → T006; T002 → T003; T004 y T006 antes de T007–T012.
- Las historias son independientes entre sí en el código, pero se entregan en orden (FR-009) y cada una aplica las lecciones de la anterior. Dentro de cada una: guías/descripciones → pedido → PR → dibujo → revisión.
- No hay fase final: T037 va en la última historia.

## Paralelo

- T004 y T005 en paralelo tras T002.
- Dentro de cada historia, guía y descripción (p. ej. T013 y T014) en paralelo.

## Estrategia

- MVP: casa (con la preparación), que además estrena el flujo de dibujo en GitHub. Después, una historia por PR hasta el campamento minero, y molino y centro urbano a la vez; si algo no gusta, se corrige en ese PR antes de seguir.
