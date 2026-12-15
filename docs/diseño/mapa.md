# Mapa, niebla de guerra y exploración

El jugador empieza en un mapa isométrico que no conoce: solo ve lo que rodea a sus unidades y edificios, y
tiene que explorarlo para encontrar recursos y sitios donde construir.

## Reglas

- Mapa de `map_width` × `map_height` casillas (64 × 64, `data/game_config.json`), en rombos isométricos de 64×32 px.
  La cuadrícula lógica sirve para terreno, recursos, colocar edificios y niebla; las unidades se mueven de
  casilla en casilla, en 8 direcciones y hasta 4 por casilla (ver `unidades.md`).
- Se genera de forma determinista a partir de la semilla. Al inicio hay un centro urbano del jugador, los aldeanos
  iniciales (`initial_villagers`, 3) y un explorador (`initial_scouts`, 1). Siempre hay al menos un bosque, un grupo
  de bayas, una mina de oro y una de piedra a una distancia razonable del centro urbano.
- Terreno: hierba (varias variaciones), tierra y agua con orilla; el agua no es transitable.
- Recursos (`data/resources.json`): árbol 100 de madera, arbusto de bayas 100 de comida, mina de oro 800, mina de
  piedra 800. Un recurso agotado desaparece (árbol → tocón) y su sitio pasa a ser transitable. Bloquean el paso
  en su casilla entera.
- Cámara: desplazamiento y zoom dentro de los límites del mapa.

## Niebla de guerra

- Cada casilla está, para el jugador, **nunca vista**, **explorada** (vista antes, sin visión ahora) o **visible**.
- Cada unidad y edificio ve en un círculo de radio `vision` (aldeano 4, explorador 8, centro urbano 8, otros
  edificios 3, obra `site_vision` 2), medido desde el centro de su casilla, sin bloqueo por terreno y recortado al mapa.
  Se recalcula al final de cada turno y, en la pantalla, en tiempo real mientras las unidades se mueven.
- Una casilla explorada nunca vuelve a nunca vista.
- Nunca vista: negro, sin recursos ni edificios (ni en el mapa ni en el HUD). Explorada: oscurecida, con el
  terreno, los recursos y los edificios **como se vieron la última vez**, sin unidades. Visible: todo, al día.
- No se puede construir si alguna casilla de la huella es nunca vista. Recolectar o trabajar exige un objetivo
  visto al menos una vez. Mover a una casilla nunca vista sí se puede; la ruta usa el mapa real sin revelar nada. La exploración automática del explorador (ver `unidades.md`)
  elige sus destinos entre las casillas nunca vistas con ese mismo mapa real.
- La niebla solo se resuelve al terminar el turno (#205): las órdenes de mover/cancelar no la cambian (ver `unidades.md`).
- La niebla es solo del jugador humano. Su estado (exploradas, memoria y visibles) se guarda con la partida.

## Criterios de aceptación

- Dado el inicio de la partida, entonces solo son visibles las casillas dentro de la visión de las unidades y
  edificios iniciales, y el resto está en negro.
- Dado un explorador que se aleja, cuando se resuelve el turno, entonces lo que deja atrás queda oscurecido con lo
  último que se vio y lo que tiene delante pasa a visible.
- Dado un edificio enemigo o un recurso agotado fuera de la vista, entonces se sigue viendo como estaba hasta que
  una unidad vuelva a verlo.

## Decisiones

- Visión circular sin bloqueo por terreno: simple y legible (spec 007, issue #23).
- La niebla se dibuja con frontera suave entre casillas y por debajo de edificios y unidades (issue #160).
