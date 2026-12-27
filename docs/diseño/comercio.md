# Comercio: Mercado, rutas y envíos a aliados

El **Mercado** sirve para dos cosas: sacar oro de una ruta comercial, como en Age of Empires IV, y dar recursos a un aliado. Lo que
se da no llega al momento: lo lleva un comerciante, y por el camino se lo pueden quitar.

## Mercado y comerciantes

| Qué | Coste | Tiempo | Datos |
|---|---|---|---|
| Mercado (`market`) | 150 madera | esfuerzo 8 | Desde la edad 2. 3×3, vida 420, cola 5. Entrena comerciantes |
| Comerciante (`trader`) | 60 comida + 60 madera | 3 turnos | Vida 24, 7 casillas por turno, 1 de población, no lucha |

- El comerciante trabaja solo desde que sale: va al destino de la ruta de su mercado, vuelve con oro y repite. No pide órdenes.
- Si se le manda a otro sitio, deja de comerciar. **«Comerciar»** (o clic derecho en su mercado o en un destino) lo devuelve a su ruta.
- Si su mercado cae, pasa al mercado propio más cercano. Si no queda ninguno, se para.

## Rutas

- Destinos: los **puestos comerciales** que el jugador ha descubierto y los **mercados de sus aliados**. Ni el propio ni el del enemigo.
- Sin elegir nada va al más cercano. Se cambia con los botones de destino del mercado o con clic derecho en el destino; los
  comerciantes que van de vacío cambian de rumbo en el momento.
- Oro por viaje, con `d` casillas entre los dos edificios: `d × (d + 30) / 45`. Una ruta larga da más oro **también por turno**, pero
  está más expuesta. Ejemplos: 15 casillas, 15 de oro; 30, 40; 50, 88.
- Números en `trade` de `data/game_config.json` y `trader.load` de `data/units.json`.

## Puestos comerciales

- Edificio neutral de 3×3 (`trading_post`) que ya está en el mapa: una pareja espejada por cada 2 jugadores, a media distancia de
  las bases y en sitios a los que se llega andando.
- Sirven a todos, no son de nadie y no se pueden atacar. Los comerciantes que van y vienen, sí.
- Hay que descubrirlos. En el minimapa salen en dorado.
- No dan frontera. El mercado sí la amplía, como los demás edificios (`fronteras.md`), y los comerciantes cruzan las de cualquiera.

## Envíos a un aliado

- En un mercado propio, **«Enviar a un aliado»**: se elige a quién y cuánto de cada recurso.
- Los recursos salen de las reservas al ordenarlo y **esperan en el mercado**. Cada comerciante que sale de él se lleva hasta 200, y el
  aliado los recibe cuando llega. Un envío grande necesita varios viajes o varios comerciantes.
- Se entrega en el mercado más cercano del aliado y, si no tiene, en su centro urbano. Desde un mercado el comerciante vuelve con
  el oro de la ruta; desde un centro urbano, de vacío.
- No hay impuesto: llega lo que sale.
- Lo que aún espera se puede cancelar y vuelve a las reservas. También vuelve si cae el mercado.
- Si matan al comerciante, **se pierde lo que lleva**. Si el aliado queda eliminado, lo trae de vuelta.
- Los dos ven un aviso cuando llega.

## Criterios de aceptación

- Dado un mercado con un comerciante y un puesto descubierto, cuando va y vuelve, entonces entra el oro de la ruta y sale otra vez.
- Dado un envío de 450 de madera, entonces las reservas bajan 450 al momento y el aliado recibe 200 cada vez que llega un viaje.
- Dado un comerciante cargado, cuando muere, entonces nadie recibe esa carga.
- Dado un envío que espera, cuando se cancela o cae el mercado, entonces los recursos vuelven.
- Dado un aliado sin mercado, entonces recibe el envío en su centro urbano.
- Dado cualquier mapa, entonces hay puestos comerciales y se llega andando a ellos.

## Decisiones

- El envío viaja de verdad, con comerciantes, porque Noe pidió que no fuera instantáneo y que pasara por el Mercado.
- Se cobra al ordenarlo, y no al salir, para que nadie prometa lo que luego gasta.
- Los recursos de un envío van **antes** que la ruta: el siguiente comerciante que salga lleva el envío.
- La máquina todavía no construye mercados ni manda nada, pero puede recibir.

## Pendiente

- Que la máquina comercie y ayude a sus aliados.
