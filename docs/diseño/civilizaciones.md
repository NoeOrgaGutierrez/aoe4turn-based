# Civilizaciones históricas (#273)

Diseño del pedido grande #273: pasar de cuatro "tribus" genéricas a **ocho civilizaciones reconocibles**, con bucle de
juego propio, pocas tropas y un edificio exclusivos, y arte distinto por civilización y era. Es una **propuesta del
agente** (Noe la ajusta al probar); los números viven en `data/` (constitución IV). Sustituye a la tabla de
civilizaciones de `epocas.md`. Referencia de asimetría: Age of Empires IV, solo como principio (economía, movilidad,
defensa con decisiones distintas), sin copiar textos, arte ni implementación.

## Decisiones para Noe (elegidas por el agente; dime si alguna no te vale)

1. **Ids nuevos** `espana, rus, inglaterra, eeuu, francia, china, japon, mongolia`. Los cuatro ids antiguos
   (`valle, norte, dunas, costa`) dejan de ser seleccionables, pero las partidas guardadas con ellos siguen cargando
   (ver «Migración»).
2. **Mismo árbol de edades y de unidades para todos** (`ages.json`, `units.json`): la civilización lo modifica con
   efectos, sustituye modelos y añade 2 unidades únicas + 1 edificio emblemático. No hay árboles tecnológicos aparte.
   La diferenciación exigida para todo el catálogo es visual; no implica inventar estadísticas o mecánicas distintas
   para cada combinación de tipo, civilización y era.
3. **Un mecanismo propio por civilización**, pequeño y de datos (no ocho sistemas nuevos): un par de efectos nuevos del
   mismo motor `Modifiers` y, como mucho, una regla puntual. Se listan en «Efectos nuevos».
4. **Cada edad cambia de "cultura"** (nombre y arte), con transiciones explícitas: nada de «España» en la prehistoria.
   El nombre del HUD es el de la civilización elegida; la **cultura de la edad** se muestra como subtítulo.
5. **Estados Unidos** empieza en pueblos indígenas de Norteamérica y pasa a colonias y república en las eras
   siguientes; la transición se nombra en el aviso de avance de edad («Las colonias reemplazan a los pueblos del
   Este»), sin dar continuidad nacional falsa.
6. **El color del jugador en edificios** va en zonas de la propia estructura (puertas, paneles, contraventanas,
   vigas, remates) con máscara; **nunca banderas ni estandartes**. Máximo ~15 % de los píxeles del edificio.
7. **Orden de las partes**: parte 1 integra la base técnica y una muestra; parte 2 añade efectos nuevos al motor;
   después llega una civilización por parte (3-10).

## Qué es y para qué

Al empezar una partida el jugador elige civilización (y el rival recibe otra distinta, al azar, o la que se le pida).
Cada una tiene un **bucle**: una forma distinta de crecer y de ganar. Unidades y edificios comunes se ven distintos
según la civilización y la era del dueño; además cada civilización tiene dos unidades únicas y un edificio
emblemático, desbloqueados por era. El HUD muestra la civilización, su cultura actual y su edad.

## Cronología cultural por era

Seis eras (`ages.json`). Cada celda es la **cultura** que se muestra y dibuja; son sociedades sucesoras, no estados
literales.

| Era | España | Rus | Inglaterra | EE. UU. | Francia | China | Japón | Mongolia |
|---|---|---|---|---|---|---|---|---|
| 1 Piedra | Cazadores ibéricos (Cantábrico, Levante) | Cazadores del bosque eslavo oriental | Cazadores de Britania | Pueblos indígenas de Norteamérica | Cazadores de la Galia | Aldeas del Yangshao | Cultura Jōmon | Cazadores de la estepa |
| 2 Bronce | Iberos y celtíberos | Tribus eslavas | Britanos y celtas | Pueblos del Mississippi y las Llanuras | Galos | Shang y Zhou | Cultura Yayoi | Pastores xiongnu y túrquicos |
| 3 Hierro | Reinos de Castilla y Aragón | Rus de Kiev y principados | Inglaterra medieval | Pueblos nativos y primeras colonias | Reino de Francia medieval | Dinastías Tang y Song | Japón feudal (Heian y samuráis) | Imperio mongol |
| 4 Pólvora | Monarquía hispánica | Moscovia y zarato | Inglaterra Tudor y marina | Colonias y guerra de independencia | Francia de los Borbones | Dinastía Ming | Sengoku y shogunato Tokugawa | Kanatos sucesores y Qing |
| 5 Industrial | España liberal | Imperio ruso | Reino Unido victoriano | Estados Unidos del siglo XIX | Francia imperial y republicana | Qing tardío y república | Japón Meiji | Mongolia (Qing y autonomía) |
| 6 Moderna | España democrática | Rusia moderna | Reino Unido moderno | Estados Unidos moderno | Francia moderna | China moderna | Japón moderno | Mongolia moderna |

- Cada avance de edad enseña la transición («La Rus de Kiev da paso a Moscovia»).
- Las transiciones nunca dicen que el país moderno existía antes: la cultura anterior es «precursora».

## Bucles, bonos y contenido propio

Todo son **propuestas** y se ajustan en `data/civilizations.json` con simulaciones sin pantalla (ver `epocas.md`,
«Ritmo»). Los bonos usan los tipos de efecto actuales; las filas «Nuevo» usan los de «Efectos nuevos».

| Civ | Bucle (decisión que cambia) | Bonos | Nuevo |
|---|---|---|---|
| España | Exploración y rutas: ganar oro e información alejándose del centro | Exploradores y caballería +1 de visión y −15 % de coste; +10 % de oro | `trade_route`: cada ruta entre el centro y un depósito a ≥ 12 casillas da +1 oro por turno por aldeano (máx. 10) |
| Rus | Frontera y caza: vivir de la naturaleza y expandirse | +20 % de comida de caza y bayas; campamentos −25 % de madera; casas −10 % | `hunt_bounty`: cazar un animal grande da +20 madera |
| Inglaterra | Granjas estables, defensa y arquería | Granjas +15 % de comida y +25 % de vida; arqueros +1 de alcance en era ≥ 3; torres −15 % | — |
| EE. UU. | Expansión y producción en serie | Cuarteles/fábricas producen −15 % de turnos; +10 % de madera; edificios −10 % de coste desde era 5 | `production_slot`: +1 cola extra en el cuartel desde era 4 |
| Francia | Caballería y economía del campo | Caballería +10 % de vida y −10 % de coste; molino y granjas +10 % | `charge`: la caballería cargando (movió ≥ 4 casillas) hace +25 % de daño ese turno |
| China | Administración: elegir una especialización por era | +10 % de comida; avance de edad −15 % de turnos | `dynasty_choice`: al llegar a cada era se elige 1 de 2 bonos (economía o militar) |
| Japón | Asentamientos locales y disciplina | Edificios +25 % de vida; infantería +1 de armadura; molino y campamentos +10 % | — |
| Mongolia | Movilidad e incursión | Caballería +1 de movimiento y −10 % de coste; edificios militares desmontables | `relocate`: los campamentos y el cuartel se **recogen** en 1 turno y se vuelven a montar por el 50 % |

### Roster exclusivo (2 unidades y 1 edificio por civilización)

Las unidades únicas **reemplazan** (`replaced_by` / `unique_for`) a una base de su era y usan la misma tabla de
`units.json`: vida, ataque, armadura, alcance, movimiento y coste salen de la base con un ajuste, para no desquilibrar.
Un edificio emblemático se construye una vez (máx. 1) y ocupa 3×3.

| Civ | Unidad única 1 (era, base) | Unidad única 2 (era, base) | Edificio emblemático (era, función) |
|---|---|---|---|
| España | Conquistador (4, mosquetero; +10 % vida, ve más lejos) | Tercio (4, lancero; +20 % de vida, +1 armadura) | Misión-puerto (3): depósito de comida y oro, activa rutas |
| Rus | Druzhina (3, espadachín; +15 % de vida) | Strelets (4, mosquetero; +1 alcance, −10 % de coste) | Kremlin de madera (3): centro de avance; +población |
| Inglaterra | Arquero largo (3, ballestero; +1 alcance, ataque +2) | Guardia real (4, espadachín; +1 armadura) | Castillo (3): produce tropas y dispara (como torre ×2) |
| EE. UU. | Milicia de colonos (4, mosquetero; barata, ataque −10 %) | Ranger (5, fusilero; +1 de visión y alcance) | Fábrica de armamento (5): +1 cola en cuartel y taller |
| Francia | Caballero de la corte (3, caballero; +10 % de ataque) | Mosquetero de la Guardia (5, fusilero; +10 % de vida) | Castillo-palacio (3): caballería −15 % de coste |
| China | Ballestero de repetición (3, ballestero; ataque +2) | Lanzafuegos (4, cañón; +1 alcance, −10 % de vida) | Muralla-ciudad (3): +vida y aldeanos −10 % de coste |
| Japón | Samurái (3, espadachín; +15 % de ataque) | Ashigaru de arcabuz (4, mosquetero; −10 % de coste) | Castillo de guerrero (3): defensa y +4 población |
| Mongolia | Arquero a caballo (3, jinete/arquero; ataque a distancia 4, mov. 7) | Keshig (3, caballero; +10 % de vida) | Ger-campamento (2): +vida de ganado y +comida; desmontable |

Cada civilización añade lo suyo solo en las eras que le corresponden: unidades y edificio quedan bloqueados («Requiere
Edad del …») como el resto.

## Efectos nuevos (`Modifiers`)

Se suman a los de `epocas.md`; `ProgressData` valida el tipo y sus parámetros:

- `vision_add` suma visión por unidad o clase. España da +1 a exploradores y caballería.
- `production_slot` suma puestos a la cola del edificio desde `from_age`; EE. UU. tiene +1 en cuarteles desde la edad 4.
- `charge` multiplica el daño de la caballería cuando ha recorrido al menos `min_steps` casillas en ese turno; Francia usa ×1,25 desde 4.
- `hunt_bounty` entrega madera al agotar una fuente de fauna del `target`; Rus recibe 20 por cada mamut cazado.
- `trade_route` activa rutas automáticas: un centro urbano y un depósito propio con camino de al menos `min_distance` casillas forman una ruta. Cada ruta da `value` oro por aldeano vivo, hasta `max_villagers` por ruta y turno. No exige asignar aldeanos ni crea una unidad comerciante.
- `relocate` permite reubicar edificios del objetivo indicado; se paga `value` del coste de construcción efectivo, se recoge durante `turns` turnos y vuelve a producir al terminar. Mongolia permite recoger campamentos y cuarteles por el 50 % en un turno; el edificio debe tener la cola vacía y el destino estar libre y en suelo construible.
- `dynasty_choice` contiene dos opciones con listas de efectos. Al llegar a cada nueva era China elige una: `economia` suma ×1,1 a la recolección de comida; `ejercito` suma +1 de ataque a infantería. La elección queda guardada y debe hacerse antes de encargar otro avance; el rival elige determinísticamente.

Todos los efectos se consultan desde el mismo agregado de civilización y progreso, no alteran reglas de otras facciones y tienen tests automáticos.

### España: parte 3

- Conquistador y Tercio se entrenan en el cuartel desde la era 4 y sustituyen, respectivamente, al mosquetero y al lancero
  mientras estén disponibles. El Conquistador usa la clase caballería (vida 66, visión 7, alcance 5); el Tercio tiene
  54 de vida y 2 de armadura. Se aplican además los bonos españoles de visión y coste a caballería.
- La Misión-puerto es un edificio exclusivo de España, de 3×3, disponible desde la era 3 y limitado a una por jugador.
  Tiene 650 de vida, cuesta 200 de madera y 100 de oro, y acepta comida y oro. No requiere estar junto al agua: funciona
  como cualquier depósito válido para las rutas comerciales.
- El centro urbano y la casa españoles tienen modelos y animaciones propios en cada una de las seis eras.
- Decisión de implementación: la Misión-puerto puede colocarse en cualquier terreno edificable; el nombre representa su
  función económica y no añade una regla de adyacencia al agua.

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
  bucle de arte de `AGENTS.md` y `docs/ART.md` (mínimo 2 rondas).

## Cómo se usa (interfaz)

- **Nueva partida**: selector de civilización con las 8 (nombre, idea en una frase, bonos, unidades y edificio únicos);
  «Rival: automático» elige una distinta al azar, o se escoge a mano.
- **HUD**: civilización, cultura de la era y edad. Al avanzar de edad, aviso con la transición histórica.
- Unidades y edificios únicos aparecen en los paneles con una marca de «Única de …».
- Con `dynasty_choice` (China) se abre un panel de 2 opciones al avanzar de era; el rival elige con la IA.

## Migración y compatibilidad

- `civilizations.json` conserva los 4 ids antiguos con `"alias": "<id nuevo>"` y `"selectable": false`; al cargar una
  partida guardada, el id antiguo se convierte: `valle → inglaterra`, `norte → rus`, `dunas → mongolia`, `costa →
  china`. Los efectos de la partida se recalculan con los de la nueva civilización (se avisa al cargar).
- El guardado sigue guardando el id; un id desconocido cae en `default_player`. `default_player` pasa a `inglaterra`.
- Durante la implementación, las claves de arte nuevas son opcionales para la compatibilidad: sin ellas, se muestra
  provisionalmente el arte común. Ese recurso compartido no satisface el requisito visual final.
- La IA (`ia.md`) elige civilización válida distinta y compra/produce según la unidad única disponible de su civilización.

## Parte 1 implementada (#273)

- `data/civilizations.json` ofrece ocho ids seleccionables y guarda las seis culturas de cada civilización. Las cuatro
  claves antiguas siguen como alias no seleccionables (`valle→inglaterra`, `norte→rus`, `dunas→mongolia`,
  `costa→china`); el id desconocido se migra a `inglaterra`.
- Las nuevas partidas eligen civilización en el menú (por defecto, Inglaterra); el rival elige otra determinista según
  la semilla. El guardado v6 se carga y reescribe como v7, traduciendo los ids antiguos y recalculando sus bonos.
- Los bonos que ya expresa el motor viven en los datos: recolección, costes, estadísticas, vida de edificios y tiempos
  de entrenamiento/edad. La parte 2 implementa `vision_add`, `trade_route`, `hunt_bounty`, `production_slot`, `charge`,
  `dynasty_choice` y `relocate`; `gather_mult` de comida afecta a
  todas las fuentes de comida: los bonos de Rus, Inglaterra, Francia, China y Japón son generales, no específicos de
  caza, bayas, granjas o molinos como propone la tabla de bucles.
- El HUD muestra civilización, cultura de la edad y edad. Unidades y edificios resuelven arte en cascada:
  `<clave>_<civ>_age<N>` → `<clave>_<civ>` → `<clave>_age<N>` → `<clave>`. El prototipo de casa conserva su máscara
  arquitectónica y aplica el color del dueño solo en la máscara, sin banderas.

## Criterios de aceptación

- Dado el selector, entonces hay ocho civilizaciones seleccionables y jugables, y los ids antiguos no salen.
- Dada una partida nueva sin rival indicado, entonces el rival tiene una civilización válida distinta a la del jugador.
- Dado guardar y cargar, entonces la civilización, su cultura de era y sus efectos se conservan; una partida antigua con
  `valle|norte|dunas|costa` carga con la civilización equivalente sin error.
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

- Equilibrio fino y simulaciones sin pantalla por civilización (parte 11).
- Árbol de edificios exclusivos adicionales y más tropas únicas (fuera de #273; el roster inicial es 2 + 1).
