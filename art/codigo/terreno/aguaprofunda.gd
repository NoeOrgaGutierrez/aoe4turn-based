extends RefCounted
## Agua profunda (`terrain/deep_water`): igual que `terrain/water` (16 losas de 64×32 por máscara de orilla: bit 1 = tierra al
## sureste, 2 = suroeste, 4 = noroeste, 8 = noreste), pero más oscura y con oleaje animado. El oleaje son 4 fases del mismo
## dibujo, una hoja de 16 fotogramas por fase, y la fase 3 enlaza con la 0 (ciclo cerrado):
##   fase 0 = `terrain/deep_water`, fase 1 = `terrain/deep_water_1`, fase 2 = `terrain/deep_water_2`, fase 3 = `terrain/deep_water_3`.
## Las orillas (arena mojada y espuma) son las mismas que las del agua normal y se mueven con la fase.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Agua := preload("res://art/codigo/terreno/agua.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/deep_water": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/deep_water_1": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/deep_water_2": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/deep_water_3": {"fotogramas": 16, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, mascara: int) -> Losa:
	var fase: int = 0 if clave == "terrain/deep_water" else int(clave.trim_prefix("terrain/deep_water_"))
	var l := Losa.new()
	Agua.pintar(l, mascara, {"paleta": Agua.PROFUNDA, "fase": fase, "ondas": 1.0, "espuma": 1.0})
	return l
