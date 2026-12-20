extends RefCounted
## Puerta de piedra con hoja de madera, herrajes y uniones en las ocho direcciones.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Fortificacion := preload("res://art/codigo/lib/fortificacion.gd")

const TAMANO := Vector2i(64, 96)
const ANCLA := Vector2i(32, 80)
const PATRON := (1 << 2) | (1 << 6)
const HOJAS := {
	"building/gate": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/gate_anim": {"fotogramas": 256, "fps": 1.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/gate": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 20)},
	"ui/portrait_gate": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 42)},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, indice: int) -> Lienzo:
	var l: Lienzo
	match clave:
		"building/gate":
			l = Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
			Fortificacion.dibujar(l, true, indice, PATRON)
		"building/gate_anim":
			l = Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
			Fortificacion.dibujar(l, true, 3, indice)
		"ui/gate":
			l = Lienzo.new(24, 24, Vector2(12, 20))
			l.escala = 0.24
			Fortificacion.dibujar(l, true, 3, PATRON)
		_:
			l = Lienzo.new(48, 48, Vector2(24, 42))
			l.escala = 0.46
			Fortificacion.dibujar(l, true, 3, PATRON)
	return l
