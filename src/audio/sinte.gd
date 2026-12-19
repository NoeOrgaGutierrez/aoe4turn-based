class_name Sinte
extends RefCounted
## Síntesis de sonido por código (#229): ondas, ruido filtrado, FM sencilla, envolventes y eco sobre buffers mono de
## `PackedFloat32Array` (-1..1) a `RATE` Hz. Todo es determinista: el ruido sale del `RandomNumberGenerator` que se
## le pasa (semilla fija por sonido), así que el mismo sonido es siempre idéntico. No toca nodos ni el estado del juego.

const RATE := 22050
const SENO := 0
const TRIANGULO := 1
const SIERRA := 2
const CUADRADA := 3

const PASO_BAJO := 0
const PASO_BANDA := 1
const PASO_ALTO := 2


## Buffer de silencio de `segundos`.
static func buffer(segundos: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(maxi(int(segundos * RATE), 1))
	return b


## Frecuencia en Hz de la nota MIDI `midi` (69 = La4 = 440 Hz).
static func midi_a_hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## Suma una nota. La frecuencia va de `f0` a `f1` (barrido exponencial); la envolvente sube en `ataque` y cae con
## `caida` (1/s; mayor = más seco; 0 = sostenida) y se cierra en 4 ms para no hacer "clic". Con `fm_indice` > 0 la fase
## se modula por un seno a `fm_ratio` × la frecuencia (timbre metálico o de metal); el índice sigue a la envolvente,
## así que suena más brillante al empezar. `vib_hz`/`vib_prof` añaden vibrato (profundidad en fracción de frecuencia).
static func tono(buf: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, amp: float,
		forma: int = SENO, ataque: float = 0.004, caida: float = 6.0, fm_ratio: float = 0.0,
		fm_indice: float = 0.0, vib_hz: float = 0.0, vib_prof: float = 0.0) -> void:
	var n0: int = int(t0 * RATE)
	var n: int = mini(int(dur * RATE), buf.size() - n0)
	if n <= 0 or n0 < 0:
		return
	var na: float = maxf(ataque * RATE, 1.0)
	var nr: float = maxf(minf(0.004 * RATE, float(n) * 0.5), 1.0)
	var k: float = exp(-caida / RATE)
	var ratio: float = pow(f1 / f0, 1.0 / float(n)) if f1 != f0 else 1.0
	var f: float = f0 / RATE
	var fase: float = 0.0
	var fase_mod: float = 0.0
	var fase_vib: float = 0.0
	var env: float = 1.0
	var usa_fm: bool = fm_indice > 0.0
	var usa_vib: bool = vib_hz > 0.0 and vib_prof > 0.0
	var dvib: float = vib_hz / RATE
	for i in n:
		var g: float = env * minf(float(i + 1) / na, 1.0) * minf(float(n - i) / nr, 1.0)
		var fi: float = f
		if usa_vib:
			fi = f * (1.0 + vib_prof * sin(TAU * fase_vib))
			fase_vib += dvib
		fase += fi
		fase -= floorf(fase)
		var y: float
		if usa_fm:
			fase_mod += fi * fm_ratio
			fase_mod -= floorf(fase_mod)
			y = sin(TAU * fase + fm_indice * env * sin(TAU * fase_mod))
		elif forma == SENO:
			y = sin(TAU * fase)
		elif forma == TRIANGULO:
			y = 1.0 - 4.0 * absf(fase - 0.5)
		elif forma == SIERRA:
			y = 2.0 * fase - 1.0
		else:
			y = 1.0 if fase < 0.5 else -1.0
		buf[n0 + i] += amp * g * y
		env *= k
		f *= ratio


## Suma ruido blanco filtrado (filtro de variable de estado): `paso` = PASO_BAJO/BANDA/ALTO con corte de `fc0` a `fc1`
## (Hz, barrido exponencial) y resonancia `q`. Envolvente como en `tono`.
static func ruido(buf: PackedFloat32Array, rng: RandomNumberGenerator, t0: float, dur: float, amp: float,
		paso: int = PASO_BANDA, fc0: float = 1000.0, fc1: float = 1000.0, q: float = 0.8, ataque: float = 0.003,
		caida: float = 20.0) -> void:
	var n0: int = int(t0 * RATE)
	var n: int = mini(int(dur * RATE), buf.size() - n0)
	if n <= 0 or n0 < 0:
		return
	var na: float = maxf(ataque * RATE, 1.0)
	var nr: float = maxf(minf(0.004 * RATE, float(n) * 0.5), 1.0)
	var k: float = exp(-caida / RATE)
	var ratio: float = pow(fc1 / fc0, 1.0 / float(n)) if fc1 != fc0 else 1.0
	var f: float = 2.0 * sin(PI * minf(fc0, RATE / 6.0) / RATE)
	var amort: float = 1.0 / maxf(q, 0.05)
	var low: float = 0.0
	var band: float = 0.0
	var env: float = 1.0
	for i in n:
		var x: float = rng.randf() * 2.0 - 1.0
		var high: float = x - low - amort * band
		band += f * high
		low += f * band
		var y: float = low if paso == PASO_BAJO else (band if paso == PASO_BANDA else high)
		var g: float = env * minf(float(i + 1) / na, 1.0) * minf(float(n - i) / nr, 1.0)
		buf[n0 + i] += amp * g * y
		env *= k
		f = minf(f * ratio, 1.2)


## Suma `origen` en `buf` desde `t0` con ganancia `ganancia`.
static func mezclar(buf: PackedFloat32Array, origen: PackedFloat32Array, t0: float, ganancia: float = 1.0) -> void:
	var n0: int = int(t0 * RATE)
	var n: int = mini(origen.size(), buf.size() - n0)
	for i in n:
		buf[n0 + i] += origen[i] * ganancia


## Eco con realimentación (`retardo` s, `realim` 0..1; `mezcla` = cuánto se oye): da cola a golpes y disparos. El buffer
## debe tener sitio de sobra al final para que la cola no se corte.
static func eco(buf: PackedFloat32Array, retardo: float, realim: float, mezcla: float) -> void:
	var d: int = maxi(int(retardo * RATE), 1)
	var salida := PackedFloat32Array()
	salida.resize(buf.size())
	for i in buf.size():
		var e: float = realim * salida[i - d] if i >= d else 0.0
		var x: float = buf[i]
		salida[i] = x + e
		buf[i] = x + mezcla * e


## Satura suavemente (tanh): da cuerpo y "mordiente" sin pasar de 1.
static func saturar(buf: PackedFloat32Array, empuje: float) -> void:
	var norm: float = 1.0 / tanh(empuje)
	for i in buf.size():
		buf[i] = tanh(buf[i] * empuje) * norm


## Cierra el sonido: quita el desnivel de continua, entra en 1 ms y sale en `ms` y lo deja con el pico en `nivel`
## (0..1), de modo que todos los sonidos salen al mismo nivel y la mezcla se decide en `Sonidos.DATOS`.
static func cerrar(buf: PackedFloat32Array, nivel: float = 0.85, ms: float = 4.0) -> void:
	var n: int = buf.size()
	var media: float = 0.0
	for i in n:
		media += buf[i]
	media /= float(maxi(n, 1))
	var ni: int = maxi(mini(int(0.001 * RATE), n / 2), 1)
	var nf: int = maxi(mini(int(ms * 0.001 * RATE), n / 2), 1)
	var pico: float = 0.0
	for i in n:
		var g: float = 1.0
		if i < ni:
			g = float(i) / float(ni)
		elif i >= n - nf:
			g = float(n - 1 - i) / float(nf)
		buf[i] = (buf[i] - media) * g
		pico = maxf(pico, absf(buf[i]))
	var escala: float = nivel / pico if pico > 0.000001 else 0.0
	for i in n:
		buf[i] *= escala


## Quita el silencio del final (muestras por debajo de `umbral`), dejando `margen` s, para que el sonido dure lo que suena.
static func recortar_final(buf: PackedFloat32Array, umbral: float = 0.003, margen: float = 0.03) -> PackedFloat32Array:
	var fin: int = buf.size()
	while fin > 1 and absf(buf[fin - 1]) < umbral:
		fin -= 1
	return buf.slice(0, mini(fin + int(margen * RATE), buf.size()))


## Mide un buffer: duración (s), pico, RMS, nº de muestras recortadas (≥0,999) y desnivel de continua.
static func analizar(buf: PackedFloat32Array) -> Dictionary:
	var n: int = buf.size()
	var pico: float = 0.0
	var suma2: float = 0.0
	var suma: float = 0.0
	var recortadas: int = 0
	for i in n:
		var a: float = absf(buf[i])
		pico = maxf(pico, a)
		suma2 += buf[i] * buf[i]
		suma += buf[i]
		if a >= 0.999:
			recortadas += 1
	return {"duracion": float(n) / RATE, "pico": pico, "rms": sqrt(suma2 / float(maxi(n, 1))),
		"recortadas": recortadas, "continua": suma / float(maxi(n, 1))}


## Convierte a `AudioStreamWAV` mono de 16 bits.
static func a_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w
