# Contrato: hojas de arte de edificios

Interfaz entre la herramienta de arte y el juego (`ArtCatalog`, `iso_map_view.gd`). No cambia.

- Claves: `building/{house,lumber_camp,mining_camp,mill,town_center}` y `_anim`; `ui/<kind>`, `ui/portrait_<kind>`.
- Cada hoja: PNG RGBA + `_mask.png` del mismo tamaño; 4 celdas contiguas; anchura de celda = (huella x + huella y) × 32.
- Fondo transparente, contorno pixel art, color de equipo solo en la máscara.
- `art/ia/pedido.txt`, una línea por historia: `buildings --obra <kind>`; para mining_camp, una sola orden
  `buildings --obra --terminado mining_camp` (rehace las celdas 1, 2 y 3 y `_anim`; conserva la celda 0 y el solar, FR-006;
  3 imágenes) y además `icons mining_camp`.
- `sdd-guard` falla mientras exista `pedido.txt`; el flujo *Arte IA* lo borra.
