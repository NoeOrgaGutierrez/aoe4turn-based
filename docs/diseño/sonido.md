# Sonido

El audio refuerza las órdenes y hace legible lo que ocurre durante la resolución del turno. Los efectos de acciones se sincronizan con su animación y se atenúan por distancia a la cámara; los avisos importantes se oyen aunque el evento ocurra fuera de pantalla.

## Reglas y uso

- Dar una orden aceptada a un grupo reproduce una sola respuesta, elegida según la primera unidad viva de la selección: aldeano, explorador o clase militar.
- Los golpes de tala, minería, bayas, cultivo, construcción y depósito se sincronizan con la fase de acción del turno. Los golpes y disparos se sincronizan con el instante del ataque; también suenan muerte, caída de árbol y ruina de edificio.
- Los sonidos posicionales propios siempre se oyen; los del rival solo se oyen en casillas visibles. La distancia a la cámara atenúa los sonidos posicionales.
- Producir una unidad, terminar un edificio, recibir un ataque y avanzar de época generan avisos globales propios, incluso fuera de pantalla. El sonido de ataque se limita para evitar repeticiones excesivas.
- Al saltar la animación se mantienen los avisos globales, pero no se reproducen de golpe los sonidos posicionales omitidos.
- La música de fondo puede apagarse y sus niveles se guardan en las opciones. En web, el audio espera al primer clic.
- Los efectos son **grabaciones** con licencia CC0 (`assets/audio/`, fuentes y autores en `CREDITS.md`). `audio/codigo/montar.py`
  los monta mezclando capas (el tajo y el choque de una espada, el martillo y la piedra que cae) y los deja al mismo nivel; el
  volumen de cada uno está en `Sonidos.DATOS`. No se usan recursos de otros juegos comerciales.
- Los que se repiten mucho (talar, picar, construir, golpes, flechas, caídas) tienen de 2 a 4 variantes; suena una al azar, nunca
  la misma dos veces seguidas.
- La música de fondo depende de la civilización de quien juega en esa pantalla. Las canciones (`.mp3` u `.ogg`) se suben a la
  rama [`musica`](https://github.com/NoeOrgaGutierrez/aoe4turn-based/tree/musica), en la carpeta de cada civilización; las de
  `general/` suenan en el menú y con las que no tengan ninguna. Al subirlas, un workflow de esa rama las publica junto al juego
  y suenan en todas las versiones sin volver a exportarlo (`MusicaSubida`). No van dentro del juego porque `index.pck` está
  cerca del límite de 100 MB por archivo de GitHub.
- Las ocho civilizaciones tienen canciones de calma y de lucha de Kevin MacLeod (CC BY 4.0). Opciones nombra al autor y la
  licencia y enlaza la lista: si se cambian las canciones, hay que ponerlo al día (`MusicaSubida.CREDITO`).
- Si el nombre del archivo lleva `era1` … `era6` (`edad1` vale igual, o un tramo, `era2-4`), la canción solo suena en esas eras. Suenan primero las
  de la era en la que está el jugador; si no hay, las que no llevan era; si tampoco, las de la era anterior más cercana. Al
  avanzar de era, la que sonaba se apaga poco a poco y entra una de la nueva.
- Si el nombre lleva `calma` o `lucha`, la canción solo suena en esa situación; se combina con la era (`era2 lucha`). Hay
  **lucha** cuando algo del jugador ha dado o recibido un golpe (también con saqueadores y lobos), desde que se
  resuelve ese turno y durante los 2 siguientes, o mientras se ve una tropa del rival a 6 casillas o menos de algo suyo. La música cambia al
  empezar a verse la resolución. Si falta la canción exacta se prefiere una de la misma situación, sin era o de una era
  anterior, antes que una de la contraria.
- Con varias canciones suena una al azar, sin repetir la última, con un hueco de 3 a 8 s entre ellas. Si no hay ninguna que
  tocar, o fuera de la web, suena la música sintetizada por código (`GeneradorMusica`).

## Criterios de aceptación

- Dada una orden aceptada a una unidad, cuando se emite, entonces suena una respuesta breve apropiada a su clase.
- Dada una resolución de turno, cuando se anima, entonces los sonidos de trabajo y combate siguen el tiempo y la visibilidad de lo dibujado.
- Dado un aviso de producción, finalización de edificio, ataque propio o avance de época, entonces se reproduce un sonido propio aunque el evento quede fuera de pantalla o se salte la animación.
- Dadas las opciones de audio, cuando se cambia volumen o música y se reinicia la partida, entonces los niveles guardados se conservan.
- Dada una partida web, antes del primer clic el audio está bloqueado por el navegador; después del clic puede reproducirse.

## Decisiones

- #229: efectos sintetizados por código. Sustituidos el 26 dic 2026: a Noe le parecían malísimos y pidió importar una librería.
- 26 dic 2026: Noe pidió una ruta del repositorio donde subir `.mp3` y una música por civilización, que según el nombre suene en una era o en otra, y en calma o en lucha.
- Una orden de grupo reproduce una sola voz para evitar saturación; se elige la primera unidad viva de la selección.
- Al saltar una animación se descartan sus efectos posicionales pendientes, pero se conservan los avisos relevantes.
