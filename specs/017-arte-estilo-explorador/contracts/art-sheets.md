# Contrato: hojas de arte

Interfaz entre los scripts de `art/codigo/` y el juego (`ArtCatalog`, `iso_map_view.gd`). **No cambia.**

- Las claves del catálogo son las actuales; ninguna se añade ni se quita.
- Cada hoja: PNG RGBA + `_mask.png` del mismo tamaño; celdas contiguas; píxeles opacos o transparentes; contorno oscuro de 1 px; color de equipo solo en la máscara y sobre grises.
- `frame_size`, `anchor`, `frames`, `directions`, `fps` y `loop` de cada clave se conservan.
- Edificios: cada uno cabe en su huella de `data/buildings.json`; las celdas 0–3 son las fases de obra de la feature 016.
- Un asset = un script en `art/codigo/<categoria>/`; el PNG guardado es el que dibuja el script (lo comprueba `validar.gd`).
- Iconos `ui/<kind>` y retratos `ui/portrait_<kind>` salen del mismo dibujo que el mapa.
