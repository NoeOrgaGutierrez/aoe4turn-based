class_name Musica
extends RefCounted
## Composición de la música de fondo (#229): tres pistas ambientales tranquilas, escritas como datos (tonalidad, escala,
## acordes) y convertidas por `compuesta()` en una lista de notas. `GeneradorMusica` las toca por trozos sin congelar el
## juego. Todo es determinista: la melodía sale de una semilla fija por pista.
##
## Cada pista es una tonalidad menor o modal y casi siempre pentatónica, con un pad suave de acordes, un bajo, una flauta
## que respira entre frases y, según la pista, arpa, tambor muy suave y sonajero. Sin disonancias ni cambios bruscos.

const TAB_PAD := 0
const TAB_FLAUTA := 1
const TAB_BAJO := 2

## Segundos de cola (eco y relajo del último acorde) que se añaden al final de la pista.
const COLA_S := 3.0

## Patrones de ritmo de un compás de la flauta, en tiempos (negativo = silencio).
const PATRONES: Array[Array] = [[4.0], [2.0, 2.0], [1.0, 1.0, 2.0], [2.0, 1.0, 1.0], [1.5, 0.5, 2.0], [1.0, 1.0, 1.0, 1.0],
	[-1.0, 1.0, 2.0], [2.0, -1.0, 1.0], [3.0, 1.0]]

const PISTAS: Array[Dictionary] = [
	{
		"nombre": "Amanecer en el valle", "semilla": 2291, "bpm": 66.0, "compases": 12,
		# La menor pentatónica (la do re mi sol) sobre Am - F - C - G.
		"melodia_base": 69, "escala": [0, 3, 5, 7, 10],
		"acordes": [[57, 60, 64], [53, 57, 60], [55, 60, 64], [55, 59, 62]], "bajos": [45, 41, 48, 43],
		"arpa": false, "tambor": false, "sonajero": false, "flauta": 0.9,
	},
	{
		"nombre": "Caravana", "semilla": 7714, "bpm": 76.0, "compases": 14,
		# Re dórico pentatónico (re fa sol la do) sobre Dm - C - Dm - G, con tambor y sonajero muy suaves.
		"melodia_base": 62, "escala": [0, 3, 5, 7, 10],
		"acordes": [[50, 57, 62], [52, 55, 60], [50, 57, 62], [50, 55, 59]], "bajos": [38, 36, 38, 43],
		"arpa": false, "tambor": true, "sonajero": true, "flauta": 0.8,
	},
	{
		"nombre": "Claro de luna", "semilla": 4083, "bpm": 56.0, "compases": 10,
		# Sol mayor pentatónico (sol la si re mi) sobre G - D - Em - C, con arpegios de arpa y flauta escasa.
		"melodia_base": 67, "escala": [0, 2, 4, 7, 9],
		"acordes": [[55, 59, 62], [57, 62, 66], [52, 59, 64], [55, 60, 64]], "bajos": [43, 38, 40, 36],
		"arpa": true, "tambor": false, "sonajero": false, "flauta": 0.45,
	},
]


static func total() -> int:
	return PISTAS.size()


static func nombre(pista: int) -> String:
	return String(PISTAS[pista].nombre)


## Segundos por tiempo de la pista.
static func tiempo_s(pista: int) -> float:
	return 60.0 / float(PISTAS[pista].bpm)


## Duración en segundos de la pista (con su cola) si se toca con `compases` compases (0 = todos los suyos).
static func duracion(pista: int, compases: int = 0) -> float:
	return float(_compases(pista, compases)) * 4.0 * tiempo_s(pista) + COLA_S


## Qué pista suena después de `actual`: nunca la misma ni, con más de dos pistas, la que sonó antes de ésa.
static func elegir_siguiente(actual: int, anterior: int, rng: RandomNumberGenerator) -> int:
	var opciones: Array[int] = []
	for i in total():
		if i != actual and (i != anterior or total() <= 2):
			opciones.append(i)
	if opciones.is_empty():
		return 0 if actual != 0 else maxi(total() - 1, 0)
	return opciones[rng.randi() % opciones.size()]


static func _compases(pista: int, compases: int) -> int:
	var propios: int = int(PISTAS[pista].compases)
	return propios if compases <= 0 else mini(compases, propios)


static func _hz(midi: float) -> float:
	return Sinte.midi_a_hz(midi)


## Lista de notas de la pista. Cada nota es un Diccionario con `tipo`:
##  - "largo": nota sostenida con tabla de onda (`t`, `d`, `hz`, `amp`, `tabla`, `atk`, `rel`, `det` = desafinación del
##    segundo oscilador o 0, `vib` = profundidad del vibrato);
##  - "pluck": nota pulsada de arpa (`t`, `hz`, `amp`); "soplo": respiración de la flauta (`t`, `hz`, `amp`);
##  - "tambor" y "sonajero" (`t`, `amp`).
static func compuesta(pista: int, compases: int = 0) -> Array[Dictionary]:
	var p: Dictionary = PISTAS[pista]
	var n_compases: int = _compases(pista, compases)
	var beat: float = tiempo_s(pista)
	var compas_s: float = 4.0 * beat
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.semilla)
	var notas: Array[Dictionary] = []
	var escala: Array = p.escala
	var acordes: Array = p.acordes
	var idx: int = 3
	for c in n_compases:
		var t0: float = float(c) * compas_s
		var acorde: Array = acordes[c % acordes.size()]
		# Pad: tres notas del acorde; la fundamental lleva dos osciladores ligeramente desafinados (coro). Cada acorde
		# entra y sale en 1,4 s, justo lo que se solapa con el siguiente, para que el volumen no "respire" en el cambio.
		for k in acorde.size():
			notas.append({"tipo": "largo", "t": t0, "d": compas_s + 1.4, "hz": _hz(int(acorde[k])), "amp": 0.09,
				"tabla": TAB_PAD, "atk": 1.4, "rel": 1.4, "det": 1.003 if k == 0 else 0.0, "vib": 0.0})
		# Bajo.
		notas.append({"tipo": "largo", "t": t0, "d": compas_s * 0.97, "hz": _hz(int(p.bajos[c % p.bajos.size()])),
			"amp": 0.2, "tabla": TAB_BAJO, "atk": 0.25, "rel": 0.9, "det": 0.0, "vib": 0.0})
		# Flauta: unos compases canta y otros descansa (más a menudo al final de cada frase de cuatro).
		var descanso: float = (0.55 if c % 4 == 3 else 0.3) + 1.0 - float(p.flauta)
		if c % 4 == 0 or rng.randf() >= descanso:
			var patron: Array = PATRONES[rng.randi() % PATRONES.size()]
			var pos: float = 0.0
			for d: float in patron:
				if d < 0.0:
					pos += -d
					continue
				idx = clampi(idx + [-2, -1, -1, 0, 1, 1, 2][rng.randi() % 7], 0, escala.size() * 2 - 1)
				var midi: int = int(p.melodia_base) + 12 * floori(float(idx) / float(escala.size())) \
					+ int(escala[idx % escala.size()])
				var t: float = t0 + pos * beat
				notas.append({"tipo": "soplo", "t": t, "hz": _hz(midi), "amp": 0.05})
				notas.append({"tipo": "largo", "t": t, "d": d * beat * 0.96 + 0.15, "hz": _hz(midi), "amp": 0.17,
					"tabla": TAB_FLAUTA, "atk": 0.09, "rel": 0.28, "det": 0.0, "vib": 0.005})
				pos += d
		# Arpa: ocho corcheas por compás subiendo y bajando por las notas del acorde.
		if p.arpa:
			var base: Array[int] = [acorde[0] + 12, acorde[1] + 12, acorde[2] + 12, acorde[0] + 24, acorde[2] + 12,
				acorde[1] + 12, acorde[0] + 12, acorde[1] + 12]
			for k in 8:
				if k % 2 == 1 and rng.randf() < 0.18:
					continue
				notas.append({"tipo": "pluck", "t": t0 + float(k) * beat * 0.5, "hz": _hz(base[k]), "amp": 0.11})
		# Percusión muy suave: tambor en los tiempos 1 y 3, sonajero en las corcheas.
		if p.tambor:
			notas.append({"tipo": "tambor", "t": t0, "amp": 0.2})
			notas.append({"tipo": "tambor", "t": t0 + 2.0 * beat, "amp": 0.14})
		if p.sonajero:
			for k in 8:
				notas.append({"tipo": "sonajero", "t": t0 + float(k) * beat * 0.5, "amp": 0.03 if k % 2 == 0 else 0.018})
	return notas
