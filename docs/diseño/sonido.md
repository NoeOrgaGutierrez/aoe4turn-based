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
- La música de fondo sigue siendo sintetizada por código (`GeneradorMusica`).

## Criterios de aceptación

- Dada una orden aceptada a una unidad, cuando se emite, entonces suena una respuesta breve apropiada a su clase.
- Dada una resolución de turno, cuando se anima, entonces los sonidos de trabajo y combate siguen el tiempo y la visibilidad de lo dibujado.
- Dado un aviso de producción, finalización de edificio, ataque propio o avance de época, entonces se reproduce un sonido propio aunque el evento quede fuera de pantalla o se salte la animación.
- Dadas las opciones de audio, cuando se cambia volumen o música y se reinicia la partida, entonces los niveles guardados se conservan.
- Dada una partida web, antes del primer clic el audio está bloqueado por el navegador; después del clic puede reproducirse.

## Decisiones

- #229: efectos sintetizados por código. Sustituidos el 26 dic 2026: a Noe le parecían malísimos y pidió importar una librería.
- Una orden de grupo reproduce una sola voz para evitar saturación; se elige la primera unidad viva de la selección.
- Al saltar una animación se descartan sus efectos posicionales pendientes, pero se conservan los avisos relevantes.
