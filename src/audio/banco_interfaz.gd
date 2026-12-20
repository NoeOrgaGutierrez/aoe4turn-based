class_name BancoInterfaz
extends RefCounted
## Sonidos de la interfaz: clic, hover, error, abrir y cerrar un panel. Recetas de `Sinte` (ver `BancoSonidos`).

const NOMBRES: Array[StringName] = [Sonidos.UI_CLIC, Sonidos.UI_HOVER, Sonidos.UI_ERROR, Sonidos.UI_ABRIR,
	Sonidos.UI_CERRAR]


static func generar(nombre: StringName, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b: PackedFloat32Array
	match nombre:
		Sonidos.UI_CLIC:
			b = Sinte.buffer(0.09)
			Sinte.tono(b, 0.0, 0.045, 1500.0, 1000.0, 0.5, Sinte.SENO, 0.001, 70.0)
			Sinte.tono(b, 0.0, 0.03, 3000.0, 2000.0, 0.15, Sinte.TRIANGULO, 0.001, 120.0)
			Sinte.ruido(b, rng, 0.0, 0.012, 0.35, Sinte.PASO_ALTO, 3500.0, 3500.0, 0.7, 0.001, 200.0)
		Sonidos.UI_HOVER:
			b = Sinte.buffer(0.06)
			Sinte.tono(b, 0.0, 0.045, 2200.0, 2400.0, 0.25, Sinte.SENO, 0.004, 60.0)
		Sonidos.UI_ERROR:
			b = Sinte.buffer(0.3)
			Sinte.tono(b, 0.0, 0.13, 196.0, 185.0, 0.45, Sinte.TRIANGULO, 0.003, 9.0)
			Sinte.tono(b, 0.0, 0.13, 196.0, 185.0, 0.2, Sinte.CUADRADA, 0.003, 9.0)
			Sinte.tono(b, 0.12, 0.17, 147.0, 135.0, 0.45, Sinte.TRIANGULO, 0.003, 11.0)
			Sinte.tono(b, 0.12, 0.17, 147.0, 135.0, 0.2, Sinte.CUADRADA, 0.003, 11.0)
		Sonidos.UI_ABRIR:
			b = Sinte.buffer(0.22)
			Sinte.tono(b, 0.0, 0.1, 520.0, 700.0, 0.4, Sinte.TRIANGULO, 0.005, 18.0)
			Sinte.tono(b, 0.07, 0.14, 780.0, 1040.0, 0.4, Sinte.TRIANGULO, 0.005, 14.0)
			Sinte.ruido(b, rng, 0.0, 0.14, 0.08, Sinte.PASO_BANDA, 1500.0, 3000.0, 0.6, 0.03, 12.0)
		Sonidos.UI_CERRAR:
			b = Sinte.buffer(0.22)
			Sinte.tono(b, 0.0, 0.1, 1040.0, 780.0, 0.4, Sinte.TRIANGULO, 0.005, 18.0)
			Sinte.tono(b, 0.07, 0.14, 700.0, 520.0, 0.4, Sinte.TRIANGULO, 0.005, 14.0)
			Sinte.ruido(b, rng, 0.0, 0.14, 0.08, Sinte.PASO_BANDA, 3000.0, 1500.0, 0.6, 0.02, 14.0)
		_:
			return PackedFloat32Array()
	Sinte.cerrar(b)
	return b
