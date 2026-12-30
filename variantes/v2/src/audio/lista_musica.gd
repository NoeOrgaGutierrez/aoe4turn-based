class_name ListaMusica
extends RefCounted
## Lista de reproducción de la música de fondo (#229), sin nodos ni audio: decide qué pista toca y cuándo, y se encarga de
## que cada una esté sintetizada (`GeneradorMusica`) antes de hacer falta. El `AudioHub` la mueve en cada fotograma.
##
## Reglas: nunca repite la pista que acaba de sonar (ni, con tres o más, la anterior a ella); entre pista y pista deja un
## hueco de silencio de `hueco_min`..`hueco_max` s; mientras suena una ya sintetiza la siguiente, así el hueco no se
## alarga; se puede apagar (`fijar_activa(false)`) y volver a encender sin perder lo ya sintetizado.

## Si false no empieza ninguna pista (en la web, hasta el primer clic).
var activa: bool = true
## Compases por pista (0 = enteras). Solo lo baja el test.
var compases: int = 0
var hueco_min: float = 6.0
var hueco_max: float = 15.0
## Pista que suena o sonó la última (-1 = ninguna), la anterior a ella y la que toca a continuación.
var actual: int = -1
var anterior: int = -1
var siguiente: int = -1
var sonando: bool = false
var rng := RandomNumberGenerator.new()

var _listas: Dictionary = {}
var _generador: GeneradorMusica = null
var _espera: float = 0.0


func _init(semilla: int = 0) -> void:
	if semilla == 0:
		rng.randomize()
	else:
		rng.seed = semilla


## Stream ya sintetizado de la pista (null si aún no).
func stream(pista: int) -> AudioStreamWAV:
	return _listas.get(pista, null)


func esta_lista(pista: int) -> bool:
	return _listas.has(pista)


## Avanza `delta` s y trabaja hasta `presupuesto_us` en sintetizar lo necesario. Devuelve la pista que debe empezar
## a sonar ahora, o -1. `puede_sonar` es false mientras el audio no esté desbloqueado (web).
func actualizar(delta: float, presupuesto_us: int, puede_sonar: bool = true) -> int:
	if not activa:
		return -1
	if siguiente < 0:
		siguiente = rng.randi() % Musica.total()
	_sintetizar(presupuesto_us)
	if sonando or not puede_sonar:
		return -1
	if _espera > 0.0:
		_espera -= delta
		return -1
	if not _listas.has(siguiente):
		return -1
	anterior = actual
	actual = siguiente
	siguiente = Musica.elegir_siguiente(actual, anterior, rng)
	sonando = true
	return actual


## La pista que sonaba acabó: deja el hueco de silencio antes de la siguiente.
func al_terminar() -> void:
	sonando = false
	_espera = rng.randf_range(hueco_min, hueco_max)


func fijar_activa(valor: bool) -> void:
	if valor == activa:
		return
	activa = valor
	if valor:
		_espera = 1.0
	sonando = false


func _sintetizar(presupuesto_us: int) -> void:
	if _listas.has(siguiente):
		return
	if _generador == null or _generador.pista != siguiente:
		_generador = GeneradorMusica.new(siguiente, compases)
	if _generador.avanzar(presupuesto_us):
		_listas[siguiente] = _generador.stream
		_generador = null
