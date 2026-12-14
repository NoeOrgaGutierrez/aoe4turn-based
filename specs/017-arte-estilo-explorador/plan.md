# Implementation Plan: Todo el arte con el estilo del explorador

**Branch**: `feature/issue-134-plan-20261214-1850` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)

**Input**: `specs/017-arte-estilo-explorador/spec.md`

## Summary

Se redibuja todo el arte anterior (aldeano, 5 edificios y la granja, recursos, terreno, niebla e interfaz) con el sistema
del explorador: un script de `art/codigo/` por asset, con las piezas de `art/codigo/lib/`, que escribe la hoja, la máscara y
la entrada del catálogo. **Solo cambia el arte**: claves, tamaños, anclas, fotogramas y huellas se conservan, así que
el juego, las reglas y los datos no se tocan. Se entrega en 12 PR (uno por historia), cada uno con el juego arrancando.

## Technical Context

**Language/Version**: GDScript tipado (Godot 4.7), ejecutado en headless.

**Primary Dependencies**: ninguna nueva. Librería propia `art/codigo/lib/` (`lienzo`, `texturas`, `unidad`, `hoja`, `validacion`, `vista`).

**Storage**: PNG en `assets/art/**` + `assets/art/catalog.json` (formato sin cambios) + `tests/data/building_checksums.json`.

**Testing**: `art/codigo/validar.gd` (por asset y global), `tests/test_art_frames.gd`, `test_art_catalog.gd`, `test_art_determinism.gd`, `test_building_phases.gd`; `tests/run_tests.gd` completo.

**Target Platform**: Windows, Linux y Web; el arte son PNG, sin cambios de formato.

**Project Type**: juego de escritorio/web; esta feature solo toca la cadena de arte.

**Performance Goals**: sin impacto; 60 fps y peso web similar (mismos tamaños de hoja).

**Constraints**: conservar `frame_size`, `anchor`, `frames`, `directions` y huella de cada clave (FR-002); máx. 32 colores por personaje; sin recursos externos.

**Scale/Scope**: 11 hojas de unidad (aldeano) × 8 direcciones, 15 hojas de edificio (casa, aserradero, molino, campamento minero y centro urbano, cada uno con su `_anim`, y la granja en 5 estados), 6 recursos × 4 etapas, 6 teselas de terreno (+niebla de 32 fotogramas y agua de 16), ~24 iconos/retratos/paneles.

## Constitution Check

| Principio | Estado |
|-----------|--------|
| I. Originalidad | OK: arte dibujado por código propio, sin recursos externos; se retira de `CREDITS.md` el arte generado con IA (FR-014). |
| II. Reglas separadas | OK: no se toca la simulación ni el estado (FR-012). |
| III. Reglas probadas | OK: no hay reglas nuevas. Los tests de arte existentes validan el catálogo; se ajustan solo las sumas de edificios (FR-013). |
| IV. Datos | OK: el catálogo sigue siendo datos y las claves no cambian. |
| V. Incremental y simple | OK: 12 PR independientes, el juego arranca tras cada uno. Sin dependencias ni patrones nuevos. |
| Restricciones (web, Godot 4.7) | OK. |

Sin violaciones: no hay Complejidad que justificar. Re-evaluado tras el diseño: sigue igual.

## Project Structure

### Documentation (this feature)

```text
specs/017-arte-estilo-explorador/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/art-sheets.md
└── tasks.md             # 66 tareas, una fase por historia
```

### Source Code (repository root)

```text
art/codigo/
├── lib/                 # se amplía solo si falta algo (p. ej. ciclos de trabajo en unidad.gd, texturas de terreno)
├── unidades/            # aldeano.gd (+ cargas y trabajos); scout.gd no se toca
├── edificios/           # casa, aserradero, molino, campamento_minero, centro_urbano, granja
├── recursos/            # arboles, bayas, minas
├── terreno/             # hierba, tierra, agua, niebla
└── interfaz/            # iconos, retratos, paneles
assets/art/**            # PNG regenerados + catalog.json
tests/data/building_checksums.json   # sumas de edificios redibujados
CREDITS.md, docs/ART.md              # al final: quitar el arte anterior y su aviso
```

**Structure Decision**: un script por asset en la carpeta de su categoría, como pide `docs/ART.md`. Los edificios comparten
helpers de la casa (bloque, tejado, detalles) ampliando `lib/` en la historia 3 en vez de copiarlos.

## Decisiones clave (detalle en [research.md](research.md))

1. **Mismas claves y medidas** (R1): cada script declara el mismo tamaño, ancla y fotogramas que la entrada actual; se comprueba con `validar.gd` y los tests.
2. **Aldeano sobre `unidad.gd`** (R2): se amplían los ciclos con los cinco trabajos y las cargas; paleta distinta a la del explorador.
3. **Casa fija el detalle** (R3): los demás edificios copian su nivel y sus helpers; fases de obra según la feature 016.
4. **Iconos y retratos derivados** (R4): salen del mismo script que el edificio, para que sean el mismo dibujo (FR-008).
5. **Terreno sin repetición** (R5): variantes de hierba con ruido determinista y 16 orillas de agua recortadas por código.
6. **Coexistencia** (R6): cada PR sustituye solo sus claves; el resto del catálogo sigue intacto.
7. **Sumas de edificios** (R7): se recalculan en el PR de cada edificio.
8. **Créditos** (R8): la limpieza de `CREDITS.md` y `docs/ART.md` va en el último PR.

## Orden y dependencias de las historias

1 → 2 (aldeano); 3 antes de 4–7 (detalle de la casa); 8 tras algún edificio; 9, 10, 11 y 12 independientes entre sí. 12
(iconos y retratos del aldeano) tras 1; los iconos de edificios van con su historia.
