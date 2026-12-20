class_name BancoAvisos
extends RefCounted
## Avisos del juego: unidad lista, edificio terminado, nos atacan, avance de época, victoria y derrota. Recetas de
## `Sinte` (ver `BancoSonidos`): campanas (senos con caída lenta), metales (FM 1:1) y cuerdas (triángulos).

const NOMBRES: Array[StringName] = [Sonidos.AVISO_UNIDAD_LISTA, Sonidos.AVISO_EDIFICIO_LISTO, Sonidos.AVISO_ATAQUE,
	Sonidos.AVISO_EPOCA, Sonidos.AVISO_VICTORIA, Sonidos.AVISO_DERROTA, Sonidos.PASO_SUELO, Sonidos.PASO_CABALLO]


## Nota de campana: fundamental, parcial inarmónico y octava, con caída lenta.
static func _campana(b: PackedFloat32Array, t: float, hz: float, amp: float, caida: float = 5.0) -> void:
	Sinte.tono(b, t, 1.2, hz, hz, amp, Sinte.SENO, 0.001, caida)
	Sinte.tono(b, t, 0.8, hz * 2.0, hz * 2.0, amp * 0.35, Sinte.SENO, 0.001, caida * 1.6)
	Sinte.tono(b, t, 0.5, hz * 2.76, hz * 2.76, amp * 0.2, Sinte.SENO, 0.001, caida * 2.4)


## Nota de metal (trompeta/cuerno): FM 1:1 con vibrato suave, brillante al atacar.
static func _metal(b: PackedFloat32Array, t: float, dur: float, hz: float, amp: float, caida: float = 3.0) -> void:
	Sinte.tono(b, t, dur, hz, hz, amp, Sinte.SENO, 0.025, caida, 1.0, 2.2, 5.5, 0.004)
	Sinte.tono(b, t, dur, hz * 2.0, hz * 2.0, amp * 0.18, Sinte.SENO, 0.03, caida * 1.2)


static func generar(nombre: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b: PackedFloat32Array
	match nombre:
		Sonidos.AVISO_UNIDAD_LISTA:
			# Dos campanadas que suben (do-sol).
			b = Sinte.buffer(1.3)
			_campana(b, 0.0, 784.0, 0.5, 6.0)
			_campana(b, 0.16, 1175.0, 0.5, 5.0)
		Sonidos.AVISO_EDIFICIO_LISTO:
			# Martillazo final y tres campanadas ascendentes (do-mi-sol).
			b = Sinte.buffer(1.5)
			Sinte.ruido(b, rng, 0.0, 0.01, 0.5, Sinte.PASO_ALTO, 3000.0, 3000.0, 0.7, 0.001, 250.0)
			Sinte.tono(b, 0.0, 0.08, 170.0, 100.0, 0.6, Sinte.SENO, 0.001, 35.0)
			_campana(b, 0.14, 523.0, 0.45, 6.0)
			_campana(b, 0.28, 659.0, 0.45, 6.0)
			_campana(b, 0.42, 784.0, 0.55, 4.5)
		Sonidos.AVISO_ATAQUE:
			# Cuerno de alarma: dos notas graves que se repiten, tensas (intervalo de cuarta aumentada).
			b = Sinte.buffer(1.5)
			for i in 2:
				var t: float = 0.7 * float(i)
				_metal(b, t, 0.28, 196.0, 0.55, 2.0)
				_metal(b, t + 0.28, 0.35, 277.0, 0.6, 3.0)
				Sinte.ruido(b, rng, t, 0.04, 0.2, Sinte.PASO_BAJO, 800.0, 400.0, 0.7, 0.002, 40.0)
			Sinte.eco(b, 0.14, 0.3, 0.35)
		Sonidos.AVISO_EPOCA:
			# Fanfarria ascendente: do-mi-sol-do' con cuerdas de fondo y remate de campana.
			b = Sinte.buffer(3.2)
			_metal(b, 0.0, 0.3, 262.0, 0.5, 2.5)
			_metal(b, 0.3, 0.3, 330.0, 0.5, 2.5)
			_metal(b, 0.6, 0.3, 392.0, 0.5, 2.5)
			_metal(b, 0.9, 1.6, 523.0, 0.65, 1.0)
			for hz: float in [131.0, 196.0, 262.0, 330.0]:
				Sinte.tono(b, 0.9, 2.0, hz, hz, 0.12, Sinte.TRIANGULO, 0.2, 1.2, 0.0, 0.0, 5.0, 0.005)
			_campana(b, 0.9, 1046.0, 0.25, 2.5)
			Sinte.eco(b, 0.22, 0.4, 0.4)
		Sonidos.AVISO_VICTORIA:
			# Fanfarria triunfal: tresillo de trompetas y acorde mayor largo con campanas.
			b = Sinte.buffer(4.0)
			var notas: Array[float] = [392.0, 392.0, 392.0, 523.0, 659.0, 784.0]
			var t_notas: Array[float] = [0.0, 0.2, 0.4, 0.7, 1.15, 1.6]
			var dur: Array[float] = [0.18, 0.18, 0.25, 0.4, 0.4, 2.0]
			for i in notas.size():
				_metal(b, t_notas[i], dur[i], notas[i], 0.55, 2.0 if i < notas.size() - 1 else 0.9)
			for hz: float in [262.0, 330.0, 392.0, 523.0]:
				Sinte.tono(b, 1.6, 2.2, hz, hz, 0.12, Sinte.TRIANGULO, 0.1, 1.0, 0.0, 0.0, 5.0, 0.005)
			_campana(b, 1.6, 1568.0, 0.3, 2.0)
			_campana(b, 1.85, 2093.0, 0.2, 2.5)
			Sinte.eco(b, 0.25, 0.4, 0.45)
		Sonidos.AVISO_DERROTA:
			# Notas lentas que bajan en modo menor, con cuerda grave y una campana apagada.
			b = Sinte.buffer(3.6)
			var notas_d: Array[float] = [392.0, 349.0, 311.0, 262.0]
			var t_d: Array[float] = [0.0, 0.55, 1.1, 1.7]
			var dur_d: Array[float] = [0.55, 0.55, 0.6, 1.8]
			for i in notas_d.size():
				Sinte.tono(b, t_d[i], dur_d[i], notas_d[i], notas_d[i] * 0.99, 0.5, Sinte.SENO, 0.04,
					2.0 if i < notas_d.size() - 1 else 1.0, 1.0, 1.4, 5.0, 0.006)
				Sinte.tono(b, t_d[i], dur_d[i], notas_d[i] * 0.5, notas_d[i] * 0.5, 0.22, Sinte.TRIANGULO, 0.06, 1.5)
			_campana(b, 1.7, 131.0, 0.5, 1.8)
			Sinte.eco(b, 0.25, 0.4, 0.4)
		Sonidos.PASO_SUELO:
			# Pisada suave sobre tierra.
			b = Sinte.buffer(0.14)
			Sinte.ruido(b, rng, 0.0, 0.08, 0.6, Sinte.PASO_BAJO, 600.0, 250.0, 0.7, 0.004, 40.0)
			Sinte.tono(b, 0.0, 0.07, 100.0, 60.0, 0.4, Sinte.SENO, 0.003, 50.0)
		Sonidos.PASO_CABALLO:
			# Dos cascos seguidos.
			b = Sinte.buffer(0.2)
			Sinte.ruido(b, rng, 0.0, 0.04, 0.6, Sinte.PASO_BANDA, 1100.0, 700.0, 1.5, 0.001, 70.0)
			Sinte.tono(b, 0.0, 0.04, 200.0, 140.0, 0.5, Sinte.SENO, 0.001, 70.0)
			Sinte.ruido(b, rng, 0.07, 0.04, 0.5, Sinte.PASO_BANDA, 1000.0, 650.0, 1.5, 0.001, 70.0)
			Sinte.tono(b, 0.07, 0.04, 190.0, 130.0, 0.4, Sinte.SENO, 0.001, 70.0)
		_:
			return PackedFloat32Array()
	Sinte.cerrar(b)
	return b
