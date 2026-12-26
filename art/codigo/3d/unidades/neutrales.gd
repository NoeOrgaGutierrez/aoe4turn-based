extends RefCounted
## Neutrales del mapa: saqueadores y lobos. No llevan civilización ni color de jugador.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const Figura := preload("res://art/codigo/3d/figura.gd")
const Lobo := preload("res://art/codigo/3d/lobo.gd")
const PIEL := Color(0.34, 0.25, 0.18)
const SAQUEADOR := {"torso": ["cuero", Color(0.27, 0.17, 0.11)], "sobre": ["malla", Color(0.34, 0.33, 0.33)], "falda": ["cuero", Color(0.40, 0.11, 0.08), 0.16],
	"orla": Color(0.52, 0.42, 0.28), "hombros": ["cuero", Color(0.44, 0.36, 0.28)], "capa": ["cuero", PIEL, 0.24], "pierna": ["tela", Color(0.30, 0.27, 0.22)],
	"cana": 0.7, "bota": Color(0.16, 0.11, 0.08), "cabeza": "piel_lobo", "casco": Color(0.30, 0.27, 0.25), "pelo": Color(0.22, 0.12, 0.06), "arma": "hacha_guerra"}


func hojas() -> Dictionary:
	var r := {}
	for tipo: String in ["raider", "wolf"]:
		for anim: String in Tropa.ANIMS:
			var h := {"cuadros": Tropa.ANIMS[anim][0], "fps": Tropa.ANIMS[anim][1], "bucle": Tropa.ANIMS[anim][2]}
			if anim in ["attack", "die"]:
				h.merge({"tamano": Vector2i(96, 80), "ancla": Vector2i(48, 60)})
			r["unit/%s_%s" % [tipo, anim]] = h
	return r


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	var anim := clave.get_slice("_", 1)
	if clave.begins_with("unit/wolf"):
		Lobo.new().construir(taller, anim, i, n)
	else:
		Figura.new().construir(taller, SAQUEADOR, anim, i, n)
