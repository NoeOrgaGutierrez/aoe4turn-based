extends RefCounted
## Vado (`terrain/ford`): agua poco profunda y turquesa por la que se pasa andando, con el fondo de grava y arena a la vista y
## piedras que sobresalen. Misma convención que `terrain/water`: 16 losas de 64×32 por máscara de tierra vecina (bit 1 =
## sureste, 2 = suroeste, 4 = noroeste, 8 = noreste) y orillas iguales a las del agua, y también 4 fases de oleaje suave:
##   fase 0 = `terrain/ford`, fase 1 = `terrain/ford_1`, fase 2 = `terrain/ford_2`, fase 3 = `terrain/ford_3`.
## Contra el agua y el agua profunda se funde con `terrain/fringe_ford` (ver agua.gd), que se dibuja sobre esas casillas.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")
const Agua := preload("res://art/codigo/terreno/agua.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/ford": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/ford_1": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/ford_2": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/ford_3": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const PIEDRA := {"o": Color8(52, 70, 80), "s": Color8(104, 116, 120), "m": Color8(150, 160, 158), "c": Color8(206, 210, 200),
	"w": Color8(220, 244, 232), "u": Color8(70, 104, 118)}
## Piedras grandes (que sobresalen) y guijarros; cada una con su sombra en el agua y su espuma.
const GRANDES: Array = [
	[".mcc.", "mccms", "msmoo", ".uoo.", "w..w."],
	[".mc.", "mcms", "ssoo", "uuu.", ".w.w"],
]
const GUIJARROS: Array = [["mc", "so"], ["cm", "os"]]


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, mascara: int) -> Losa:
	var fase: int = 0 if clave == "terrain/ford" else int(clave.trim_prefix("terrain/ford_"))
	var l := Losa.new()
	Agua.pintar(l, mascara, {"paleta": Agua.VADO, "fase": fase, "fondo": true, "ondas": 0.5, "espuma": 0.6})
	_piedras(l, mascara, 300, GRANDES, 5, 13.0)
	_piedras(l, mascara, 310, GUIJARROS, 9, 7.0)
	return l


## Reparte piedras por el agua, nunca cerca de la orilla (el borde de la losa tiene que seguir enlazando con la vecina).
func _piedras(l: Losa, mascara: int, semilla: int, formas: Array, n: int, sep: float) -> void:
	var puestas: Array[Vector2i] = []
	var k: int = 0
	while puestas.size() < n and k < 500:
		var p := Vector2i(int(Texturas.azar(k, 1, semilla) * Losa.ANCHO), int(Texturas.azar(k, 2, semilla) * Losa.ALTO))
		k += 1
		var g := Losa.coords(p.x, p.y)
		if not Losa.dentro(p.x, p.y) or Losa.al_borde(p.x, p.y) < 0.2 or Agua.distancia(g, mascara) < 0.34:
			continue
		var libre: bool = true
		for q: Vector2i in puestas:
			if Vector2(p - q).length() < sep:
				libre = false
		if not libre:
			continue
		var forma: Array = formas[int(Texturas.azar(k, 3, semilla) * formas.size())]
		if Suelo.sello_entero(l, p - Vector2i(2, 2), forma, PIEDRA):
			puestas.append(p)
