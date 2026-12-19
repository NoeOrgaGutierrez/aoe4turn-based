class_name BancoCombate
extends RefCounted
## Sonidos de combate: golpes cuerpo a cuerpo, flechas y piedras, armas de pólvora, motores y disparos de blindados y
## aviones, muerte y derrumbe de edificios. Recetas de `Sinte` (ver `BancoSonidos`).

const NOMBRES: Array[StringName] = [Sonidos.COMBATE_ESPADA, Sonidos.COMBATE_GARROTE, Sonidos.COMBATE_LANZA,
	Sonidos.COMBATE_FLECHA, Sonidos.COMBATE_FLECHA_IMPACTO, Sonidos.COMBATE_HONDA, Sonidos.COMBATE_MOSQUETE,
	Sonidos.COMBATE_FUSIL, Sonidos.COMBATE_CANON, Sonidos.COMBATE_TANQUE_MOTOR, Sonidos.COMBATE_TANQUE_DISPARO,
	Sonidos.COMBATE_CAZA_MOTOR, Sonidos.COMBATE_CAZA_RAFAGA, Sonidos.COMBATE_MUERTE, Sonidos.COMBATE_EDIFICIO_CAE]


static func generar(nombre: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b: PackedFloat32Array
	match nombre:
		Sonidos.COMBATE_ESPADA:
			# Acero contra acero: raspado, golpe y un tintineo metálico inarmónico.
			b = Sinte.buffer(0.45)
			Sinte.ruido(b, rng, 0.0, 0.015, 0.8, Sinte.PASO_ALTO, 2500.0, 2500.0, 0.7, 0.001, 150.0)
			Sinte.ruido(b, rng, 0.0, 0.08, 0.35, Sinte.PASO_BANDA, 3200.0, 1800.0, 2.0, 0.001, 40.0)
			Sinte.tono(b, 0.0, 0.4, 1480.0, 1480.0, 0.3, Sinte.SENO, 0.0005, 9.0, 2.76, 1.6)
			Sinte.tono(b, 0.0, 0.3, 2330.0, 2330.0, 0.2, Sinte.SENO, 0.0005, 12.0)
			Sinte.tono(b, 0.0, 0.08, 160.0, 90.0, 0.45, Sinte.SENO, 0.001, 40.0)
		Sonidos.COMBATE_GARROTE:
			# Golpe sordo y grave contra el cuerpo, con un poco de madera.
			b = Sinte.buffer(0.3)
			Sinte.ruido(b, rng, 0.0, 0.08, 0.8, Sinte.PASO_BAJO, 700.0, 250.0, 0.7, 0.001, 35.0)
			Sinte.tono(b, 0.0, 0.14, 130.0, 55.0, 0.9, Sinte.SENO, 0.001, 22.0)
			Sinte.tono(b, 0.0, 0.07, 420.0, 300.0, 0.25, Sinte.SENO, 0.001, 60.0)
			Sinte.ruido(b, rng, 0.0, 0.015, 0.4, Sinte.PASO_ALTO, 2000.0, 2000.0, 0.7, 0.001, 200.0)
		Sonidos.COMBATE_LANZA:
			# Zumbido corto de la punta al cortar el aire y clavazo.
			b = Sinte.buffer(0.32)
			Sinte.ruido(b, rng, 0.0, 0.1, 0.4, Sinte.PASO_BANDA, 1200.0, 3200.0, 2.0, 0.05, 10.0)
			Sinte.ruido(b, rng, 0.1, 0.03, 0.8, Sinte.PASO_ALTO, 2200.0, 2200.0, 0.7, 0.001, 150.0)
			Sinte.tono(b, 0.1, 0.12, 170.0, 80.0, 0.8, Sinte.SENO, 0.001, 30.0)
			Sinte.ruido(b, rng, 0.1, 0.08, 0.35, Sinte.PASO_BANDA, 800.0, 500.0, 1.5, 0.001, 45.0)
		Sonidos.COMBATE_FLECHA:
			# Cuerda del arco, y la flecha silbando (el tono baja al alejarse).
			b = Sinte.buffer(0.5)
			Sinte.tono(b, 0.0, 0.12, 180.0, 150.0, 0.7, Sinte.TRIANGULO, 0.001, 35.0)
			Sinte.ruido(b, rng, 0.0, 0.015, 0.5, Sinte.PASO_ALTO, 3500.0, 3500.0, 0.7, 0.001, 200.0)
			Sinte.ruido(b, rng, 0.03, 0.4, 0.45, Sinte.PASO_BANDA, 3400.0, 1700.0, 4.0, 0.05, 5.0)
			Sinte.tono(b, 0.03, 0.4, 2500.0, 1400.0, 0.04, Sinte.SENO, 0.05, 5.0)
		Sonidos.COMBATE_FLECHA_IMPACTO:
			# Flecha que se clava: "tump" seco y la vara que vibra.
			b = Sinte.buffer(0.4)
			Sinte.tono(b, 0.0, 0.08, 150.0, 80.0, 0.8, Sinte.SENO, 0.001, 45.0)
			Sinte.ruido(b, rng, 0.0, 0.03, 0.6, Sinte.PASO_BANDA, 1500.0, 900.0, 1.2, 0.001, 100.0)
			Sinte.tono(b, 0.01, 0.3, 780.0, 760.0, 0.14, Sinte.TRIANGULO, 0.001, 11.0, 0.0, 0.0, 28.0, 0.02)
			Sinte.ruido(b, rng, 0.0, 0.008, 0.5, Sinte.PASO_ALTO, 3000.0, 3000.0, 0.7, 0.001, 300.0)
		Sonidos.COMBATE_HONDA:
			# Honda girando (zumbido que sube) y suelta la piedra.
			b = Sinte.buffer(0.4)
			Sinte.ruido(b, rng, 0.0, 0.22, 0.35, Sinte.PASO_BANDA, 500.0, 1700.0, 3.0, 0.1, 6.0)
			Sinte.tono(b, 0.0, 0.22, 180.0, 380.0, 0.15, Sinte.SENO, 0.1, 6.0)
			Sinte.ruido(b, rng, 0.22, 0.012, 0.6, Sinte.PASO_ALTO, 2500.0, 2500.0, 0.7, 0.001, 200.0)
			Sinte.ruido(b, rng, 0.23, 0.15, 0.35, Sinte.PASO_BANDA, 2800.0, 1200.0, 3.0, 0.001, 18.0)
		Sonidos.COMBATE_MOSQUETE:
			# Estampido seco de pólvora: chasquido, boom grave y eco lejano.
			b = Sinte.buffer(1.0)
			Sinte.ruido(b, rng, 0.0, 0.012, 1.0, Sinte.PASO_ALTO, 2000.0, 2000.0, 0.7, 0.0005, 250.0)
			Sinte.ruido(b, rng, 0.0, 0.3, 0.9, Sinte.PASO_BAJO, 2500.0, 300.0, 0.7, 0.0005, 13.0)
			Sinte.tono(b, 0.0, 0.25, 110.0, 40.0, 0.8, Sinte.SENO, 0.001, 14.0)
			Sinte.eco(b, 0.11, 0.35, 0.5)
			Sinte.saturar(b, 1.6)
		Sonidos.COMBATE_FUSIL:
			# Disparo más seco y agudo que el mosquete, ráfaga de dos tiros.
			b = Sinte.buffer(0.7)
			for i in 2:
				var t: float = 0.13 * float(i)
				Sinte.ruido(b, rng, t, 0.01, 0.9, Sinte.PASO_ALTO, 2500.0, 2500.0, 0.7, 0.0005, 300.0)
				Sinte.ruido(b, rng, t, 0.12, 0.8, Sinte.PASO_BAJO, 3500.0, 500.0, 0.7, 0.0005, 28.0)
				Sinte.tono(b, t, 0.1, 150.0, 60.0, 0.6, Sinte.SENO, 0.001, 30.0)
			Sinte.eco(b, 0.09, 0.3, 0.4)
			Sinte.saturar(b, 1.5)
		Sonidos.COMBATE_CANON:
			# Cañonazo: gran boom con barrido grave, estruendo que rueda y eco.
			b = Sinte.buffer(2.0)
			Sinte.ruido(b, rng, 0.0, 0.02, 1.0, Sinte.PASO_ALTO, 1500.0, 1500.0, 0.7, 0.0005, 150.0)
			Sinte.ruido(b, rng, 0.0, 0.9, 0.9, Sinte.PASO_BAJO, 1800.0, 120.0, 0.7, 0.0005, 5.0)
			Sinte.tono(b, 0.0, 0.7, 90.0, 28.0, 1.0, Sinte.SENO, 0.002, 5.0)
			Sinte.tono(b, 0.0, 0.5, 60.0, 30.0, 0.5, Sinte.SIERRA, 0.002, 7.0)
			Sinte.eco(b, 0.16, 0.45, 0.6)
			Sinte.saturar(b, 1.8)
		Sonidos.COMBATE_TANQUE_MOTOR:
			# Rumor de oruga y motor diésel: sierra grave con vibración, ruido bajo y traqueteo.
			b = Sinte.buffer(1.3)
			Sinte.tono(b, 0.0, 1.3, 48.0, 52.0, 0.5, Sinte.SIERRA, 0.15, 0.0, 0.0, 0.0, 14.0, 0.04)
			Sinte.tono(b, 0.0, 1.3, 96.0, 104.0, 0.25, Sinte.CUADRADA, 0.15, 0.0, 0.0, 0.0, 14.0, 0.04)
			Sinte.ruido(b, rng, 0.0, 1.3, 0.4, Sinte.PASO_BAJO, 280.0, 320.0, 0.8, 0.15, 0.0)
			for i in 10:
				Sinte.ruido(b, rng, 0.05 + 0.125 * float(i), 0.05, 0.3, Sinte.PASO_BANDA, 900.0, 600.0, 2.0, 0.002, 60.0)
			Sinte.saturar(b, 1.4)
		Sonidos.COMBATE_TANQUE_DISPARO:
			# Disparo de cañón de tanque: estampido seco y metálico con tañido de la vaina.
			b = Sinte.buffer(1.5)
			Sinte.ruido(b, rng, 0.0, 0.015, 1.0, Sinte.PASO_ALTO, 1800.0, 1800.0, 0.7, 0.0005, 200.0)
			Sinte.ruido(b, rng, 0.0, 0.5, 0.9, Sinte.PASO_BAJO, 2800.0, 200.0, 0.7, 0.0005, 8.0)
			Sinte.tono(b, 0.0, 0.4, 100.0, 35.0, 0.9, Sinte.SENO, 0.001, 8.0)
			Sinte.tono(b, 0.0, 0.8, 1120.0, 1100.0, 0.12, Sinte.SENO, 0.0005, 6.0, 2.4, 1.5)
			Sinte.eco(b, 0.13, 0.35, 0.5)
			Sinte.saturar(b, 1.7)
		Sonidos.COMBATE_CAZA_MOTOR:
			# Pasada de caza: turbina que sube y baja (efecto Doppler) con silbido.
			b = Sinte.buffer(1.8)
			Sinte.tono(b, 0.0, 1.8, 200.0, 600.0, 0.35, Sinte.SIERRA, 0.4, 0.0, 0.0, 0.0, 22.0, 0.02)
			Sinte.ruido(b, rng, 0.0, 1.8, 0.5, Sinte.PASO_BANDA, 500.0, 2400.0, 1.5, 0.5, 0.0)
			Sinte.ruido(b, rng, 0.0, 1.8, 0.2, Sinte.PASO_ALTO, 3500.0, 3500.0, 0.7, 0.5, 0.0)
			var d := Sinte.buffer(1.8)
			for i in d.size():
				var t: float = float(i) / float(Sinte.RATE)
				d[i] = b[i] * (sin(PI * t / 1.8) * 0.8 + 0.2)
			b = d
		Sonidos.COMBATE_CAZA_RAFAGA:
			# Ráfaga de ametralladora: muchos estampidos muy seguidos.
			b = Sinte.buffer(0.9)
			for i in 9:
				var t: float = 0.075 * float(i)
				var a: float = 0.9 - 0.04 * float(i)
				Sinte.ruido(b, rng, t, 0.012, a, Sinte.PASO_ALTO, 2200.0, 2200.0, 0.7, 0.0005, 250.0)
				Sinte.ruido(b, rng, t, 0.06, a * 0.7, Sinte.PASO_BAJO, 3500.0, 600.0, 0.7, 0.0005, 45.0)
				Sinte.tono(b, t, 0.05, 160.0, 80.0, a * 0.5, Sinte.SENO, 0.001, 50.0)
			Sinte.eco(b, 0.1, 0.25, 0.35)
			Sinte.saturar(b, 1.5)
		Sonidos.COMBATE_MUERTE:
			# Quejido que cae y golpe sordo contra el suelo.
			b = Sinte.buffer(0.6)
			Sinte.tono(b, 0.0, 0.4, 320.0, 140.0, 0.35, Sinte.TRIANGULO, 0.02, 4.0, 0.0, 0.0, 7.0, 0.03)
			Sinte.tono(b, 0.0, 0.4, 640.0, 280.0, 0.12, Sinte.SIERRA, 0.02, 5.0)
			Sinte.ruido(b, rng, 0.0, 0.3, 0.15, Sinte.PASO_BANDA, 1200.0, 600.0, 1.5, 0.03, 6.0)
			Sinte.ruido(b, rng, 0.33, 0.15, 0.7, Sinte.PASO_BAJO, 500.0, 200.0, 0.7, 0.003, 22.0)
			Sinte.tono(b, 0.33, 0.2, 90.0, 45.0, 0.8, Sinte.SENO, 0.002, 18.0)
		Sonidos.COMBATE_EDIFICIO_CAE:
			# Derrumbe: crujidos, golpe grave y lluvia de escombros.
			b = Sinte.buffer(2.4)
			Sinte.ruido(b, rng, 0.0, 0.5, 0.4, Sinte.PASO_BANDA, 300.0, 180.0, 5.0, 0.05, 2.0)
			Sinte.tono(b, 0.35, 1.2, 70.0, 32.0, 1.0, Sinte.SENO, 0.01, 3.0)
			Sinte.ruido(b, rng, 0.35, 1.4, 0.9, Sinte.PASO_BAJO, 1400.0, 150.0, 0.8, 0.02, 2.2)
			for i in 14:
				var t: float = 0.55 + rng.randf_range(0.0, 1.5)
				Sinte.ruido(b, rng, t, 0.04, rng.randf_range(0.15, 0.45), Sinte.PASO_BANDA,
					rng.randf_range(500.0, 1800.0), 400.0, 1.5, 0.001, 60.0)
			Sinte.saturar(b, 1.3)
		_:
			return PackedFloat32Array()
	Sinte.cerrar(b)
	return b
