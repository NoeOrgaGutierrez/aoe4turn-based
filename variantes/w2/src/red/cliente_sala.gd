class_name ClienteSala
extends Node
## Conexión WebSocket con el servidor de salas del multijugador (#230). Manda y recibe diccionarios como JSON.
## Lo que se envía antes de que la conexión esté abierta espera en una cola; al cerrarse, la cola se vacía (quien
## reconecta vuelve a mandar lo que haga falta).

signal abierta
signal cerrada
signal mensaje(d: Dictionary)

## La sala de una partida larga puede ocupar bastante (todas las órdenes de todos los turnos).
const BUFFER := 16 * 1024 * 1024

var _ws: WebSocketPeer = null
var _abierta: bool = false
var _cola: Array[String] = []


func conectar(url: String) -> bool:
	cerrar()
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = BUFFER
	_ws.outbound_buffer_size = 1024 * 1024
	_ws.max_queued_packets = 4096
	if _ws.connect_to_url(url) != OK:
		_ws = null
		return false
	return true


func enviar(d: Dictionary) -> void:
	var texto: String = JSON.stringify(d)
	if _ws != null and _abierta:
		_ws.send_text(texto)
	else:
		_cola.append(texto)


func esta_abierta() -> bool:
	return _ws != null and _abierta


## Cierra sin avisar (`cerrada` no sale).
func cerrar() -> void:
	if _ws != null:
		_ws.close()
	_ws = null
	_abierta = false
	_cola.clear()


func _process(_delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var st: int = _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _abierta:
			_abierta = true
			for t in _cola:
				_ws.send_text(t)
			_cola.clear()
			abierta.emit()
		while _ws != null and _ws.get_available_packet_count() > 0:
			var texto: String = _ws.get_packet().get_string_from_utf8()
			var json := JSON.new()
			if json.parse(texto) == OK and json.data is Dictionary:
				mensaje.emit(json.data)
	elif st == WebSocketPeer.STATE_CLOSED:
		_ws = null
		_abierta = false
		_cola.clear()
		cerrada.emit()
