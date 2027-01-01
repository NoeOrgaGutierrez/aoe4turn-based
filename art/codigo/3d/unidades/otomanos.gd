extends RefCounted
## Unidades otomanas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.TRIGUENA
const PELO := Color(0.09, 0.07, 0.06)
const GRANATE := Color(0.50, 0.10, 0.10)
const TURQUESA := Color(0.10, 0.40, 0.42)
const ARENA := Color(0.72, 0.60, 0.42)
const CAQUI := Color(0.50, 0.46, 0.31)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(Color(0.64, 0.48, 0.31), PIEL, {"cabeza": "melena", "pelo": PELO, "torso": ["piel", PIEL], "correas": Color(0.64, 0.48, 0.31), "falda": ["equipo", R.EQ, 0.15]}), {}],
	["villager", 2, {"torso": ["tela", ARENA], "sobre": ["equipo", R.EQ], "falda": ["tela", ARENA, 0.19], "cinto": R.EQ, "orla": R.EQ, "brazo": ["piel", PIEL], "pierna": ["piel", PIEL], "cana": 0.2, "cabeza": "mono", "banda": true, "pelo": PELO, "metal": F.BRONCE}, {}],
	["villager", 3, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["tela", R.BLANCO, 0.15], "cinto": GRANATE, "brazo": ["tela", R.BLANCO], "pierna": ["tela", ARENA], "cana": 0.3, "cabeza": "turbante", "vuelta": R.BLANCO, "casco": R.EQ, "pelo": PELO, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "cinto": R.ORO, "brazo": ["equipo", R.EQ], "remangado": true, "pierna": ["tela", TURQUESA], "cana": 0.3, "bota": GRANATE, "cabeza": "turbante", "vuelta": R.BLANCO, "casco": GRANATE, "pelo": PELO, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "cinto": GRANATE, "falda": ["tela", Color(0.23, 0.25, 0.32), 0.08], "brazo": ["tela", R.BLANCO], "pierna": ["tela", Color(0.23, 0.25, 0.32)], "cana": 0.3, "bota": R.NEGRO, "cabeza": "fez", "casco": Color(0.58, 0.10, 0.08), "pelo": PELO, "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.30, 0.33, 0.38), PIEL, Color(0.92, 0.78, 0.12)), {}],
	["scout", 1, R.pieles(Color(0.64, 0.48, 0.31), PIEL, {"cabeza": "mono", "banda": true, "pelo": PELO, "capa": ["equipo", R.EQ, 0.30], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", ARENA], "falda": ["tela", ARENA, 0.14], "capa": ["equipo", R.EQ, 0.30], "brazo": ["piel", PIEL], "cabeza": "mono", "banda": true, "pelo": PELO, "arma": "lanza", "ataque": "estocada", "metal": F.BRONCE}, {"pelo": Color(0.60, 0.42, 0.25), "barda": ""}],
	["scout", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.15], "capa": ["tela", R.BLANCO, 0.30], "brazo": ["equipo", R.EQ], "pierna": ["tela", ARENA], "cana": 0.7, "cabeza": "turbante", "casco": R.EQ, "pelo": PELO, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.72, 0.67, 0.60), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.08], "cinto": GRANATE, "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.18, 0.21, 0.32)], "cana": 0.85, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "fez", "casco": Color(0.58, 0.10, 0.08), "pelo": PELO, "arma": "sable"}, {"pelo": Color(0.42, 0.26, 0.15), "barda": "manta"}],

	["clubman", 1, R.pieles(Color(0.64, 0.48, 0.31), PIEL, {"cabeza": "melena", "pelo": PELO, "hombros": ["cuero", Color(0.72, 0.50, 0.24)], "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(Color(0.70, 0.55, 0.36), PIEL, {"cabeza": "mono", "banda": true, "pelo": PELO, "torso": ["piel", PIEL], "falda": ["equipo", R.EQ, 0.14], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["tela", ARENA], "sobre": ["laminas", F.BRONCE], "falda": ["equipo", R.EQ, 0.16], "brazo": ["piel", PIEL], "pierna": ["piel", PIEL], "cana": 0.4, "cabeza": "conico", "casco": F.BRONCE, "cofia": F.CUERO, "pelo": PELO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {}],
	["spearman", 3, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "orla": R.BLANCO, "cinto": GRANATE, "brazo": ["tela", R.BLANCO], "pierna": ["tela", TURQUESA], "cana": 0.4, "cabeza": "turbante", "casco": F.ACERO, "pelo": PELO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", R.EQ], "sobre": ["malla", F.MALLA], "falda": ["equipo", R.EQ, 0.21], "orla": R.ORO, "cinto": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["tela", GRANATE], "cana": 0.4, "bota": Color(0.72, 0.52, 0.16), "cabeza": "conico", "pluma": R.BLANCO, "pelo": PELO, "arma": "alabarda", "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", ARENA], "falda": ["equipo", R.EQ, 0.16], "brazo": ["piel", PIEL], "pierna": ["piel", PIEL], "cana": 0.4, "cabeza": "mono", "banda": true, "pelo": PELO, "arma": "arco", "ataque": "arco", "metal": F.BRONCE}, {}],
	["archer", 3, {"torso": ["tela", TURQUESA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "cinto": R.ORO, "brazo": ["tela", TURQUESA], "pierna": ["tela", R.BLANCO], "cana": 0.4, "bota": GRANATE, "cabeza": "turbante", "casco": GRANATE, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["tela", GRANATE, 0.17], "brazo": ["malla", F.MALLA], "pierna": ["tela", ARENA], "cana": 0.4, "cabeza": "turbante", "casco": F.ACERO, "pelo": PELO, "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["equipo", R.EQ], "sobre": ["malla", F.MALLA], "falda": ["equipo", R.EQ, 0.18], "cinto": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["tela", TURQUESA], "cana": 0.4, "bota": GRANATE, "cabeza": "conico", "pelo": PELO, "arma": "ballesta", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["malla", F.MALLA, 0.18], "cinto": GRANATE, "brazo": ["malla", F.MALLA], "pierna": ["tela", R.BLANCO], "cana": 0.5, "cabeza": "conico", "pelo": PELO, "arma": "sable", "escudo": "redondo"}, {}],
	["swordsman", 4, {"torso": ["malla", F.MALLA], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.20], "orla": R.ORO, "cinto": R.ORO, "capa": ["equipo", R.EQ, 0.30], "brazo": ["malla", F.MALLA], "guante": F.ACERO, "pierna": ["tela", GRANATE], "cana": 0.5, "bota": Color(0.72, 0.52, 0.16), "cabeza": "conico", "casco": R.ORO, "pluma": R.BLANCO, "pelo": PELO, "arma": "sable", "escudo": "redondo"}, {}],

	["horseman", 2, {"torso": ["tela", ARENA], "sobre": ["laminas", F.BRONCE], "falda": ["equipo", R.EQ, 0.14], "capa": ["equipo", R.EQ, 0.26], "brazo": ["piel", PIEL], "pierna": ["tela", ARENA * 0.8], "cana": 0.6, "cabeza": "conico", "casco": F.BRONCE, "cofia": F.CUERO, "pelo": PELO, "arma": "lanza", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {"pelo": Color(0.60, 0.42, 0.25), "barda": ""}],
	["horseman", 3, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "cinto": GRANATE, "brazo": ["tela", R.BLANCO], "pierna": ["tela", TURQUESA], "cana": 0.6, "cabeza": "turbante", "casco": F.ACERO, "pelo": PELO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.72, 0.67, 0.60), "barda": "manta"}],
	["horseman", 4, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "cinto": R.ORO, "capa": ["cuero", Color(0.72, 0.50, 0.24), 0.26], "brazo": ["equipo", R.EQ], "pierna": ["tela", GRANATE], "cana": 0.6, "bota": Color(0.72, 0.52, 0.16), "cabeza": "turbante", "casco": GRANATE, "pluma": R.BLANCO, "pelo": PELO, "arma": "sable", "escudo": "redondo"}, {"pelo": Color(0.34, 0.21, 0.13), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.07], "botones": true, "cinto": GRANATE, "brazo": ["equipo", R.EQ], "capa": ["tela", GRANATE, 0.20], "pierna": ["tela", Color(0.18, 0.21, 0.32)], "cana": 0.85, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "papaja", "pelo_gorro": R.NEGRO * 1.5, "pelo": PELO, "arma": "sable"}, {"pelo": Color(0.72, 0.67, 0.60), "barda": "manta"}],
	["knight", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["malla", F.MALLA, 0.17], "capa": ["equipo", R.EQ, 0.30], "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.6, "bota": GRANATE, "cabeza": "conico", "pluma": R.BLANCO, "pelo": PELO, "arma": "lanza_caballeria", "pendon": true, "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.36, 0.21, 0.12), "barda": "gualdrapa"}],
	["knight", 4, {"torso": ["malla", F.MALLA], "sobre": ["laminas", R.ORO], "falda": ["malla", F.MALLA, 0.18], "cinto": R.ORO, "capa": ["equipo", R.EQ, 0.32], "hombros": ["acero", F.ACERO], "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.6, "bota": GRANATE, "cabeza": "conico", "casco": R.ORO, "pluma": R.EQ, "pelo": PELO, "arma": "lanza_caballeria", "pendon": true, "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.78, 0.74, 0.68), "crin": Color(0.50, 0.46, 0.42), "barda": "placas"}],
	["knight", 5, {"torso": ["tela", Color(0.16, 0.18, 0.28)], "sobre": ["equipo", R.EQ], "falda": ["tela", Color(0.16, 0.18, 0.28), 0.07], "hombros": ["oro", R.ORO], "botones": true, "brazo": ["tela", Color(0.16, 0.18, 0.28)], "pierna": ["tela", GRANATE], "cana": 0.9, "bota": R.NEGRO, "guante": R.BLANCO, "cabeza": "fez", "casco": Color(0.58, 0.10, 0.08), "pelo": PELO, "arma": "lanza_caballeria", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.78, 0.74, 0.68), "crin": Color(0.50, 0.46, 0.42), "barda": "manta"}],

	["janissary", 4, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.24], "orla": R.ORO, "cinto": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["tela", TURQUESA], "cana": 0.4, "bota": GRANATE, "correas": F.CUERO, "cabeza": "jenizaro", "casco": Color(0.90, 0.88, 0.82), "pelo": PELO, "arma": "mosquete", "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, Color(0.18, 0.21, 0.32), "fez", Color(0.58, 0.10, 0.08), {"pelo": PELO, "cana": 0.4}), {}],
	["soldier", 6, R.soldado(Color(0.46, 0.42, 0.29), PIEL), {}],

	["halberdier", 4, {"torso": ["malla", F.MALLA], "sobre": ["laminas", R.ORO], "falda": ["equipo", R.EQ, 0.21], "orla": R.ORO, "cinto": R.ORO, "hombros": ["acero", F.ACERO], "brazo": ["malla", F.MALLA], "guante": F.ACERO, "pierna": ["tela", TURQUESA], "cana": 0.5, "bota": GRANATE, "cabeza": "turbante", "vuelta": R.BLANCO, "casco": F.ACERO, "pluma": R.EQ, "pelo": PELO, "arma": "alabarda", "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["malla", F.MALLA], "sobre": ["acero", F.ACERO * 1.1], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "cinto": R.ORO, "hombros": ["acero", F.ACERO * 1.1], "capa": ["equipo", R.EQ, 0.28], "brazo": ["malla", F.MALLA], "pierna": ["tela", GRANATE], "cana": 0.6, "bota": Color(0.72, 0.52, 0.16), "cabeza": "conico", "pluma": R.EQ, "pelo": PELO, "arma": "sable", "escudo": "rodela"}, {"pelo": Color(0.20, 0.12, 0.08), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, Color(0.18, 0.21, 0.32), "fez", Color(0.58, 0.10, 0.08), {"pelo": PELO, "cana": 0.4}), {}],
	["dragoon", 5, R.dragon(PIEL, Color(0.18, 0.21, 0.32), "fez", Color(0.58, 0.10, 0.08), {"pelo": PELO, "cinto": GRANATE}), {"pelo": Color(0.44, 0.27, 0.15), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.46, 0.42, 0.29), PIEL), {}],
	["healer", 2, R.curandero(ARENA, PIEL, {"cabeza": "turbante", "casco": ARENA, "pelo": PELO}), {}],
	["monk", 3, R.monje(TURQUESA, PIEL, "luna", {"cabeza": "turbante", "casco": TURQUESA, "pelo": Color(0.50, 0.48, 0.45)}), {}],
	["monk", 4, R.monje(R.BLANCO, PIEL, "luna", {"cabeza": "turbante", "casco": GRANATE, "pelo": Color(0.62, 0.60, 0.57), "sobre": ["tela", TURQUESA], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, Color(0.18, 0.21, 0.32), "fez", Color(0.58, 0.10, 0.08), {"pelo": PELO}), {}],
	["medic", 6, R.sanitario(Color(0.46, 0.42, 0.29), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "great_bombard": [4], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("otomanos", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "otomanos", TROPAS, clave, i, n)
