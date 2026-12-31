class_name GeneradorMusica
extends RefCounted
## Toca una pista de `Musica` y la convierte en un `AudioStreamWAV`, poco a poco (#229). El web no tiene hilos, así que en
## vez de bloquear el arranque con segundos de síntesis, `avanzar(presupuesto_us)` trabaja un rato (trozos de ~1 ms) y
## devuelve el control: el hub lo llama en cada fotograma con unos 3 ms hasta que termina.
##
## Fases: NOTAS (cada nota se suma a un buffer mono de `Sinte.RATE`), ECO (cola de reverberación), PICO (busca el máximo),
## CONVERTIR (escala a `PICO`, aplica fundido de entrada y salida y codifica a 16 bits) y LISTO (`stream` disponible).

enum Fase { NOTAS, ECO, PICO, CONVERTIR, LISTO }

const RATE := Sinte.RATE
const TABLA_N := 2048
## Muestras que se sintetizan por paso (≈1 ms de CPU): el presupuesto se comprueba entre pasos.
const TROZO := 2048
const BLOQUE := 16384
## Pico final: la música va por debajo de los efectos, que salen a 0,85.
const PICO := 0.45
const ENTRADA_S := 1.2
const SALIDA_S := 1.0
const ECO_RETARDO_S := 0.37
const ECO_REALIM := 0.42
const ECO_MEZCLA := 0.4

static var _tablas: Array[PackedFloat32Array] = []

var pista: int
var fase: Fase = Fase.NOTAS
## El resultado; null hasta que `fase == LISTO`.
var stream: AudioStreamWAV = null

var _notas: Array[Dictionary] = []
var _buf: PackedFloat32Array
var _salida: PackedFloat32Array
var _bytes: PackedByteArray
var _rng := RandomNumberGenerator.new()
var _i_nota: int = 0
var _hecho: int = 0
var _fase_osc: float = 0.0
var _fase_osc2: float = 0.0
var _env: float = 1.0
var _pos: int = 0
var _pico: float = 0.0


## `compases` > 0 toca solo ese número de compases (pruebas); 0 = la pista entera.
func _init(pista_: int, compases: int = 0) -> void:
	pista = pista_
	_rng.seed = int(Musica.PISTAS[pista].semilla) + 17
	_notas = Musica.compuesta(pista, compases)
	_buf = Sinte.buffer(Musica.duracion(pista, compases))
	_tabla(0)


func listo() -> bool:
	return fase == Fase.LISTO


## Lo hecho, de 0 a 1 (por notas, que es casi todo el trabajo).
func progreso() -> float:
	match fase:
		Fase.NOTAS:
			return 0.9 * float(_i_nota) / float(maxi(_notas.size(), 1))
		Fase.ECO:
			return 0.9 + 0.03 * float(_pos) / float(maxi(_buf.size(), 1))
		Fase.PICO:
			return 0.93 + 0.02 * float(_pos) / float(maxi(_buf.size(), 1))
		Fase.CONVERTIR:
			return 0.95 + 0.05 * float(_pos) / float(maxi(_buf.size(), 1))
	return 1.0


## Trabaja hasta `presupuesto_us` microsegundos (se pasa como mucho en un trozo). Devuelve true cuando ya está listo.
func avanzar(presupuesto_us: int) -> bool:
	var t0: int = Time.get_ticks_usec()
	while fase != Fase.LISTO:
		_paso()
		if Time.get_ticks_usec() - t0 >= presupuesto_us:
			break
	return fase == Fase.LISTO


## Tablas de onda de un ciclo: 0 pad (suave), 1 flauta (casi seno con un soplo de armónicos), 2 bajo y 3 arpa pulsada.
static func _tabla(i: int) -> PackedFloat32Array:
	if _tablas.is_empty():
		var armonicos: Array[Array] = [[1.0, 0.35, 0.15], [1.0, 0.22, 0.07], [1.0, 0.3], [1.0, 0.5, 0.2, 0.1]]
		for h: Array in armonicos:
			var t := PackedFloat32Array()
			t.resize(TABLA_N)
			var pico: float = 0.0
			for k in TABLA_N:
				var y: float = 0.0
				for j in h.size():
					y += float(h[j]) * sin(TAU * float(k * (j + 1)) / float(TABLA_N))
				t[k] = y
				pico = maxf(pico, absf(y))
			for k in TABLA_N:
				t[k] /= pico
			_tablas.append(t)
	return _tablas[i]


func _paso() -> void:
	match fase:
		Fase.NOTAS:
			_paso_notas()
		Fase.ECO:
			_paso_eco()
		Fase.PICO:
			_paso_pico()
		Fase.CONVERTIR:
			_paso_convertir()


func _paso_notas() -> void:
	if _i_nota >= _notas.size():
		fase = Fase.ECO
		_pos = 0
		_salida = PackedFloat32Array()
		_salida.resize(_buf.size())
		return
	var nt: Dictionary = _notas[_i_nota]
	var terminada: bool = true
	match String(nt.tipo):
		"largo":
			terminada = _trozo_largo(_buf, nt)
		"pluck":
			terminada = _trozo_pulsada(_buf, nt)
		"soplo":
			var hz: float = float(nt.hz)
			Sinte.ruido(_buf, _rng, float(nt.t), 0.14, float(nt.amp), Sinte.PASO_BANDA, hz * 2.0, hz * 2.0, 3.0, 0.03, 14.0)
		"tambor":
			Sinte.tono(_buf, float(nt.t), 0.28, 120.0, 52.0, float(nt.amp), Sinte.SENO, 0.003, 9.0)
			Sinte.ruido(_buf, _rng, float(nt.t), 0.04, float(nt.amp) * 0.3, Sinte.PASO_BAJO, 400.0, 200.0, 0.7, 0.002, 60.0)
		"sonajero":
			Sinte.ruido(_buf, _rng, float(nt.t), 0.05, float(nt.amp), Sinte.PASO_ALTO, 5000.0, 5000.0, 0.8, 0.004, 60.0)
	if terminada:
		_i_nota += 1
		_hecho = 0
		_fase_osc = 0.0
		_fase_osc2 = 0.0
		_env = 1.0


## Nota sostenida de tabla de onda: ataque y relajo lineales, desafinación opcional (coro) y vibrato que entra poco a
## poco. Escribe un trozo y dice si la nota ya está entera.
func _trozo_largo(buf: PackedFloat32Array, nt: Dictionary) -> bool:
	var n0: int = int(float(nt.t) * RATE)
	var n: int = mini(int(float(nt.d) * RATE), buf.size() - n0)
	if n <= 0:
		return true
	var tabla: PackedFloat32Array = _tabla(int(nt.tabla))
	var f: float = float(nt.hz) / RATE
	var det: float = float(nt.det)
	var na: float = maxf(float(nt.atk) * RATE, 1.0)
	var nr: float = maxf(float(nt.rel) * RATE, 1.0)
	var amp: float = float(nt.amp)
	var vib: float = float(nt.vib)
	var fase_a: float = _fase_osc
	var fase_b: float = _fase_osc2
	var fi: float = f
	var fin: int = mini(_hecho + TROZO, n)
	for i in range(_hecho, fin):
		if vib > 0.0 and (i & 127) == 0:
			fi = f * (1.0 + vib * minf(float(i) / 6000.0, 1.0) * sin(TAU * 5.2 * float(i) / RATE))
		var g: float = minf(float(i + 1) / na, 1.0) * minf(float(n - i) / nr, 1.0)
		fase_a += fi
		if fase_a >= 1.0:
			fase_a -= 1.0
		var y: float = tabla[int(fase_a * TABLA_N)]
		if det != 0.0:
			fase_b += fi * det
			if fase_b >= 1.0:
				fase_b -= 1.0
			y = (y + tabla[int(fase_b * TABLA_N)]) * 0.5
		buf[n0 + i] += amp * g * y
	_fase_osc = fase_a
	_fase_osc2 = fase_b
	_hecho = fin
	return fin >= n


## Nota pulsada (arpa): tabla con armónicos y caída exponencial.
func _trozo_pulsada(buf: PackedFloat32Array, nt: Dictionary) -> bool:
	var n0: int = int(float(nt.t) * RATE)
	var n: int = mini(int(1.1 * RATE), buf.size() - n0)
	if n <= 0:
		return true
	var tabla: PackedFloat32Array = _tabla(3)
	var f: float = float(nt.hz) / RATE
	var amp: float = float(nt.amp)
	var k: float = exp(-4.2 / RATE)
	var na: float = 0.004 * RATE
	var nr: float = 0.02 * RATE
	var fase_a: float = _fase_osc
	var env: float = _env if _hecho > 0 else 1.0
	var fin: int = mini(_hecho + TROZO, n)
	for i in range(_hecho, fin):
		fase_a += f
		if fase_a >= 1.0:
			fase_a -= 1.0
		buf[n0 + i] += amp * env * minf(float(i + 1) / na, 1.0) * minf(float(n - i) / nr, 1.0) * tabla[int(fase_a * TABLA_N)]
		env *= k
	_fase_osc = fase_a
	_env = env
	_hecho = fin
	return fin >= n


## Reverberación sencilla: un eco con realimentación que da cola y aire a los acordes.
func _paso_eco() -> void:
	var d: int = int(ECO_RETARDO_S * RATE)
	var fin: int = mini(_pos + BLOQUE, _buf.size())
	for i in range(_pos, fin):
		var e: float = ECO_REALIM * _salida[i - d] if i >= d else 0.0
		var x: float = _buf[i]
		_salida[i] = x + e
		_buf[i] = x + ECO_MEZCLA * e
	_pos = fin
	if _pos >= _buf.size():
		_salida = PackedFloat32Array()
		fase = Fase.PICO
		_pos = 0


func _paso_pico() -> void:
	var fin: int = mini(_pos + BLOQUE, _buf.size())
	var pico: float = _pico
	for i in range(_pos, fin):
		pico = maxf(pico, absf(_buf[i]))
	_pico = pico
	_pos = fin
	if _pos >= _buf.size():
		fase = Fase.CONVERTIR
		_pos = 0
		_bytes = PackedByteArray()
		_bytes.resize(_buf.size() * 2)


func _paso_convertir() -> void:
	var n: int = _buf.size()
	var escala: float = PICO / _pico if _pico > 0.000001 else 0.0
	var ni: float = ENTRADA_S * RATE
	var nf: float = SALIDA_S * RATE
	var fin: int = mini(_pos + BLOQUE, n)
	for i in range(_pos, fin):
		var g: float = minf(float(i) / ni, 1.0) * minf(float(n - 1 - i) / nf, 1.0)
		_bytes.encode_s16(i * 2, int(_buf[i] * escala * g * 32767.0))
	_pos = fin
	if _pos >= n:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = RATE
		w.stereo = false
		w.data = _bytes
		stream = w
		_buf = PackedFloat32Array()
		_bytes = PackedByteArray()
		_notas = []
		fase = Fase.LISTO
