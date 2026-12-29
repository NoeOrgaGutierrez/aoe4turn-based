# Comercio: Mercado, rutas y envíos a aliados

El **Mercado** sirve para tres cosas: sacar oro de una ruta comercial, como en Age of Empires IV, intercambiar oro por otros recursos y
dar recursos a un aliado. Lo que se da no llega al momento: lo lleva un comerciante, y por el camino se lo pueden quitar.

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
- Cada comerciante puede tener **su propio destino** (`Unit.route`), que manda sobre el de su mercado. Si deja de valer, vuelve al del
  mercado. Clic derecho con comerciantes seleccionados en un destino se lo pone; en un mercado propio, se lo quita.
- **Parar el comercio** (`Building.trade_paused`): los comerciantes de ese mercado que van de vacío dan la vuelta y esperan en él; los
  que llevan oro lo descargan y los que llevan un envío lo entregan antes. Lo que espera en el mercado no sale hasta reanudarlo.
- Oro por viaje, con `d` casillas entre los dos edificios: `d × (d + 30) / 45`. Una ruta larga da más oro **también por turno**, pero
  está más expuesta. Ejemplos: 15 casillas, 15 de oro; 30, 40; 50, 88.
- Números en `trade` de `data/game_config.json` y `trader.load` de `data/units.json`.

## Ventana «Comerciantes y rutas»

En un mercado propio (`MarketPanel`). Se pone al día con cada orden y al pasar el turno.

- Arriba, cuántos comerciantes tiene, el oro por turno que dan entre todos (aproximado: cuenta en línea recta) y el que viene de camino.
- **Destinos**, primero el que más renta: comerciantes que van a él, oro por viaje, turnos de ida y vuelta y oro por turno de cada uno.
  Un aviso si la línea recta cruza la frontera conocida de un enemigo. «Todos» manda allí a todos, también a los futuros.
- **Comerciantes**, uno por fila: adónde va, turnos que le faltan, qué lleva y su vida si está herido. Un desplegable le da un destino
  propio («Auto» es el del mercado). «Ver» lo selecciona y lleva la cámara a él.
- Botones: entrenar otro, repetir, repartirlos por igual entre los destinos, parar o reanudar el comercio y enviar a un aliado.

## Puestos comerciales

- Edificio neutral de 3×3 (`trading_post`) que ya está en el mapa: una pareja espejada por cada 2 jugadores, a media distancia de
  las bases y en sitios a los que se llega andando.
- Sirven a todos, no son de nadie y no se pueden atacar. Los comerciantes que van y vienen, sí.
- Hay que descubrirlos. En el minimapa salen en dorado.
- No dan frontera. El mercado sí la amplía, como los demás edificios (`fronteras.md`), y los comerciantes cruzan las de cualquiera.

## Recursos raros

Sitios neutrales de 2×2 (`rare_*` en `data/buildings.json`, reglas en `Rares`). No se recogen con aldeanos: se manda un comerciante, que **se
queda instalado** a su lado. Mientras siga vivo y en su sitio, su jugador tiene la ventaja y 3 de oro por turno.

| Recurso | Ventaja |
|---|---|
| Caballos salvajes | La caballería cuesta un 15 % menos |
| Cobre | La infantería (también la de lanza) cuesta un 15 % menos |
| Tejos | Los arqueros y los tiradores cuestan un 15 % menos |
| Azufre | El asedio, los tanques y los cazas cuestan un 20 % menos |
| Especias | Un 10 % más de comida |
| Mármol | Los edificios cuestan un 15 % menos |
| Sal | Las tropas tardan un 20 % menos en entrenarse |
| Seda | 8 de oro por turno en vez de 3 |

- **Uno por sitio**: el primero que llega. Si otro llega después, espera a su lado y se lo queda si el primero se va o cae. Si llegan dos en el
  mismo turno, a suertes (siempre igual con la misma semilla). `GameState.rares_held` guarda de quién es cada uno.
- Dos sitios de la misma clase dan el oro de los dos, pero la ventaja una sola vez.
- El sitio no se ataca; el comerciante sí, y no lucha: hay que protegerlo.
- Si el comerciante lleva oro o un envío cuando recibe la orden, antes lo entrega. Parar el comercio del mercado no lo mueve.
- Se manda desde la ventana del mercado («Recursos raros», con «Enviar uno» y «Retirar»), con clic derecho desde el mercado, que manda al
  comerciante libre más cercano, o con clic derecho con el comerciante elegido.
- El panel del mercado dice cuántos de sus comerciantes están en recursos raros; lo del puesto comercial («sin destino», oro por viaje)
  solo sale si queda alguno que no lo esté.
- La bandera del sitio toma el color de quien lo tiene, igual que en el minimapa. Solo se sabe de quién es mientras se ve. Los propios salen
  dibujados junto a la edad.
- Dónde están: `mapa.md`.

## Intercambiar oro por recursos

Con un mercado propio en pie, **«Intercambiar»** compra comida, madera o piedra con oro, o las vende. Es al momento y sin comerciantes.

- Va por lotes de 100, de uno en uno o de cinco en cinco. Precio normal de un lote: 100 de oro la comida y la madera, 130 la piedra.
- El mercado se queda un 20 %: comprar cuesta un 20 % más que el precio y vender da un 20 % menos (120 y 80 a precio normal).
- Cada lote comprado sube el precio de ese recurso 4 de oro y cada lote vendido lo baja 4, entre 20 y 300. Cada turno vuelve 2 hacia
  el normal.
- Los precios son de cada jugador (`GameState.market_prices`), da igual cuántos mercados tenga. Números en `trade.exchange` de
  `data/game_config.json`; reglas en `Exchange`. La máquina también intercambia (`ia.md`).

## Envíos a un aliado

- En un mercado propio, **«Enviar a un aliado»**: se elige a quién y cuánto de cada recurso, de 50 en 50 o por viajes enteros (+200).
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
- Dados dos comerciantes con destinos distintos, entonces cada uno va al suyo aunque cambie el del mercado.
- Dado un mercado con el comercio parado, entonces sus comerciantes esperan en él y al reanudarlo siguen solos.
- Dado un mercado en pie y oro, cuando se compra un lote, entonces entra al momento, cuesta más el siguiente y el precio baja con los turnos.
- Dado cualquier precio, entonces comprar y volver a vender siempre pierde oro.
- Dado un aliado sin mercado, entonces recibe el envío en su centro urbano.
- Dado un comerciante instalado en un recurso raro, entonces su jugador tiene la ventaja y el oro cada turno, y los pierde si el comerciante se va
  o muere.
- Dado un recurso raro con dueño, cuando llega el comerciante de otro, entonces no cambia de manos hasta que el primero se va.
- Dado cualquier mapa, entonces hay puestos comerciales y se llega andando a ellos.

## Decisiones

- Los precios son de cada jugador, y no de la partida como en Age of Empires IV, porque los turnos son a la vez: con precios comunes, lo que
  compra otro cambiaría lo que ya has pagado.
- El envío viaja de verdad, con comerciantes, porque Noe pidió que no fuera instantáneo y que pasara por el Mercado.
- Se cobra al ordenarlo, y no al salir, para que nadie prometa lo que luego gasta.
- Los recursos de un envío van **antes** que la ruta: el siguiente comerciante que salga lleva el envío.
- La máquina construye su Mercado, comercia, intercambia y manda a sus aliados lo que le sobra; en fácil, poco (ver `ia.md`).
