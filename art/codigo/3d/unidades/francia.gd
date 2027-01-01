extends RefCounted
## Unidades francesas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.CLARA
const AZUL := Color(0.14, 0.20, 0.42)
const GRANA := Color(0.52, 0.10, 0.09)
const VERDE := Color(0.29, 0.38, 0.17)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(Color(0.52, 0.36, 0.22), PIEL, {"cabeza": "melena", "pelo": Color(0.34, 0.20, 0.10), "hombros": ["cuero", Color(0.66, 0.50, 0.34)], "sobre": ["equipo", R.EQ]}), {}],
	["villager", 2, {"torso": ["tela", VERDE], "sobre": ["equipo", R.EQ], "falda": ["tela", VERDE, 0.13], "orla": R.CREMA, "brazo": ["tela", VERDE], "pierna": ["tela", GRANA * 1.2], "cana": 0.0, "cabeza": "melena", "pelo": Color(0.58, 0.36, 0.13), "metal": F.BRONCE}, {}],
	["villager", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "orla": R.CREMA, "brazo": ["equipo", R.EQ * 0.9], "pierna": ["tela", Color(0.44, 0.38, 0.30)], "cana": 0.3, "cabeza": "sombrero", "casco": Color(0.76, 0.64, 0.38), "paja": true, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["tela", Color(0.36, 0.42, 0.52), 0.10], "brazo": ["tela", R.BLANCO], "remangado": true, "pierna": ["tela", Color(0.36, 0.42, 0.52)], "cana": 0.0, "bota": Color(0.45, 0.31, 0.17), "cabeza": "gorro", "casco": GRANA, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["tela", AZUL * 1.5], "falda": ["tela", AZUL * 1.5, 0.12], "hombros": ["equipo", R.EQ], "brazo": ["tela", AZUL * 1.5], "cinto": R.EQ, "pierna": ["tela", Color(0.36, 0.33, 0.28)], "cana": 0.2, "bota": R.NEGRO, "cabeza": "boina", "casco": R.NEGRO * 1.6, "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.20, 0.27, 0.44), PIEL, Color(0.92, 0.92, 0.90)), {}],
	["scout", 1, R.pieles(Color(0.52, 0.36, 0.22), PIEL, {"cabeza": "piel_lobo", "casco": Color(0.46, 0.34, 0.22), "capa": ["equipo", R.EQ, 0.30], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", VERDE], "falda": ["tela", VERDE, 0.11], "capa": ["equipo", R.EQ, 0.30], "brazo": ["tela", VERDE], "pierna": ["tela", GRANA], "cana": 0.0, "cabeza": "melena", "pelo": Color(0.58, 0.36, 0.13), "arma": "lanza", "ataque": "estocada", "metal": F.BRONCE}, {"pelo": Color(0.72, 0.66, 0.56), "barda": ""}],
	["scout", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.12], "capa": ["tela", AZUL, 0.32], "brazo": ["equipo", R.EQ], "pierna": ["tela", GRANA], "cana": 0.8, "cabeza": "capucha", "casco": AZUL, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.50, 0.32, 0.18), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.05], "brazo": ["equipo", R.EQ], "capa": ["tela", GRANA, 0.20], "pierna": ["tela", AZUL], "cana": 0.9, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "chaco", "casco": GRANA, "botones": true, "arma": "sable"}, {"pelo": Color(0.62, 0.58, 0.54), "barda": "manta"}],

	["clubman", 1, R.pieles(Color(0.52, 0.36, 0.22), PIEL, {"pelo": Color(0.34, 0.20, 0.10), "hombros": ["cuero", Color(0.66, 0.50, 0.34)], "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(Color(0.60, 0.45, 0.29), PIEL, {"cabeza": "pelo", "sobre": ["equipo", R.EQ], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["malla", F.MALLA], "falda": ["equipo", R.EQ, 0.12], "capa": ["equipo", R.EQ, 0.24], "brazo": ["piel", PIEL], "pierna": ["tela", GRANA * 1.2], "cana": 0.0, "cabeza": "celta", "casco": F.BRONCE, "pluma": GRANA, "pelo": Color(0.58, 0.36, 0.13), "arma": "lanza", "escudo": "cometa", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {}],
	["spearman", 3, {"torso": ["tela", R.CREMA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.15], "orla": R.ORO, "brazo": ["malla", F.MALLA], "pierna": ["tela", AZUL], "cana": 0.4, "cabeza": "capacete", "arma": "lanza", "escudo": "heraldico", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.12], "brazo": ["equipo", R.EQ], "pierna": ["tela", GRANA], "cana": 0.0, "bota": R.NEGRO, "cabeza": "morrion", "pluma": R.BLANCO, "hombros": ["acero", F.ACERO], "arma": "pica", "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", VERDE], "falda": ["equipo", R.EQ, 0.12], "capa": ["equipo", R.EQ, 0.18], "brazo": ["piel", PIEL], "pierna": ["tela", GRANA * 1.2], "cana": 0.0, "cabeza": "melena", "pelo": Color(0.58, 0.36, 0.13), "arma": "arco", "ataque": "arco", "metal": F.BRONCE}, {}],
	["archer", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.12], "brazo": ["tela", R.CREMA], "pierna": ["tela", AZUL], "cana": 0.45, "cabeza": "capucha", "casco": AZUL, "arma": "arco", "ataque": "arco"}, {}],
	["pavise_crossbowman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.14], "orla": R.ORO, "brazo": ["malla", F.MALLA], "pierna": ["tela", GRANA], "cana": 0.45, "cabeza": "capacete", "espalda": "paves", "arma": "ballesta", "ataque": "ballesta"}, {}],
	["pavise_crossbowman", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.10], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.CREMA], "cana": 0.3, "bota": R.NEGRO, "cabeza": "morrion", "espalda": "paves", "arma": "ballesta", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "orla": R.ORO, "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.0, "hombros": ["acero", F.ACERO], "cabeza": "yelmo", "arma": "espada", "escudo": "heraldico"}, {}],
	["swordsman", 4, {"torso": ["acero", F.ACERO], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.11], "orla": R.ORO, "brazo": ["acero", F.ACERO], "pierna": ["equipo", R.EQ], "cana": 0.8, "bota": R.NEGRO, "guante": F.ACERO, "hombros": ["acero", F.ACERO * 1.1], "cabeza": "celada", "pluma": R.BLANCO, "arma": "espada", "escudo": "rodela"}, {}],

	["horseman", 2, {"torso": ["malla", F.MALLA], "falda": ["equipo", R.EQ, 0.10], "capa": ["equipo", R.EQ, 0.26], "brazo": ["piel", PIEL], "pierna": ["tela", GRANA * 1.2], "cana": 0.0, "cabeza": "celta", "casco": F.BRONCE, "pluma": GRANA, "arma": "lanza", "escudo": "redondo", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {"pelo": Color(0.72, 0.66, 0.56), "barda": ""}],
	["horseman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.13], "brazo": ["malla", F.MALLA], "pierna": ["tela", AZUL], "cana": 0.8, "cabeza": "capacete", "arma": "lanza", "escudo": "heraldico", "ataque": "estocada"}, {"pelo": Color(0.45, 0.27, 0.14), "barda": "manta"}],
	["horseman", 4, {"torso": ["equipo", R.EQ], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.12], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.26], "brazo": ["tela", R.CREMA], "pierna": ["tela", GRANA], "cana": 0.98, "bota": R.NEGRO, "cabeza": "sombrero", "casco": R.NEGRO, "pluma": R.BLANCO, "arma": "espada"}, {"pelo": Color(0.66, 0.62, 0.57), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.05], "brazo": ["equipo", R.EQ], "capa": ["tela", R.BLANCO, 0.18], "pierna": ["tela", GRANA], "cana": 0.9, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "papaja", "pelo_gorro": R.NEGRO, "pluma": GRANA, "botones": true, "arma": "sable"}, {"pelo": Color(0.36, 0.20, 0.10), "barda": "manta"}],
	["royal_knight", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.30], "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.0, "guante": F.ACERO, "hombros": ["oro", R.ORO], "cabeza": "yelmo", "pluma": R.ORO, "arma": "lanza_caballeria", "pendon": true, "escudo": "heraldico", "ataque": "estocada"}, {"pelo": Color(0.80, 0.76, 0.70), "crin": Color(0.60, 0.56, 0.50), "barda": "gualdrapa"}],
	["royal_knight", 4, {"torso": ["acero", F.ACERO], "sobre": ["oro", R.ORO], "falda": ["equipo", R.EQ, 0.10], "orla": R.ORO, "brazo": ["acero", F.ACERO], "pierna": ["acero", F.ACERO], "cana": 0.0, "bota": F.ACERO, "guante": F.ACERO, "hombros": ["oro", R.ORO], "cabeza": "celada", "pluma": R.BLANCO, "arma": "lanza_caballeria", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.80, 0.76, 0.70), "crin": Color(0.60, 0.56, 0.50), "barda": "placas"}],
	["royal_knight", 5, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO * 1.15], "falda": ["equipo", R.EQ, 0.06], "hombros": ["tela", GRANA], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.BLANCO], "cana": 0.98, "bota": R.NEGRO, "guante": R.BLANCO, "cabeza": "coracero", "pluma": R.NEGRO, "arma": "sable"}, {"pelo": Color(0.09, 0.07, 0.06), "barda": "manta"}],

	["musketeer", 4, {"torso": ["tela", GRANA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.13], "orla": R.ORO, "brazo": ["tela", GRANA], "pierna": ["tela", R.NEGRO * 2.2], "cana": 0.85, "bota": F.CUERO * 1.3, "cabeza": "sombrero", "casco": Color(0.17, 0.12, 0.10), "pluma": R.BLANCO, "correas": R.ORO, "arma": "mosquete", "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, GRANA * 1.2, "quepis", GRANA * 1.15), {}],
	["soldier", 6, R.soldado(Color(0.34, 0.33, 0.22), PIEL), {}],

	["halberdier", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["tela", GRANA, 0.15], "orla": R.ORO, "brazo": ["equipo", R.EQ], "guante": F.ACERO, "pierna": ["tela", R.BLANCO], "cana": 0.0, "bota": R.NEGRO, "hombros": ["acero", F.ACERO * 1.1], "cabeza": "morrion", "casco": R.ORO, "pluma": R.EQ, "arma": "alabarda", "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["cuero", F.CUERO * 1.6], "sobre": ["acero", F.ACERO * 1.15], "falda": ["laminas", F.ACERO, 0.13], "cinto": R.EQ, "hombros": ["acero", F.ACERO * 1.15], "brazo": ["equipo", R.EQ], "pierna": ["tela", GRANA], "cana": 0.98, "bota": R.NEGRO, "guante": R.CREMA, "capa": ["equipo", R.EQ, 0.22], "cabeza": "coracero", "pluma": R.BLANCO, "arma": "espada"}, {"pelo": Color(0.20, 0.12, 0.08), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, GRANA * 1.2, "quepis", GRANA * 1.15), {}],
	["dragoon", 5, R.dragon(PIEL, GRANA * 1.2, "dragon", R.ORO), {"pelo": Color(0.28, 0.15, 0.08), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.34, 0.33, 0.22), PIEL), {}],
	["healer", 2, R.curandero(Color(0.62, 0.52, 0.36), PIEL, {"cabeza": "capucha", "casco": VERDE, "hombros": ["tela", VERDE]}), {}],
	["monk", 3, R.monje(R.BLANCO, PIEL, "cruz", {"cabeza": "tonsura", "barba": false, "pelo": Color(0.30, 0.18, 0.09)}), {}],
	["monk", 4, R.monje(R.BLANCO, PIEL, "cruz", {"cabeza": "tonsura", "barba": false, "sobre": ["tela", R.NEGRO * 1.8], "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, GRANA * 1.2, "quepis", GRANA * 1.15), {}],
	["medic", 6, R.sanitario(Color(0.34, 0.33, 0.22), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("francia", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "francia", TROPAS, clave, i, n)
