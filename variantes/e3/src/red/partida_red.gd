class_name PartidaRed
extends Node
## Una partida en red vista desde este navegador (#230): crear, unirse o volver a una sala, mandar cada jugada (una orden,
## «he terminado» o rendirse) y recibir las de todos, numeradas por el servidor (ver docs/diseño/multijugador.md, «Mensajes»). Si se
## corta la conexión, reintenta solo (2, 4, 8… s, hasta 30 s) con la ficha, pide las que le faltan y repite las que no llegaron.
## `procesar` hace todo lo que toca con cada mensaje y se puede probar sin red.

signal sala_recibida(d: Dictionary)
signal amigo_entra(nombre: String)
signal presencia_cambiada(conectados: Array)
## Jugadas nuevas, `[plaza, id, jugada]`, en el orden en que valen.
signal jugadas_recibidas(lista: Array)
## Ya se tienen todas las que había al entrar o al volver.
signal al_dia
## El anfitrión da la salida; las plazas que sigan libres se quitan.
signal empieza
## Alguien ha cambiado un equipo en la sala de espera.
signal mesa_cambiada
signal fallo(motivo: String)
signal conexion_cambiada(conectada: bool)

## Textos de los errores del servidor para la pantalla.
const MOTIVOS := {
	"no_existe": "No existe ninguna partida con ese código.",
	"llena": "La partida está llena: no quedan sitios libres.",
	"ficha_invalida": "Ese enlace para volver no vale para esta partida.",
	"codigo_ocupado": "No se ha podido crear la partida. Prueba otra vez.",
	"terminada": "La partida ya ha terminado.",
	"otra_version": "Esta partida es de otra versión del juego y no se puede seguir. Crea una nueva.",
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
## Lo último que ha dicho el servidor de la sala, con los que han entrado después.
var sala: Dictionary = {}
var semilla: int = 0
var version: String = ""
## Jugadas que ya se tienen: las siguientes se piden desde ahí.
var recibidas: int = 0

var _primero: Dictionary = {}
var _activa: bool = false
## Jugadas propias que aún no han vuelto del servidor, por orden: `[id, jugada]`.
var _sin_confirmar: Array = []
var _ultimo_id: int = 0
var _poniendose_al_dia: bool = false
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
	var m: Dictionary = {"t": "crear", "nombre": nombre, "version": config.version, "semilla": semilla_mapa, "modo": "bandos"}
	if not jugadores.is_empty():
		m["civ"] = String(jugadores[0].get("civ", ""))
		m["color"] = String(jugadores[0].get("color", ""))
		m["plazas"] = jugadores.filter(func(j: Dictionary) -> bool: return String(j["ai"]) == "").size()
		m["espera"] = true
		m["mesa"] = {"jugadores": jugadores, "mapa": mapa, "tam": tam, "opciones": opciones}
	_empezar(m, config.ws_url())


func unirse(codigo_sala: String, nombre: String, civ: String = "", color: String = "") -> void:
	codigo = codigo_sala.strip_edges().to_upper()
	_empezar({"t": "unirse", "codigo": codigo, "nombre": nombre, "version": config.version, "civ": civ, "color": color, "modo": "bandos"},
		config.ws_url(codigo))


func volver(codigo_sala: String, ficha_sala: String) -> void:
	codigo = codigo_sala.strip_edges().to_upper()
	ficha = ficha_sala
	_activa = true
	_poniendose_al_dia = true
	recibidas = int(RedGuardado.leer_estado(config.prefijo, codigo).get("jugadas", 0))
	_empezar(_mensaje_volver(), config.ws_url(codigo))


func _mensaje_volver() -> Dictionary:
	return {"t": "volver", "codigo": codigo, "ficha": ficha, "desde": recibidas}


## ¿Faltan aún jugadas de las que había al entrar o al volver?
func poniendose_al_dia() -> bool:
	return _poniendose_al_dia


## La copia guardada no vale: hacen falta todas las jugadas.
func pedir_todas() -> void:
	recibidas = 0
	_poniendose_al_dia = true
	cliente.enviar(_mensaje_volver())


func _empezar(primero: Dictionary, url: String) -> void:
	_primero = primero
	if not config.disponible():
		fallo.emit(MOTIVOS["sin_servidor"])
		return
	_reintento = -1.0
	if cliente == null or not cliente.conectar(url):
		fallo.emit(MOTIVOS["sin_conexion"])


## Manda una jugada y devuelve su `id`. Lo que no haya vuelto del servidor se repite al reconectar.
func enviar_jugada(j: Dictionary) -> int:
	_ultimo_id += 1
	_sin_confirmar.append([_ultimo_id, j])
	if cliente.esta_abierta() and not _poniendose_al_dia: # si no, saldrá al ponerse al día
		cliente.enviar({"t": "jugada", "id": _ultimo_id, "j": j})
	return _ultimo_id


## El anfitrión empieza con los que hay, sin esperar a las plazas libres.
func empezar_ya() -> void:
	cliente.enviar({"t": "empezar"})


## Cambia el equipo de un sitio de la mesa (el anfitrión, el de cualquiera; los demás, el suyo).
func cambiar_equipo(sitio: int, equipo: int) -> void:
	cliente.enviar({"t": "equipo", "sitio": sitio, "equipo": equipo})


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
	_poniendose_al_dia = true
	conexion_cambiada.emit(false)
	if _activa and ficha != "" and codigo != "":
		_primero = _mensaje_volver()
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
			if not bool(d.get("bandos", false)): # de cuando se jugaba todo a la vez
				_dejar()
				fallo.emit(MOTIVOS["otra_version"])
				return
			sala = d
			codigo = String(d.get("codigo", codigo))
			plaza = int(d.get("plaza", plaza))
			nombres = d.get("nombres", nombres)
			civs = d.get("civs", ["", ""])
			colores = d.get("colores", ["", ""])
			conectados = d.get("conectados", conectados)
			semilla = int(d.get("semilla", 0))
			version = String(d.get("version", ""))
			_activa = true
			_recordar({"amigo": nombre_amigo()})
			_ultimo_id = maxi(_ultimo_id, int(d.get("ultima", 0)))
			_poniendose_al_dia = _primero.get("t", "") == "volver"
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
			for lista: Array in [nombres, civs, colores]:
				lista.resize(mini(n_plazas, lista.size()))
			sala.merge({"nombres": nombres, "civs": civs, "colores": colores, "espera": false}, true)
			empieza.emit()
		"mesa":
			sala["mesa"] = d.get("mesa")
			mesa_cambiada.emit()
		"presencia":
			conectados = d.get("conectados", conectados)
			presencia_cambiada.emit(conectados)
		"jugadas":
			_recibir(int(d.get("desde", 0)), d.get("lista", []), int(d.get("total", 0)))
		"error":
			var motivo: String = String(d.get("motivo", ""))
			if motivo in ["no_existe", "llena", "ficha_invalida", "codigo_ocupado", "otra_version"]:
				if motivo == "ficha_invalida" or motivo == "no_existe":
					RedGuardado.olvidar(config.prefijo, codigo)
				_dejar()
			fallo.emit(String(MOTIVOS.get(motivo, "Error del servidor: %s" % motivo)))


## Las jugadas de todos, por orden. Las que ya se tenían se saltan y, si faltara alguna en medio, se piden otra vez.
func _recibir(desde: int, lista: Array, total: int) -> void:
	if desde > recibidas:
		if not _poniendose_al_dia:
			_poniendose_al_dia = true
			cliente.enviar(_mensaje_volver())
		return
	var nuevas: Array = []
	for i in range(recibidas - desde, lista.size()):
		var e: Variant = lista[i]
		var bien: bool = e is Array and (e as Array).size() == 3 and e[2] is Dictionary
		nuevas.append([int(e[0]), int(e[1]), e[2]] if bien else [-1, 0, {}]) # también ocupa su puesto
		if bien and int(e[0]) == plaza:
			_sin_confirmar = _sin_confirmar.filter(func(m: Array) -> bool: return int(m[0]) > int(e[1]))
	recibidas += nuevas.size()
	if not nuevas.is_empty():
		jugadas_recibidas.emit(nuevas)
	if _poniendose_al_dia and recibidas >= total:
		_poniendose_al_dia = false
		for m: Array in _sin_confirmar:
			cliente.enviar({"t": "jugada", "id": m[0], "j": m[1]})
		al_dia.emit()


func _dejar() -> void:
	_activa = false
	if cliente != null:
		cliente.cerrar()


func _recordar(datos: Dictionary) -> void:
	if codigo == "" or ficha == "":
		return
	RedGuardado.recordar(config.prefijo, codigo, datos)
