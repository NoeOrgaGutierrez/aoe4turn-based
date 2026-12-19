class_name BancoTrabajo
extends RefCounted
## Sonidos del trabajo: talar (hachazo y caída del árbol), picar piedra y oro, recoger bayas, cultivar, martillear una
## obra y dejar la carga. Recetas de `Sinte` (ver `BancoSonidos`).

const NOMBRES: Array[StringName] = [Sonidos.TRABAJO_TALAR, Sonidos.TRABAJO_ARBOL_CAE, Sonidos.TRABAJO_PICAR_PIEDRA,
	Sonidos.TRABAJO_PICAR_ORO, Sonidos.TRABAJO_BAYAS, Sonidos.TRABAJO_CULTIVAR, Sonidos.TRABAJO_CONSTRUIR,
	Sonidos.TRABAJO_DEPOSITAR]


static func generar(nombre: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b: PackedFloat32Array
	match nombre:
		Sonidos.TRABAJO_TALAR:
			# Hachazo: golpe seco en la madera con su resonancia y un rebote suave.
			b = Sinte.buffer(0.26)
			Sinte.ruido(b, rng, 0.0, 0.05, 0.9, Sinte.PASO_BANDA, 650.0, 420.0, 1.3, 0.001, 55.0)
			Sinte.tono(b, 0.0, 0.09, 190.0, 95.0, 0.7, Sinte.SENO, 0.001, 35.0)
			Sinte.tono(b, 0.004, 0.07, 430.0, 430.0, 0.25, Sinte.SENO, 0.001, 45.0)
			Sinte.tono(b, 0.004, 0.06, 640.0, 640.0, 0.18, Sinte.SENO, 0.001, 55.0)
			Sinte.ruido(b, rng, 0.0, 0.012, 0.5, Sinte.PASO_ALTO, 2800.0, 2800.0, 0.7, 0.001, 200.0)
			Sinte.ruido(b, rng, 0.11, 0.03, 0.25, Sinte.PASO_BANDA, 500.0, 400.0, 1.2, 0.001, 80.0)
		Sonidos.TRABAJO_ARBOL_CAE:
			# Crujido largo del tronco, golpe contra el suelo y ramas.
			b = Sinte.buffer(1.7)
			Sinte.ruido(b, rng, 0.0, 0.75, 0.5, Sinte.PASO_BANDA, 240.0, 170.0, 6.0, 0.1, 1.0)
			Sinte.tono(b, 0.0, 0.75, 155.0, 115.0, 0.1, Sinte.SIERRA, 0.2, 1.0, 0.0, 0.0, 9.0, 0.05)
			Sinte.ruido(b, rng, 0.75, 0.85, 0.8, Sinte.PASO_BAJO, 900.0, 250.0, 0.8, 0.01, 3.5)
			Sinte.ruido(b, rng, 0.7, 0.7, 0.3, Sinte.PASO_BANDA, 2500.0, 1500.0, 0.8, 0.05, 4.0)
			Sinte.tono(b, 0.78, 0.6, 70.0, 35.0, 0.9, Sinte.SENO, 0.002, 6.0)
		Sonidos.TRABAJO_PICAR_PIEDRA:
			# Pico contra roca: chasquido agudo, tintineo corto y grava.
			b = Sinte.buffer(0.26)
			Sinte.ruido(b, rng, 0.0, 0.008, 0.9, Sinte.PASO_ALTO, 3500.0, 3500.0, 0.7, 0.001, 300.0)
			Sinte.tono(b, 0.0, 0.15, 1900.0, 1850.0, 0.35, Sinte.SENO, 0.0005, 28.0, 2.68, 1.8)
			Sinte.tono(b, 0.0, 0.1, 140.0, 80.0, 0.7, Sinte.SENO, 0.001, 40.0)
			Sinte.ruido(b, rng, 0.03, 0.1, 0.15, Sinte.PASO_BANDA, 2500.0, 1500.0, 1.0, 0.002, 30.0)
		Sonidos.TRABAJO_PICAR_ORO:
			# Como la piedra, con una campanilla metálica que se alarga.
			b = Sinte.buffer(0.6)
			Sinte.ruido(b, rng, 0.0, 0.008, 0.7, Sinte.PASO_ALTO, 3500.0, 3500.0, 0.7, 0.001, 300.0)
			Sinte.tono(b, 0.0, 0.1, 150.0, 90.0, 0.6, Sinte.SENO, 0.001, 40.0)
			Sinte.tono(b, 0.0, 0.55, 1760.0, 1760.0, 0.3, Sinte.SENO, 0.0005, 8.0)
			Sinte.tono(b, 0.0, 0.45, 2640.0, 2640.0, 0.2, Sinte.SENO, 0.0005, 10.0)
			Sinte.tono(b, 0.0, 0.4, 3560.0, 3560.0, 0.12, Sinte.SENO, 0.0005, 13.0)
			Sinte.tono(b, 0.0, 0.5, 1766.0, 1766.0, 0.2, Sinte.SENO, 0.0005, 9.0)
		Sonidos.TRABAJO_BAYAS:
			# Hojas que se apartan y un "pop" suave al arrancar el fruto.
			b = Sinte.buffer(0.38)
			Sinte.ruido(b, rng, 0.0, 0.07, 0.3, Sinte.PASO_BANDA, 3000.0, 2200.0, 1.2, 0.01, 25.0)
			Sinte.ruido(b, rng, 0.09, 0.08, 0.28, Sinte.PASO_BANDA, 2800.0, 2000.0, 1.2, 0.01, 22.0)
			Sinte.ruido(b, rng, 0.2, 0.1, 0.2, Sinte.PASO_BANDA, 2400.0, 1800.0, 1.2, 0.01, 20.0)
			Sinte.tono(b, 0.2, 0.04, 900.0, 700.0, 0.25, Sinte.SENO, 0.002, 80.0)
		Sonidos.TRABAJO_CULTIVAR:
			# Azadón en la tierra: golpe blando, tierra suelta y un segundo golpe más suave.
			b = Sinte.buffer(0.4)
			Sinte.ruido(b, rng, 0.0, 0.1, 0.7, Sinte.PASO_BAJO, 500.0, 250.0, 0.7, 0.005, 22.0)
			Sinte.tono(b, 0.0, 0.1, 110.0, 70.0, 0.5, Sinte.SENO, 0.003, 30.0)
			Sinte.ruido(b, rng, 0.02, 0.18, 0.25, Sinte.PASO_BANDA, 1900.0, 1200.0, 1.0, 0.005, 12.0)
			Sinte.ruido(b, rng, 0.18, 0.1, 0.3, Sinte.PASO_BAJO, 450.0, 220.0, 0.7, 0.005, 20.0)
		Sonidos.TRABAJO_CONSTRUIR:
			# Martillo sobre un clavo: dos golpes, el segundo más hondo.
			b = Sinte.buffer(0.4)
			for i in 2:
				var t: float = 0.17 * float(i)
				var a: float = 1.0 - 0.15 * float(i)
				Sinte.ruido(b, rng, t, 0.012, 0.7 * a, Sinte.PASO_ALTO, 3000.0, 3000.0, 0.7, 0.001, 250.0)
				Sinte.tono(b, t, 0.06, 880.0 - 120.0 * float(i), 860.0 - 120.0 * float(i), 0.4 * a,
					Sinte.SENO, 0.0005, 55.0, 2.1, 1.5)
				Sinte.tono(b, t, 0.1, 170.0, 100.0, 0.6 * a, Sinte.SENO, 0.001, 35.0)
				Sinte.ruido(b, rng, t, 0.05, 0.35 * a, Sinte.PASO_BANDA, 900.0, 600.0, 1.2, 0.001, 50.0)
		Sonidos.TRABAJO_DEPOSITAR:
			# Golpe blando de la carga al suelo y dos monedas.
			b = Sinte.buffer(0.4)
			Sinte.ruido(b, rng, 0.0, 0.12, 0.4, Sinte.PASO_BAJO, 400.0, 250.0, 0.7, 0.004, 18.0)
			Sinte.tono(b, 0.0, 0.1, 120.0, 80.0, 0.4, Sinte.SENO, 0.003, 25.0)
			Sinte.tono(b, 0.08, 0.26, 1568.0, 1568.0, 0.25, Sinte.SENO, 0.0005, 14.0, 1.5, 1.2)
			Sinte.tono(b, 0.13, 0.22, 2093.0, 2093.0, 0.2, Sinte.SENO, 0.0005, 16.0, 1.5, 1.0)
		_:
			return PackedFloat32Array()
	Sinte.cerrar(b)
	return b
