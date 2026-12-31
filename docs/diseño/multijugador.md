# Multijugador por internet

(Diseño de #230. **Estado:** se hace por partes; lo ya hecho lo dice cada sección con «Hecho (parte K)».)

De 2 a 8 amigos juegan una partida, mezclados con máquinas si quieren, cada uno en su navegador y en su casa, sin instalar nada. Uno
crea la partida y pasa un código o un enlace a los demás. Se juega por bandos, como contra la IA (`turnos_por_orden.md`): los de un mismo
equipo mueven sus tropas a la vez, después las del equipo siguiente, y la base de todos se resuelve al final. **Lo que hace cada uno lo ven
los demás al momento.** Se puede jugar seguido o "por correspondencia" (un turno hoy y otro mañana): el servidor guarda la partida.

El modo en tiempo real usa las mismas salas y el mismo servidor, pero otra forma de repartir las órdenes (`tiempo_real.md`, «En línea»).

## Alcance

- Entra: partidas por internet de 2 a 8 bandos, con al menos 2 personas y el resto máquinas o personas, por equipos o todos contra todos, desde el navegador, con amigos, gratis.
- No entra: emparejamiento con desconocidos, chat, clasificación, cuentas de usuario, anticheat
  (cada navegador simula la partida entera; con amigos no importa), avisos fuera del juego
  ("te toca", correo...), límite de tiempo por turno (más adelante, opcional).

## Cómo funciona

- **Una sola lista de jugadas.** Por la red viajan solo las órdenes, nunca el estado. El servidor **numera** cada jugada en cuanto llega y la
  reparte a todos, y cada navegador las aplica en ese orden. La simulación es determinista: misma lista, mismo resultado.
- **Quién es quién.** Quien crea la sala prepara la **mesa** (la lista de `NewGamePanel`: sitios para personas y máquinas, colores y
  mapa). Una **plaza** es una persona, numerada por orden de llegada (0 = quien la crea); los **bandos** (`GameState.SEATS`) van por orden
  de la mesa, así que una máquina ocupa bando y no plaza (`JuegoRed.jugadores`, `owner_de`). Al entrar se elige civilización y color; si ese
  color ya está cogido, toca el de su sitio. Las salas de antes, sin mesa, siguen siendo `player` y `rival`.
- **Las máquinas** juegan en cada navegador cuando le toca a su equipo; si van con personas, al terminar ellas. La IA es determinista, así que
  da lo mismo en todos y no viaja nada por la red. Cada pantalla se dibuja **desde su jugador** (ver "Ver la partida como el segundo jugador").
- **Constitución II.** La red no entra en `src/sim/`. La simulación solo recibe órdenes, vengan de la pantalla, de la IA o
  de la red. Lo de red vive en `src/red/` (cliente) y `server/` (servidor).

### Jugadas

- Cada orden que da un jugador pasa por las funciones de `GameSession` (`order_move`, `order_build`, `queue_unit`...). En red, la sesión la
  anuncia (`ordered`) y `JuegoRed` la manda como `{"f": nombre, "a": [argumentos], "v": jugadas que había visto}`. Las casillas van como
  `[x, y]`. Se mandan también las que se rechazan: en todos dan el mismo rechazo. No se apuntan las llamadas que una orden hace por dentro.
- `OrderLog.FUNCS` es la lista cerrada de órdenes, con el tipo de cada argumento: lo que llega con otro nombre o mal formado se ignora.
- Otras dos jugadas: `fin` (he terminado; con el turno y la suma de control) y `rendirse`.
- **Las propias se hacen ya**, sin esperar al servidor. Si antes de que vuelvan llega una de otro, el navegador deshace las suyas (vuelve al
  inicio de la fase y repite lo que ya era firme), hace la del otro y repite las suyas detrás. Casi nunca se nota.
- **Rondas y fases** (`GameSession.net`, `open_round`, `close_phase`): los equipos van siempre por orden de bando. La ronda se para en cada
  equipo con personas hasta que todas mandan `fin`; entonces juegan sus máquinas, se acaba lo pendiente y le toca al siguiente. Al
  empezar cada fase todos releen el estado (`rewind`), para seguir exactamente desde lo mismo aunque uno tenga que volver ahí.
- **Dos aliados a la misma casilla** (Noe, 30 dic 2026): quien mueve antes se la queda. Si la otra orden se dio sin haberlo visto (`v`), esa
  tropa ni se mueve ni gasta movimiento, y su dueño lee «Ana ha llegado antes a esa casilla: tu orden no se ha hecho». Lo que
  choca de otra forma (dos obras en el mismo sitio) también lo gana la primera: la segunda se rechaza y no se cobra.
- **Fuera del turno de tu equipo** se puede mandar a aldeanos y edificios: cuenta igual, porque la base se resuelve al final; los aldeanos no
  andan hasta entonces, para que nadie se mueva mientras otro ataca. A una tropa se le guarda la orden y la hace al acabar tu turno.
- **Rendirse** es una jugada más. Si solo quedaba un equipo más, la partida acaba; si no, los demás siguen y quien se va puede quedarse
  mirando. A quien pierde su última base ya no se le espera: lo sabe cada navegador, sin decírselo al servidor.

### Suma de control

- Con cada `fin` va la suma de control (SHA-256 del estado con las claves ordenadas) de cuando empezó la fase. Cada navegador la compara con la
  suya. Si no coinciden, avisa: **"La partida se ha desincronizado en el turno N"**, con botones "Volver a cargar" (se rehace desde el
  servidor) y "Salir al menú".

### Versión del juego

- La sala guarda la **versión del juego** con que se creó (el `version.txt` de la build). Si el otro jugador abre la
  partida con otra versión (p. ej. `develop` cambió entre dos rondas), el juego avisa ("La partida se creó con otra
  versión; puede desincronizarse") y deja seguir. Si se desincroniza, lo dice la suma de control.
- Las salas de cuando se jugaba todo a la vez no se pueden seguir: «Esta partida es de otra versión del juego».

## Servidor de salas (`server/`)

- **Cloudflare Worker + un Durable Object por sala** (plan gratuito, sin tarjeta; el Durable Object no se duerme y guarda
  la sala en su almacenamiento SQLite). Godot habla con él por **WebSocket** (`WebSocketPeer`, funciona en la web).
- La lógica de la sala es **JavaScript puro** (`server/src/sala.js`, sin nada de Cloudflare) y el Durable Object solo la
  envuelve. Así los tests corren con `node --test`, en local y en el CI, sin cuenta ni dependencias.
- **Código de sala**: 5 letras de un alfabeto sin letras confusas (sin I, L, O, 0, 1), p. ej. `KMTRQ`. Con 23 letras son
  ~6,4 millones de códigos; si sale uno ocupado se genera otro.
- **Ficha** (token secreto aleatorio por jugador): identifica la plaza (0 = `player`, 1 = `rival`). Se guarda en el
  navegador (`user://red.cfg`, por sala) y va también en el **enlace personal para volver** (ver abajo).
- **Prefijo**: las previews `pr-N` usan el mismo servidor con salas separadas (`pr-N:KMTRQ`); `dev` y la versión publicada
  van sin prefijo. Una sala de una preview no se puede abrir desde otra.
- **Lo que guarda una sala**: versión, prefijo, semilla, mesa, nombre y ficha de cada jugador, y la lista de jugadas.
- **Limpieza**: una sala sin actividad en 30 días se borra (alarma del Durable Object).

### Rutas (parte 1, hecha)

- `wss://…/ws/nueva?prefijo=P`: sala nueva. El Worker elige un código libre (si sale uno ocupado prueba otro, hasta 8) y el
  primer mensaje debe ser `crear`.
- `wss://…/ws/CODIGO?prefijo=P`: unirse o volver (el código se acepta en minúsculas). Si la sala no existe, el primer
  mensaje recibe `error {no_existe}`.
- `/salud`: texto plano para comprobar que el servidor responde.
- Cómo está hecho: `server/src/sala.js` (la lógica, JS puro), `server/src/worker.js` (Worker y Durable Object `SalaDO`, con
  la API de hibernación de WebSocket) y `server/wrangler.toml`. El Durable Object guarda `meta` y las jugadas de 20 en 20 en las claves `j:N`:
  una escritura por jugada (el plan gratuito da 100 000 al día). Tests: `server/test/*.test.js` con `cd server && node --test` (también en el
  CI, dentro del check `godot`).
- El servidor sigue entendiendo las salas de antes (`ordenes`, `turno`, `eliminado`...) mientras la versión publicada las use: se crean sin
  `modo` y no se mezclan con las nuevas (`otra_version`).

### Mensajes (JSON por WebSocket)

Cliente → servidor:

| Mensaje | Qué hace |
|---|---|
| `crear {modo: "bandos", nombre, version, semilla, civ, color, plazas, mesa, espera}` | Crea la sala (con `espera`, no empieza hasta `empezar`); responde `creada` y `sala` |
| `unirse {modo: "bandos", codigo, nombre, version, civ, color}` | Ocupa la primera plaza libre; responde `unido` y `sala`, o `error` (no existe, llena) |
| `volver {codigo, ficha, desde}` | Reconecta a su plaza; responde `sala` y las jugadas desde la número `desde`, de 500 en 500 |
| `jugada {id, j}` | Una jugada. `id` crece de uno en uno en cada plaza: repetida no entra dos veces |
| `empezar {}` | El anfitrión empieza con los que hay (dos o más); las plazas libres se quitan |
| `equipo {sitio, equipo}` | Antes de empezar, cambia el equipo de un sitio de la mesa (el anfitrión, cualquiera; los demás, el suyo) |

Servidor → cliente:

| Mensaje | Cuándo |
|---|---|
| `sala {bandos: true, codigo, plaza, semilla, version, nombres, civs, colores, mesa, espera, conectados, ultima}` | Al crear, unirse o volver; `ultima` es el `id` de tu última jugada |
| `creada {codigo, ficha, plaza}` / `unido {ficha, plaza}` | Respuesta a `crear` / `unirse` (antes de `sala`) |
| `entra {plaza, nombre, civ, color}` | A los que ya estaban, cuando se une alguien |
| `empieza {plazas}` | El anfitrión da la salida |
| `mesa {mesa}` | A todos, cuando cambia un equipo |
| `presencia {conectados: [bool por plaza]}` | Cuando alguien entra o se va |
| `jugadas {desde, lista: [[plaza, id, j]...], total}` | A todos, también a quien la manda, en cuanto llega una; y al volver |
| `error {motivo}` | Mensaje mal formado, turno equivocado, ficha falsa... (no cambia nada) |

Motivos de `error`: `mensaje_invalido`, `mensaje_desconocido`, `codigo_ocupado`, `semilla_invalida`, `no_existe`, `llena`,
`ya_en_la_sala`, `ficha_invalida`, `sin_plaza`, `esperando_rival`, `plazas_invalidas`, `mesa_invalida` (más de 4 KB), `jugada_invalida`,
`jugada_grande` (más de 5 KB), `otra_version`.
Nombres de hasta 20 caracteres (vacío = «Jugador 1» / «Jugador 2»).

## Despliegue

- Un workflow publica el Worker con `wrangler deploy` al fusionar en `develop` o `main` si cambió `server/`, con el
  secreto `CLOUDFLARE_API_TOKEN` y la variable del repo `CLOUDFLARE_ACCOUNT_ID` (`vars.CLOUDFLARE_ACCOUNT_ID`). Ningún
  token en el código, los logs ni el panel. Si faltan, el paso falla limpio con un aviso en el resumen del run.
- La dirección del servidor (`wss://aoe4turn-based.<subdominio>.workers.dev`) llega a la build web en
  `data/red.json` (`servidor`), que el workflow de la preview rellena con el prefijo (`pr-N`, vacío en `dev`).
  Sin servidor configurado, "Crear partida" y "Unirse" salen desactivados con el motivo.
- **Hecho (parte 2)**: `.github/workflows/servidor.yml` (*Servidor · desplegar*: tests, comprobación de la cuenta,
  `npx wrangler@4 deploy` y `GET /salud`; también a mano con *Run workflow*). `scripts/servidor_url.sh` pide a la API de
  Cloudflare el subdominio `workers.dev` de la cuenta (sin imprimir el token) y da la dirección; si falla, nada.
  `web-preview.yml` escribe `data/red.json` (`servidor`, `prefijo` = `pr-N` o vacío, `version` = 12 primeras cifras del
  commit) antes de exportar. En el repo `data/red.json` va vacío; `RedConfig` (`src/red/red_config.gd`) lo lee (y la
  variable de entorno `AOE_SERVIDOR` lo cambia, para probar en local con `wrangler dev`). Tests: `tests/test_red_config.gd`.

## En el juego

### Menú

- El menú principal suma **"Jugar con amigos"**, que abre un panel con dos opciones:
  - **Crear partida…**: abre la misma lista que "Nueva partida", con "Una persona" además de las dificultades de la IA (hace falta al menos
    una persona más). Al crearla se pasa a la **sala de espera**: el **código** en grande, el **enlace** (`…/?sala=KMTRQ`) con un botón
    "Copiar" y la mesa, con quién ha entrado y los sitios libres. Cada fila
    tiene su **equipo** (1 a 8): quien la creó cambia el de cualquiera, también el de las máquinas, y los demás el suyo. No empieza sola: quien
    la creó pulsa **«Empezar»** (o «Empezar con los que estamos», que quita los sitios libres), así da tiempo a hacer los equipos.
  - **Unirse**: nombre, civilización, color y código (se escribe en mayúsculas; se aceptan minúsculas). Abrir el enlace `?sala=KMTRQ` lleva
    directo aquí con el código puesto.
- **Volver a una partida**: el menú lista las salas guardadas en este navegador ("Partida con Ana · turno 12 · te toca" /
  "esperando a Ana") para entrar de un clic.

### Turnos en red

- Se juega como contra la IA: cuando le toca a tu equipo mueves tus tropas, y los demás lo ven en cuanto lo haces. Sus movimientos se
  animan en el sitio, sin llevarte la cámara; los golpes que recibes salen en las novedades. Suena un aviso cuando te toca.
- Arriba se dice qué se espera: **«Juega Luis. Mientras tanto puedes mandar a tus aldeanos y edificios»**, o **«Esperando a Ana. Puedes
  seguir dando órdenes»** si has terminado y falta alguien de tu equipo. Si no está conectado, también lo dice.
- **Tras terminar** (pedido por Noe) se puede seguir dando órdenes mientras falte alguien de tu equipo.
- Sin conexión con el servidor: aviso "Sin conexión, reintentando…" y se reintenta solo (cada 2, 4, 8… s, hasta 30 s).
- **Rendirse** pide confirmación como hoy; los dos ven la pantalla final (el que se rinde, Derrota).
- La pantalla final dice "Tú" y el nombre del amigo en vez de "Rival".
- **Guardar/Cargar** de la pausa no se usan en red (la partida vive en el servidor): salen desactivados con el motivo.
  "Salir al menú" no pregunta: la partida sigue en el servidor.
- En la pausa: **"Enlace para volver"** (`…/?sala=KMTRQ&ficha=…`) con "Copiar", para seguir desde otro navegador o
  dispositivo. Es personal: quien lo tenga juega por ti.

### Ver la partida como el segundo jugador

- La pantalla se dibuja desde el **jugador local** (`GameSession.me`: `player` o `rival`), no siempre desde `player`:
  niebla, minimapa, recursos, población, aldeanos inactivos, selección (lo tuyo en azul/verde, lo ajeno en rojo), órdenes
  disponibles, plan del turno, cámara al empezar (en tu base) y pantalla final ("¡Victoria!" si gana tu bando).
- Cada jugador **solo ve lo que le deja ver su niebla**: nada del rival fuera de su visión, ni sus reservas, órdenes o
  planes. El plan del turno ya no usa información oculta (#243, parte 4).
- Las órdenes que da la pantalla pasan `who = me`.
- **Hecho (parte 4)**: `GameSession.me` (por defecto `player`); las órdenes con `who` vacío son de `me` y rendirse da la
  victoria a `opponent_of(me)`. La niebla del mapa y del minimapa, las reservas, los recolectores, los inactivos, el
  color de selección (lo de `me` azul/verde, lo demás rojo), qué edificios tienen órdenes, «Del rival» en el resumen, la
  producción que se dibuja, la cámara inicial y la pantalla final (`EndScreen.outcome_for(winner, me)`, nombres «Tú» y
  el otro) salen de `me`. Para probarlo sin red: `--como=rival` (metadato `como`; en `tools/jugar`,
  `JUGAR_COMO=rival`) juega como el segundo jugador sin IA. Tests en `tests/test_viewer.gd`.

### Volver más tarde

- El navegador guarda una **copia local** por sala (`user://red/<sala>.json`): el estado al empezar la última ronda y cuántas jugadas lleva
  dentro. Al volver pide solo las siguientes. Sin copia, o si es de otra partida, la rehace con la semilla y todas las jugadas (sin animar).
- Al reconectar pide las que le faltan y repite las suyas que no llegaron.

### Hecho (partes 5, 6 y 7)

- Cliente (`src/red/`): `ClienteSala` (WebSocket con cola hasta que abre), `PartidaRed` (crear, unirse, volver, mandar jugadas y ponerse al
  día; reintenta solo a 2, 4, 8… hasta 30 s), `JuegoRed` (une la sala con la sesión: aplica las jugadas, deshace y repite las propias, línea
  de estado) y `RedGuardado` (ficha, amigo y turno por sala, y la copia). Pantalla: `AmigoPanel` («Jugar con amigos»), línea de estado
  arriba en la HUD, pausa en red y pantalla final con el nombre del amigo. `main.gd` lee `?sala=` y `?ficha=` de la dirección.
- Cada jugador elige su civilización en el panel, antes de crear o unirse (se recuerda para la próxima). Sin elegir, o en
  salas antiguas, la de por defecto.
- La semilla de «Crear partida» es la del campo (como en «Nueva partida») o aleatoria.
- La lista «Tus partidas» del panel enseña las 5 últimas salas de este navegador y de esta versión (prefijo).
- Si el servidor dice que la sala no existe o que la ficha no vale, la sala se olvida en este navegador.
- Pruebas: `tests/test_red_partida.gd` (sin red) y, contra un servidor de verdad (`cd server && npx wrangler dev`),
  `tools/red/prueba_red.gd` (dos navegadores en un proceso: crear, unirse, 6 rondas, desconectarse y volver, rendirse) y
  `tools/red/amigo_bot.gd` (un amigo que juega solo, para probar con `tools/jugar`; ver `docs/PROBAR.md`).

## Decisiones

- **Por bandos, viendo al momento lo de los demás** (Noe, 30 dic 2026), y **sin límite de tiempo**. Antes era todo a la vez.
- **El servidor solo numera**: no sabe de fases ni de equipos, así que las reglas viven en un sitio (la simulación).
- **Hacer ya lo propio y deshacerlo si hace falta**, en vez de esperar al servidor en cada clic: con mala conexión se sigue jugando igual.
- **En directo y por correspondencia con el mismo diseño**: el servidor guarda la lista; no hay avisos fuera del juego.
- **Registro de llamadas en vez de copiar órdenes de unidades**: cubre todas las órdenes (colas, puntos de reunión,
  cancelar obra) sin una lista aparte, y aplica las mismas validaciones que la pantalla y la IA.
- **Las opciones de la partida** (`opciones.md`) van en `mesa.opciones`; una sala sin ellas juega como siempre.
- **El servidor no sabe jugar**: guarda la mesa sin mirarla y reparte jugadas.
- **Servidor**: Cloudflare Worker + Durable Object (#230). Descartados Supabase (pausa a los 7 días), Firebase (sin SDK
  web para Godot), Render/Fly (se duerme o pide tarjeta) y WebRTC (necesita señalización y no guarda la partida).
- **Lógica de sala en JS puro con `node --test`**: tests sin Cloudflare ni `npm install`; `wrangler` solo para desplegar.
- **Ficha en el enlace personal** en vez de cuentas: sin registro; con amigos basta.
- **Partes 5, 6 y 7 en un solo PR**: la sala sin turnos en red no se puede jugar, y volver más tarde usa lo mismo que
  empezar (rehacer la partida desde las órdenes).

## Criterios de aceptación

- Dado el menú, cuando un jugador elige "Crear partida", entonces recibe un código de 5 letras y un enlace para su amigo.
- Dado un código válido, cuando el amigo elige "Unirse" (o abre el enlace), entonces los dos entran en la misma partida,
  cada uno en su zona de inicio y con su color; quien llega sin sitio recibe "La partida está llena".
- Dado mi turno, cuando muevo una tropa, entonces el otro la ve moverse sin que nadie termine el turno.
- Dado el turno de otro, cuando mando a una tropa, entonces no se mueve hasta el mío; y si mando algo a la base, cuenta.
- Dados dos aliados que mandan una tropa a la misma casilla sin haberse visto, entonces se la queda quien llegó antes al servidor, la otra ni
  se mueve ni gasta, y su dueño recibe un aviso.
- Dadas órdenes cruzadas y con retrasos, entonces todos los navegadores acaban con la misma suma de control.
- Dadas dos sumas distintas, entonces sale el aviso de desincronización.
- Dado un jugador que cierra el navegador, cuando vuelve a abrir el enlace, entonces recupera la partida donde
  estaba, también con horas de diferencia y sin copia local (reconstruida desde el servidor).
- Dado el segundo jugador, entonces ve su niebla, sus recursos y su base, y nada del primero fuera de su visión.
- Dados los tests del servidor, entonces cubren crear, unirse, sala llena, ficha falsa, reparto de jugadas, jugada repetida
  y volver, y pasan con `node --test` sin Cloudflare.

## Pendiente

- Límite de tiempo por turno (opcional).
- Avisar fuera del juego de que te toca.
