# Edificios: construcción, fases de obra y producción

Los aldeanos construyen casas, campamentos y granjas con madera. El centro urbano produce aldeanos y exploradores en cola.

## Edificios (`data/buildings.json`)

| Edificio | Huella | Coste | Esfuerzo | Población | Otros |
|---|---|---|---|---|---|
| Centro urbano (`town_center`) | 3×3 | 300 madera + 200 piedra (el primero, gratis) | 16 | 10 | Edad 2 y sin límite de cuántos; hasta 2 grupos de constructores. Produce grupos de aldeanos y exploradores (cola 5); acepta todo; dispara como la torre (alcance 6, ataque 6) |
| Casa (`house`) | 2×2 | 50 madera | 4 | 5 | |
| Campamento maderero (`lumber_camp`) | 2×2 | 100 madera | 4 | 0 | Depósito de madera |
| Molino (`mill`) | 3×3 | 100 madera | 4 | 0 | Depósito de comida |
| Campamento minero (`mining_camp`) | 2×2 | 100 madera | 4 | 0 | Depósito de oro y piedra |
| Granja (`farm`) | 3×3 | 200 madera | 8 | 0 | Transitable; ver `economia.md` |
| Cuartel (`barracks`, #220) | 3×3 | 150 madera | 8 | 0 | Vida 480, visión 4. Produce lanceros (`produces`, cola de 5, como el centro urbano) |
| Campo de tiro (`archery_range`, #221, parte 1 hecha) | 3×3 | 150 madera | 8 | 0 | Vida 420, visión 4. Produce arqueros (cola de 5) |
| Establo (`stable`, #221, parte 4 hecha) | 3×3 | 200 madera | 8 | 0 | Vida 480, visión 4. Produce jinetes (cola de 5) |
| Mercado (`market`) | 3×3 | 150 madera | 8 | 0 | Edad 2; vida 420, visión 4. Produce comerciantes (cola de 5); ver `comercio.md` |
| Templo (`temple`) | 3×3 | 100 madera | 6 | 0 | Edad 2; vida 420, visión 4. Produce curanderos (cola de 5) y sus mejoras; **no cura por sí mismo** (`combate.md`) |
| Puesto comercial (`trading_post`) | 3×3 | — | — | 0 | Neutral, sale en el mapa y no se puede atacar; ver `comercio.md` |
| Torre (`tower`, #227) | 2×2 | 125 piedra + 50 madera | 8 | 0 | Edad 3; vida 500, visión 8; alcance 6 y ataque 6 |
| Muralla (`wall`, #227) | 1×1 | 5 piedra | 1 | 0 | Edad 3; vida 600; bloquea a todos |
| Puerta (`gate`, #227) | 1×1 | 30 piedra | 2 | 0 | Edad 3; vida 600; solo deja pasar a su dueño |

Todos tienen `hp` (ver `combate.md`): centro urbano 1000, cuartel 480. Con vida 0 quedan en **ruinas** y
dejan de funcionar. Cada edificio muestra su barra de vida al seleccionarlo o dañado.

**Turnos con un grupo de 4** (revisados el 30 dic 2026; a Noe le gusta que se construya deprisa, porque ahora todo cuesta más): 1 la casa,
los campamentos y el molino; 2 la granja, el templo, el mercado, la torre, la herrería y los edificios de tropas; 3 los que además cuestan oro para lo
más caro (taller de asedio y aeródromo); 4 el centro urbano. El esfuerzo va en múltiplos de 4 siempre que un resto dejaría a un grupo casi sin
nada que hacer en su último turno.

Un edificio nuevo es datos, salvo que traiga una mecánica nueva.

## Nombre según la era (`age_names` en `data/buildings.json`)

El nombre de un edificio sigue a lo que hace en la edad de su dueño, igual que su dibujo. Solo cambia el nombre: función, coste,
tropas y atajo de teclado son los mismos, y los guardados no cambian.

| Edificio | Hasta entonces | Pólvora (4) | Industrial (5) | Moderna (6) |
|---|---|---|---|---|
| `barracks` | Cuartel | | Cuartel de infantería | Base de infantería |
| `archery_range` | Campo de tiro | Escuela de tiro | | Academia de tiro |
| `stable` | Establo | | Cuartel de caballería | Base de blindados |
| `siege_workshop` | Taller de asedio | | Parque de artillería | Base de artillería |
| `blacksmith` | Herrería | Armería | Fábrica de armas | Centro de armamento |
| `tower` | Torre | | Fortín | Torre de defensa |
| `lumber_camp` | Campamento maderero | | Aserradero | Planta maderera |
| `mining_camp` | Campamento minero | | Mina | Planta minera |
| `mill` | Molino | | | Silo |
| `temple` | Templo; Monasterio desde la de Hierro (3) | | Enfermería | Hospital |

- Cambia al avanzar de edad, aunque la tropa del edificio aún no haya evolucionado (`evolucion.md`).
- El de otro jugador se llama como en la edad de ese jugador.
- Los demás (centro urbano, casa, granja, mercado, muralla, puerta y los propios de una civilización) hacen siempre lo mismo y no
  cambian de nombre.

## Varios centros urbanos

- Desde la edad 2 se construyen más, como cualquier otro edificio y sin límite. Hacen lo mismo que el primero: población, depósito,
  aldeanos y mejoras.
- Mientras quede uno terminado y en pie, el jugador no está eliminado; una obra no cuenta (`turnos.md`).
- La exploración automática vuelve al primero que siga en pie. `Inicio` centra la cámara en uno y, al repetir, en el siguiente.
- Los mongoles pagan por mover un centro urbano el 25 % de su coste, como con los demás edificios.
- El rival también construye más: hasta 2 en normal y 3 en difícil (`max_town_centers`).

## Ruinas: reparar o quitar (`src/sim/ruins.gd`)

- Al seleccionar unas ruinas propias salen dos botones: **Reparar** y **Quitar ruinas**. Las de otro jugador solo se miran.
- **Reparar** cuesta la mitad de los recursos de construirlo y todo su trabajo (`repair` en `data/game_config.json`, redondeado hacia
  arriba). Las ruinas pasan a ser una obra **desde 0** (Noe, 29 dic 2026): va el grupo de aldeanos más a mano y se le puede mandar ayuda, se dibuja desde el solar y
  no funciona hasta el 100 %. La vida empieza en 1 y sube con la obra, así que a medias se tira enseguida; al acabar tiene toda, menos
  lo que le hayan quitado. Se puede reparar con enemigos cerca.
- Dejar de reparar, o que la destruyan otra vez, la devuelve a ruinas; si no se había empezado, cancelarla devuelve el coste.
- No se reparan los monumentos (terminado ya dio su ventaja; a medias, se levanta otro) ni un edificio con máximo si ya hay otro.
- **Quitar ruinas** es gratis, inmediato y no devuelve nada: el terreno queda libre para construir. Quitar las del centro urbano no
  evita la derrota (`turnos.md`).
- Murallas y puertas no dejan ruinas. El rival también repara y quita las suyas.

## Eliminar edificios (`src/sim/demolition.gd`)

- Cualquier edificio propio terminado, dañado o no, también murallas, puertas, granjas y monumentos (su ventaja no se pierde).
- Es inmediato: el terreno queda libre en ese turno. No devuelve su coste, pero sí lo que tuviera encargado y los recursos que
  esperaban en un mercado. Los demás jugadores se enteran cuando vuelven a ver el sitio.
- Los aldeanos de una granja eliminada quedan libres. La población que daba se pierde; nadie muere por pasarse del máximo.
- No se puede eliminar el único centro urbano en pie. Tampoco un edificio que se está reubicando o con aldeanos a salvo dentro.
- La máquina no elimina edificios.

## Colas adicionales y reubicación (#273, parte 2)

- `production_slot` aumenta la capacidad efectiva de la cola sin cambiar el límite de `data/buildings.json`. Los otomanos
  reciben +1 puesto en el cuartel desde la edad 4; las colas de otros edificios y civilizaciones no cambian.
- `relocate` aparece como acción del edificio cuando lo permite la civilización. El jugador elige un destino en el
  mapa; solo se acepta suelo construible y libre, un edificio completo y no arruinado, y una cola vacía. Se cobra el
  coste de construcción efectivo multiplicado por el efecto (Mongolia: 25 %); al completar el turno indicado el mismo
  edificio y su vida se trasladan, se liberan las casillas antiguas y se invalidan las rutas. Las unidades que
  estén en el destino se apartan. Durante el traslado no produce. Si el destino queda ocupado antes de completarse, se cancela y se reembolsa el coste.

## Criterios de aceptación (#273, parte 2)

- Dado un cuartel otomano, cuando alcanza la edad 4, entonces admite seis encargos; antes admite cinco.
- Dado un campamento mongol con cola vacía y madera suficiente, cuando se ordena reubicarlo a suelo libre, entonces
  cobra el 25 % del coste efectivo y aparece en el destino al terminar un turno; el sitio antiguo queda libre.
- Dado un destino bloqueado o recursos insuficientes, entonces la reubicación se rechaza sin cambiar reservas ni edificio.

## Defensas (#227)

- El centro urbano se defiende solo, igual que una torre y con sus mismos números, desde la primera edad. Mientras se muda (mongoles)
  no dispara. Las murallas no se dibujan unidas a él; a la torre, sí (`joins_walls`).
- Una torre completa y en pie dispara una vez al turno a la unidad enemiga viva más cercana dentro de 6 casillas
  (distancia Chebyshev a su huella; empate por id menor). Hace 6 de ataque, con la misma fórmula de daño
  que las unidades; las torres que caen durante ese turno también disparan. Una torre en obra o en ruinas no dispara.
- Murallas y puertas son piezas de 1×1, cuestan piedra y se desbloquean en la edad 3. La muralla bloquea a todos; la
  puerta terminada solo permite pasar a su dueño. La obra de una puerta todavía bloquea. Una muralla o puerta
  destruida desaparece y deja paso libre.
- El botón de muralla abre un modo de arrastre: cada tramo válido crea una obra, se omiten obstáculos y se detiene
  cuando faltan recursos. La previsualización indica por tramo los obstáculos y muestra el coste total y cuántos tramos
  válidos se construirían antes de confirmar. Los aldeanos se reparten por la línea y, al acabar cada tramo, continúan
  con el siguiente que esté cerca. Cada tramo da trabajo a una persona: las manos que le sobran al grupo siguen ese mismo turno con los
  tramos de al lado (hasta 3 casillas), así que un grupo de 4 levanta 4 tramos por turno. Las líneas siguen una de las ocho direcciones, se ajustan a la más cercana y tienen
  un máximo de 40 casillas. La puerta se coloca como un edificio normal.
- Mover no ataca las barreras: para abrirse paso se ordena atacar un tramo. Atacar un edificio que está detrás golpea antes el
  tramo que cierra la ruta.

## Construcción

- Con aldeanos seleccionados se elige el edificio (el botón muestra el coste y se desactiva si no hay madera; quién va, en «Grupos de
  aldeanos» de `economia.md`), y se
  coloca sobre casillas libres, transitables, sin recursos, dentro del mapa y ya exploradas; la casilla pulsada es la
  esquina superior izquierda. La cuadrícula solo se ve mientras se coloca.
- **Colocar sobre unidades** (#205): las unidades en la huella no impiden colocar. Al confirmar, cada una se aparta a
  la **casilla adyacente a la huella más cercana por ruta con hueco** (una unidad por casilla, contando las presentes y las ya
  apartadas; desempate: menor y, menor x; se procesan por id ascendente) y **conserva su orden y su ruta** (la ruta se
  recalcula desde su nueva casilla; si construía, recolectaba o cultivaba, sigue con ello). Si alguna no tiene casilla
  libre, **no se permite colocar**: no se cobra ni se aparta a nadie (motivo "sin sitio para apartar las unidades").
  El apartado es inmediato, no gasta movimiento del turno y no se cancela. Sigue sin poder colocarse sobre recursos,
  agua, otros edificios u obras, ni en niebla.
- **Terreno** (#210): la huella debe estar en terreno que no sea agua (ver `mapa.md`); se puede
  en cualquier bioma. Si no, no se permite y se explica el motivo ("agua"...). El edificio se dibuja
  sobre **tierra pisada** en toda su huella (también las obras), que se funde con el suelo de alrededor (`GroundLayer`). Los
  sprites de los edificios **no llevan suelo propio**, salvo que forme parte del modelo (la acera de una casa moderna): la
  base visible es esa tierra. Es solo dibujo: no cambia reglas.
- Al colocar se cobra el coste y aparece en el momento una obra que ocupa la huella: su dueño la ve, la selecciona, le manda
  más aldeanos o la cancela sin esperar al turno siguiente. El rival la ve, si la tiene a la vista, al resolver el turno. Los constructores van junto a la obra y cada
  grupo aporta 1 de progreso por aldeano en pie y turno (4 si está entero); varios se suman, hasta los que la acaban en un turno (`max_builders`). La obra conserva el progreso si la abandonan y cualquier
  aldeano puede seguirla.
- Cancelar una obra sin progreso devuelve todo el coste; con progreso no devuelve nada.
- Al terminar, la obra pasa a edificio (suma población o pasa a ser depósito) y los constructores que seguían con la orden de construir se ponen a trabajar según el campo `auto_work` del
  edificio (`data/buildings.json`, #201):
  - `farm` (granja): cultivan hasta `workers` constructores (los de id menor); el resto queda inactivo.
  - `gather` (campamento maderero, campamento minero, molino): todos recolectan el recurso conocido más cercano a la
    obra de un tipo que el edificio acepta (el molino: bayas), a un máximo de `auto_work_range` (10) casillas. Sin
    recurso en alcance quedan inactivos.
  - Sin `auto_work` (casa): quedan inactivos. Quien tuviera otra orden no cambia.
- La obra propia muestra una barra de progreso (en las del rival no se ve cuánto les queda, solo la fase) y fases visuales: solar, media obra y obra avanzada, con umbrales en
  `data/visual_states.json` (0,34 y 0,67); cada edificio tiene sus propias fases, que anticipan el terminado.

## Producción en el centro urbano

- Los aldeanos se encargan con un botón, de cuatro en cuatro (200 de comida, 4 turnos), y con «Crear sin parar» se siguen encargando solos.
- El centro urbano ofrece el explorador desde la primera edad (80 de comida, 3 turnos).
- El centro urbano también ofrece «Avanzar a…», que abre la ventana para elegir el monumento de la edad siguiente
  (`civilizaciones.md`); muestra el coste y el motivo si no se puede.
- Encargar cobra en el momento y añade a la cola (máximo 5). Cada turno avanza 1 el primero de la cola; al
  completarse aparece junto al centro urbano. Cancelar cualquiera de la cola devuelve todo.
- Si no hay sitio libre al lado, espera sin perder progreso.
- Punto de reunión: clic derecho con el centro urbano seleccionado; las unidades nuevas van allí; si es un recurso, los aldeanos se ponen a
  recogerlo. Se ve mientras el centro urbano está seleccionado.

## Crear sin parar

- Se enciende en el retrato de una tropa (Noe, 31 dic 2026), con su flecha de la esquina o con clic derecho, y **solo en una por
  edificio**: encenderlo en otra lo cambia (`Building.repeat`, `GameSession.toggle_repeat`). El retrato queda dorado.
- Al encenderlo se encarga una, si no había ya en cola. Cuando sale la última de esa tropa, se encarga otra al final de la cola y se
  paga en ese momento.
- Si no se puede pagar o no cabe en la población, se intenta cada turno (`Building.queue_repeat`). Se puede encender sin recursos. El
  panel dice por qué espera.
- Lo demás se encarga a mano, como siempre, y no se repite. Las mejoras tampoco.
- Apagarlo no toca lo que ya está en cola. Cancelar la última de esa tropa también lo apaga. Si la tropa evoluciona, sigue con la nueva.

## Mejoras (#226)

Los edificios que investigan mejoras muestran en la cuadrícula de órdenes cada mejora aún no investigada, incluidas
las bloqueadas por edad o por un requisito previo. El cuadro emergente enseña nombre, icono, coste, turnos y efecto;
al encargarla, se paga y entra en la misma cola que la producción. La mejora en cola se puede cancelar desde esa cola
y devuelve el coste. Las evoluciones de tropas se investigan en el edificio que las entrena (`evolucion.md`). Al completarse se aplica a las unidades actuales y futuras, se guarda con la partida y no se puede
volver a investigar.

## Producción en el cuartel (#220)

*Estado: la parte 2 solo trae el edificio (datos, 4 fases de obra, animación del estandarte, iconos). Las acciones de
producción llegan con el lancero (parte 3, hecha).* Arte: sala de sillería gris con entramado, tejado de pizarra azulada,
portón con herrajes, escudos de equipo, armero de lanzas y muñeco de paja.

Igual que el centro urbano: un aldeano lo construye con madera (con sus fases de obra, con arte propio) y, al
seleccionarlo, ofrece la acción "Lancero" (60 comida + 20 madera, 3 turnos; desactivada sin recursos, con la cola
llena o con la población al máximo). Cobra al encargar, cola de 5, el primero avanza 1 por turno, cancelar
devuelve todo, nace en una casilla adyacente (espera sin perder progreso si no hay sitio), el lancero ocupa 1 de
población y hay punto de reunión (clic derecho). Con el cuartel en ruinas la cola se detiene y se pierde.
Sin `auto_work`: los constructores quedan inactivos al terminar.

## Producción en el campo de tiro y el establo (#221; campo de tiro hecho en la parte 1, establo en la parte 4)

Igual que el cuartel (cola de 5, cobra al encargar, cancelar devuelve todo, nace adyacente, punto de reunión, ruinas
paran la cola, sin `auto_work`), con su propia acción: «Arquero» (campo de tiro) y «Jinete» (establo), cada una con
tooltip de coste, turnos y contra qué es fuerte/débil. Cada edificio tiene 4 fases de obra y arte propio (campo de
tiro: cobertizo de madera con dianas de paja y rastrillo de arcos; establo: cuadra abierta con tejado de paja, pesebre
y valla). Costes y vida son propuestas. Las épocas (#224) podrán bloquear el establo hasta la segunda; aquí funciona sin épocas.
No hay requisito de tener un cuartel.

**Parte 1 (hecha, campo de tiro)**: `archery_range` en `data/buildings.json` (`produces: ["archer"]`), con 4 fases de obra y arte propio
(`art/codigo/edificios/archery_range.gd`: tablones claros sobre zócalo de piedra, tejado de paja verdosa, portón, dianas de paja
con aros de equipo en el muro y una de pie, rastrillo de arcos y carcaj). El arquero (`archer`) usa por ahora el dibujo, el icono y el
retrato del lancero (`"sprite": "spearman"` en `data/units.json`, `GameData.sprite_kind`) hasta la parte 2; desde las partes 2-3 tiene arte
propio y dispara a distancia (`range` 4, ver `combate.md`). Datos: 30 comida + 40 madera, 3 turnos, vida 15, ataque 5, visión 6.

**Parte 4 (hecha, establo)**: `stable` en `data/buildings.json` (`produces: ["horseman"]`, 3×3, 200 madera, esfuerzo 8, vida 480,
visión 4), con 4 fases de obra y arte propio (`art/codigo/edificios/stable.gd`: cuadra de tablones pardo-rojizos sobre
zócalo de piedra, tejado de paja dorada, portón ancho con la hoja de abajo cerrada, herraduras de hierro en el muro, pesebre con agua,
balas de heno y valla baja). El jinete (`horseman`) tiene dibujo, icono y retrato propios desde la parte 5 (ver `unidades.md`). Datos: 80 comida + 60 oro, 4 turnos, vida 39, ataque 9, 7 casillas por turno,
visión 6; sin `range` (cuerpo a cuerpo). Bonus ×1,5 contra arqueros (`class` `cavalry`, parte 6; ver `combate.md`). Los botones de entrenar de cuartel, campo de tiro y establo dicen contra qué son fuertes y débiles. Pruebas: `tests/test_stable.gd`.

## Criterios de aceptación

- Dado un establo propio, cuando se llega a la Edad Moderna, entonces se llama «Base de blindados» en la selección, en «Construir», en
  los avisos y en los combates, con el mismo atajo de teclado; el de un rival en la Edad del Bronce sigue siendo «Establo».
- Dado un edificio propio terminado, cuando se elimina, entonces desaparece en ese momento, se puede construir en su sitio y solo vuelve lo encargado.
- Dado el único centro urbano, cuando se intenta eliminar, entonces se rechaza con el motivo.
- Dadas unas ruinas propias y recursos, cuando se reparan, entonces se paga la mitad, va un grupo de aldeanos y al acabar funciona de nuevo.
- Dadas unas ruinas propias, cuando se quitan, entonces se puede construir otra cosa en su sitio en ese mismo turno.
- (#221) Dado un aldeano con 150 madera, cuando construye el campo de tiro, entonces al acabar ofrece «Arquero» y, tras 3
  turnos, aparece un arquero junto al edificio; coste, cola, población y cancelación como el cuartel.
- (#221) Dado un aldeano con 200 madera, cuando construye el establo, entonces ofrece «Jinete» (80 comida + 60 oro, 4 turnos);
  sin oro la acción está desactivada.
- (#221) Dado un campo de tiro o establo con vida 0, entonces queda en ruinas y deja de producir.

- (#220) Dado un aldeano con 150 madera, cuando construye el cuartel, entonces al acabar ofrece "Lancero" y, tras 3
  turnos, aparece un lancero junto al cuartel y va al punto de reunión; coste, cola, población y cancelación como el
  centro urbano.
- (#220) Dado un cuartel con vida 0, entonces queda en ruinas y deja de producir.

- (#205) Dada una unidad en la huella de un edificio que se coloca, cuando se confirma, entonces la obra se crea y la
  unidad pasa a una casilla adyacente libre de la huella y continúa con su ruta y orden originales.
- (#205) Dado un grupo de unidades en la huella, cuando se coloca, entonces todas se apartan respetando el máximo por
  casilla (una unidad).
- (#205) Dada una huella cuyas unidades no caben en ninguna casilla adyacente, cuando se intenta colocar, entonces se
  rechaza con un motivo y no cambia el estado.
- Dada una obra recién colocada, cuando aún no ha terminado el turno, entonces su dueño ya la ve y puede seleccionarla y mandarle más aldeanos; si la cancela, desaparece en el momento.

- Dada una casa con un grupo construyendo, cuando pasa 1 turno, entonces está terminada y la población máxima
  sube 5.
- Dada una obra con progreso, cuando se cancela, entonces desaparece sin devolver la madera.
- Dado un aldeano en cola con 1 turno restante, cuando se resuelve el turno, entonces aparece junto al centro
  urbano y empieza el siguiente.
- (#227) Dada una torre terminada, cuando hay una unidad enemiga dentro de alcance, entonces dispara una vez con daño
  determinista; una torre en obra o en ruinas no dispara.
- Dado un centro urbano terminado y en pie con un enemigo a 6 casillas o menos, entonces le dispara una vez por turno; en obra,
  reparándose o en ruinas, no.
- (#227) Dada una línea de muralla trazada con arrastre, cuando se confirma, entonces se cobran y crean los tramos
  válidos, se saltan obstáculos, y los constructores continúan la línea.
- (#227) Dada una puerta terminada, entonces solo la atraviesan las unidades de su dueño; al destruir una barrera,
  entonces desaparece y la ruta se recalcula.
- Dada una línea de 12 tramos de muralla y un grupo de 4 aldeanos al lado, cuando pasan 3 turnos, entonces está entera.
