# Música del juego

Sube tus `.mp3` a la carpeta que toque y en unos minutos suenan en el juego. No hace falta tocar nada más.

| Carpeta | Suena con |
|---|---|
| [`inglaterra/`](../../upload/musica/inglaterra) | los ingleses |
| [`francia/`](../../upload/musica/francia) | los franceses |
| [`alemania/`](../../upload/musica/alemania) | los alemanes |
| [`rus/`](../../upload/musica/rus) | los rus |
| [`china/`](../../upload/musica/china) | los chinos |
| [`japon/`](../../upload/musica/japon) | los japoneses |
| [`mongolia/`](../../upload/musica/mongolia) | los mongoles |
| [`otomanos/`](../../upload/musica/otomanos) | los otomanos |
| [`general/`](../../upload/musica/general) | el menú y las civilizaciones que no tengan canciones |

**Cómo subir:** pulsa la carpeta en la tabla, arrastra los archivos y dale a «Commit changes» (con «Commit directly to the `musica` branch»).

**Para que suene solo en una era**, pon `era1`, `era2`… hasta `era6` en cualquier parte del nombre (1 Piedra, 2 Bronce, 3 Hierro, 4 Pólvora, 5 Industrial, 6 Moderna). También vale un tramo, y `edad1` es lo mismo que `era1`:

| Nombre | Cuándo suena |
|---|---|
| `era1 tambores.mp3` | Solo en la Edad de Piedra |
| `marcha era3-4.mp3` | En las edades del Hierro y de la Pólvora |
| `aldea.mp3` | En las eras que no tengan una canción propia |

- Puedes poner varias canciones por civilización: se alternan. Para quitar una, bórrala de su carpeta.
- Si una civilización no tiene ninguna, suenan las de `general/`; si tampoco hay, la música de antes.
- Hasta 25 MB por archivo si subes desde la web. También valen `.ogg`.
- El repositorio y el juego son públicos: sube solo música tuya o con licencia que lo permita (nada de otros juegos), y apunta autor y licencia en [`CREDITOS.md`](CREDITOS.md).

Esta rama va aparte de `develop`: no se mezcla con el código ni necesita PR.
