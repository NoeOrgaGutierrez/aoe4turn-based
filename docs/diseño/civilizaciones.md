# Civilizaciones y monumentos

Decisión de Noe (26 dic 2026): las civilizaciones pasan a ser las de Age of Empires IV, con mecánicas bastante parecidas
pero que tengan sentido por turnos, y desde la prehistoria hasta la Edad Moderna. Sustituye al reparto de #273. Se copian
ideas de reglas y nombres históricos; **nunca** textos, arte, iconos ni música (constitución I). Los números son propios
y viven en `data/` (constitución IV).

## Decisiones

1. **Ocho civilizaciones**: rus, ingleses, alemanes, franceses, chinos, japoneses, mongoles, otomanos. Alemanes (el Sacro Imperio de AoE IV) y otomanos
   sustituyen a España y Estados Unidos. Ids: `rus, inglaterra, alemania, francia, china, japon, mongolia, otomanos`.
2. **Las seis edades se mantienen** (`epocas.md`) y el árbol de edades y unidades es el mismo para todas.
3. **De edad se avanza con un monumento** y una ventaja a elegir entre dos (abajo).
4. **Una mecánica propia por civilización** que funciona desde la primera edad y mejora en las siguientes. Llega por
   partes; hasta entonces cada una tiene los bonos provisionales de `data/civilizations.json`.
5. **Cada edad cambia de cultura** (nombre y arte): nunca se dice que el país moderno existía en la prehistoria.
6. **El color del jugador en edificios** va en zonas de la propia estructura (puertas, paneles, vigas, remates) con
   máscara, sin banderas nuevas y con un máximo de ~15 % de los píxeles.

## Orden de las partes

1. Ocho civilizaciones y monumentos, con el arte actual de forma provisional (**hecha**).
2. Mecánicas de franceses, rus, chinos y mongoles y sus unidades propias (**hechas**).
3. Mecánicas y unidades propias de ingleses, japoneses, alemanes y otomanos (**hechas**), que piden sistemas nuevos.
4. El rival usa cada mecánica (**hecho**, ver `ia.md`) y los números están equilibrados (**hecho**, ver `equilibrio.md`).

El arte propio de cada civilización va después de sus reglas.

## Cultura por edad

| Era | Rus | Ingleses | Alemanes | Franceses | Chinos | Japoneses | Mongoles | Otomanos |
|---|---|---|---|---|---|---|---|---|
| 1 Piedra | Cazadores del bosque eslavo oriental | Cazadores de Britania | Cazadores de Europa central | Cazadores de la Galia | Aldeas del Yangshao | Cultura Jōmon | Cazadores de la estepa | Aldeas de Anatolia |
| 2 Bronce | Tribus eslavas | Britanos y celtas | Pueblos germanos | Galos | Shang y Zhou | Cultura Yayoi | Pastores xiongnu y túrquicos | Hititas y frigios |
| 3 Hierro | Rus de Kiev y principados | Inglaterra medieval | Sacro Imperio | Reino de Francia medieval | Dinastías Tang y Song | Japón feudal (Heian y samuráis) | Imperio mongol | Selyúcidas y primeros otomanos |
| 4 Pólvora | Moscovia y zarato | Inglaterra Tudor y marina | Estados alemanes y Prusia | Francia de los Borbones | Dinastía Ming | Sengoku y shogunato Tokugawa | Kanatos sucesores y Qing | Imperio otomano |
| 5 Industrial | Imperio ruso | Reino Unido victoriano | Imperio alemán | Francia imperial y republicana | Qing tardío y república | Japón Meiji | Mongolia (Qing y autonomía) | Otomanos de las reformas |
| 6 Moderna | Rusia moderna | Reino Unido moderno | Alemania moderna | Francia moderna | China moderna | Japón moderno | Mongolia moderna | Turquía moderna |

## Monumentos (`data/monuments.json`)

- Se ofrecen dos obras por edad, el **mismo monumento con una ventaja distinta**. Se paga el coste de la edad
  siguiente (`ages.json`) al colocarlo. Es un edificio de 3×3 con 800 de vida.
- El tiempo es trabajo de aldeanos: `effort` aldeano-turnos, con un máximo de 2 grupos a la vez. El centro urbano
  sigue produciendo mientras tanto.
- Solo puede haber un monumento propio en obras. Cancelarlo sin empezar devuelve todo; si lo destruyen a medias se
  pierde lo pagado y hay que empezar otro.
- Al terminarlo se avanza de edad y se gana la ventaja para toda la partida, aunque después lo destruyan.
- No hay requisito previo de edificios: basta con pagar y construir.
- El botón «Avanzar de era» del menú de construir (con aldeanos seleccionados) abre la ventana con las dos obras.
- Ninguna civilización repite ventaja. El rival elige siempre la misma según la semilla y la edad.
- El dibujo es uno por civilización y edad; la elección no lo cambia. **Provisional**: usa el centro urbano de la edad a
  la que da paso (claves `building/monument*` del catálogo).

| Civilización | Bronce | Hierro | Pólvora | Industrial | Moderna |
|---|---|---|---|---|---|
| Rus | Santuario de Perún: aserraderos o levas del pueblo | Catedral de Santa Sofía: graneros comunes o cuadras reales | Kremlin: maestros albañiles o fusilería | Palacio de Invierno: gran industria o baterías pesadas | Torre Ostánkino: minería mecanizada o blindaje compuesto |
| Ingleses | Gran círculo de piedras: graneros comunes o red de vigías | Abadía normanda: urbanismo o escuela de tiro | Palacio Tudor: casa de la moneda o guardia uniformada | Palacio de Cristal: gran industria o campo de instrucción | Torre de comunicaciones: minería mecanizada o escuela de aviación |
| Alemanes | Santuario del bosque: aserraderos o maestros albañiles | Catedral de Aquisgrán: casa de la moneda o armería | Palacio de Sanssouci: graneros comunes o campo de instrucción | Reichstag: gran industria o fundición de cañones | Torre de Berlín: barrios nuevos o acerías |
| Franceses | Gran oppidum: graneros comunes o cuadras reales | Catedral gótica: casa de la moneda o orden de jinetes | Palacio de Versalles: red de mercados o fusilería | Torre Eiffel: gran industria o baterías pesadas | Gran Arco: minería mecanizada o blindaje compuesto |
| Chinos | Altar de los bronces: graneros comunes o levas del pueblo | Pagoda de la Oca Silvestre: red de mercados o escuela de tiro | Templo del Cielo: casa de la moneda o fundición de cañones | Arsenal de Jiangnan: gran industria o fusilería | Torre Perla de Oriente: barrios nuevos o ejército profesional |
| Japoneses | Torre de Yoshinogari: urbanismo o levas del pueblo | Templo Tōdai-ji: canteras o armería | Castillo de Himeji: graneros comunes o torreones | Hilandería de Tomioka: gran industria o guardia uniformada | Torre de Tokio: minería mecanizada o escuela de aviación |
| Mongoles | Piedras de ciervo: calzadas o cuadras reales | Palacio de Karakórum: red de mercados o orden de jinetes | Monasterio de Erdene Zuu: canteras o campo de instrucción | Palacio del Bogd Kan: gran industria o red de vigías | Memorial de Zaisan: minería mecanizada o ejército profesional |
| Otomanos | Puerta de los Leones: canteras o maestros albañiles | Gran Mezquita de Bursa: graneros comunes o campo de instrucción | Palacio de Topkapi: casa de la moneda o fundición de cañones | Palacio de Dolmabahçe: gran industria o baterías pesadas | Torre de Çamlıca: barrios nuevos o acerías |

| Ventaja | Efecto |
|---|---|
| Graneros comunes | +10 % de comida recolectada. |
| Aserraderos | +10 % de madera recolectada. |
| Casa de la moneda | +12 % de oro recolectado. |
| Canteras | +15 % de piedra recolectada. |
| Calzadas | Los aldeanos cargan 5 más en cada viaje. |
| Urbanismo | Las casas cuestan un 20 % menos. |
| Barrios nuevos | Cada casa da 1 más de población. |
| Red de mercados | +6 % de todos los recursos recolectados. |
| Gran industria | +10 % de todos los recursos recolectados. |
| Minería mecanizada | +15 % de oro y piedra recolectados. |
| Levas del pueblo | Infantería y lanceros con +10 % de vida. |
| Escuela de tiro | Arqueros, honderos y ballesteros con +1 de ataque. |
| Cuadras reales | La caballería cuesta un 10 % menos. |
| Orden de jinetes | La caballería tiene +10 % de vida. |
| Armería | Infantería, lanceros y caballería con +10 % de vida. |
| Maestros albañiles | Los edificios nuevos tienen +20 % de vida. |
| Torreones | Las torres cuestan un 25 % menos. |
| Campo de instrucción | Las tropas de tierra se entrenan un 20 % más rápido. |
| Red de vigías | Todas las unidades ven 1 casilla más lejos. |
| Fusilería | Las tropas con arma de fuego tienen +2 de ataque. |
| Guardia uniformada | Las tropas con arma de fuego tienen +10 % de vida. |
| Fundición de cañones | Las armas de asedio cuestan un 15 % menos. |
| Baterías pesadas | Las armas de asedio tienen +15 % de ataque. |
| Blindaje compuesto | Los tanques tienen +15 % de vida. |
| Acerías | Los tanques cuestan un 15 % menos. |
| Escuela de aviación | Los cazas tienen +15 % de ataque. |
| Ejército profesional | Los soldados modernos tienen +5 % de vida. |

## Mecánicas hechas (partes 2 y 3)

Los números viven en `data/civilizations.json`, `data/units.json` y `data/buildings.json`. Una unidad o un edificio con
`civ` solo lo ve, construye o entrena esa civilización; `max_owned` limita cuántos se pueden tener a la vez, contando
los que están en marcha. Un edificio común con `not_for` no lo tienen esas civilizaciones. Regla: ninguna civilización tiene un
edificio cuyo trabajo hace entero otro suyo; lo comprueba `tests/test_edificios_utiles.gd`.

- **Franceses**: caballería y tanques golpean ×1,25 el turno en que avanzan 4 casillas o más (`charge`). La cola del
  centro urbano avanza un paso de más cada 6, 5, 4, 3, 3 y 2 turnos según la edad (`queue_haste`); lo que sobra pasa al
  encargo siguiente.
- **Rus**: agotar un bisonte da 60 de oro y un ciervo 15 (`hunt_bounty`). Ese oro llena un contador: con 30, 90 y 180 suma
  un nivel, y cada nivel da +5 % de comida (`hunt_levels`). El contador se lee al seleccionar el centro urbano o una
  cabaña. La **cabaña de caza** recibe comida y da 1 de oro por turno por cada 3 árboles a 4 casillas, hasta 4; cada
  árbol cuenta para una sola cabaña, y talarlos baja el ingreso.
- **Chinos**: eligen entre dos gobiernos al entrar en cada edad (`dynasty_choice`); las ventajas se acumulan. El
  **funcionario** (centro urbano, hasta 4) cobra 1 de oro por turno por cada edificio propio a 4 casillas, hasta 3;
  cada edificio paga a uno solo, y murallas y puertas no pagan. No trabaja ni lucha.
- **Mongoles**: mueven cualquier edificio terminado, menos murallas, puertas y granjas, por el 25 % de su coste y en un
  turno (`relocate`, `target: all`). Quien esté en el destino se aparta. El **ovoo** (uno a la vez, a 2 casillas de una
  veta de piedra) saca 6 de piedra de la veta cada turno hasta agotarla. Con un ovoo en pie, cada edificio que produce
  puede encender la **producción doble** (`double_production`): cada encargo hace dos escuadras en el tiempo de una,
  cuesta el doble y 30 de piedra más por figura (120 una escuadra de cuatro). Cancelarlo lo devuelve todo, salvo si ya ha salido una de las dos.

- **Ingleses**: las granjas cuestan un 20 % menos. La **alarma** (`alarm`) da +1 de ataque a las tropas de tierra que
  golpean a 4 casillas o menos de un centro urbano o una torre propios, terminados y en pie. Pierden el +1 de alcance de
  los arqueros, que pasa al arquero largo.
- **Japoneses**: el centro urbano sube de **rango** con la edad y las granjas a 3 casillas rinden +10, 15, 20, 25, 30 y
  35 % (`farm_ring`); varios centros no se suman. La casa también recibe comida, como un molino, y el campamento minero
  investiga las mejoras de la herrería (`works_as`). Por eso **no tienen herrería** (Noe, 28 dic 2026): no sale en
  «Construir», y la ayuda del campamento minero dice que hace su trabajo. El molino sí lo tienen, porque la casa no
  investiga el arado ni el riego. Las herrerías de partidas guardadas siguen valiendo.

- **Alemanes**: el **prelado** (centro urbano, hasta 3, sin combate) da +25 % de recolección a los aldeanos a 3 casillas y
  cura 2 de vida por turno a las tropas a 2 casillas; varios no se suman. En la Industrial lo releva el **ingeniero**, que
  hace lo mismo. En el mapa hay cuatro **reliquias**, en pares espejados y sin vigilancia: el prelado que
  acaba el turno en su casilla o al lado la recoge. Queda guardada al momento y para siempre: da +2 de
  ataque a todas las torres y 3 de oro por turno mientras haya un centro urbano en pie. Las reliquias por recoger se ven
  en el mapa ya explorado, solo si se juega con los alemanes. Las partidas guardadas de antes no tienen reliquias.
- **Otomanos**: la **escuela militar** (una a la vez) entrega gratis la escuadra que se elija, a razón de una figura cada 8 turnos
  (32 turnos una de cuatro, 16 una de jinetes), entre las de
  cuartel, campo de tiro y establo, según la edad. Sin población libre o sin sitio, espera. Al producir 4, 12, 25 y 45
  tropas, también las de la escuela, se puede nombrar un **visir** desde ella. Cada visir dura toda la partida:
  tesorero (+8 % de oro), agrónomo (+8 % de comida), constructor (edificios +15 % de vida), caballerizo (caballería un
  10 % más barata), de armas (infantería y lanceros +1 de ataque) y artillero (asedio +10 % de ataque).

| Edad | Gobiernos chinos |
|---|---|
| Bronce | Shang: infantería y lanceros con +1 de ataque · Zhou: +10 % de comida |
| Hierro | Tang: caballería con +10 % de vida y exploradores que ven 1 más · Song: +6 % de todos los recursos |
| Pólvora | Ming: tropas de tierra con +6 % de vida · Qing: +12 % de oro |
| Industrial | Autofortalecimiento: armas de fuego y asedio un 10 % más baratas · República: tropas de tierra un 15 % más rápidas |
| Moderna | Economía planificada: +15 % de oro y piedra · Reforma y apertura: +8 % de todos los recursos |

Unidades propias; cuándo salen y a qué evolucionan está en `evolucion.md`. Las que dicen «en lugar de» ocultan la tropa común a esa civilización (`replaces`); las demás se suman.

| Unidad | Edad y edificio | Qué la distingue |
|---|---|---|
| Caballero real (franceses) | Hierro, establo | En lugar del caballero. Su carga llega a ×1,5 |
| Ballestero con pavés (franceses) | Hierro, campo de tiro | En lugar del ballestero. El turno que no se mueve recibe un 20 % menos de daño |
| Monje guerrero (rus) | Hierro, establo | El turno que golpea, las tropas a 3 casillas tienen +1 de ataque y reciben un 10 % menos de daño |
| Strelets (rus) | Pólvora, campo de tiro | En lugar del mosquetero. +2 de ataque el turno que no se mueve |
| Zhuge nu (chinos) | Hierro, campo de tiro | Dos disparos flojos por turno; cada mejora de ataque le cuenta doble |
| Nido de abejas (chinos) | Pólvora, taller de asedio | La mitad del daño también a los enemigos a 1 casilla del objetivo |
| Kan (mongoles) | Bronce, centro urbano, uno a la vez | Las tropas a 4 casillas tienen +1 de ataque |
| Arquero largo (ingleses) | Hierro, campo de tiro | En lugar del ballestero. Alcance 6 en vez de 5 y algo menos de vida |
| Casaca roja (ingleses) | Pólvora, campo de tiro | En lugar del mosquetero. +1 de ataque junto a otro casaca roja |
| Samurái (japoneses) | Hierro, cuartel | En lugar del espadachín. El primer golpe de cada turno le hace la mitad de daño |
| Ozutsu (japoneses) | Pólvora, cuartel | Arma de fuego muy fuerte, lenta y de corto alcance, buena contra edificios |
| Lansquenete (alemanes) | Pólvora, cuartel | La mitad del daño también a los enemigos a 1 casilla del objetivo |
| Jenízaro (otomanos) | Pólvora, campo de tiro | En lugar del mosquetero. Algo más débil y mucho más barato |
| Gran bombarda (otomanos) | Pólvora, taller de asedio | Alcance 8 y daño enorme, muy lenta y frágil |
| Mangudai (mongoles) | Hierro, establo | Con la orden de mover dispara una vez por turno sin pararse |

Los rasgos se explican en `combate.md`. Todas tienen dibujo y retrato propios. El rival puede entrenar
todas.

La cabaña de caza, el ovoo y la escuela militar tienen dibujo propio en las seis edades. Cómo usa el rival cada mecánica
se cuenta en `ia.md`; lo único que no hace es mover edificios.

## Mecánica y unidades propias de cada civilización

| Civilización | Mecánica por turnos | Unidades propias |
|---|---|---|
| Ingleses | Granjas −20 % de coste. Las tropas que combaten a 4 casillas de un centro urbano o torre tienen +1 de ataque | Arquero largo, casaca roja |
| Franceses | La caballería que avanza 4 casillas golpea ×1,25; en la Moderna lo heredan los tanques. El centro urbano produce más rápido en cada edad | Caballero real, ballestero con pavés |
| Rus | Cazar da oro y llena un contador que mejora la comida. La cabaña da oro por turno según los árboles cercanos | Monje guerrero, strelets |
| Chinos | Eligen dinastía o gobierno en cada edad. El funcionario recoge oro de los edificios que visita | Zhuge nu, nido de abejas |
| Japoneses | El centro urbano sube de rango y mejora las granjas a 3 casillas. La casa sirve de molino y el campamento minero, de herrería | Samurái, ozutsu |
| Mongoles | Todos los edificios se mueven. El ovoo da piedra por turno para producir dos unidades a la vez | Kan, mangudai |
| Alemanes | El prelado da +25 % de recolección a los aldeanos a 3 casillas (ingeniero desde la Industrial). Las reliquias refuerzan las torres | Prelado, lansquenete |
| Otomanos | La escuela militar da gratis una figura cada 8 turnos, en escuadras completas. Producir tropas da puntos para elegir visires | Jenízaro, gran bombarda |

## Efectos nuevos (`Modifiers`)

Se suman a los de `epocas.md`; `ProgressData` valida el tipo y sus parámetros:

- `vision_add` suma visión por unidad o clase. Lo usa la ventaja «Red de vigías».
- `production_slot` suma puestos a la cola del edificio desde `from_age`; los otomanos tienen +1 en cuarteles desde la edad 4.
- `charge` multiplica el daño de la clase indicada cuando ha recorrido al menos `min_steps` casillas en ese turno; Francia usa ×1,25 desde 4 en caballería y tanques.
- `hunt_bounty` entrega oro al agotar una fuente de fauna del `target`.
- `hunt_levels` sube la recolección del `target` en `value` por cada umbral de `thresholds` alcanzado con ese oro.
- `queue_haste` da un paso extra a la cola del edificio `target` cada `every[edad]` turnos.
- `relics` refuerza las torres (`value` de ataque) y da oro por cada reliquia; `viziers` lista los visires y las tropas que piden.
- `alarm` suma ataque a las tropas del `target` cerca de los `buildings`; `farm_ring` mejora las granjas cercanas, con un `value` por edad; `works_as` hace que un edificio haga también el trabajo de otro (depósito y mejoras).
- `double_production` permite hacer dos unidades por encargo si hay en pie un `target`; `value` es la piedra que cuesta.
- `trade_route` activa rutas automáticas: un centro urbano y un depósito propio con camino de al menos `min_distance` casillas forman una ruta. Cada ruta da `value` oro por aldeano vivo, hasta `max_villagers` por ruta y turno. No exige asignar aldeanos ni crea una unidad comerciante. Ahora no lo usa ninguna civilización.
- `relocate` permite reubicar el edificio del `target` (`all`: todos menos murallas, puertas y granjas); se paga `value` del coste de construcción efectivo, se recoge durante `turns` turnos y vuelve a producir al terminar. El edificio debe tener la cola vacía y el destino estar libre de edificios y recursos y en suelo construible.
- `dynasty_choice` contiene dos opciones por edad, con nombre, descripción y efectos. La elección queda guardada y debe hacerse antes de empezar otro monumento; el rival elige determinísticamente.

Todos los efectos se consultan desde el mismo agregado de civilización y progreso, no alteran reglas de otras facciones y tienen tests automáticos.

## Identidad visual: variantes por civilización y era

- **Requisito final de #273:** todos los tipos de unidad y de edificio disponibles, comunes o exclusivos, tienen una
  representación propia y claramente diferenciable para cada combinación de tipo, civilización y era en que puedan
  aparecer. Se distinguen tanto los tipos entre sí como un mismo tipo entre civilizaciones y entre eras de una misma
  civilización, mediante silueta, vestimenta, arquitectura, materiales u otros rasgos visibles; cambiar solo el color,
  añadir una insignia o renombrar el mismo modelo no basta. Las instancias del mismo tipo, civilización y era pueden
  compartir modelo. No se exigen variantes para eras anteriores al desbloqueo ni para civilizaciones sin acceso al tipo.
- Esta exigencia comprende también las unidades y edificios que siguen existiendo tras su era de desbloqueo, así como
  todas sus fases y animaciones aplicables. Se entrega incrementalmente en las partes de arte y se comprueba sobre el
  catálogo completo en la parte 11; hasta entonces pueden verse modelos provisionales compartidos.
- La **clave de arte** pasa de `<clave>_age<N>` (epocas.md) a `<clave>_<civ>_age<N>`, con búsqueda en cascada:
  `<clave>_<civ>_age<N>` → `<clave>_<civ>` → `<clave>_age<N>` → `<clave>`. Así una civilización puede cubrir solo lo que ya
  tiene y el resto cae provisionalmente al modelo común; no hace falta tocar código para añadir variantes. La cascada
  preserva compatibilidad, pero un modelo compartido no cumple el requisito final de diferenciación.
- **Edificios comunes** (centro urbano, casa, cuartel, campo de tiro, establo, torre, muralla, puerta, etc.): variante
  por civilización y por cada era en que estén disponibles (materiales, tejados, huella reconocible). Centro urbano y casa
  se abordan en las partes de cada civilización; el resto puede mantener el común provisionalmente hasta la parte 11.
- **Unidades comunes** (aldeano, infantería, lancero, arquero, caballería, mosquetero, etc.): variante por civilización
  y era (vestimenta, armadura, armas y silueta distintas); el color del jugador va en zonas concretas (capa, banda,
  escudo, gorro), no en toda la figura.
- **Color de jugador en edificios**: máscara por modelo con zonas arquitectónicas (puertas, contraventanas, paneles,
  vigas, remates, toldos). Sin banderas ni estandartes como marca de propiedad (pueden existir como adorno cultural
  solo si no llevan el color del jugador). La máscara conserva materiales, luz y rasgos de civilización y era.
- Arte con scripts Godot en `art/codigo/` (sin límite fijo de colores, tonos o fotogramas); se mantienen legibilidad
  (silueta reconocible a 1×), rendimiento (atlas existentes) y compatibilidad con `ArtCatalog`. Un asset nuevo pasa el
  bucle de arte de `CLAUDE.md` y `docs/ART.md` (mínimo 2 rondas).

## Cómo se usa (interfaz)

- **Nueva partida**: selector de civilización con las 8 (nombre, idea en una frase, bonos, unidades y edificio únicos);
  «Rival: automático» elige una distinta al azar, o se escoge a mano.
- **HUD**: civilización, cultura de la era y edad. Al avanzar de edad, aviso con la ventaja ganada.
- Unidades y edificios únicos aparecen en los paneles con una marca de «Única de …».
- Con `dynasty_choice` (China) se abre un panel de 2 opciones al avanzar de era; el rival elige con la IA.

## Migración y compatibilidad

- `civilizations.json` conserva los ids antiguos con `"alias": "<id nuevo>"` y `"selectable": false`; al cargar una
  partida guardada, el id antiguo se convierte: `valle → inglaterra`, `norte → rus`, `dunas → mongolia`, `costa →
  china`, `espana → francia`, `eeuu → inglaterra`. Los efectos de la partida se recalculan con los de la nueva civilización (se avisa al cargar).
- Un avance de edad que estuviera en la cola del centro urbano de un guardado antiguo se devuelve al cargar.
- El guardado sigue guardando el id; un id desconocido cae en `default_player`. `default_player` pasa a `inglaterra`.
- Durante la implementación, las claves de arte nuevas son opcionales para la compatibilidad: sin ellas, se muestra
  provisionalmente el arte común. Ese recurso compartido no satisface el requisito visual final.
- La IA (`ia.md`) elige civilización válida distinta y compra/produce según la unidad única disponible de su civilización.

## Criterios de aceptación

- Dado un aldeano con recursos, cuando construye el monumento con una ventaja, entonces al terminarlo sube la edad y se
  aplica esa ventaja y no la otra; se conserva al guardar y cargar.
- Dado un monumento en obras, entonces no se puede empezar otro.
- Dado el selector, entonces hay ocho civilizaciones seleccionables y jugables, y los ids antiguos no salen.
- Dada una partida nueva sin rival indicado, entonces el rival tiene una civilización válida distinta a la del jugador.
- Dado guardar y cargar, entonces la civilización, su cultura de era y sus efectos se conservan; una partida antigua con
  `valle|norte|dunas|costa|espana|eeuu` carga con la civilización equivalente sin error.
- Dado el bono de una civilización o de un efecto nuevo, entonces cambia exactamente el número que dice (test por efecto,
  incluidos `vision_add`, `trade_route`, `hunt_bounty`, `production_slot`, `charge`, `dynasty_choice` y `relocate`).
- Dada una unidad o edificio único, entonces solo lo ofrece su civilización, en su era, con coste y requisitos de
  `data/`, y se ve «Requiere Edad del …» si no se cumple.
- Dado cualquier tipo de unidad o edificio disponible, una civilización con acceso y una era en que pueda aparecer,
  entonces su modelo es identificable frente a otros tipos y se diferencia visiblemente de sus modelos de otras
  civilizaciones y de otras eras; la cascada o un cambio solo de color no sustituyen esa variante.
- Dado el catálogo completo, se revisan todas las combinaciones aplicables, incluidas las fases y animaciones, y se
  juega con ellas antes de dar por terminada la parte 11. Las variantes aún pendientes no se dan por implementadas.
- Dado un edificio de un jugador, entonces su color aparece en zonas de la estructura (máscara), no en banderas, y
  no cubre todo el edificio; dos jugadores se distinguen a primera vista.
- Dada la cronología, entonces ninguna cultura de la era 1 se llama como un país moderno.
- Dado un catálogo de datos, entonces `ProgressData` valida ids, efectos, unidades y edificios únicos.
- Dada una partida completa por las seis eras con cada civilización, entonces se puede jugar sin errores ni bloqueos
  (parte 12).

## Partes (resumen; la lista jugable está en el PR)

Ver el PR `diseño: 273`: base técnica y muestra, una parte por civilización y repaso final.

## Pendiente

- Árbol de edificios exclusivos adicionales y más tropas únicas (fuera de #273; el roster inicial es 2 + 1).
