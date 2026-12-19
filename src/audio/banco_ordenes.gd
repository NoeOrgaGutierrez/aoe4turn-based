class_name BancoOrdenes
extends RefCounted
## Respuesta a una orden: un tono o golpe corto, sin voz, distinto por tipo de unidad (aldeano, explorador, infantería,
## caballería, arquero, máquina de asedio y blindado). Recetas de `Sinte` (ver `BancoSonidos`).

const NOMBRES: Array[StringName] = [Sonidos.ORDEN_ALDEANO, Sonidos.ORDEN_EXPLORADOR, Sonidos.ORDEN_INFANTERIA,
	Sonidos.ORDEN_CABALLERIA, Sonidos.ORDEN_ARQUERO, Sonidos.ORDEN_MAQUINA, Sonidos.ORDEN_BLINDADO]


static func generar(nombre: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b: PackedFloat32Array
	match nombre:
		Sonidos.ORDEN_ALDEANO:
			# "hup-ah" amable: dos notas de triángulo que suben, con un soplo de aire.
			b = Sinte.buffer(0.34)
			Sinte.tono(b, 0.0, 0.12, 392.0, 410.0, 0.5, Sinte.TRIANGULO, 0.012, 9.0, 0.0, 0.0, 6.0, 0.012)
			Sinte.tono(b, 0.0, 0.12, 784.0, 820.0, 0.12, Sinte.SENO, 0.012, 12.0)
			Sinte.tono(b, 0.11, 0.2, 523.0, 510.0, 0.5, Sinte.TRIANGULO, 0.012, 7.0, 0.0, 0.0, 6.0, 0.012)
			Sinte.tono(b, 0.11, 0.2, 1046.0, 1020.0, 0.1, Sinte.SENO, 0.012, 10.0)
			Sinte.ruido(b, rng, 0.0, 0.12, 0.06, Sinte.PASO_BANDA, 1800.0, 1400.0, 1.0, 0.02, 12.0)
		Sonidos.ORDEN_EXPLORADOR:
			# Tres notas de cornetín que suben (sol, do, mi).
			b = Sinte.buffer(0.5)
			Sinte.tono(b, 0.0, 0.1, 392.0, 392.0, 0.5, Sinte.SENO, 0.008, 9.0, 1.0, 2.2)
			Sinte.tono(b, 0.09, 0.1, 523.0, 523.0, 0.5, Sinte.SENO, 0.008, 9.0, 1.0, 2.2)
			Sinte.tono(b, 0.18, 0.28, 659.0, 659.0, 0.55, Sinte.SENO, 0.008, 5.0, 1.0, 2.2, 5.5, 0.006)
		Sonidos.ORDEN_INFANTERIA:
			# Dos golpes sordos de escudo y una nota grave.
			b = Sinte.buffer(0.4)
			Sinte.tono(b, 0.0, 0.13, 125.0, 70.0, 0.8, Sinte.SENO, 0.002, 22.0)
			Sinte.ruido(b, rng, 0.0, 0.06, 0.3, Sinte.PASO_BAJO, 500.0, 300.0, 0.7, 0.002, 40.0)
			Sinte.tono(b, 0.14, 0.14, 120.0, 65.0, 0.7, Sinte.SENO, 0.002, 22.0)
			Sinte.tono(b, 0.14, 0.24, 147.0, 147.0, 0.3, Sinte.TRIANGULO, 0.02, 9.0)
			Sinte.tono(b, 0.14, 0.09, 1900.0, 1900.0, 0.12, Sinte.SENO, 0.001, 40.0, 2.76, 1.5)
		Sonidos.ORDEN_CABALLERIA:
			# Cascos al galope y un relincho corto.
			b = Sinte.buffer(0.55)
			for i in 4:
				var t: float = 0.09 * float(i)
				var a: float = 0.55 + 0.08 * float(i)
				Sinte.ruido(b, rng, t, 0.05, a, Sinte.PASO_BANDA, 1100.0, 700.0, 1.5, 0.001, 60.0)
				Sinte.tono(b, t, 0.05, 220.0, 150.0, a, Sinte.SENO, 0.001, 60.0)
			Sinte.tono(b, 0.3, 0.24, 700.0, 1100.0, 0.22, Sinte.TRIANGULO, 0.02, 6.0, 0.0, 0.0, 7.0, 0.03)
		Sonidos.ORDEN_ARQUERO:
			# Dos pulsaciones de cuerda (sol, re) como un laúd.
			b = Sinte.buffer(0.42)
			Sinte.tono(b, 0.0, 0.25, 392.0, 385.0, 0.55, Sinte.TRIANGULO, 0.001, 16.0, 2.0, 1.2)
			Sinte.ruido(b, rng, 0.0, 0.03, 0.25, Sinte.PASO_ALTO, 4000.0, 4000.0, 0.7, 0.001, 120.0)
			Sinte.tono(b, 0.1, 0.28, 587.0, 580.0, 0.5, Sinte.TRIANGULO, 0.001, 14.0, 2.0, 1.2)
		Sonidos.ORDEN_MAQUINA:
			# Crujido de madera y dos golpes de maza.
			b = Sinte.buffer(0.5)
			Sinte.ruido(b, rng, 0.0, 0.3, 0.35, Sinte.PASO_BANDA, 260.0, 200.0, 4.0, 0.02, 3.0)
			Sinte.ruido(b, rng, 0.05, 0.25, 0.2, Sinte.PASO_BANDA, 700.0, 500.0, 6.0, 0.05, 4.0)
			Sinte.tono(b, 0.0, 0.13, 90.0, 50.0, 0.7, Sinte.SENO, 0.002, 20.0)
			Sinte.tono(b, 0.18, 0.13, 80.0, 45.0, 0.6, Sinte.SENO, 0.002, 20.0)
		Sonidos.ORDEN_BLINDADO:
			# Acelerón de motor con un golpe de chapa.
			b = Sinte.buffer(0.45)
			Sinte.tono(b, 0.0, 0.38, 55.0, 85.0, 0.5, Sinte.SIERRA, 0.03, 5.0)
			Sinte.tono(b, 0.0, 0.38, 55.0, 85.0, 0.3, Sinte.SENO, 0.03, 5.0, 3.0, 2.0)
			Sinte.ruido(b, rng, 0.0, 0.38, 0.3, Sinte.PASO_BAJO, 200.0, 300.0, 0.7, 0.03, 5.0)
			Sinte.tono(b, 0.0, 0.12, 320.0, 300.0, 0.25, Sinte.SENO, 0.001, 30.0, 2.4, 3.0)
			Sinte.saturar(b, 1.5)
		_:
			return PackedFloat32Array()
	Sinte.cerrar(b)
	return b
