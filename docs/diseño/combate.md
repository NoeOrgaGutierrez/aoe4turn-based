# Combate: vida, ataque, daño y muerte

(Diseño de #220; se marca por partes. Es la base de todo lo militar.)

**Estado de implementación**
- ✅ Parte 1: `hp`/`armor`/`attack` en `data/`, bando (`owner`), daño simultáneo, muerte, ruinas, ataque automático
  de las unidades militares, barras de vida y vida en el panel de selección.
- ✅ Parte 2: cuartel con fases de obra y vida. ✅ Parte 3: lancero (`spearman`, arte quieto y andando) y cola de
  producción del cuartel con punto de reunión. Un soldado nacido con el punto de reunión sobre un recurso va a su
  casilla (no recolecta).
- ✅ Parte 4: orden `attack` (clic derecho en un enemigo visible), objetivo en el plan del turno (#205), animación
  de golpe y de muerte del lancero (`unit/spearman_attack`, `unit/spearman_die`) y desvanecido del resto.
- ❌ Parte 5 (campamentos de saqueadores): retirada. No hay tropas neutrales en el mapa: ni saqueadores, ni lobos, ni los
  espadachines, fusileros y tanques que aparecían al avanzar de edad (Noe, 28 dic 2026: no aportaban al mundo). Las
  partidas guardadas de antes los pierden al cargarse.

- ✅ #221 parte 3: arquero atacando a distancia (`range`, solo lo que ve, colocación a su alcance también en grupos mixtos,
  flecha y animación de disparo y de caída). 
- ✅ #221 parte 6: `class`/`bonus` (triángulo lancero > jinete > arquero > lancero), jinete atacando y cayendo, tooltips «fuerte contra…»
  y la IA que elige composición y contraataca según lo que ve (ver «Triángulo (parte 6, hecho)»).
- ✅ #227: torres con disparo automático, murallas y puertas que afectan a las rutas, ataques a barreras que cierran
  el paso y su retirada al destruirse. La IA construye defensas según dificultad.

Unidades y edificios tienen **vida**. Las unidades con ataque pueden golpear cuerpo a cuerpo a las de otro bando
(los otros jugadores que no son aliados). El combate se resuelve dentro del turno, de forma determinista y
simultánea. La victoria y la derrota (#223) están en `turnos.md`. Las ventajas entre tropas (arqueros y jinetes) están diseñadas en este archivo (#221).

## Datos (constitución IV: todo en `data/`)

Cada unidad (`data/units.json`) y edificio (`data/buildings.json`) lleva `hp` y `armor`; las unidades que atacan,
además `attack` (0 = no ataca). Constantes en `data/game_config.json`: `min_damage` (1).

| Quién | Vida | Ataque | Armadura |
|---|---|---|---|
| Aldeano | 12 | 3 | 0 |
| Explorador | 16 | 0 (no ataca) | 0 |
| Lancero (`spearman`) | 22 | 8 | 1 |
| Garrotero (`clubman`) | 20 | 7 | 0 |
| Centro urbano | 1000 | 6 (alcance 6) | 3 |
| Cuartel | 480 | — | 3 |
| Torre (`tower`) | 400 | 6 (alcance 6) | 5 |
| Muralla y puerta (`wall`, `gate`) | 400 | — | 8 |
| Resto de edificios | casa 300, campamentos y molino 400, granja 200 | — | 3 (granja 0) |

Los números son propuestas de partida, afinables en `data/` sin tocar código.

**Cuánto dura un combate.** Las tropas de tierra iguales se matan en 3-5 turnos (lancero 4, jinete 5, caballero 5) y la que tiene
ventaja gana en 2-4, porque un combate de 10 o 15 turnos es media edad. Se ajusta con la **vida**: el daño, la armadura y
las mejoras no cambian. Los edificios grandes aguantan la mitad que antes: diez lanceros tardan unos 20 turnos en
tirar un centro urbano; para eso están los cañones.

## Reglas

- **Bandos**: cada unidad tiene `owner`: el jugador al que pertenece. Los que no son aliados son enemigos. No hay unidades neutrales
  (`neutral` queda solo para los puestos comerciales, ver `comercio.md`).
  Nunca se ataca a un propio.
- **Alcance**: cuerpo a cuerpo. Se ataca a una unidad en la misma casilla o en una adyacente (8 vecinas) y a un
  edificio desde una casilla adyacente a su huella (igual que el alcance de trabajar, ver `unidades.md`).
  Un ataque por unidad y turno.
- **Fórmula del daño**: `daño = max(min_damage, ataque − armadura)` (enteros, sin azar). Lancero contra garrotero:
  8 − 0 = 8; garrotero contra lancero: 7 − 1 = 6; aldeano contra aldeano: 3.
- **Rasgos de las unidades propias** (`UnitTraits`, datos en `data/units.json`): `still` suma ataque o armadura el turno
  que la unidad no se mueve. `aura` (general, kan, monje guerrero) suma a las tropas propias cercanas, sin contarse a sí misma; varias no se acumulan
  (cuenta la mayor) y con `when_attacking` solo vale el turno en que golpea. `shots` son varios disparos que restan la
  armadura por separado. `splash` hiere también a los enemigos cercanos al objetivo, nunca a los propios. `charge` es una
  carga propia que multiplica la de la civilización. `shoots_moving` apunta al primer enemigo que entra a su alcance
  mientras cumple la orden de mover, una vez por turno, y sigue su camino. `pair` suma junto a otra unidad igual. `deflect`
  reduce el primer golpe que recibe cada turno (el del paso más temprano; empate, el atacante de id menor); los disparos
  de torre y el contraataque no cuentan. Los demás valen también en el contraataque.
- **Orden `attack`** (objetivo: unidad o edificio enemigo): la unidad se acerca por la ruta más corta hasta una
  casilla de alcance y ataca **en el turno en que lo tiene a alcance** (#243, parte 1: por pasos simultáneos, aunque gaste todo su movimiento; el golpe se aplica aunque el objetivo se aleje después). Es persistente: sigue turno tras turno
  hasta que el objetivo muere (queda inactiva) o se le da otra orden. Si el objetivo deja de verse (niebla) o se
  aleja, sigue hacia su última casilla conocida. Los aldeanos pueden recibir la orden pero solo si se les manda.
  Un explorador la rechaza con un motivo (`attack` 0). En un grupo mixto solo la reciben los que atacan.
  Implementada en la parte 4 (`GameSession.order_attack`, `TurnResolver._attack_unit`) solo contra **unidades**
  enemigas **visibles al ordenarla** (motivos de rechazo: `not_found`, `not_enemy`, `unexplored`, `cannot_attack`);
  los edificios enemigos se atacan con `GameSession.order_attack_building` (#222, parte 4: la unidad camina a una casilla adyacente a la huella y la orden se completa cuando el edificio queda en ruinas; solo contra edificios que el que ordena ve o recuerda). Persecución sin trampas (#243, parte 4): la unidad va
  hacia el objetivo mientras su bando lo ve (`TurnResolver._sees`, con las posiciones del final del paso anterior) y, si
  lo pierde, a la **última casilla donde se vio** (`Order.target_pos`, ya guardada); si al llegar a ella (o al lado) no lo
  ve, la orden se completa y queda inactiva. Al matar al objetivo (en la fase de ataque) la
  orden se completa y la unidad queda inactiva en ese mismo momento; si el objetivo desaparece, también.
- **Resolución simultánea** (ver `turnos.md`): 1) todas las unidades se mueven (por id); 2) todas las que están en
  alcance de su objetivo atacan **calculando el daño con la vida del inicio de la fase de ataque** y se aplica de
  golpe; así dos unidades pueden matarse a la vez y el orden por id no da ventaja. Una unidad que muere en este
  turno **sí** ataca en él.
- **Atacar es quedarse**: la unidad que ataca no gasta movimiento en otra cosa; una unidad que recibe daño no
  cambia de orden sola (los aldeanos con un enemigo a la vista cerca se van a trabajar a otro sitio al acabar el turno).
- **Ataque automático**: una unidad con `attack` > 0, de tipo militar (lancero, garrotero; no el aldeano) e
  **inactiva** ataca sola al enemigo más cercano (por ruta; empate: id menor) que esté dentro de su visión;
  a los edificios solo con una orden. No cambia las órdenes que ya tenga.
- **Torres (#227) y centros urbanos**: el edificio completo y no arruinado elige una unidad viva enemiga dentro de `defense.range` (6),
  usando distancia Chebyshev hasta la huella y desempate por id; dispara una vez por turno con el daño de
  `defense.attack` (6) y la armadura del objetivo. El objetivo se elige con las posiciones finales del movimiento y
  todos los disparos se planean antes de aplicarlos, así que una torre destruida durante el turno también dispara.
  La resolución emite `defense_shot`; el daño cuenta para muertes y estadísticas. Los valores salen de
  `data/buildings.json`. La visibilidad del rival no limita el disparo. Se ve volar una flecha desde el edificio y suena.
- **Murallas y puertas (#227)**: bloquean rutas; las unidades propias pueden atravesar una puerta terminada, las
  enemigas no, y una puerta en obra no se abre. Si avanzar atacando o una orden de ataque no encuentra ruta por una
  barrera enemiga, la unidad golpea la barrera que cierra el camino; mover normalmente no da esa orden. Al quedar
  destruidas, muralla y puerta desaparecen inmediatamente y se recalculan las rutas.
- **Muerte**: con vida ≤ 0 la unidad queda **muerta** al acabar la fase de ataque: ya no cuenta para casillas,
  población, visión ni objetivos, y suelta lo que lleve. Su animación de muerte se reproduce en ese mismo turno;
  al empezar el siguiente desaparece (se elimina del estado en esa resolución). Un edificio con vida 0 pasa a **ruinas**: deja
  de funcionar (sin población, depósito ni producción; la cola queda parada y se pierde) y sigue ocupando su huella
  como obstáculo, hasta que su dueño lo repara o quita las ruinas (`edificios.md`).
- No hay curación en este pedido. La vida se guarda con la partida.
- `charge` (#273, parte 2): la caballería francesa que recorre al menos 4 casillas antes de golpear multiplica el daño
  final del golpe por 1,25 (redondeo hacia abajo, respetando `min_damage`). Sin ese recorrido no recibe el bono; no se
  aplica al contraataque.
- Guardado: `hp`, `owner`, objetivo de ataque, estado muerto y campamento de origen; sube la versión (los guardados
  anteriores se cargan con vida al máximo, si es factible, o no se cargan).

## Golpes de una escuadra

(Qué es una escuadra: `unidades.md`.) Los números de ataque y armadura son de **una figura**, y en pantalla el ataque sale «8×4».

- Cada figura en pie da su golpe: daño = (ataque con sus ventajas − armadura, mínimo 1) × figuras. A media vida pega la mitad.
- Todos los golpes de una segunda oleada (las respuestas) salen de las figuras que queden tras la primera.
- **Golpes sobrantes** (`TurnResolver._spread_blows`): el reparto es por figuras. Si dos bastan para acabar con el enemigo, las otras dos
  pegan a otro que tengan a su alcance (y, si no hay ninguno, a un edificio enemigo a su alcance).
- **Elegir a quién van los que sobran** (Noe, 29 dic 2026; `Order.spare`, `GameSession.order_spare`): al mandar atacar a una sola escuadra a
  la que le sobran golpes, el juego lo dice («Con 1 basta. Te sobran 3 golpes») y marca en amarillo a quién alcanza desde donde pegará.
  Otro clic le manda los que hagan falta para tumbarlo; si aún quedan, se sigue eligiendo. El cuadro del ratón dice cuánto le quitarían.
  - Clic otra vez en el mismo enemigo: pegan todos a ese. Con todo repartido, un clic en un enemigo vuelve a ser atacar con todos.
  - Lo que no se elige se reparte solo, como arriba. También si, al resolver, el elegido ya no está a su alcance.
  - Con varias tropas elegidas no se pregunta: se reparten solos. Se puede elegir luego seleccionando la escuadra sola.
  - La previsión («−24», «Cae») ya cuenta el reparto. La IA normal y la difícil mandan los suyos a donde más ataque enemigo tumban
    (`RivalAIGuerra.share_spare`); la fácil deja que se repartan solos.
- El daño alrededor (`splash`) hiere también a otras figuras de la escuadra atacada, y en las de al lado a varias: como mucho las que
  dice `splash.figures`.
- Una torre o un centro urbano tiran una flecha: hacen caer como mucho las figuras que quepan en ese daño, no pegan a las cuatro.
- El prelado cura a cada figura; la curación en la frontera va por porcentaje de la vida, así que sirve igual.
- Las escuadras rodean al enemigo buscando cada una su casilla: si la primera línea está cogida, van por el lado (hasta 6 pasos de rodeo) o
  esperan detrás. Los tiradores disparan por encima.
- La previsión y el registro del combate cuentan figuras: «Pierdes: 2» son dos de los tuyos, no dos escuadras.

## Órdenes con condición

Fase 3 de la auditoría (Noe, 30 dic 2026). Los números son de Claude (`data/game_config.json`).

- **Emboscar** (`Unit.STANCE_AMBUSH`, una postura más): sin órdenes, la tropa espera **sin moverse ni atacar**, tampoco a quien tenga a tiro, hasta
  que un enemigo a la vista llega a `ambush.radius` (3) casillas. Si llega **durante el turno**, salta sobre él en ese mismo paso
  (`TurnResolver._spring`) y su golpe hace un `ambush.pct` (25 %) más de daño. Si ya estaba cerca al empezar el turno, lo ataca sin ese extra. No
  persigue más allá de esas casillas, y contesta a quien le pega si lo tiene a su alcance. No está escondida: el enemigo la ve como a
  cualquiera, pero no sabe qué postura tiene.
- **Retirarse** (`Unit.retreat`, `Retreat`): si a la tropa le pegan y le queda menos del 25 % o el 50 % de su vida (`retreat_steps`; por defecto,
  nunca), al acabar el turno deja lo que hacía y recibe la orden de ir al centro urbano propio más cercano, donde se cura (`fronteras.md`). Se
  ve su camino y se le puede mandar otra cosa: solo vuelve a irse si le pegan otra vez. A 5 casillas o menos del centro urbano ya no se
  mueve. Sin centro urbano, aguanta.
- **Panel**: «Emboscar» es la cuarta postura; al elegir la tropa, un marco en el suelo rodea las casillas a las que salta. «Retirarse» es un
  botón que pasa de nunca a 25 % y a 50 %, con el número en la esquina.
- La máquina embosca en casa a los de cuerpo a cuerpo mientras no ve a nadie, y pone a su general y a sus carros la retirada al 50 %.

## Rodear y terreno

Dónde está quien recibe el golpe cambia el daño (`Battleground`; fase 3 de la auditoría, Noe, 30 dic 2026). Los porcentajes se suman y valen igual
para los golpes, las respuestas, lo que salpica y las flechas de torres y centros urbanos.

| Situación | Cambio | Dato |
|---|---|---|
| **Rodeado**: dos soldados enemigos del mismo equipo pegados a él en lados opuestos | +25 % a todo lo que recibe | `flank.pct` de `game_config.json` |
| **En un vado** | +25 % a todo lo que recibe | `hurt_pct` en `biomes.json` |
| **Entre los árboles** (suelo de hojarasca del bosque) | −25 % a los disparos | `shot_pct` en `biomes.json` |

- Lados opuestos: la casilla de enfrente o una de las dos de su lado. Rodean los soldados de tierra con ataque, estén o no atacándole; ni
  exploradores, ni aldeanos, ni cazas. A un caza no se le rodea ni le importa el suelo. A un edificio tampoco se le rodea.
- **Las tropas rodean solas** (`TurnResolver._flank_path`): quien ataca cuerpo a cuerpo, si otra de las suyas ya está pegada al enemigo o va a estarlo, da la
  vuelta hasta el lado opuesto cuando llega este turno y sin pasar junto a ningún otro soldado enemigo (zona de control).
  Por eso una línea de escuadras, un muro, el agua o la montaña guardan los lados, y una escuadra suelta cae antes.
- A igual distancia, se ataca desde fuera del vado.
- La máquina usa las mismas reglas y prefiere pegar a quien ya está rodeado o en un vado (`RivalAIGuerra.best_target`).
- En pantalla: un icono junto a la barra de vida marca a quien está rodeado, o lo estará con las órdenes dadas. El cuadro del ratón y el panel
  dicen los porcentajes. La previsión («−24», «Cae») ya los cuenta; el cuadro solo cuenta con quien ya está al lado.
- Tests: `tests/test_battleground.gd`.

## Golpes simultáneos

Reglas iguales para personas y máquina, y para cualquier número de bandos (Noe, 26 dic 2026):

- Al ordenar atacar se ve la silueta de la unidad donde acabará (ver "Silueta en el destino" en `turnos.md`), y **los golpes de
  todos salen a la vez al terminar el turno**. No importa quién dio antes la orden ni quién terminó antes. Si dos se matan a la
  vez, caen los dos.
- Hasta entonces hay una **previsión** (`TurnResolver.preview_side`): sobre cada enemigo atacado sale el daño que le harán los
  ataques ya ordenados («−16» o «Cae») y su trozo de barra en claro, contando con que se quede donde está.
- **Atacan solo las que hacen falta** (`CombatForecast.enough`): si unas pocas tumban este turno al enemigo, van las más
  cercanas y las demás siguen seleccionadas y libres para otra orden, con un aviso. Repetir el clic las manda también.
- **Los movimientos se cruzan paso a paso**: dos ejércitos que se buscan se paran donde se
  encuentran y luchan. A quien se retira solo se le pega si se le alcanza; irse cuando ya lo tenían pegado al empezar el turno
  cuesta el golpe.
- **Los golpes no se desperdician** (`TurnResolver._spread_blows`): cuando los primeros golpes que llegan ya tumban a una unidad,
  los demás van a otro enemigo a su alcance, al que menos vida le quede, y solo si no hay ninguno, a un edificio enemigo a su alcance. Quien no llega a su objetivo pega al enemigo que
  tenga a mano (el que le ha cortado el paso), y si su objetivo viene hasta él, le pega.
- **Las tropas sin orden buscan a otro**: no van a por el enemigo que este turno ya tumban las que tienen orden de atacarle
  (`TurnResolver._find_covered`), salvo que no vean a nadie más.
- En la repetición, **todos los que atacan al mismo edificio pegan a la vez** (`TurnAnimator.blow_groups`); los golpes entre unidades
  se cuentan uno a uno.
- Los ataques de varios turnos siguen solos, y el ataque automático de las tropas sin órdenes también.

## Ver el resultado antes de atacar

- Con tropas seleccionadas, al pasar el ratón sobre un enemigo (unidad o edificio) sale un cuadro (`CombatTip`): lo que le
  quitas y te quita por turno, en qué turno das el primer golpe si aún no llegas, en cuántos cae, cuántas tropas pierdes y si
  hay más enemigos cerca (a 6 casillas).
- El cálculo (`CombatForecast.fight`) usa las reglas del turno: bonus, carga, disparos, auras y un golpe por turno del
  objetivo al más cercano. Supone que el objetivo se queda y se defiende, y que nadie más interviene; contra un edificio, la
  distancia es en línea recta.
- Con una tropa, un explorador o un ejército seleccionado se tiñe el suelo al que llega este turno: **azul**, o **rojo** donde un
  enemigo a la vista (o una torre conocida) le puede pegar el turno siguiente. Un aro rojo marca a los enemigos que ya tiene a
  tiro (`CombatForecast.reach`). Cuenta la zona de control.
- Nada de esto usa información de la niebla ni cambia el estado.

## Qué ve el jugador

- **Barra de vida** sobre unidades y edificios: se ve cuando la vida **no está al máximo** (y en un edificio, también al **seleccionarlo**); verde
  (>50 %), amarilla (>25 %), roja. Los muertos y las ruinas no la llevan. El panel de la selección muestra `vida/máx`.
- **Enemigos**: se distinguen por el color de su jugador; clic derecho en una unidad enemiga
  visible o un edificio enemigo visible/recordado con unidades propias seleccionadas da la orden `attack`; el cursor
  lo indica. Un edificio terminado cambia de aspecto según la vida que le queda (`damage_stages`
  de `data/visual_states.json`): hasta el 67 %, **tocado** (agujeros en la cubierta y humo); hasta el 34 %, **ardiendo** (cubierta abierta,
  muros tiznados y fuego); con vida 0, **ruinas** (muros rotos, escombros y humo). Donde no hay visión se recuerda el último daño visto.
- **Plan del turno siguiente** (#205): al seleccionar una unidad con orden `attack`, el rastro llega hasta la casilla
  desde la que atacará y se marca al objetivo con un círculo rojo y una línea desde donde acabará: continua si le
  golpeará este turno, discontinua si aún no llega. Si ya está en alcance, solo el marcado
  (`TurnResolver.preview_unit` devuelve `target: {unit_id, pos, hits}`).
- **Orden**: clic derecho sobre una unidad enemiga visible o un edificio enemigo visible/recordado con unidades
  propias seleccionadas; marcador rojo en el objetivo, cursor en cruz y "atacando" en el panel de selección (con
  "ataque N").
- Animaciones: atacar (golpe hacia el objetivo) y morir, 8 direcciones como el resto. El lancero tiene hojas propias
  (estocada de 4 fotogramas, que avanza con la fase de acción del turno y no se repite; caída hacia atrás de 5
  fotogramas que acaba tumbado con la lanza al lado). Las unidades sin hoja de golpe (aldeano) se quedan
  en su pose de reposo al golpear y se desvanecen al morir. No se muestran textos flotantes con el daño.
  El muerto muestra su caída en la animación del turno en que llega a 0 de vida y desaparece en
  cuanto acaba esa animación (en el estado sigue, sin contar para nada, hasta el turno siguiente). A los enemigos nuevos se les ve
  durante la animación, en cuanto la niebla se abre al andar (ver `mapa.md`).

## Criterios de aceptación

- Dada cualquier unidad o edificio, entonces tiene `hp` y `armor` en `data/`; se ve su barra al seleccionarlo o si está dañado.
- Dado un ataque de 8 contra armadura 1, entonces el daño es 7; con ataque ≤ armadura, el daño es `min_damage`.
- Dados un lancero y un garrotero enemigo en alcance, cuando se resuelve el turno, entonces los dos se golpean con la
  vida del inicio de la fase; si los dos tienen vida ≤ el daño, los dos mueren en ese turno.
- Dado un lancero con `attack` a un enemigo lejano, cuando pasan turnos, entonces se acerca y ataca hasta matarlo y
  queda inactivo; con otra orden deja de atacar.
- Dada una unidad cuyo HP llega a 0 durante un turno, entonces la animación de muerte ocurre en ese turno; deja de
  contar de inmediato y desaparece del estado al empezar el siguiente.
- Dado un edificio con vida 0, entonces queda en ruinas y deja de producir, de aportar población y de aceptar depósitos.
- Dada una unidad militar inactiva con un enemigo en su visión, cuando se resuelve el turno, entonces le ataca sola;
  un aldeano no; las órdenes existentes no se alteran.
- Dado un explorador, cuando se le ordena atacar, entonces se rechaza con un motivo y el estado no cambia.
- Dado un mapa nuevo, entonces todas las unidades son de algún jugador.
- Dado el mismo estado y semilla, entonces el combate da el mismo resultado; guardar y cargar a mitad no lo cambia.
- (#227) Dada una torre en pie y una unidad enemiga a 6 casillas o menos, entonces recibe un disparo por turno;
  la torre en obra o en ruinas no dispara, y el disparo cuenta aunque la torre caiga ese turno.
- (#227) Dada una barrera enemiga que impide una ruta de avanzar atacando, entonces la unidad la ataca; al destruirse,
  desaparece y vuelve a haber ruta.

## Arqueros, jinetes y ventajas entre tropas (diseño de #221; ✅ ataque a distancia del arquero (parte 3) y triángulo `class`/`bonus` (parte 6))

Tres tropas se ganan entre sí, para que elegir ejército sea una decisión. Todo son datos en `data/units.json` salvo
dos mecánicas nuevas: el **ataque a distancia** y el **bonus de daño por clase**.

### Datos nuevos (constitución IV)

Cada unidad militar lleva `class` (`spear`, `archer`, `cavalry`; el garrotero y el aldeano, `infantry`), `range`
(casillas; 1 = cuerpo a cuerpo, como hasta ahora) y `bonus` (opcional): `{"cavalry": 1.5}` = ×1,5 de ataque contra esa
clase. Constante en `data/game_config.json`: `ranged_needs_sight` (true, ver Alcance).

| Quién | Vida | Ataque | Armadura | Alcance | Mov. | Coste | Turnos | Bonus |
|---|---|---|---|---|---|---|---|---|
| Lancero | 22 | 8 | 1 | 1 | 4 | 60 comida + 20 madera | 3 | ×1,5 contra `cavalry` |
| Arquero (`archer`) | 15 | 5 | 0 | 4 | 4 | 30 comida + 40 madera | 3 | ×1,5 contra `spear` |
| Jinete (`horseman`) | 34 | 9 | 1 | 1 | 7 | 80 comida + 60 oro | 4 | ×1,5 contra `archer` |

Son las propuestas del issue (afinables en `data/`); armadura del jinete, turnos de producción y visión (arquero 6,
jinete 6) las he puesto yo.

Triángulo: **lancero > jinete > arquero > lancero**, el mismo entre las tropas de cada edad (`evolucion.md`). Daño con bonus:
`daño = max(min_damage, floor(ataque × bonus) − armadura)`, sin azar. Ejemplos: lancero contra jinete
floor(8×1,5)−1 = 11; jinete contra arquero 13 − 0 = 13 (muere en 2 golpes); arquero contra lancero floor(7,5)−1 = 6;
arquero contra jinete 5−1 = 4 (sin bonus); jinete contra lancero 9−1 = 8. Contra edificios no hay bonus.

### Cómo quedó el ataque a distancia (parte 3, hecho)

- `range` ya se lee de `data/units.json` (`GameData.attack_range`; sin `range`, 1) y `ranged_needs_sight` de `data/game_config.json`.
  Solo el arquero tiene `range` 4; `class` y `bonus` aún no existen (parte 6): el daño sigue siendo `max(min_damage, ataque − armadura)`.
- Código: `TurnResolver._can_hit` / `_can_hit_building` (alcance + vista), `_firing_cells` (casillas de disparo) y `_goals_for_unit`.
  **Vista**: `_sees` mira si alguna unidad o edificio vivo del **bando** del tirador tiene la casilla en su visión (no la niebla
  guardada, que se recalcula al acabar el turno). Un compañero que ve al objetivo basta. Con los pasos de #243: en el paso 0, con
  las posiciones del inicio del turno; en los pasos 1 a N, con las del **final del paso anterior** (`_sight_pos`), así que el
  arquero que entra a alcance y a la vista en el mismo paso dispara en el siguiente.
- **Colocación**: el arquero va al **anillo exacto de su alcance** (Chebyshev = `range`) alrededor del objetivo; si no hay casilla libre
  y transitable en ese anillo, prueba el anillo de dentro (así funciona la regla de una escuadra por casilla). Con el mismo coste de ruta, la
  elección es la del buscador de rutas, así que puede acabar en una diagonal del anillo, no en línea recta. Si el objetivo está en
  alcance pero **no lo ve** (niebla), se acerca como un cuerpo a cuerpo hasta verlo y entonces dispara (el mismo turno). Contra un edificio, igual (anillo a `range` de su huella; nunca pegado si hay sitio).
- El evento `attacked` lleva `ranged: true` si el que golpea tiene `range` > 1; el animador (`TurnAnimator.active_shots`) crea de ahí
  una flecha: sale al soltar la cuerda (40 % de su golpe) y llega al final, en arco bajo, y solo se dibuja donde hay visión. Desde
  #243 (parte 2) el disparo sale en el paso en que se apuntó y vuela hacia la casilla de la víctima en ese paso.
  La barra de vida se actualiza con el estado final del turno (como el cuerpo a cuerpo), no justo al llegar la flecha.
- **Plan del turno**: `preview_unit` añade `range` al objetivo; para un arquero se dibuja un rombo tenue con su alcance centrado en el
  punto de disparo, además de la línea de ataque (que ya salía de ahí).
- Pruebas: `tests/test_ranged_combat.gd`.

### Triángulo (parte 6, hecho)

- Datos: `class` y `bonus` en `data/units.json` (tabla de arriba). `GameData.unit_class`, `bonus_vs(kind, clase)` y
  `damage_vs(kind_atacante, ataque, kind_objetivo, armadura)` = `max(min_damage, floor(ataque × bonus) − armadura)`; la usa
  `TurnResolver._combat` contra **unidades**. Contra edificios no hay bonus. Sin azar, sin campos nuevos de estado (no sube la versión).
  Garrotero, aldeano y explorador son `infantry` (sin bonus ni ventaja contra ellos).
- Consecuencia: el arquero (5) hace 6 al lancero (antes 4) y el lancero 11 al jinete; jinete 13 al arquero (lo mata en 2 golpes).
- Tooltip del botón de entrenar (`OrderList.matchup_text`): «Fuerte contra jinetes (×1,5). Débil contra arqueros.», sacado de los datos
  (`GameData.strong_against` / `weak_against`: «débil» = las tropas que tienen bonus contra su clase).
- Arte: jinete con golpe y caída (`unit/horseman_attack`, `unit/horseman_die`; ver `unidades.md`).
- IA: composición y contraataque según lo que ve (ver `ia.md`). Pruebas: `tests/test_matchups.gd`.

### Reglas

- **Alcance a distancia**: una unidad con `range` > 1 puede atacar a un objetivo a distancia de Chebyshev ≤ `range`
  (para un edificio, a su casilla de huella más cercana). Con `range` 1 sigue valiendo la regla de arriba.
- **Solo lo que ve**: un ataque a distancia exige que el objetivo esté en una casilla **visible** para su bando en
  ese momento (visión de la fase de movimiento ya resuelta; con pasos simultáneos, la del inicio del turno en el paso 0 y
  la de las posiciones del paso anterior en los demás: ver `turnos.md`). No dispara a ciegas contra la niebla ni contra recuerdos.
  No hay línea de visión por obstáculos (árboles, edificios no tapan): simple y fiable.
- **Sin azar**: el arquero nunca falla ni se desvía (decisión propuesta en el issue), para que el plan del turno sea fiable.
- **Sin castigo cuerpo a cuerpo**: un arquero con un enemigo pegado dispara con normalidad (sin alcance mínimo).
- **Colocarse a su alcance**: la orden `attack` lleva a cada unidad a la **primera casilla de su ruta desde la que
  alcanza al objetivo** (a `range` casillas como mucho), no a una adyacente. En un **grupo mixto**, cada uno se para
  donde le toca: los lanceros y jinetes se meten en el cuerpo a cuerpo y los arqueros se quedan detrás. Cabe la regla
  de una escuadra por casilla (si está ocupada, la más cercana con hueco que siga a su alcance).
- **Resolución**: igual que el resto (ver Resolución simultánea): mover, y luego todos los que están en alcance golpean
  con la vida del inicio de la fase. El arquero que muere en este turno también dispara.
- **Ataque automático**: una unidad inactiva con `attack` > 0 elige al enemigo más cercano dentro de su **visión** y se
  acerca solo lo justo para alcanzarlo (los arqueros dejan de avanzar al tener alcance).
- **Rival**: el rival con IA (`ia.md`) ya produce las tropas nuevas.
- Guardado: sin campos nuevos de estado (`class`, `range`, `bonus` son datos); no sube la versión.

### Qué ve el jugador

- **Proyectil**: al disparar el arquero se ve una **flecha** que vuela de él al objetivo durante la fase de acción
  del turno, en arco bajo, y el golpe (barra de vida, caída) se aplica al llegar. Una flecha por disparo.
- **Panel de selección**: ataque, armadura y alcance (`ataque 5 · armadura 0 · alcance 4`); con bonus, `+50 % contra
  lanceros`. En varias unidades, el resumen por tipo ya existente.
- **Botón de producción**: el tooltip dice contra qué es fuerte y contra qué débil (p. ej. «Arquero — fuerte contra
  lanceros, débil contra jinetes. 30 comida, 40 madera»). Se genera a partir de `bonus` en los datos.
- **Plan del turno**: la línea de ataque (#205) parte del punto de disparo y, para un arquero, se marca el alcance.
- Arte: arquero (capucha verde, arco y carcaj), jinete (caballo pardo con jinete de armadura ligera y lanza corta),
  cada uno con quieto, andar, golpe/disparo y caída en 8 direcciones, retrato e iconos.

### Criterios de aceptación

- Dado un arquero y un enemigo visible a 4 casillas, cuando se resuelve el turno, entonces dispara sin acercarse más
  y se ve la flecha; a 5 casillas se acerca primero lo justo.
- Dado un enemigo a 3 casillas dentro de la niebla (no visible), cuando se ordena atacar, entonces el arquero no
  dispara hasta verlo.
- Dado un grupo con lanceros y arqueros al que se ordena atacar a un enemigo, entonces los lanceros acaban adyacentes
  y los arqueros a su alcance sin pegarse (si pueden).
- Dados lancero, jinete y arquero, entonces el daño es: lancero→jinete 11, jinete→arquero 13, arquero→lancero 6;
  y sin ventaja: arquero→jinete 4, jinete→lancero 8, lancero→arquero 7.
- Dado un arquero y un lancero con vida suficiente, entonces ambos se golpean con la vida del inicio de la fase.
- Dado el mismo estado y semilla, entonces el combate con arqueros y jinetes da el mismo resultado; guardar y cargar
  a mitad no lo cambia.
- Dada una unidad de caballería francesa, cuando recorre 4 casillas antes de golpear, entonces hace ×1,25 de daño;
  con menos de 4 casillas aplica el daño normal.
- Dada una unidad nueva con `range`, `class` y `bonus` en `data/` y sin código, entonces funciona (constitución IV).

## Pasos simultáneos, zona de control, posturas y avanzar atacando (diseño de #243; pendiente, por partes)

**Estado:** ⏳ diseño (la parte 1, pasos y golpe al primer alcance, ya está hecha: ver `turnos.md`). Cómo se resuelve el turno (pasos, golpe al primer alcance, zona de control, plan) está en `turnos.md`.
Aquí, lo propio del combate. Al hacerse cada parte, se actualizan las reglas de arriba y se borra de aquí. Cambia respecto a
lo de arriba: «en el mismo turno si le sobra movimiento» y «sigue hacia su última casilla conocida / persigue la posición
real» (ver abajo); «mover y luego atacar» pasa a ser «pasos, y todos los golpes a la vez».

- **Alcance y golpe**: se golpea desde el paso en que el objetivo entra a alcance (`range`, con vista si es a distancia),
  llegues con el movimiento que llegues. El golpe apuntado se aplica aunque el objetivo se aleje después.
- **Perseguir sin hacer trampa** (✅ hecha, parte 4; ver arriba): la unidad con `attack` persigue lo que **ve su bando**. Si el objetivo entra en la niebla,
  va a la **última casilla donde se vio**; si al llegar no lo ve, **queda inactiva** (una orden `attack` sobre unidad
  se da por terminada). Los edificios no se mueven: sin cambios.
- **Posturas** (✅ hecha, parte 5; `Unit.stance`, `GameSession.set_stance`) (solo unidades militares; en el panel de selección; se guardan; por defecto **agresiva**; el general y el kan, defensiva: `stance` en `data/units.json`). Solo gobiernan lo que
  hace una unidad **inactiva** (sin orden); una orden explícita siempre manda:
  - **Agresiva**: ataque automático como hoy: persigue al enemigo más cercano que ve (por ruta; empate id menor).
  - **Defensiva**: persigue **poco**: solo a enemigos a `defensive_leash` (3, `data/game_config.json`) casillas o menos de su
    **puesto** (`Unit.post`: la casilla donde quedó inactiva tras ponerle la postura o acabar su última orden), igual que la
    correa; contraataca y, sin enemigos cerca, vuelve a su puesto. (Decisión: sin esa correa corta sería
    igual que la quieta.)
  - **Quieta**: no se mueve nunca por sí misma ni vuelve a un puesto; golpea solo a lo que tenga a alcance (en el paso 0 o
    en el paso en que un enemigo entra a su alcance; el de id menor).
  - **Emboscar**: ver «Órdenes con condición».
  El rival con IA usa las posturas con las mismas órdenes que el jugador.
- **Contraataque** (✅ hecho, parte 5; `TurnResolver._counterattack`, eventos `attacked` con `counter: true`) (segunda ola, tras el daño de la primera): un soldado **superviviente** que ha recibido daño, no ha
  apuntado golpe este turno y tiene postura agresiva o defensiva (con cualquier orden menos `attack`) devuelve **un golpe** al
  atacante que más daño le hizo (empate: id menor) **si lo tiene a alcance** (con vista si es a distancia) sin moverse ni
  cambiar de orden. Es simultáneo entre los que contraatacan; los muertos en la primera ola no contraatacan; un
  contraataque no provoca otro. Los aldeanos y exploradores no contraatacan.
- **Avanzar atacando** (✅ hecha, parte 6; `Order.TYPE_ATTACK_MOVE`, `GameSession.order_attack_move`, que reparte destinos como
  Mover) (orden `attack_move`, destino: una casilla): la unidad camina hacia ella y, por el camino,
  **ataca como una agresiva** a los enemigos que ve (el más cercano; persigue con la regla de arriba); al acabar con ellos
  (o al perderlos de vista) **sigue hacia la casilla**. La zona de control la para como a cualquiera. Solo militares
  (los demás la rechazan con motivo, como `attack`). Orden persistente hasta llegar o recibir otra. La IA del rival la usa
  cuando su oleada marcha hacia la zona del jugador sin conocer su base (antes era Mover).
- Guardado: `stance` y `post` en cada unidad (con valores por defecto si faltan: no hace falta subir la versión); la última
  casilla vista es `Order.target_pos`, que ya se guardaba; el destino de `attack_move` también va en `target_pos`.

### Qué ve el jugador (#243)

- **Panel de órdenes** (✅ parte 5; unidades militares): tres botones de postura (iconos `ui/stance_*`: espada, escudo, estaca) (agresiva por defecto, defensiva, quieta) con la
  activa resaltada y tooltip con una frase; en una selección mixta se aplica a las que son militares. Sin postura en
  aldeanos ni exploradores.
- **Avanzar atacando** (✅ parte 6): botón en el panel de órdenes (icono `ui/attack_move`, flecha roja con lanza) y tecla **A**;
  después, clic izquierdo en la casilla (como Mover; clic derecho o Esc cancela). El plan del turno marca el camino y dónde
  se parará por zona de control; el panel de selección dice «avanzando al ataque».
- **Plan del turno**: marcador de «aquí te paras» en la casilla de zona de control; sin información de la niebla.
- **Animación**: golpe en el paso en que se apunta (✅ parte 2, ver `turnos.md`); el contraataque, tras los golpes.

### Criterios de aceptación (#243)

- Dada una unidad con orden de atacar cuyo objetivo entra en la niebla, entonces va a la última casilla en que lo vio y, si
  al llegar no lo ve, queda inactiva.
- Dada la orden **avanzar atacando** a una casilla, entonces la unidad avanza, ataca a los enemigos que ve por el camino y,
  al acabar con ellos, sigue hacia la casilla; un aldeano la rechaza con motivo.
- Dada una unidad militar, entonces tiene postura (agresiva por defecto), se cambia en el panel y se guarda; con
  defensiva no persigue y vuelve a su puesto; con quieta no se mueve sola.
- Dado un soldado golpeado, vivo, sin golpe apuntado y con postura agresiva o defensiva, cuando tiene al atacante a
  alcance, entonces devuelve el golpe en el mismo turno; con quieta, solo si ya lo tenía a alcance para apuntarle en el paso 0 (no hay
  contraataque aparte).
- Dado un contraataque que mata, entonces el muerto no contraataca; no hay cadenas de contraataques.

## Decisiones (propuestas de #220, a confirmar por Noe)

- Daño simultáneo con la vida del inicio de la fase (todo el combate, sin ventaja por id).
- Aldeanos atacados: al acabar el turno se van a un sitio sin enemigos cerca (`economia.md`); también se pueden refugiar en el
  centro urbano con «Poner a salvo». No atacan.
- Parte 1: el ataque automático filtra por distancia euclídea a la visión de la unidad y no por la niebla del jugador;
  los muertos solo se dibujan mientras se anima el turno en que caen y las
  ruinas de un edificio que aún tiene el dibujo antiguo se ven oscurecidas, sin escombros.
- Parte 4: el golpe se anima tras caminar (como las demás acciones); desde #243 (parte 1) golpea el mismo turno aunque
  llegue con todo el movimiento gastado (una unidad que ya estaba en alcance golpea siempre). Los muertos de otro
  bando se desvanecen en vez de caer.
- Los edificios solo reciben daño de unidades enemigas y el rival los ataca con órdenes de `attack` contra edificios (#222, parte 4).

## Pendiente

- Curar; botín de los campamentos.
