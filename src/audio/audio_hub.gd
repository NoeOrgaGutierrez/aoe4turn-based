class_name AudioHub
extends Node
## Centro del audio (#229). Un único nodo, sin autoload: lo crea `AudioHub.instalar(...)` y vive en la raíz del árbol
## (sobrevive a recargar la escena). Crea los buses `Efectos` y `Musica` por código, reproduce los efectos del banco
## (`BancoSonidos`) con volumen según la distancia a la cámara y los protege de la saturación (`Limitador`).
## La simulación no lo conoce: lo llama la interfaz con `AudioHub.reproducir(Sonidos.X, posicion)`.
## Detalle de uso y enganches en `docs/diseño/sonido.md`.

const BUS_EFECTOS := "Efectos"
const BUS_MUSICA := "Musica"
## Efectos que pueden sonar a la vez (ranuras de reproductor).
const RANURAS := 24
## Atenuación (dB) en el borde de la pantalla y distancia (en pantallas) a la que ya no se oye.
const DB_EN_BORDE := -9.0
const DB_SILENCIO := -40.0
const FIN_AUDIBLE := 1.6
const PRESUPUESTO_US := 3000
## La música suena por debajo de los efectos (el volumen del jugador se aplica en el bus `Musica`).
const DB_MUSICA := -6.0

## El único AudioHub; puede ser null (sin instalar) o no estar en el árbol todavía.
static var instancia: AudioHub = null

## En la web el audio no puede empezar hasta el primer clic o tecla del jugador.
var desbloqueado: bool = true
## Volúmenes (0..1) que se aplicaron por última vez y si la música está encendida.
var opciones: Dictionary = {"volume": 0.8, "sfx_volume": 0.9, "music_volume": 0.6, "music_on": true}
## Lista de reproducción de la música de fondo (la crea `preparar`).
var lista: ListaMusica
## Canciones subidas por civilización y era; si hay, sustituyen a las de `lista`.
var subida := MusicaSubida.new()

var _jugadores: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _limitador: Limitador
var _rng := RandomNumberGenerator.new()
var _oyente_fijo: bool = false
var _centro := Vector2.ZERO
var _radio: float = 0.0
var _cola_calentar: Array[StringName] = []
var _t_calentar: float = 0.5


# --- API estática (lo que usa el resto del juego) ---

## Crea (o devuelve) el AudioHub y lo cuelga de la raíz del árbol de `desde`. Llamar una vez al arrancar la partida.
static func instalar(desde: Node) -> AudioHub:
	if instancia != null and is_instance_valid(instancia):
		return instancia
	var hub := AudioHub.new()
	hub.name = "AudioHub"
	instancia = hub
	desde.get_tree().root.add_child.call_deferred(hub)
	return hub


## Reproduce `nombre` (una constante de `Sonidos`). `posicion_mundo` es un Vector2 en coordenadas del mundo (las de la
## cámara) y baja el volumen con la distancia al centro de la pantalla; sin posición (null) suena siempre, sin atenuar
## (interfaz y avisos). `volumen_db` se suma al volumen base. Devuelve true si empezó a sonar; false si se descartó
## (fuera de pantalla, demasiados a la vez, aún sin primer clic, sin AudioHub...). Nunca falla.
static func reproducir(nombre: StringName, posicion_mundo: Variant = null, volumen_db: float = 0.0) -> bool:
	var hub: AudioHub = instancia
	if hub == null or not is_instance_valid(hub) or not hub.is_inside_tree():
		return false
	return hub.sonar(nombre, posicion_mundo, volumen_db)


## Aplica las opciones de audio (claves de `SaveManager.load_options`) al hub, si hay uno. Lo llama el panel de opciones.
static func aplicar(opts: Dictionary) -> void:
	var hub: AudioHub = instancia
	if hub != null and is_instance_valid(hub):
		hub.aplicar_opciones(opts)


## Civilización ("" en el menú), era y si está luchando quien juega en esta pantalla: deciden qué canciones subidas suenan de fondo.
static func ambientar(civ: String, era: int, lucha: bool = false) -> void:
	if instancia != null and is_instance_valid(instancia):
		instancia.subida.civ = civ
		instancia.subida.era = era
		instancia.subida.lucha = lucha


## Crea los buses `Efectos` y `Musica` (cuelgan de Master) si no existen. Se puede llamar las veces que haga falta.
static func asegurar_buses() -> void:
	for nombre: String in [BUS_EFECTOS, BUS_MUSICA]:
		if AudioServer.get_bus_index(nombre) == -1:
			# Con `add_bus()` sin posición, el motor web coloca mal el bus nuevo y Master acaba enviando a `Efectos`: un
			# círculo que nunca llega a los altavoces.
			AudioServer.bus_count += 1
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nombre)
			AudioServer.set_bus_send(i, "Master")


## Atenuación en dB de un sonido a distancia `d` del centro de la pantalla, siendo `radio` la distancia del centro a
## una esquina: de 0 dB en el centro a `DB_EN_BORDE` en la esquina, y de ahí cae hasta el silencio a `FIN_AUDIBLE`
## veces el radio. Con `radio` <= 0 (sin cámara) no atenúa.
static func atenuacion_db(d: float, radio: float) -> float:
	if radio <= 0.0:
		return 0.0
	var x: float = d / radio
	if x <= 1.0:
		return DB_EN_BORDE * x
	if x >= FIN_AUDIBLE:
		return -80.0
	return DB_EN_BORDE + (DB_SILENCIO - DB_EN_BORDE) * (x - 1.0) / (FIN_AUDIBLE - 1.0)


static func volumen_a_db(v: float) -> float:
	return linear_to_db(clampf(v, 0.0001, 1.0))


# --- Ciclo de vida ---

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	preparar()
	subida.conectar()
	get_tree().node_added.connect(_al_entrar_nodo)
	call_deferred("_enganchar_existentes")
	aplicar_opciones(SaveManager.load_options())


## Buses, ranuras y limitador. Lo hace `_ready`; es público para poder probar la lógica sin árbol de escena.
func preparar() -> void:
	if not _jugadores.is_empty():
		return
	asegurar_buses()
	_rng.randomize()
	_limitador = Limitador.new(RANURAS)
	for i in RANURAS:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_EFECTOS
		add_child(p)
		_jugadores.append(p)
	desbloqueado = not OS.has_feature("web")
	if not es_headless():
		_cola_calentar = Sonidos.todos()
	lista = ListaMusica.new()
	_musica = AudioStreamPlayer.new()
	_musica.bus = BUS_MUSICA
	_musica.volume_db = DB_MUSICA
	_musica.finished.connect(lista.al_terminar)
	add_child(_musica)


func _exit_tree() -> void:
	if instancia == self:
		instancia = null


func _input(event: InputEvent) -> void:
	if desbloqueado:
		return
	var tecla := event as InputEventKey
	var raton := event as InputEventMouseButton
	var toque := event as InputEventScreenTouch
	if (tecla != null and tecla.pressed) or (raton != null and raton.pressed) or (toque != null and toque.pressed):
		desbloquear()


func _process(delta: float) -> void:
	_calentar()
	if _cola_calentar.is_empty() and not es_headless():
		mover_musica(delta)


# --- Efectos ---

## Versión de instancia de `reproducir` (lo que hace de verdad).
func sonar(nombre: StringName, posicion_mundo: Variant = null, volumen_db: float = 0.0) -> bool:
	var datos: Dictionary = Sonidos.datos(nombre)
	if datos.is_empty() or not desbloqueado or _jugadores.is_empty():
		return false
	var db: float = float(datos.db) + volumen_db
	if posicion_mundo is Vector2:
		_actualizar_oyente()
		var atenuacion: float = atenuacion_db(_centro.distance_to(posicion_mundo as Vector2), _radio)
		if atenuacion <= DB_SILENCIO:
			return false
		db += atenuacion
	var stream: AudioStream = BancoSonidos.obtener(nombre)
	if stream == null:
		return false
	var tono: float = 1.0 + _rng.randf_range(-1.0, 1.0) * float(datos.tono)
	var dur_ms: int = int(stream.get_length() * 1000.0 / tono) + 60
	var ranura: int = _limitador.pedir(nombre, Time.get_ticks_msec(), Engine.get_process_frames(), dur_ms,
		int(datos.prio), int(datos.voces), int(datos.intervalo))
	if ranura < 0:
		return false
	var p: AudioStreamPlayer = _jugadores[ranura]
	if p.is_inside_tree():
		p.stop()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = tono
	if p.is_inside_tree():
		p.play()
	return true


## Cuántos efectos suenan ahora (de `nombre`, o todos si va vacío).
func sonando(nombre: StringName = &"") -> int:
	return _limitador.activas(Time.get_ticks_msec(), nombre)


## Fija a mano el oyente (centro del mundo y radio centro-esquina) en vez de seguir a la cámara. Para pruebas.
func fijar_oyente(centro: Vector2, radio: float) -> void:
	_oyente_fijo = true
	_centro = centro
	_radio = radio


func _actualizar_oyente() -> void:
	if _oyente_fijo or not is_inside_tree():
		return
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		_radio = 0.0
		return
	_centro = cam.get_screen_center_position()
	_radio = (get_viewport().get_visible_rect().size / maxf(cam.zoom.x, 0.01)).length() * 0.5


## Empieza el audio (primer clic en la web). Idempotente.
func desbloquear() -> void:
	desbloqueado = true


static func es_headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Carga por adelantado los efectos de uno en uno (nunca más de `PRESUPUESTO_US` por fotograma), así el primer
## golpe de la partida no se nota. Los que no dé tiempo se cargan al pedirlos.
func _calentar() -> void:
	if _cola_calentar.is_empty():
		return
	if _t_calentar > 0.0:
		_t_calentar -= get_process_delta_time()
		return
	var t0: int = Time.get_ticks_usec()
	while not _cola_calentar.is_empty() and Time.get_ticks_usec() - t0 < PRESUPUESTO_US:
		BancoSonidos.variantes(_cola_calentar.pop_front())


# --- Opciones ---

## Aplica las opciones de audio (claves de `SaveManager.load_options`): `volume` general, `sfx_volume`, `music_volume` y
## `music_on` (música encendida).
func aplicar_opciones(opts: Dictionary) -> void:
	opciones.merge(opts, true)
	_fijar_bus(0, float(opciones.volume))
	_fijar_bus(AudioServer.get_bus_index(BUS_EFECTOS), float(opciones.sfx_volume))
	_fijar_bus(AudioServer.get_bus_index(BUS_MUSICA), float(opciones.music_volume))
	fijar_musica_activa(bool(opciones.music_on))


func _fijar_bus(indice: int, v: float) -> void:
	if indice < 0:
		return
	AudioServer.set_bus_volume_db(indice, volumen_a_db(v))
	AudioServer.set_bus_mute(indice, v <= 0.001)


# --- Música ---

## Enciende o apaga la música de fondo. Al apagarla calla al momento; al encenderla vuelve a empezar tras un segundo.
func fijar_musica_activa(valor: bool) -> void:
	opciones.music_on = valor
	if lista == null:
		return
	lista.fijar_activa(valor)
	if not valor and _musica.is_inside_tree():
		_musica.stop()


## Pista que suena (o sonó la última) o -1; ver `Musica.nombre`.
func pista_actual() -> int:
	return lista.actual if lista != null else -1


## Mueve la lista de reproducción: sintetiza lo pendiente (nunca más de `PRESUPUESTO_US`) y arranca la pista que toque.
## Lo llama `_process`; es público para probarlo sin árbol.
func mover_musica(delta: float) -> void:
	# El `<audio>` del navegador no pasa por los buses: se le da ya el volumen que resultaría de ellos.
	var volumen: float = float(opciones.volume) * float(opciones.music_volume) * db_to_linear(DB_MUSICA)
	if desbloqueado and subida.mover(delta, bool(opciones.music_on), volumen):
		if lista.sonando:
			_musica.stop()
			lista.al_terminar()
		return
	# Si el equipo ya va justo (menos de 40 fotogramas por segundo), la música se prepara más despacio.
	@warning_ignore("integer_division")
	var pista: int = lista.actualizar(delta, PRESUPUESTO_US if delta < 0.025 else PRESUPUESTO_US / 3, desbloqueado)
	if pista < 0:
		return
	_musica.stream = lista.stream(pista)
	if _musica.is_inside_tree():
		_musica.play()


# --- Interfaz: clic, hover y paneles suenan sin tocar los archivos de la UI ---

func _enganchar_existentes() -> void:
	for n: Node in get_tree().root.find_children("*", "", true, false):
		_al_entrar_nodo(n)


func _al_entrar_nodo(n: Node) -> void:
	if n is BaseButton:
		if n.has_meta(&"audio_hub"):
			return
		n.set_meta(&"audio_hub", true)
		(n as BaseButton).pressed.connect(sonar.bind(Sonidos.UI_CLIC, null, 0.0))
		(n as BaseButton).mouse_entered.connect(_al_pasar_por_boton.bind(n))
	elif n is Slider:
		if n.has_meta(&"audio_hub"):
			return
		n.set_meta(&"audio_hub", true)
		(n as Slider).drag_ended.connect(_al_soltar_deslizador)
	elif n is MenuLayer:
		sonar(Sonidos.UI_ABRIR)
		n.tree_exiting.connect(_al_cerrar_menu)


func _al_pasar_por_boton(b: BaseButton) -> void:
	if not b.disabled:
		sonar(Sonidos.UI_HOVER)


func _al_soltar_deslizador(_cambiado: bool) -> void:
	sonar(Sonidos.UI_CLIC)


func _al_cerrar_menu() -> void:
	if is_inside_tree():
		sonar(Sonidos.UI_CERRAR)
