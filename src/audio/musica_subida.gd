class_name MusicaSubida
extends RefCounted
## Canciones que se suben a la rama `musica` del repositorio, en una carpeta por civilización. Un workflow de esa rama
## las publica junto al juego con su `lista.json`; no van dentro del juego, así que añadir una no obliga a exportarlo.
## Las toca el propio navegador (un `<audio>`): las va descargando mientras suenan y no se cortan si el juego se atasca.
## Fuera de la web no hay lista y el juego sigue con la música sintetizada (`ListaMusica`).

const BASE := "https://noeorgagutierrez.github.io/aoe4turn-based/musica/"
## Canciones del menú y de las civilizaciones que no tienen ninguna.
const GENERAL := "general"
## Si la lista tarda más (s), se empieza con la música sintetizada.
const ESPERA_LISTA := 6.0
const HUECO_MIN := 3.0
const HUECO_MAX := 8.0
## Lo que tarda en apagarse la que suena (s) cuando deja de tocar, por cambiar de civilización o de era.
const BAJADA := 1.3
## `era3`, `edad3` o `era 2-4` en el nombre del archivo: solo suena en esas eras.
const MARCA_ERA := "(?i)(?<![a-záéíóúñ])(?:era|edad)[ _-]*([1-6])(?:-([1-6]))?(?![0-9])"

## Reproductor del navegador. `estado`: "" (parado), "suena", "fin" o "fallo". Se calla con la pestaña oculta.
const JS := """(function () {
	if (window.musicaSubida) return;
	var a = new Audio(), m = { lista: '', estado: '', volumen: 0 };
	a.preload = 'auto';
	a.onended = function () { m.estado = 'fin'; };
	a.onerror = function () { if (m.estado === 'suena') m.estado = 'fallo'; };
	m.poner = function (url) {
		clearInterval(m.bajada); m.estado = 'suena'; a.src = url; a.volume = m.volumen;
		a.play().catch(function (e) { if (e.name !== 'AbortError') m.estado = 'fallo'; });
	};
	m.callar = function () {
		var t0 = Date.now(), v0 = a.volume;
		m.estado = '';
		clearInterval(m.bajada);
		m.bajada = setInterval(function () {
			var resto = 1 - (Date.now() - t0) / 1200;
			if (resto > 0) { a.volume = v0 * resto; return; }
			clearInterval(m.bajada); a.pause();
		}, 60);
	};
	m.fijarVolumen = function (v) { m.volumen = v; if (m.estado === 'suena') a.volume = v; };
	document.addEventListener('visibilitychange', function () {
		if (m.estado !== 'suena') return;
		if (document.hidden) a.pause(); else a.play().catch(function () {});
	});
	m.audio = a;
	window.musicaSubida = m;
	fetch('%slista.json', { cache: 'no-cache' }).then(function (r) { return r.ok ? r.text() : '{}'; })
		.catch(function () { return '{}'; }).then(function (t) { m.lista = t; });
})()"""

## Carpeta -> direcciones de sus canciones, relativas a `BASE`.
var canciones: Dictionary = {}
var civ: String = ""
var era: int = 1
## Canción que suena o sonó la última ("" = ninguna).
var actual: String = ""
var rng := RandomNumberGenerator.new()

var _marca := RegEx.create_from_string(MARCA_ERA)
var _js: JavaScriptObject = null
var _leida: bool = false
var _esperando: float = 0.0
var _sonando: bool = false
var _hueco: float = 0.0
var _volumen: float = -1.0


func _init() -> void:
	rng.randomize()


## Prepara el reproductor y pide la lista. Solo hace algo en la web.
func conectar() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(JS % BASE, true)
	_js = JavaScriptBridge.get_interface("musicaSubida")
	_esperando = ESPERA_LISTA


## Lee el contenido de `lista.json`; lo que no se entienda se ignora.
func leer_lista(texto: String) -> void:
	canciones.clear()
	var datos: Variant = JSON.parse_string(texto)
	if not datos is Dictionary:
		return
	for carpeta: Variant in datos:
		if datos[carpeta] is Array and not (datos[carpeta] as Array).is_empty():
			canciones[String(carpeta)] = (datos[carpeta] as Array).duplicate()


## Canciones que tocan ahora: las de la civilización o, si no tiene, las generales. De esas, las de la era en la que se
## está; si no hay, las que no llevan era; si tampoco, las de la era anterior más cercana (o la primera que haya).
func disponibles() -> Array:
	var todas: Array = canciones.get(civ, canciones.get(GENERAL, []))
	var de_era: Array = []
	var sin_era: Array = []
	var cercanas: Array = []
	var distancia: int = 1000
	for c: Variant in todas:
		var eras: Vector2i = eras_de(String(c))
		if eras == Vector2i.ZERO:
			sin_era.append(c)
		elif era >= eras.x and era <= eras.y:
			de_era.append(c)
		else:
			var d: int = era - eras.y if eras.y < era else 100 + eras.x - era
			if d < distancia:
				distancia = d
				cercanas = []
			if d == distancia:
				cercanas.append(c)
	if not de_era.is_empty():
		return de_era
	return sin_era if not sin_era.is_empty() else cercanas


## Primera y última era en las que suena, según el nombre del archivo; `Vector2i.ZERO` si no lo dice.
func eras_de(cancion: String) -> Vector2i:
	var m: RegExMatch = _marca.search(cancion.get_slice("?", 0).get_file().uri_decode())
	if m == null:
		return Vector2i.ZERO
	var desde: int = int(m.get_string(1))
	var hasta: int = int(m.get_string(2)) if m.get_string(2) != "" else desde
	return Vector2i(mini(desde, hasta), maxi(desde, hasta))


## Una al azar de las que tocan, sin repetir la que acaba de sonar si hay más de una. "" si no hay ninguna.
func elegir() -> String:
	var opciones: Array = disponibles().filter(func(c: Variant) -> bool: return String(c) != actual)
	if opciones.is_empty():
		opciones = disponibles()
	return String(opciones[rng.randi() % opciones.size()]) if not opciones.is_empty() else ""


## Mueve la reproducción. Devuelve true si la música es cosa suya (hay canciones, o la lista aún está llegando) y false
## si tiene que sonar la sintetizada.
func mover(delta: float, activa: bool, volumen: float) -> bool:
	if _js == null:
		return false
	if not _leida:
		_esperando -= delta
		if String(_js.lista) == "":
			return _esperando > 0.0
		leer_lista(String(_js.lista))
		_leida = true
	if disponibles().is_empty() or not activa:
		_callar()
		return not disponibles().is_empty()
	if not is_equal_approx(volumen, _volumen):
		_volumen = volumen
		_js.fijarVolumen(volumen)
	if _sonando:
		var estado: String = String(_js.estado)
		if not disponibles().has(actual):
			_callar() # ha cambiado la civilización o la era: sigue con las suyas
		elif estado == "fallo":
			_quitar(actual)
			_sonando = false
		elif estado == "fin":
			_sonando = false
			_hueco = rng.randf_range(HUECO_MIN, HUECO_MAX)
		return true
	_hueco -= delta
	if _hueco <= 0.0:
		actual = elegir()
		_sonando = true
		_js.poner(BASE + actual)
	return true


## Una canción que no se puede tocar (archivo roto, sin conexión) no se vuelve a intentar.
func _quitar(cancion: String) -> void:
	for carpeta: String in canciones.keys():
		(canciones[carpeta] as Array).erase(cancion)
		if (canciones[carpeta] as Array).is_empty():
			canciones.erase(carpeta)


func _callar() -> void:
	if _sonando:
		_hueco = BAJADA
		_sonando = false
		_js.callar()
