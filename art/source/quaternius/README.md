# Modelos de origen (Quaternius, CC0)

Material de partida del pixel art de la feature 014. Sale de las versiones gratuitas («Standard»)
de cuatro packs de [Quaternius](https://quaternius.itch.io/), con licencia CC0 1.0. Solo se guarda lo que se usa.

| Carpeta | Contenido | Pack |
|---|---|---|
| `ropa/` | Campesino y campesina, 3 variantes de color | Modular Character Outfits - Fantasy (carpeta `Legacy`) |
| `cabezas/` | Cuerpos base; solo se usa la cabeza. Piel clara y oscura | Universal Base Characters |
| `pelo/` | Peinados, barba y cejas | Universal Base Characters |
| `animaciones/` | `UAL1_Standard.glb` y `UAL2_Standard.glb` | Universal Animation Library 1 y 2 |

Cambios respecto al original: texturas reducidas a 1024 px y sin mapas de normales ni de rugosidad.

## Comprobado con Blender 4.2.0

- Todo comparte el mismo esqueleto de 65 huesos: las animaciones se asignan directamente, sin retargeting.
- La ropa es la de `Legacy` porque sus huesos coinciden con los de los cuerpos base. La versión nueva no.
- Del cuerpo base hay que borrar los vértices cuyo hueso principal no sea `Head` o `neck_01`; si no, atraviesa la ropa.
- Blender añade `_Armature` al nombre de las acciones.
- El pelo sale gris: el color se da en el material.
- Las manos van vacías: herramientas y cargas se modelan aparte y se sujetan al hueso de la mano.

| Acción del juego | Animación |
|---|---|
| Reposo | `Idle_Loop` |
| Caminar | `Walk_Loop` |
| Caminar con carga | `Walk_Carry_Loop` |
| Talar | `TreeChopping_Loop` |
| Recoger bayas | `Farm_Harvest` |
| Cultivar | `Farm_PlantSeed`, `Farm_Harvest` |
| Construir | No hay: adaptar `Fixing_Kneeling` o `TreeChopping_Loop` con martillo |
| Picar | No hay: adaptar `TreeChopping_Loop` con pico |

`ejemplo_render.py` es la prueba que montó y renderizó los personajes (se lanza desde la raíz del repo).
`art/reference/pixel-art-prueba.png` es el resultado pasado a pixel art: reducción por promedio,
alfa a todo o nada, paleta común de 20–28 colores sin tramado y contorno oscuro de 1 px.
