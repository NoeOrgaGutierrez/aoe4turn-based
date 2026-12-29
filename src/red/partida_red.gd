class_name PartidaRed
extends Node
## Una partida en red vista desde este navegador (#230): crear, unirse o volver a una sala, enviar las órdenes de cada
## turno y recibir lo que manda el servidor (ver docs/diseño/multijugador.md, «Mensajes»). Si se corta la conexión,
## reintenta solo (2, 4, 8… s, hasta 30 s) con la ficha y vuelve a mandar las órdenes que no se hubieran confirmado.
## `procesar` hace todo lo que toca con cada mensaje y se puede probar sin red.

signal sala_recibida(d: Dictionary)
signal amigo_entra(nombre: String)
signal presencia_cambiada(conectados: Array)
## `fuera`: plazas que ya no juegan (se han rendido o han caído).
signal turno_cerrado(turno: int, ordenes: Array, fuera: Array)
signal amigo_ha_terminado(turno: int)
## El anfitrión da la salida; las plazas que sigan libres se quitan.
signal empieza
## Alguien ha cambiado un equipo en la sala de espera.
signal mesa_cambiada
signal desincronizada(turno: int)
signal rendicion(plaza: int)
signal fallo(motivo: String)
signal conexion_cambiada(conectada: bool)

## Textos de los errores del servidor para la pantalla.
const MOTIVOS := {
	"no_existe": "No existe ninguna partida con ese código.",
	"llena": "La partida está llena: no quedan sitios libres.",
	"ficha_invalida": "Ese enlace para volver no vale para esta partida.",
	"codigo_ocupado": "No se ha podido crear la partida. Prueba otra vez.",
	"terminada": "La partida ya ha terminado.",
	"esperando_rival": "Falta alguien por entrar.",
	"plazas_invalidas": "No se ha podido crear la partida con esa lista de jugadores.",
	"sin_servidor": "No hay servidor de partidas configurado en esta versión.",
	"sin_conexion": "No se puede conectar con el servidor.",
}
const ESPERA_MAX := 30.0

var config: RedConfig = null
var cliente: ClienteSala = null
var codigo: String = ""
var ficha: String = ""
var plaza: int = -1
var nombres: Array = ["", ""]
var conectados: Array = [false, false]
## Civilización elegida por cada plaza ("" = la de por defecto).
var civs: Array = ["", ""]
var colores: Array = ["", ""]
## Plazas que ya han mandado sus órdenes de este turno, y las que ya no juegan.
var listos: Array = [false, false]
var fuera: Array = []
## Lo último que ha dicho el servidor de la sala, con los que han entrado después.
var sala: Dictionary = {}
var semilla: int = 0
var version: String = ""
## Turno que espera el servidor (el primero sin cerrar).
var turno: int = 1

var _primero: Dictionary = {}
var _activa: bool = false
var _pendiente: Dictionary = {}
## Envíos de órdenes que el servidor aún no ha confirmado: solo con cero se da por recibido el último.
var _sin_confirmar: int = 0
var _espera: float = 2.0
var _reintento: float = -1.0


func _init(cfg: RedConfig = null) -> void:
	config = cfg if cfg != null else RedConfig.load_default()


func _ready() -> void:
	cliente = ClienteSala.new()
	cliente.name = "ClienteSala"
	add_child(cliente)
	cliente.abierta.connect(_on_abierta)
	cliente.cerrada.connect(_on_cerrada)
	cliente.mensaje.connect(procesar)


func disponible() -> bool:
	return config.disponible()


## Nombres de las demás personas que han entrado («Ana», «Ana y Luis», «Ana, Luis y Eva»; "" si no hay nadie aún).
func nombre_amigo() -> String:
	var otros: Array = []
	for i in nombres.size():
		if plaza >= 0 and i != plaza and nombres[i] != null and String(nombres[i]) != "":
			otros.append(String(nombres[i]))
	return enumerar(otros)


static func enumerar(lista: Array) -> String:
	if lista.size() < 2:
		return "" if lista.is_empty() else String(lista[0])
	return "%s y %s" % [", ".join(PackedStringArray(lista.slice(0, -1))), lista[-1]]


## ¿Han entrado todas las personas que se esperaban y ha dado la salida el anfitrión?
func completa() -> bool:
	return not sala.is_empty() and not nombres.has(null) and not bool(sala.get("espera", false))


## `jugadores`: la lista de `NewGamePanel` (tú el primero; `ai` "" = una persona). Vacía: solo dos personas.
func crear(nombre: String, semilla_mapa: int, jugadores: Array = [], mapa: String = "", tam: int = 0,
		opciones: Dictionary = {}) -> void:
	var m: Dictionary = {"t": "crear", "nombre": nombre, "version": config.version, "semilla": semilla_mapa}
	if not jugadores.is_empty():
		m["civ"] = String(jugadores[0].get("civ", ""))
		m["color"] = String(jugadores[0].get("color", ""))
		m["plazas"] = jugadores.filter(func(j: Dictionary) -> bool: return String(j["ai"]) == "").size()
		m["espera"] = true
		m["mesa"] = {"jugadores": jugadores, "mapa": mapa, "tam": tam, "opciones": opciones}
	_empezar(m, config.ws_url())


func unirse(codigo_sala: String, nombre: String, civ: String = "", color: String = "") -> void:
	codigo = codigo_sala.strip_edges().to_upper()
	_empezar({"t": "unirse", "codigo": codigo, "nombre": nombre, "version": config.version, "civ": civ, "color": color},
		config.ws_url(codigo))


func volver(codigo_sala: String, ficha_sala: String) -> void:
	codigo = codigo_sala.strip_edges().to_upper()
	ficha = ficha_sala
	_activa = true
	_empezar({"t": "volver", "codigo": codigo, "ficha": ficha}, config.ws_url(codigo))


func _empezar(primero: Dictionary, url: String) -> void:
	_primero = primero
	if not config.disponible():
		fallo.emit(MOTIVOS["sin_servidor"])
		return
	_reintento = -1.0
	if cliente == null or not cliente.conectar(url):
		fallo.emit(MOTIVOS["sin_conexion"])


## Órdenes de esta plaza para `turno_n` (con la suma de control del inicio del turno). Mientras el turno siga abierto
## se pueden mandar otra vez, con más órdenes: valen las últimas. Lo que no se haya confirmado se repite al reconectar.
func enviar_ordenes(turno_n: int, ordenes: Array, suma: String) -> void:
	_pendiente = {"t": "ordenes", "turno": turno_n, "ordenes": ordenes, "suma": suma}
	if cliente.esta_abierta(): # sin conexión, saldrán al volver a la sala
		_mandar_pendiente()


func _mandar_pendiente() -> void:
	_sin_confirmar += 1
	cliente.enviar(_pendiente)


## El anfitrión empieza con los que hay, sin esperar a las plazas libres.
func empezar_ya() -> void:
	cliente.enviar({"t": "empezar"})


## Cambia el equipo de un sitio de la mesa (el anfitrión, el de cualquiera; los demás, el suyo).
func cambiar_equipo(sitio: int, equipo: int) -> void:
	cliente.enviar({"t": "equipo", "sitio": sitio, "equipo": equipo})


## Avisa de que esa persona ha perdido su última base, para que el turno no la espere.
func avisar_eliminado(quien: int) -> void:
	cliente.enviar({"t": "eliminado", "plaza": quien})


func rendirse() -> void:
	cliente.enviar({"t": "rendirse"})


## Deja la sala (sin reintentar). La partida sigue en el servidor.
func salir() -> void:
	_activa = false
	_reintento = -1.0
	if cliente != null:
		cliente.cerrar()


func enlace_para_volver(base: String) -> String:
	var url: String = "%s?sala=%s&ficha=%s" % [base, codigo, ficha]
	if config.prefijo != "":
		url += "&prefijo=" + config.prefijo
	return url


func _on_abierta() -> void:
	_espera = 2.0
	cliente.enviar(_primero)
	conexion_cambiada.emit(true)


func _on_cerrada() -> void:
	_sin_confirmar = 0
	conexion_cambiada.emit(false)
	if _activa and ficha != "" and codigo != "":
		_primero = {"t": "volver", "codigo": codigo, "ficha": ficha}
		_reintento = _espera
		_espera = minf(_espera * 2.0, ESPERA_MAX)
	elif _primero.get("t", "") != "":
		fallo.emit(MOTIVOS["sin_conexion"])


func _process(delta: float) -> void:
	if _reintento < 0.0:
		return
	_reintento -= delta
	if _reintento <= 0.0:
		_reintento = -1.0
		if not cliente.conectar(config.ws_url(codigo)):
			_on_cerrada()


func procesar(d: Dictionary) -> void:
	match String(d.get("t", "")):
		"creada":
			codigo = String(d.get("codigo", ""))
			ficha = String(d.get("ficha", ""))
			plaza = int(d.get("plaza", 0))
			_activa = true
			_recordar({"ficha": ficha, "plaza": plaza})
		"unido":
			ficha = String(d.get("ficha", ""))
			plaza = int(d.get("plaza", 1))
			_activa = true
			_recordar({"ficha": ficha, "plaza": plaza})
		"sala":
			sala = d
			codigo = String(d.get("codigo", codigo))
			plaza = int(d.get("plaza", plaza))
			nombres = d.get("nombres", nombres)
			civs = d.get("civs", ["", ""])
			colores = d.get("colores", ["", ""])
			listos = d.get("listos", nombres.map(func(_n: Variant) -> bool: return false))
			fuera = (d.get("fuera", []) as Array).map(func(p: Variant) -> int: return int(p))
			conectados = d.get("conectados", conectados)
			semilla = int(d.get("semilla", 0))
			version = String(d.get("version", ""))
			turno = int(d.get("turno", 1))
			_activa = true
			_recordar({"amigo": nombre_amigo(), "turno": turno})
			# Órdenes enviadas que no llegaron antes de cortarse: se repiten.
			if not _pendiente.is_empty() and int(_pendiente["turno"]) == turno:
				_mandar_pendiente()
			sala_recibida.emit(d)
		"entra":
			var quien: int = int(d.get("plaza", 1))
			if quien >= 0 and quien < nombres.size() and quien != plaza:
				nombres[quien] = String(d.get("nombre", ""))
				civs[quien] = String(d.get("civ", ""))
				colores[quien] = String(d.get("color", ""))
				sala.merge({"nombres": nombres, "civs": civs, "colores": colores}, true)
				_recordar({"amigo": nombre_amigo()})
			amigo_entra.emit(String(d.get("nombre", "")))
		"empieza":
			var n_plazas: int = int(d.get("plazas", nombres.size()))
			for lista: Array in [nombres, civs, colores, listos]:
				lista.resize(mini(n_plazas, lista.size()))
			sala.merge({"nombres": nombres, "civs": civs, "colores": colores, "espera": false}, true)
			empieza.emit()
		"mesa":
			sala["mesa"] = d.get("mesa")
			mesa_cambiada.emit()
		"presencia":
			conectados = d.get("conectados", conectados)
			presencia_cambiada.emit(conectados)
		"recibidas":
			_sin_confirmar = maxi(_sin_confirmar - 1, 0)
			if _sin_confirmar == 0 and not _pendiente.is_empty() and int(_pendiente["turno"]) == int(d.get("turno", -1)):
				_pendiente = {}
		"ha_terminado":
			var quien_ya: int = int(d.get("plaza", 1 - plaza))
			if quien_ya >= 0 and quien_ya < listos.size():
				listos[quien_ya] = true
			amigo_ha_terminado.emit(int(d.get("turno", 0)))
		"turno":
			var n: int = int(d.get("turno", 0))
			turno = maxi(turno, n + 1)
			if not _pendiente.is_empty() and int(_pendiente["turno"]) == n:
				_pendiente = {}
			_recordar({"turno": turno})
			listos.fill(false)
			fuera = (d.get("fuera", []) as Array).map(func(p: Variant) -> int: return int(p))
			turno_cerrado.emit(n, d.get("ordenes", [[], []]), fuera)
		"desincronizado":
			desincronizada.emit(int(d.get("turno", 0)))
		"rendido":
			if int(d.get("plaza", -1)) == plaza:
				_recordar({"terminada": true})
			rendicion.emit(int(d.get("plaza", -1)))
		"error":
			var motivo: String = String(d.get("motivo", ""))
			if motivo == "turno_equivocado":
				return # un cambio que ha llegado con el turno ya cerrado: no entra, y el turno resuelto viene de camino
			if motivo in ["no_existe", "llena", "ficha_invalida", "codigo_ocupado"]:
				_activa = false
				if motivo == "ficha_invalida" or motivo == "no_existe":
					RedGuardado.olvidar(config.prefijo, codigo)
				if cliente != null:
					cliente.cerrar()
			fallo.emit(String(MOTIVOS.get(motivo, "Error del servidor: %s" % motivo)))


func _recordar(datos: Dictionary) -> void:
	if codigo == "" or ficha == "":
		return
	RedGuardado.recordar(config.prefijo, codigo, datos)
