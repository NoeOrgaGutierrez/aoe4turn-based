# Investigación: Fases de obra propias de cada edificio

## R1. Cómo se dibujan hoy las fases
- **Decisión**: reutilizar `guides.py` (maqueta 3D → FLUX.2 klein → pixel art), con guía y descripción propias por
  edificio y fase. Hoy las fases 1 y 2 salen de `_site` y de un texto `STAGE` comunes, por eso se parecen.
- **Razón**: el flujo ya fija cámara, huella y paleta (FR-005).
- **Alternativas**: dibujo 2D a mano o por código (prohibido por `CLAUDE.md`).

## R2. Conservar los edificios terminados
- **Hallazgo**: `build()` genera las 4 celdas desde imágenes crudas guardadas fuera del repo (`--raw`); en Actions se
  borran. Regenerar la celda 3 daría otra imagen.
- **Decisión**: modo `--obra` que lee la hoja actual de `assets/art/building/<n>.png` y su máscara, sustituye solo las
  celdas 1 y 2 y reescribe la hoja. La celda 0, la 3 y `<n>_anim` no se tocan. Excepción: `mining_camp`, con `--obra --terminado`
  (una sola orden), rehace las celdas 1, 2 y 3 (conserva la 0 y el solar) y `_anim` (se monta desde la celda 3) y relanza `icons.py mining_camp` (sin IA extra: usa la hoja montada).
- **Alternativas**: guardar los crudos en el repo (pesa y no cubre los ya hechos).

## R3. Probar «mismos píxeles»
- **Decisión**: test de Godot que compara, para cada edificio salvo `mining_camp`, la celda 3, su máscara, `_anim`,
  icono y retrato con una suma de verificación calculada del estado actual de `develop`. Para `mining_camp` solo se
  comprueban huella (alfa de la base) y estandarte (máscara). Se mantienen los chequeos de `test_art_catalog.gd`.
- **Alternativas**: comparar contra git en CI (no hay red de seguridad local).

## R4. Centro urbano
- **Decisión**: el flujo ya dibuja las de más de 1,3 Mpx reducidas y las amplía (`docs/ART.md`); no se cambia.

## R5. Reparto de pedidos
- **Decisión**: un `pedido.txt` por PR (`buildings --obra house`, etc.), de 2 o 3 imágenes, muy por debajo de 100.
  Tiempo estimado: 35–50 min por edificio (`docs/ART.md`).

## R6. Campamento minero terminado
- **Decisión**: guía de fase 3 con un montón y una vagoneta de oro y otros de piedra de tamaño parecido, y descripción
  que nombra ambos con los colores de las minas (`GOLD`, `ROCK`). Conserva caseta, huella y estandarte.
