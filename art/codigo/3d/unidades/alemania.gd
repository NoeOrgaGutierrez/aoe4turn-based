extends RefCounted
## Unidades alemanas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.CLARA
const RUBIO := Color(0.62, 0.44, 0.20)
const PARDO := Color(0.44, 0.38, 0.28)
const MUSGO := Color(0.26, 0.31, 0.18)
const CAMPO := Color(0.36, 0.40, 0.36)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(Color(0.34, 0.25, 0.18), PIEL, {"pelo": RUBIO, "hombros": ["cuero", Color(0.52, 0.44, 0.35)], "falda": ["equipo", R.EQ, 0.12]}), {}],
	["villager", 2, {"torso": ["tela", PARDO], "falda": ["tela", PARDO, 0.12], "capa": ["equipo", R.EQ, 0.22], "brazo": ["tela", PARDO], "pierna": ["tela", Color(0.34, 0.27, 0.20)], "cana": 0.0, "cabeza": "mono", "banda": false, "pelo": RUBIO, "metal": Color(0.34, 0.35, 0.37)}, {}],
	["villager", 3, {"torso": ["tela", F.LANA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.14], "brazo": ["tela", F.LANA], "pierna": ["tela", MUSGO], "cana": 0.4, "cabeza": "capucha", "casco": MUSGO * 1.2, "pelo": RUBIO, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", R.BLANCO], "sobre": ["cuero", F.CUERO * 1.6], "falda": ["cuero", F.CUERO * 1.6, 0.08], "brazo": ["equipo", R.EQ], "pierna": ["tela", MUSGO], "cana": 0.3, "cabeza": "sombrero", "casco": MUSGO, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["cuero", Color(0.40, 0.27, 0.16), 0.20], "brazo": ["tela", R.BLANCO], "remangado": true, "pierna": ["tela", Color(0.25, 0.24, 0.24)], "cana": 0.4, "bota": R.NEGRO, "cabeza": "gorra", "casco": Color(0.16, 0.19, 0.26), "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.36, 0.38, 0.40), PIEL, Color(0.86, 0.34, 0.08)), {}],
	["scout", 1, R.pieles(Color(0.34, 0.25, 0.18), PIEL, {"cabeza": "piel_lobo", "casco": Color(0.30, 0.28, 0.27), "capa": ["equipo", R.EQ, 0.30], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", PARDO], "falda": ["tela", PARDO, 0.10], "capa": ["equipo", R.EQ, 0.30], "brazo": ["piel", PIEL], "pierna": ["tela", Color(0.34, 0.27, 0.20)], "cana": 0.0, "cabeza": "mono", "banda": false, "pelo": RUBIO, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.24, 0.16, 0.11), "barda": ""}],
	["scout", 3, {"torso": ["cuero", F.CUERO * 1.6], "falda": ["tela", MUSGO, 0.12], "capa": ["equipo", R.EQ, 0.34], "cabeza": "capucha", "casco": MUSGO, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.20, 0.13, 0.09), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.06], "brazo": ["equipo", R.EQ], "pierna": ["tela", CAMPO], "cana": 0.95, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "casco_pico", "casco": R.NEGRO, "botones": true, "arma": "sable"}, {"pelo": Color(0.32, 0.18, 0.10), "barda": "manta"}],

	["clubman", 1, R.pieles(Color(0.34, 0.25, 0.18), PIEL, {"cabeza": "piel_lobo", "casco": Color(0.36, 0.26, 0.17), "pelo": RUBIO, "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(Color(0.46, 0.35, 0.25), PIEL, {"cabeza": "mono", "banda": false, "pelo": RUBIO, "sobre": ["equipo", R.EQ], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["cuero", Color(0.40, 0.28, 0.18)], "falda": ["equipo", R.EQ, 0.12], "capa": ["cuero", Color(0.34, 0.30, 0.27), 0.22], "brazo": ["piel", PIEL], "pierna": ["tela", PARDO * 0.9], "cana": 0.0, "cabeza": "mono", "banda": false, "pelo": RUBIO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada", "metal": Color(0.44, 0.45, 0.47)}, {}],
	["spearman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["malla", F.MALLA, 0.15], "brazo": ["malla", F.MALLA], "pierna": ["tela", R.NEGRO * 2.4], "cana": 0.4, "cabeza": "capacete", "arma": "lanza", "escudo": "heraldico", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.11], "hombros": ["equipo", R.EQ], "brazo": ["tela", R.ORO], "pierna": ["tela", R.ORO], "cana": 0.0, "bota": F.CUERO, "cabeza": "boina_ancha", "arma": "pica", "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", PARDO], "falda": ["equipo", R.EQ, 0.11], "capa": ["cuero", Color(0.34, 0.30, 0.27), 0.20], "brazo": ["piel", PIEL], "pierna": ["tela", Color(0.34, 0.27, 0.20)], "cana": 0.0, "cabeza": "melena", "pelo": RUBIO, "arma": "arco", "ataque": "arco"}, {}],
	["archer", 3, {"torso": ["tela", MUSGO * 1.2], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.12], "brazo": ["tela", MUSGO * 1.2], "pierna": ["tela", PARDO], "cana": 0.45, "cabeza": "capucha", "casco": MUSGO, "arma": "arco", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.13], "brazo": ["tela", F.LANA], "pierna": ["tela", MUSGO], "cana": 0.5, "cabeza": "capacete", "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.10], "hombros": ["tela", R.ORO], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.ORO], "cana": 0.0, "bota": F.CUERO, "cabeza": "boina_ancha", "arma": "ballesta", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["malla", F.MALLA], "sobre": ["tela", R.BLANCO], "falda": ["tela", R.BLANCO, 0.19], "capa": ["equipo", R.EQ, 0.32], "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.0, "guante": F.ACERO, "cabeza": "yelmo", "arma": "espada", "escudo": "heraldico"}, {}],
	["swordsman", 4, {"torso": ["acero", F.ACERO], "sobre": ["acero", F.ACERO * 0.8], "falda": ["laminas", F.ACERO * 0.8, 0.11], "brazo": ["acero", F.ACERO * 0.8], "pierna": ["equipo", R.EQ], "cana": 0.0, "bota": F.CUERO, "guante": F.ACERO, "hombros": ["acero", F.ACERO], "cabeza": "celada", "casco": F.ACERO * 0.8, "pluma": R.EQ, "arma": "espada", "escudo": "rodela"}, {}],
	["landsknecht", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["equipo", R.EQ, 0.12], "orla": R.ORO, "hombros": ["tela", R.ORO], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.ORO], "cana": 0.0, "bota": F.CUERO, "cabeza": "boina_ancha", "arma": "mandoble", "ataque": "dos_manos"}, {}],

	["horseman", 2, {"torso": ["cuero", Color(0.40, 0.28, 0.18)], "falda": ["equipo", R.EQ, 0.10], "capa": ["equipo", R.EQ, 0.26], "brazo": ["piel", PIEL], "pierna": ["tela", PARDO * 0.9], "cana": 0.0, "cabeza": "mono", "banda": false, "pelo": RUBIO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.24, 0.16, 0.11), "barda": ""}],
	["horseman", 3, {"torso": ["malla", F.MALLA], "sobre": ["equipo", R.EQ], "falda": ["malla", F.MALLA, 0.14], "brazo": ["malla", F.MALLA], "pierna": ["tela", R.NEGRO * 2.4], "cana": 0.8, "cabeza": "normando", "arma": "lanza", "escudo": "heraldico", "ataque": "estocada"}, {"pelo": Color(0.20, 0.13, 0.09), "barda": "manta"}],
	["horseman", 4, {"torso": ["cuero", F.CUERO], "sobre": ["acero", Color(0.20, 0.21, 0.23)], "falda": ["laminas", Color(0.20, 0.21, 0.23), 0.13], "hombros": ["acero", Color(0.20, 0.21, 0.23)], "brazo": ["equipo", R.EQ], "pierna": ["equipo", R.EQ], "cana": 0.98, "bota": F.CUERO, "cabeza": "morrion", "casco": Color(0.20, 0.21, 0.23), "pluma": R.EQ, "arma": "espada"}, {"pelo": Color(0.10, 0.08, 0.07), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.05], "capa": ["cuero", R.NEGRO * 1.6, 0.20], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.NEGRO * 2.4], "cana": 0.9, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "papaja", "pelo_gorro": R.NEGRO, "pluma": R.BLANCO, "botones": true, "arma": "sable"}, {"pelo": Color(0.11, 0.08, 0.07), "barda": "manta"}],
	["knight", 3, {"torso": ["malla", F.MALLA], "sobre": ["tela", R.BLANCO], "falda": ["tela", R.BLANCO, 0.18], "capa": ["tela", R.BLANCO, 0.30], "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.0, "guante": F.ACERO, "hombros": ["equipo", R.EQ], "cabeza": "yelmo", "arma": "lanza_caballeria", "pendon": true, "escudo": "heraldico", "ataque": "estocada"}, {"pelo": Color(0.12, 0.09, 0.08), "barda": "gualdrapa"}],
	["knight", 4, {"torso": ["acero", F.ACERO], "sobre": ["acero", F.ACERO * 1.1], "falda": ["laminas", F.ACERO, 0.12], "capa": ["equipo", R.EQ, 0.22], "brazo": ["acero", F.ACERO], "pierna": ["acero", F.ACERO], "cana": 0.0, "bota": F.ACERO, "guante": F.ACERO, "hombros": ["acero", F.ACERO * 1.1], "cabeza": "celada", "pluma": R.ORO, "arma": "lanza_caballeria", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.12, 0.09, 0.08), "barda": "placas"}],
	["knight", 5, {"torso": ["tela", R.BLANCO], "sobre": ["acero", F.ACERO * 1.2], "falda": ["equipo", R.EQ, 0.06], "hombros": ["equipo", R.EQ], "brazo": ["tela", R.BLANCO], "pierna": ["tela", R.BLANCO], "cana": 0.98, "bota": R.NEGRO, "guante": R.BLANCO, "correas": R.EQ, "cabeza": "casco_pico", "casco": F.ACERO * 1.2, "arma": "sable"}, {"pelo": Color(0.11, 0.08, 0.07), "barda": "manta"}],

	["musketeer", 4, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "orla": R.ROJO, "brazo": ["equipo", R.EQ], "pierna": ["tela", R.BLANCO], "cana": 0.8, "bota": R.NEGRO, "correas": R.BLANCO, "cabeza": "tricornio", "casco": R.NEGRO, "barba": false, "pelo": Color(0.74, 0.72, 0.68), "botones": true, "mochila": F.CUERO, "arma": "mosquete", "bayoneta": true, "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, CAMPO, "casco_pico", R.NEGRO), {}],
	["soldier", 6, R.soldado(Color(0.30, 0.32, 0.25), PIEL), {}],

	["prelate", 2, {"torso": ["tela", F.LANA], "falda": ["tela", F.LANA, 0.32], "capa": ["equipo", R.EQ, 0.32], "brazo": ["tela", F.LANA], "pierna": ["tela", F.LANA], "cana": 0.0, "cabeza": "tonsura", "pelo": Color(0.36, 0.24, 0.13), "arma": "baculo"}, {}],
	["prelate", 3, {"torso": ["tela", R.BLANCO], "falda": ["tela", R.BLANCO, 0.33], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.36], "brazo": ["tela", R.BLANCO], "pierna": ["tela", R.BLANCO], "cana": 0.0, "correas": R.TRANS, "cabeza": "mitra", "casco": R.BLANCO, "arma": "baculo"}, {}],
	["prelate", 4, {"torso": ["tela", R.ROJO], "sobre": ["tela", R.BLANCO], "falda": ["tela", R.ROJO, 0.34], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.38], "hombros": ["equipo", R.EQ], "brazo": ["tela", R.BLANCO], "pierna": ["tela", R.ROJO], "cana": 0.0, "cabeza": "mitra", "casco": R.ORO, "arma": "baculo"}, {}],
	["engineer", 5, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["tela", Color(0.24, 0.22, 0.21), 0.16], "brazo": ["tela", Color(0.24, 0.22, 0.21)], "pierna": ["tela", R.GRIS], "cana": 0.0, "bota": R.NEGRO, "botones": true, "cabeza": "chistera", "casco": R.NEGRO, "mochila": Color(0.42, 0.28, 0.15), "arma": "martillo"}, {}],
	["engineer", 6, {"torso": ["tela", R.BLANCO], "sobre": ["equipo", R.EQ], "falda": ["tela", R.BLANCO, 0.17], "brazo": ["tela", R.BLANCO], "pierna": ["tela", R.GRIS], "cana": 0.0, "bota": R.NEGRO, "barba": false, "cabeza": "obrero", "casco": Color(0.92, 0.92, 0.90), "arma": "martillo"}, {}],

	["halberdier", 4, {"torso": ["tela", R.ORO], "sobre": ["acero", F.ACERO * 0.85], "falda": ["equipo", R.EQ, 0.15], "orla": R.ORO, "brazo": ["equipo", R.EQ], "guante": F.ACERO, "pierna": ["acero", F.ACERO * 0.85], "cana": 0.0, "bota": F.CUERO, "hombros": ["acero", F.ACERO], "cabeza": "capacete", "casco": F.ACERO * 0.85, "pluma": R.EQ, "arma": "alabarda", "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["cuero", F.CUERO], "sobre": ["acero", Color(0.24, 0.25, 0.28)], "falda": ["laminas", Color(0.24, 0.25, 0.28), 0.15], "cinto": R.EQ, "hombros": ["acero", Color(0.24, 0.25, 0.28)], "brazo": ["acero", Color(0.24, 0.25, 0.28)], "pierna": ["equipo", R.EQ], "cana": 0.98, "bota": F.CUERO, "guante": R.CREMA, "capa": ["equipo", R.EQ, 0.22], "cabeza": "celada", "casco": Color(0.24, 0.25, 0.28), "pluma": R.EQ, "arma": "espada"}, {"pelo": Color(0.60, 0.57, 0.53), "crin": Color(0.36, 0.34, 0.32), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, CAMPO, "casco_pico", R.NEGRO), {}],
	["dragoon", 5, R.dragon(PIEL, CAMPO, "casco_pico", R.NEGRO, {"barba": false, "capa": ["tela", CAMPO, 0.24]}), {"pelo": Color(0.24, 0.13, 0.08), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.30, 0.32, 0.25), PIEL), {}],
	["healer", 2, R.curandero(Color(0.50, 0.40, 0.27), PIEL, {"cabeza": "capucha", "casco": Color(0.40, 0.31, 0.20)}), {}],
	["monk", 3, R.monje(Color(0.30, 0.23, 0.17), PIEL, "cruz", {"cabeza": "capucha", "casco": Color(0.30, 0.23, 0.17)}), {}],
	["monk", 4, R.monje(R.NEGRO * 1.7, PIEL, "cruz", {"cabeza": "capucha", "casco": R.NEGRO * 1.7, "sobre": ["tela", R.BLANCO], "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, CAMPO, "gorra", CAMPO), {}],
	["medic", 6, R.sanitario(Color(0.30, 0.32, 0.25), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("alemania", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "alemania", TROPAS, clave, i, n)
