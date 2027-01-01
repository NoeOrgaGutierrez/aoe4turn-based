extends RefCounted
## Unidades inglesas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const EQ := Color(0.60, 0.60, 0.60)
const PIEDRA := Piezas.PIEDRA[0] # `metal` de las armas de la edad de piedra
const PIELES := Color(0.42, 0.28, 0.17)
const CREMA := Color(0.82, 0.76, 0.62)
const CAQUI := Color(0.55, 0.45, 0.28)
const OLIVA := Color(0.26, 0.29, 0.18)
const GRIS := Color(0.33, 0.33, 0.35)
const NEGRO := Color(0.09, 0.09, 0.10)
const TRANS := Color(0, 0, 0, 0)

## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, {"torso": ["cuero", PIELES], "sobre": ["cuero", PIELES * 1.2], "falda": ["cuero", PIELES, 0.13], "orla": TRANS, "brazo": ["piel", Color(0.70, 0.44, 0.29)], "pierna": ["piel", Color(0.70, 0.44, 0.29)], "cana": 0.6, "bota": PIELES * 0.8, "cabeza": "melena", "metal": PIEDRA, "capa": ["equipo", EQ, 0.20]}, {}],
	["villager", 2, {"torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.13], "orla": Color(0.72, 0.56, 0.24), "brazo": ["equipo", EQ * 0.9], "pierna": ["tela", Color(0.42, 0.33, 0.20)], "cana": 0.0, "cabeza": "melena", "pelo": Color(0.45, 0.24, 0.09), "metal": F.BRONCE}, {}],
	["villager", 3, {"torso": ["tela", F.LANA], "sobre": ["equipo", EQ], "falda": ["equipo", EQ, 0.15], "brazo": ["tela", F.LANA], "pierna": ["tela", Color(0.36, 0.30, 0.22)], "cana": 0.35, "cabeza": "capucha", "casco": Color(0.42, 0.27, 0.15), "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", CREMA], "sobre": ["equipo", EQ], "falda": ["tela", Color(0.40, 0.26, 0.15), 0.07], "brazo": ["tela", CREMA], "pierna": ["tela", CREMA * 0.8], "cana": 0.30, "cabeza": "boina", "casco": Color(0.17, 0.12, 0.10), "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["tela", CREMA], "sobre": ["equipo", EQ], "brazo": ["tela", CREMA], "remangado": true, "pierna": ["tela", Color(0.30, 0.26, 0.22)], "cana": 0.45, "bota": NEGRO, "cabeza": "gorra", "casco": Color(0.34, 0.28, 0.21), "metal": F.ACERO, "botones": true}, {}],
	["villager", 6, {"torso": ["tela", Color(0.24, 0.30, 0.40)], "sobre": ["equipo", EQ * 1.15], "brazo": ["tela", Color(0.24, 0.30, 0.40)], "pierna": ["tela", Color(0.16, 0.20, 0.30)], "cana": 0.35, "bota": Color(0.42, 0.28, 0.13), "cabeza": "obrero", "casco": Color(0.90, 0.66, 0.08), "barba": false, "correas": Color(0.92, 0.92, 0.70), "guante": Color(0.50, 0.40, 0.24), "metal": F.ACERO}, {}],
	["scout", 1, {"torso": ["cuero", PIELES], "falda": ["cuero", PIELES, 0.11], "brazo": ["piel", Color(0.70, 0.44, 0.29)], "pierna": ["piel", Color(0.70, 0.44, 0.29)], "cana": 0.7, "bota": PIELES, "cabeza": "piel_lobo", "casco": Color(0.40, 0.36, 0.32), "capa": ["equipo", EQ, 0.30], "arma": "lanza", "ataque": "estocada", "metal": PIEDRA}, {}],
	["scout", 2, {"torso": ["tela", Color(0.52, 0.40, 0.22)], "falda": ["tela", Color(0.52, 0.40, 0.22), 0.10], "capa": ["equipo", EQ, 0.30], "brazo": ["tela", Color(0.52, 0.40, 0.22)], "cabeza": "melena", "pelo": Color(0.45, 0.24, 0.09), "arma": "lanza", "ataque": "estocada", "metal": F.BRONCE}, {"pelo": Color(0.42, 0.27, 0.15), "barda": ""}],
	["scout", 3, {"torso": ["cuero", Color(0.36, 0.22, 0.12)], "falda": ["tela", F.LANA, 0.12], "capa": ["equipo", EQ, 0.34], "cabeza": "capucha", "casco": Color(0.24, 0.32, 0.16), "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.36, 0.20, 0.10), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.07], "brazo": ["equipo", EQ], "pierna": ["tela", CREMA], "cana": 0.9, "bota": NEGRO, "correas": Color(0.88, 0.86, 0.80), "cabeza": "salacot", "casco": CREMA, "botones": true, "arma": "sable"}, {"pelo": Color(0.22, 0.12, 0.07), "barda": "manta"}],

	["clubman", 1, {"torso": ["cuero", PIELES], "falda": ["cuero", PIELES, 0.12], "brazo": ["piel", Color(0.70, 0.44, 0.29)], "pierna": ["piel", Color(0.70, 0.44, 0.29)], "cana": 0.55, "bota": PIELES * 0.8, "cabeza": "melena", "hombros": ["cuero", PIELES * 1.3], "capa": ["equipo", EQ, 0.16], "arma": "garrote"}, {}],
	["slinger", 1, {"torso": ["cuero", PIELES * 1.3], "falda": ["cuero", PIELES * 1.3, 0.11], "brazo": ["piel", Color(0.70, 0.44, 0.29)], "pierna": ["piel", Color(0.70, 0.44, 0.29)], "cana": 0.4, "bota": PIELES * 0.8, "cabeza": "pelo", "correas": TRANS, "sobre": ["equipo", EQ], "arma": "honda", "ataque": "honda"}, {}],

	["spearman", 2, {"torso": ["tela", Color(0.52, 0.40, 0.22)], "sobre": ["cuero", Color(0.36, 0.22, 0.12)], "falda": ["equipo", EQ, 0.13], "brazo": ["piel", Color(0.72, 0.47, 0.32)], "pierna": ["tela", Color(0.46, 0.36, 0.20)], "cana": 0.0, "cabeza": "celta", "casco": F.BRONCE, "pelo": Color(0.45, 0.24, 0.09), "arma": "lanza", "escudo": "redondo", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {}],
	["spearman", 3, {"torso": ["malla", F.MALLA], "falda": ["malla", F.MALLA, 0.18], "brazo": ["malla", F.MALLA], "hombros": ["equipo", EQ], "pierna": ["tela", Color(0.42, 0.30, 0.18)], "cana": 0.4, "cabeza": "normando", "arma": "lanza", "escudo": "cometa", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", EQ, 0.09], "brazo": ["equipo", EQ], "pierna": ["tela", CREMA], "cana": 0.3, "bota": NEGRO, "cabeza": "morrion", "hombros": ["acero", F.ACERO], "arma": "alabarda", "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", Color(0.40, 0.44, 0.22)], "falda": ["equipo", EQ, 0.12], "brazo": ["tela", Color(0.40, 0.44, 0.22)], "pierna": ["tela", Color(0.42, 0.33, 0.20)], "cana": 0.0, "cabeza": "melena", "pelo": Color(0.45, 0.24, 0.09), "arma": "arco", "ataque": "arco", "metal": F.BRONCE}, {}],
	["archer", 3, {"torso": ["tela", F.LANA], "sobre": ["equipo", EQ], "falda": ["equipo", EQ, 0.12], "brazo": ["tela", F.LANA], "pierna": ["tela", Color(0.36, 0.30, 0.22)], "cana": 0.45, "cabeza": "capucha", "casco": Color(0.42, 0.27, 0.15), "arma": "arco", "ataque": "arco"}, {}],
	["longbowman", 3, {"torso": ["tela", CREMA], "sobre": ["equipo", EQ], "falda": ["equipo", EQ, 0.13], "brazo": ["tela", Color(0.26, 0.36, 0.16)], "pierna": ["tela", Color(0.26, 0.36, 0.16)], "cana": 0.5, "cabeza": "capacete", "arma": "arco_largo", "ataque": "arco"}, {}],
	["longbowman", 4, {"torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.09], "brazo": ["tela", CREMA], "pierna": ["tela", CREMA], "cana": 0.35, "bota": NEGRO, "cabeza": "boina", "casco": NEGRO, "pluma": CREMA, "arma": "arco_largo", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["tela", F.LANA], "sobre": ["equipo", EQ], "falda": ["equipo", EQ, 0.12], "brazo": ["malla", F.MALLA], "pierna": ["tela", Color(0.40, 0.18, 0.12)], "cana": 0.45, "cabeza": "capacete", "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["equipo", EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", EQ, 0.08], "brazo": ["equipo", EQ], "pierna": ["tela", CREMA], "cana": 0.3, "bota": NEGRO, "cabeza": "morrion", "arma": "ballesta", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", EQ], "falda": ["equipo", EQ, 0.16], "orla": CREMA, "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.6, "hombros": ["acero", F.ACERO], "cabeza": "capacete", "arma": "espada", "escudo": "heraldico"}, {}],
	["swordsman", 4, {"torso": ["acero", F.ACERO], "sobre": ["acero", F.ACERO], "falda": ["equipo", EQ, 0.10], "brazo": ["acero", F.ACERO], "pierna": ["acero", F.ACERO], "cana": 0.0, "bota": F.ACERO, "guante": F.ACERO, "hombros": ["acero", F.ACERO * 1.1], "cabeza": "celada", "pluma": EQ, "arma": "espada", "escudo": "rodela"}, {}],

	["horseman", 2, {"torso": ["tela", Color(0.52, 0.40, 0.22)], "sobre": ["cuero", Color(0.36, 0.22, 0.12)], "falda": ["equipo", EQ, 0.10], "capa": ["equipo", EQ, 0.24], "brazo": ["piel", Color(0.72, 0.47, 0.32)], "pierna": ["tela", Color(0.46, 0.36, 0.20)], "cana": 0.0, "cabeza": "celta", "casco": F.BRONCE, "arma": "lanza", "escudo": "redondo", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {"pelo": Color(0.46, 0.30, 0.17), "barda": ""}],
	["horseman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", EQ], "falda": ["malla", F.MALLA, 0.13], "brazo": ["malla", F.MALLA], "pierna": ["tela", Color(0.40, 0.18, 0.12)], "cana": 0.8, "cabeza": "normando", "arma": "lanza", "escudo": "cometa", "ataque": "estocada"}, {"pelo": Color(0.32, 0.17, 0.09), "barda": "manta"}],
	["horseman", 4, {"torso": ["cuero", Color(0.62, 0.46, 0.26)], "sobre": ["acero", F.ACERO], "falda": ["cuero", Color(0.62, 0.46, 0.26), 0.12], "brazo": ["cuero", Color(0.62, 0.46, 0.26)], "pierna": ["equipo", EQ], "cana": 0.95, "bota": Color(0.17, 0.10, 0.06), "cabeza": "capacete", "pluma": EQ, "arma": "espada"}, {"pelo": Color(0.18, 0.10, 0.06), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.06], "brazo": ["equipo", EQ], "pierna": ["tela", GRIS], "cana": 0.9, "bota": NEGRO, "correas": Color(0.90, 0.88, 0.82), "cabeza": "chaco", "casco": NEGRO, "botones": true, "arma": "sable"}, {"pelo": Color(0.30, 0.16, 0.08), "barda": "manta"}],
	["knight", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", EQ], "falda": ["equipo", EQ, 0.16], "orla": Color(0.72, 0.56, 0.22), "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.0, "guante": F.ACERO, "hombros": ["acero", F.ACERO], "cabeza": "yelmo", "arma": "lanza_caballeria", "pendon": true, "escudo": "heraldico", "ataque": "estocada"}, {"pelo": Color(0.20, 0.12, 0.08), "barda": "gualdrapa"}],
	["knight", 4, {"torso": ["acero", F.ACERO], "sobre": ["acero", F.ACERO], "falda": ["equipo", EQ, 0.09], "brazo": ["acero", F.ACERO], "pierna": ["acero", F.ACERO], "cana": 0.0, "bota": F.ACERO, "guante": F.ACERO, "hombros": ["acero", F.ACERO * 1.1], "cabeza": "celada", "pluma": EQ, "arma": "lanza_caballeria", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.62, 0.60, 0.57), "crin": Color(0.40, 0.38, 0.36), "barda": "placas"}],
	["knight", 5, {"torso": ["equipo", EQ], "sobre": ["acero", F.ACERO * 1.1], "falda": ["equipo", EQ, 0.06], "brazo": ["equipo", EQ], "pierna": ["tela", CREMA], "cana": 0.98, "bota": NEGRO, "guante": CREMA, "cabeza": "coracero", "pluma": Color(0.90, 0.88, 0.82), "arma": "sable"}, {"pelo": Color(0.07, 0.06, 0.06), "barda": "manta"}],

	["musketeer", 4, {"torso": ["cuero", Color(0.62, 0.46, 0.26)], "falda": ["cuero", Color(0.62, 0.46, 0.26), 0.11], "brazo": ["equipo", EQ], "pierna": ["equipo", EQ * 0.9], "cana": 0.55, "cabeza": "sombrero", "casco": Color(0.16, 0.13, 0.11), "pluma": CREMA, "correas": F.CUERO, "arma": "mosquete", "ataque": "fusil"}, {}],
	["redcoat", 4, {"torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.15], "orla": CREMA, "brazo": ["equipo", EQ], "pierna": ["tela", CREMA], "cana": 0.75, "bota": NEGRO, "correas": Color(0.90, 0.88, 0.82), "cabeza": "tricornio", "casco": NEGRO, "barba": false, "pelo": Color(0.74, 0.72, 0.68), "botones": true, "mochila": F.CUERO, "arma": "mosquete", "bayoneta": true, "ataque": "fusil"}, {}],
	["redcoat", 5, {"torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.06], "brazo": ["equipo", EQ], "pierna": ["tela", GRIS], "cana": 0.35, "bota": NEGRO, "correas": Color(0.92, 0.90, 0.84), "cabeza": "chaco", "casco": NEGRO, "barba": false, "botones": true, "mochila": NEGRO, "arma": "fusil", "bayoneta": true, "ataque": "fusil"}, {}],
	["rifleman", 5, {"torso": ["tela", CAQUI], "falda": ["tela", CAQUI, 0.07], "brazo": ["equipo", EQ], "pierna": ["tela", CAQUI * 0.9], "cana": 0.60, "bota": Color(0.38, 0.28, 0.17), "correas": Color(0.42, 0.28, 0.14), "cabeza": "salacot", "casco": CAQUI * 1.25, "barba": false, "botones": true, "mochila": Color(0.40, 0.33, 0.20), "arma": "fusil", "ataque": "fusil"}, {}],
	["soldier", 6, {"torso": ["tela", OLIVA], "sobre": ["cuero", OLIVA * 0.75], "brazo": ["tela", OLIVA * 1.15], "hombros": ["equipo", EQ], "pierna": ["tela", OLIVA * 1.1], "cana": 0.40, "bota": Color(0.20, 0.16, 0.11), "guante": NEGRO, "cabeza": "kevlar", "casco": OLIVA * 1.1, "barba": false, "mochila": OLIVA * 0.8, "arma": "fusil_moderno", "ataque": "fusil"}, {}],

	["halberdier", 4, {"torso": ["tela", R.ROJO], "sobre": ["acero", F.ACERO], "falda": ["equipo", EQ, 0.17], "orla": R.ORO, "brazo": ["equipo", EQ], "guante": F.ACERO, "pierna": ["acero", F.ACERO], "cana": 0.0, "bota": NEGRO, "hombros": ["acero", F.ACERO * 1.1], "cabeza": "morrion", "pluma": EQ, "arma": "alabarda", "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["cuero", Color(0.62, 0.46, 0.26)], "sobre": ["acero", F.ACERO * 1.15], "falda": ["laminas", F.ACERO, 0.13], "cinto": EQ, "hombros": ["acero", F.ACERO * 1.15], "brazo": ["acero", F.ACERO], "pierna": ["equipo", EQ], "cana": 0.98, "bota": Color(0.17, 0.10, 0.06), "guante": CREMA, "capa": ["equipo", EQ, 0.20], "cabeza": "celada", "pluma": CREMA, "arma": "espada"}, {"pelo": Color(0.24, 0.15, 0.10), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(F.TRAJE["piel"], CAQUI * 0.9, "salacot", CAQUI * 1.25, {"torso": ["tela", CAQUI], "bota": Color(0.38, 0.28, 0.17)}), {}],
	["dragoon", 5, R.dragon(F.TRAJE["piel"], CREMA, "dragon", R.ORO, {"barba": false}), {"pelo": Color(0.36, 0.20, 0.10), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(OLIVA, F.TRAJE["piel"]), {}],
	["healer", 2, R.curandero(Color(0.46, 0.50, 0.36), R.CLARA, {"cabeza": "capucha", "casco": Color(0.46, 0.50, 0.36)}), {}],
	["monk", 3, R.monje(Color(0.36, 0.27, 0.19), R.CLARA, "cruz", {"cabeza": "tonsura", "barba": false, "pelo": Color(0.45, 0.24, 0.09)}), {}],
	["monk", 4, R.monje(NEGRO * 1.6, R.CLARA, "cruz", {"cabeza": "tonsura", "barba": false, "sobre": ["tela", R.BLANCO], "capa": ["equipo", EQ, 0.34]}), {}],
	["medic", 5, R.medico(R.CLARA, CAQUI, "salacot", CREMA), {}],
	["medic", 6, R.sanitario(OLIVA, R.CLARA), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("inglaterra", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "inglaterra", TROPAS, clave, i, n)
