extends RefCounted
## Tramo de muralla de piedra con aparejo, coronación almenada y uniones en las ocho direcciones.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Fortificacion := preload("res://art/codigo/lib/fortificacion.gd")

const TAMANO := Vector2i(64, 96)
const ANCLA := Vector2i(32, 80)
const PATRON := (1 << 2) | (1 << 6) # este y oeste: tramo aislado de una línea horizontal
const HOJAS := {
	"building/wall": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/wall_anim": {"fotogramas": 256, "fps": 1.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/wall": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 20)},
	"ui/portrait_wall": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 42)},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, indice: int) -> Lienzo:
	var l: Lienzo
	match clave:
		"building/wall":
			l = Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
			Fortificacion.dibujar(l, false, indice, PATRON)
		"building/wall_anim":
			l = Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
			Fortificacion.dibujar(l, false, 3, indice)
		"ui/wall":
			l = Lienzo.new(24, 24, Vector2(12, 20))
			l.escala = 0.24
			Fortificacion.dibujar(l, false, 3, PATRON)
		_:
			l = Lienzo.new(48, 48, Vector2(24, 42))
			l.escala = 0.46
			Fortificacion.dibujar(l, false, 3, PATRON)
	return l
