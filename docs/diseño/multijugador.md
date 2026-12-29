# Multijugador por internet

(Diseño de #230. **Estado:** se hace por partes; lo ya hecho lo dice cada sección con «Hecho (parte K)».)

De 2 a 8 amigos juegan una partida, mezclados con máquinas si quieren, cada uno en su navegador y en su casa, sin instalar nada. Uno
crea la partida y pasa un código o un enlace a los demás. Todos dan órdenes a la vez, pulsan "Terminar turno" y, cuando han llegado las
órdenes de todos, cada navegador resuelve el turno por su cuenta y llega al mismo resultado. Se puede jugar seguido o "por
correspondencia" (un turno hoy y otro mañana): el servidor guarda las órdenes de cada turno.

## Alcance

- Entra: partidas por internet de 2 a 8 bandos, con al menos 2 personas y el resto máquinas o personas, por equipos o todos contra todos, desde el navegador, con amigos, gratis.
- No entra: emparejamiento con desconocidos, chat, clasificación, cuentas de usuario, anticheat
  (cada navegador simula la partida entera; con amigos no importa), avisos fuera del juego
  ("te toca", correo...), límite de tiempo por turno (más adelante, opcional).

## Cómo funciona

- **Lockstep por órdenes.** Por la red viajan solo **las órdenes de cada turno**, nunca el estado. La simulación ya es
  determinista (`turnos.md`): mismo estado + mismas órdenes = mismo resultado en los dos navegadores.
- **Quién es quién.** Quien crea la sala prepara la **mesa** (la lista de `NewGamePanel`: sitios para personas y máquinas, colores y
  mapa). Una **plaza** es una persona, numerada por orden de llegada (0 = quien la crea); los **bandos** (`GameState.SEATS`) van por orden
  de la mesa, así que una máquina ocupa bando y no plaza (`JuegoRed.jugadores`, `owner_de`). Al entrar se elige civilización y color; si ese
  color ya está cogido, toca el de su sitio. Las salas de antes, sin mesa, siguen siendo `player` y `rival`.
- **Las máquinas** juegan en cada navegador justo después de aplicar las órdenes de las personas y antes de resolver. La IA es determinista,
  así que da lo mismo en todos y no viaja nada por la red. Cada pantalla se dibuja **desde su jugador**
  (ver "Ver la partida como el segundo jugador").
- **Constitución II.** La red no entra en `src/sim/`. La simulación solo recibe órdenes, vengan de la pantalla, de la IA o
  de la red. Lo de red vive en `src/red/` (cliente) y `server/` (servidor).

### Órdenes de un turno

- Cada orden que da un jugador pasa por las funciones de `GameSession` (`order_move`, `order_build`, `queue_unit`,
  `cancel_queued`, `set_rally_point`, `set_stance`, `shift_work`, `set_work_split`, `set_army`, `set_rally_army`, `toggle_repeat`, `set_shelter`...). En multijugador la sesión **apunta cada llamada** en el
  **registro de órdenes del turno** (`OrderLog`): `{"f": nombre, "a": [argumentos]}` en el orden en que se dieron.
  Las casillas van como `[x, y]`; todo es texto JSON. Se apuntan **todas** las llamadas, también las rechazadas: al
  reaplicarlas sobre el mismo estado dan el mismo rechazo. No se apunta lo que se ordena mientras se resuelve (se
  ignora), ni las llamadas que una orden hace por dentro (avanzar atacando usa mover: se apunta una vez), ni el plan
  del turno (`preview_*`).
- **Hecho (parte 3)**: `OrderLog` (`src/red/order_log.gd`) con la lista cerrada de órdenes que se pueden apuntar y
  aplicar (`FUNCS`, con el tipo de cada argumento; lo que llega de la red con otro nombre o argumentos mal formados se
  ignora; como mucho 2000 órdenes por turno y 500 ids por orden). En `GameSession`: `log_owner` (jugador cuyas órdenes se
  apuntan; vacío contra la IA), `order_log`, `turn_start` (copia del estado al empezar cada turno),
  `resolve_with_orders(de_player, de_rival)` y `checksum()`. Tests en `tests/test_order_log.gd`. Coste medido en
  escritorio: copia del inicio del turno ~5 ms, volver a ella ~16 ms, suma de control ~20 ms.
- Durante el turno cada jugador ve sus órdenes aplicadas como hoy (plan del turno, obra recién colocada, cola).
- **Al resolver**, cada navegador vuelve al estado del **inicio del turno** (copia guardada al empezarlo), aplica el
  registro de cada persona por orden de bando (`GameSession.resolve_orders`; el mismo en todos los navegadores), juegan las máquinas y resuelve.
  Así todos aplican exactamente lo mismo en el mismo orden, aunque las órdenes de uno dependan de las del otro (ids
  nuevos, dos obras en la misma casilla).
- **Choque**: si los dos colocan una obra en la misma casilla en el mismo turno, se queda la de `player` (va primero) y
  la del invitado se rechaza al aplicarla (no se cobra). Es raro y no merece más reglas.
- **Rendirse** no es una orden del turno: se envía al momento y el servidor lo reparte. Si solo eran dos bandos, o si no queda ninguna persona
  o solo un bando, la partida acaba ahí. Si no, su baja (`fuera`) entra al cerrarse el turno, los demás siguen y quien se va puede quedarse mirando.
- **Quien pierde su última base** tampoco se espera más: cualquiera de la sala se lo dice al servidor (`eliminado`), por si ya no está.

### Suma de control

- Al empezar cada turno (estado ya resuelto) cada navegador calcula la **suma de control** del estado: SHA-256 del JSON
  de `GameState.to_dict()` con las claves ordenadas. La envía con sus órdenes.
- El servidor compara las dos sumas del turno. Si no coinciden, avisa a los dos: **"La partida se ha desincronizado en el
  turno N"**, con botones "Volver a cargar" (reconstruye desde el servidor, ver "Volver más tarde") y "Salir al menú". La
  partida no sigue rota en silencio.

### Versión del juego

- La sala guarda la **versión del juego** con que se creó (el `version.txt` de la build). Si el otro jugador abre la
  partida con otra versión (p. ej. `develop` cambió entre dos turnos), el juego avisa ("La partida se creó con otra
  versión; puede desincronizarse") y deja seguir. Si se desincroniza, lo dice la suma de control.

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
- **Lo que guarda una sala**: versión, prefijo, semilla, nombre de cada jugador, fichas, turno actual, y por cada turno las
  órdenes y la suma de control de cada plaza; si alguien se rindió. Un turno ocupa unos pocos KB.
- **Limpieza**: una sala sin actividad en 30 días se borra (alarma del Durable Object).

### Rutas (parte 1, hecha)

- `wss://…/ws/nueva?prefijo=P`: sala nueva. El Worker elige un código libre (si sale uno ocupado prueba otro, hasta 8) y el
  primer mensaje debe ser `crear`.
- `wss://…/ws/CODIGO?prefijo=P`: unirse o volver (el código se acepta en minúsculas). Si la sala no existe, el primer
  mensaje recibe `error {no_existe}`.
- `/salud`: texto plano para comprobar que el servidor responde.
- Cómo está hecho: `server/src/sala.js` (la lógica, JS puro), `server/src/worker.js` (Worker y Durable Object `SalaDO`, con
  la API de hibernación de WebSocket) y `server/wrangler.toml`. El Durable Object guarda `meta` (la sala sin los turnos
  cerrados) y cada turno cerrado en su clave `t:N`, para que ninguna clave crezca con la partida. Tests:
  `server/test/*.test.js` con `cd server && node --test` (también en el CI, dentro del check `godot`).

### Mensajes (JSON por WebSocket)

Cliente → servidor:

| Mensaje | Qué hace |
|---|---|
| `crear {nombre, version, prefijo, semilla, civ, color, plazas, mesa, espera}` | Crea la sala (con `espera`, no empieza hasta `empezar`); responde `creada {codigo, ficha, plaza: 0}` |
| `unirse {codigo, nombre, version, civ, color}` | Ocupa la primera plaza libre; responde `unido {ficha, plaza}` o `error {motivo}` (no existe, llena) |
| `volver {codigo, ficha}` | Reconecta a su plaza; responde `sala {...}` con todo lo guardado |
| `ordenes {turno, ordenes, suma}` | Órdenes de su plaza para ese turno; mientras no se cierre se pueden mandar otra vez y valen las últimas |
| `rendirse {}` | Se rinde |
| `empezar {}` | El anfitrión empieza con los que hay (dos o más); las plazas libres se quitan |
| `equipo {sitio, equipo}` | Antes de empezar, cambia el equipo de un sitio de la mesa (el anfitrión, cualquiera; los demás, el suyo) |
| `eliminado {plaza}` | Esa persona ha perdido su última base: el turno ya no la espera |

Servidor → cliente:

| Mensaje | Cuándo |
|---|---|
| `sala {codigo, plaza, semilla, version, nombres, civs, colores, mesa, espera, conectados, listos, fuera, turno, turnos: [...], enviadas, mias}` | Al crear, unirse o volver: todo lo necesario para reconstruir la partida |
| `creada {codigo, ficha, plaza}` / `unido {ficha, plaza}` | Respuesta a `crear` / `unirse` (antes de `sala`) |
| `entra {plaza, nombre, civ, color}` | A los que ya estaban, cuando se une alguien |
| `empieza {plazas}` | El anfitrión da la salida |
| `mesa {mesa}` | A todos, cuando cambia un equipo |
| `presencia {conectados: [bool por plaza]}` | Cuando alguien entra o se va |
| `recibidas {turno}` | Al que envía órdenes (también si las repite) |
| `ha_terminado {turno, plaza}` | A los demás, cuando uno ha enviado sus órdenes del turno |
| `turno {turno, ordenes: [por plaza], fuera: [plazas]}` | Cuando ya están las órdenes de todos los que siguen |
| `desincronizado {turno}` | Si las sumas de un turno no coinciden |
| `rendido {plaza}` | Alguien se ha rendido |
| `error {motivo}` | Mensaje mal formado, turno equivocado, ficha falsa... (no cambia nada) |

Las salas no aceptan órdenes de un turno que no sea el actual, ni de una plaza que no es la de la ficha, ni antes de que
entre el amigo, ni con la partida terminada. Motivos de `error`: `mensaje_invalido`, `mensaje_desconocido`,
`codigo_ocupado`, `semilla_invalida`, `no_existe`, `llena`, `ya_en_la_sala`, `ficha_invalida`, `sin_plaza`, `terminada`,
`esperando_rival`, `plazas_invalidas`, `mesa_invalida` (más de 4 KB), `turno_equivocado`, `ordenes_invalidas`, `ordenes_grandes` (más de 64 KB), `suma_invalida`.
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

- Se juega como contra la IA: los dos dan órdenes a la vez. Al pulsar "Terminar turno" se envían las órdenes y sale
  arriba **"Esperando a <nombre>…"**.
- **Seguir jugando tras terminar** (pedido por Noe): mientras falte alguien se pueden dar y cambiar órdenes. Cada cambio se
  manda enseguida y sustituye a lo anterior. En cuanto terminan todos, el turno se cierra **sin esperar a quien esté
  haciendo cambios extra**: entra lo que haya llegado al servidor, y lo que llegue tarde se pierde. El botón de terminar
  queda apagado y no avisa de tropas sin órdenes. Quien recarga la página mientras espera recupera lo que había mandado.
- Cuando llegan las del rival, el turno se resuelve y se anima como siempre (la niebla se abre según andan las unidades propias, ver `mapa.md`).
- Si el rival ya terminó, se ve arriba **"<nombre> ya ha terminado su turno"**. Si no está conectado, **"<nombre> no
  está conectado; puedes terminar tu turno y seguir otro día"**.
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
  producción que se dibuja, la cámara inicial y la pantalla final (`EndScreen.outcome_for(winner, me)`, columnas «Tú» y
  el otro) salen de `me`. Para probarlo sin red: `--como=rival` (metadato `como`; en `tools/jugar`,
  `JUGAR_COMO=rival`) juega como el segundo jugador sin IA. Tests en `tests/test_viewer.gd`.

### Volver más tarde

- Al volver (enlace, lista de salas o al recargar la página) el servidor manda la sala con todos los turnos.
- El navegador guarda una **copia local** de la partida por sala (`user://red/<sala>.json`, el estado del inicio del último
  turno visto). Si la tiene y coincide su suma con la del servidor, sigue desde ahí y solo resuelve los turnos que falten;
  si no, la reconstruye desde el turno 1 con la semilla y las órdenes guardadas (sin animar; con una barra "Recuperando
  la partida…"). Después se juega normal.
- Si ya había enviado las órdenes del turno actual, vuelve en "Esperando a…".

### Hecho (partes 5, 6 y 7)

- Cliente (`src/red/`): `ClienteSala` (WebSocket con cola hasta que abre), `PartidaRed` (crear, unirse, volver, órdenes,
  rendirse; reintenta solo a 2, 4, 8… hasta 30 s y repite las últimas órdenes no confirmadas), `JuegoRed` (une la sala con la
  sesión: empieza o reconstruye, envía al terminar el turno, resuelve al llegar las dos, rendición, línea de estado) y
  `RedGuardado` (`user://red.cfg`: ficha, amigo y turno por sala; `user://red/<sala>.json`: copia del inicio del último
  turno). Pantalla: `AmigoPanel` («Jugar con amigos»), línea de estado arriba en la HUD, pausa en red y pantalla final
  con el nombre del amigo. `main.gd` lee `?sala=` y `?ficha=` de la dirección (y la limpia) y vuelve a la sala tras
  «Volver a cargar».
- La partida empieza para todos a la vez, cuando entra el último. Mientras se espera a los demás se
  puede seguir dando órdenes (`JuegoRed._mandar_cambios`); solo se bloquea para quien ya no juega.
- Cada jugador elige su civilización en el panel, antes de crear o unirse (se recuerda para la próxima). Sin elegir, o en
  salas antiguas, la de por defecto.
- La semilla de «Crear partida» es la del campo (como en «Nueva partida») o aleatoria.
- La lista «Tus partidas» del panel enseña las 5 últimas salas de este navegador y de esta versión (prefijo).
- Si el servidor dice que la sala no existe o que la ficha no vale, la sala se olvida en este navegador.
- Pruebas: `tests/test_red_partida.gd` (sin red) y, contra un servidor de verdad (`cd server && npx wrangler dev`),
  `tools/red/prueba_red.gd` (dos navegadores en un proceso: crear, unirse, 6 turnos, desconectarse y volver, rendirse) y
  `tools/red/amigo_bot.gd` (un amigo que juega solo, para probar con `tools/jugar`; ver `docs/PROBAR.md`).

## Decisiones

- **Turnos a la vez** (WEGO, como con la IA) y **sin límite de tiempo**: lo proponía #230 y encaja con `turnos.md`.
- **En directo y por correspondencia con el mismo diseño**: el servidor guarda cada turno; no hay avisos fuera del juego.
- **Registro de llamadas en vez de copiar órdenes de unidades**: cubre todas las órdenes (colas, puntos de reunión,
  cancelar obra, posturas) sin una lista aparte, y aplica las mismas validaciones que la pantalla y la IA.
- **Reaplicar desde el inicio del turno** con `player` primero: el resultado no depende de quién pulsó antes.
- **Las opciones de la partida** (`opciones.md`) van en `mesa.opciones`; una sala sin ellas juega como siempre.
- **El servidor no sabe jugar**: guarda la mesa sin mirarla (solo cuenta los bandos) y reparte órdenes; caer o rendirse se lo dicen los clientes.
- **Servidor**: Cloudflare Worker + Durable Object (#230). Descartados Supabase (pausa a los 7 días), Firebase (sin SDK
  web para Godot), Render/Fly (se duerme o pide tarjeta) y WebRTC (necesita señalización y no guarda la partida).
- **Lógica de sala en JS puro con `node --test`**: tests sin Cloudflare ni `npm install`; `wrangler` solo para desplegar.
- **Ficha en el enlace personal** en vez de cuentas: sin registro; con amigos basta.
- **Partes 5, 6 y 7 en un solo PR**: la sala sin turnos en red no se puede jugar, y volver más tarde usa lo mismo que
  empezar (reconstruir desde las órdenes).

## Criterios de aceptación

- Dado el menú, cuando un jugador elige "Crear partida", entonces recibe un código de 5 letras y un enlace para su amigo.
- Dado un código válido, cuando el amigo elige "Unirse" (o abre el enlace), entonces los dos entran en la misma partida,
  cada uno en su zona de inicio y con su color; quien llega sin sitio recibe "La partida está llena".
- Dado un turno, cuando los dos dan órdenes y pulsan "Terminar turno", entonces el turno se resuelve en los dos
  navegadores al llegar las dos órdenes, y mientras tanto se ve "Esperando a <nombre>".
- Dados dos clientes con el mismo estado y las mismas órdenes, cuando resuelven el turno, entonces sus estados (y sus sumas
  de control) son idénticos, sea cual sea el orden en que se dieron o llegaron las órdenes de cada jugador.
- Dadas dos sumas de control distintas en un turno, entonces los dos jugadores ven el aviso de desincronización.
- Dado un jugador que cierra el navegador, cuando vuelve a abrir el enlace, entonces recupera la partida en el turno en
  que estaba, también con horas de diferencia y sin copia local (reconstruida desde el servidor).
- Dado el segundo jugador, entonces ve su niebla, sus recursos y su base, y nada del primero fuera de su visión.
- Dados los tests del servidor, entonces cubren crear, unirse, sala llena, ficha falsa, reparto de órdenes, orden repetida,
  turno equivocado, desincronización, rendirse y volver, y pasan con `node --test` sin Cloudflare.

## Pendiente

- Límite de tiempo por turno (opcional).
- Avisar fuera del juego de que te toca.
