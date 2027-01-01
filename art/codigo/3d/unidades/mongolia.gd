extends RefCounted
## Unidades mongolas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.DORADA
const PELO := Color(0.08, 0.06, 0.05)
const FIELTRO := Color(0.76, 0.70, 0.58)
const LOBO := Color(0.36, 0.30, 0.25)
const CIELO := Color(0.18, 0.34, 0.50)
const AZAFRAN := Color(0.70, 0.44, 0.13)
const BAYO := Color(0.58, 0.40, 0.22)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(Color(0.46, 0.33, 0.21), PIEL, {"cabeza": "piel", "casco": Color(0.46, 0.33, 0.21), "pelo_gorro": LOBO, "pelo": PELO, "falda": ["cuero", Color(0.46, 0.33, 0.21), 0.18], "cinto": R.EQ, "hombros": ["equipo", R.EQ]}), {}],
	["villager", 2, {"torso": ["tela", FIELTRO], "falda": ["tela", FIELTRO, 0.22], "sobre": ["equipo", R.EQ], "cinto": AZAFRAN, "orla": R.EQ, "brazo": ["tela", FIELTRO], "cana": 0.6, "cabeza": "piel", "casco": BAYO, "pelo_gorro": LOBO, "pelo": PELO, "metal": F.BRONCE}, {}],
	["villager", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.24], "cinto": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "piel", "casco": FIELTRO, "pelo_gorro": LOBO, "pelo": PELO, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", CIELO], "sobre": ["equipo", R.EQ], "falda": ["tela", CIELO, 0.24], "orla": FIELTRO, "cinto": AZAFRAN, "brazo": ["tela", CIELO], "cana": 0.6, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": LOBO, "pelo": PELO, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["equipo", R.EQ], "sobre": ["cuero", BAYO], "falda": ["equipo", R.EQ, 0.22], "cinto": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.6, "bota": R.NEGRO, "cabeza": "sombrero", "casco": Color(0.36, 0.26, 0.17), "pelo": PELO, "barba": false, "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.42, 0.36, 0.26), PIEL, Color(0.16, 0.36, 0.62)), {}],
	["scout", 1, R.pieles(Color(0.46, 0.33, 0.21), PIEL, {"cabeza": "piel_lobo", "casco": LOBO, "pelo": PELO, "capa": ["equipo", R.EQ, 0.30], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", FIELTRO], "falda": ["tela", FIELTRO, 0.17], "capa": ["equipo", R.EQ, 0.26], "cinto": R.EQ, "brazo": ["tela", FIELTRO], "cana": 0.7, "cabeza": "piel", "casco": R.EQ, "pelo_gorro": LOBO, "pelo": PELO, "arma": "lanza", "ataque": "estocada"}, {"pelo": BAYO, "barda": ""}],
	["scout", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "cinto": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.7, "cabeza": "piel", "casco": CIELO, "pelo_gorro": LOBO, "pelo": PELO, "arma": "lanza", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.62, 0.54, 0.42), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "capa": ["cuero", LOBO, 0.24], "cinto": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.8, "bota": R.NEGRO, "correas": F.CUERO, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": R.NEGRO * 1.5, "pelo": PELO, "arma": "sable"}, {"pelo": Color(0.36, 0.23, 0.13), "barda": "manta"}],

	["clubman", 1, R.pieles(Color(0.40, 0.29, 0.19), PIEL, {"cabeza": "piel_lobo", "casco": LOBO, "pelo": PELO, "pierna": ["cuero", Color(0.46, 0.33, 0.21)], "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(Color(0.58, 0.44, 0.29), PIEL, {"cabeza": "piel", "casco": BAYO, "pelo_gorro": LOBO, "pelo": PELO, "sobre": ["equipo", R.EQ], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["cuero", F.CUERO * 1.6], "falda": ["equipo", R.EQ, 0.17], "sobre": ["laminas", Color(0.40, 0.24, 0.14)], "brazo": ["tela", FIELTRO], "cana": 0.6, "cabeza": "piel", "casco": BAYO, "pelo_gorro": LOBO, "pelo": PELO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada"}, {}],
	["spearman", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", Color(0.44, 0.24, 0.14)], "falda": ["laminas", Color(0.44, 0.24, 0.14), 0.17], "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.NEGRO * 1.5, "arma": "lanza", "borla": true, "escudo": "redondo", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.21], "orla": AZAFRAN, "hombros": ["laminas", F.ACERO], "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.EQ, "arma": "guja", "borla": true, "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", FIELTRO], "falda": ["equipo", R.EQ, 0.19], "cinto": AZAFRAN, "brazo": ["tela", FIELTRO], "cana": 0.6, "cabeza": "piel", "casco": BAYO, "pelo_gorro": LOBO, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {}],
	["archer", 3, {"torso": ["equipo", R.EQ], "sobre": ["cuero", BAYO], "falda": ["equipo", R.EQ, 0.21], "orla": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "piel", "casco": CIELO, "pelo_gorro": LOBO, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["tela", CIELO], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.19], "brazo": ["tela", CIELO], "cana": 0.6, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": LOBO, "pelo": PELO, "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["tela", CIELO], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.20], "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.NEGRO * 1.5, "arma": "ballesta", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", Color(0.44, 0.24, 0.14), 0.19], "hombros": ["laminas", F.ACERO], "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.NEGRO * 1.5, "arma": "sable", "escudo": "redondo"}, {}],
	["swordsman", 4, {"torso": ["malla", F.MALLA], "sobre": ["laminas", R.ORO], "falda": ["equipo", R.EQ, 0.21], "orla": R.ORO, "hombros": ["laminas", R.ORO], "brazo": ["malla", F.MALLA], "cana": 0.6, "cabeza": "conico", "pluma": R.EQ, "arma": "sable", "escudo": "redondo"}, {}],

	["horseman", 2, {"torso": ["cuero", F.CUERO * 1.6], "falda": ["equipo", R.EQ, 0.16], "capa": ["cuero", LOBO, 0.20], "brazo": ["tela", FIELTRO], "cana": 0.7, "cabeza": "piel", "casco": R.EQ, "pelo_gorro": LOBO, "pelo": PELO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada"}, {"pelo": BAYO, "barda": ""}],
	["horseman", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", Color(0.44, 0.24, 0.14)], "falda": ["equipo", R.EQ, 0.18], "brazo": ["equipo", R.EQ], "cana": 0.7, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.NEGRO * 1.5, "arma": "sable", "escudo": "redondo"}, {"pelo": Color(0.62, 0.54, 0.42), "barda": "manta"}],
	["horseman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.19], "orla": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.7, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.EQ, "arma": "lanza", "pendon": true, "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.36, 0.23, 0.13), "barda": "manta"}],
	["horseman", 5, {"torso": ["tela", CIELO], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.19], "capa": ["cuero", LOBO, 0.26], "cinto": AZAFRAN, "brazo": ["tela", CIELO], "cana": 0.8, "bota": R.NEGRO, "correas": F.CUERO, "cabeza": "papaja", "pelo_gorro": LOBO * 1.2, "pelo": PELO, "arma": "sable"}, {"pelo": Color(0.62, 0.54, 0.42), "barda": "manta"}],
	["knight", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.17], "hombros": ["laminas", F.ACERO], "brazo": ["acero", F.ACERO], "cana": 0.7, "cabeza": "conico", "cofia": F.ACERO * 0.7, "pluma": R.EQ, "arma": "lanza_caballeria", "borla": true, "ataque": "estocada"}, {"pelo": Color(0.16, 0.11, 0.09), "barda": "placas"}],
	["knight", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.ORO], "falda": ["laminas", F.ACERO, 0.18], "capa": ["equipo", R.EQ, 0.28], "hombros": ["laminas", R.ORO], "brazo": ["malla", F.MALLA], "cana": 0.7, "cabeza": "conico", "casco": R.ORO, "pluma": R.EQ, "arma": "lanza_caballeria", "pendon": true, "borla": true, "ataque": "estocada"}, {"pelo": Color(0.36, 0.23, 0.13), "barda": "placas"}],
	["knight", 5, {"torso": ["tela", AZAFRAN], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.19], "orla": R.ORO, "hombros": ["cuero", LOBO], "brazo": ["tela", AZAFRAN], "cana": 0.85, "bota": R.NEGRO, "cabeza": "piel", "casco": AZAFRAN, "pelo_gorro": R.NEGRO * 1.5, "pluma": R.EQ, "pelo": PELO, "arma": "lanza_caballeria", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.16, 0.11, 0.09), "barda": "manta"}],
	["mangudai", 3, {"torso": ["tela", CIELO], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "cinto": AZAFRAN, "capa": ["cuero", LOBO, 0.18], "brazo": ["tela", CIELO], "cana": 0.7, "cabeza": "piel", "casco": R.EQ, "pelo_gorro": LOBO, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.70, 0.62, 0.48), "crin": Color(0.22, 0.16, 0.12), "barda": "manta"}],
	["mangudai", 4, {"torso": ["tela", CIELO], "sobre": ["laminas", Color(0.44, 0.24, 0.14)], "falda": ["equipo", R.EQ, 0.19], "orla": AZAFRAN, "hombros": ["laminas", Color(0.44, 0.24, 0.14)], "brazo": ["tela", CIELO], "cana": 0.7, "cabeza": "conico", "cofia": Color(0.34, 0.20, 0.13), "pluma": R.EQ, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.70, 0.62, 0.48), "crin": Color(0.22, 0.16, 0.12), "barda": "gualdrapa"}],
	["khan", 2, {"torso": ["tela", FIELTRO], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.19], "orla": R.ORO, "capa": ["cuero", Color(0.72, 0.66, 0.56), 0.30], "hombros": ["cuero", Color(0.72, 0.66, 0.56)], "brazo": ["tela", FIELTRO], "cana": 0.7, "cabeza": "piel", "casco": R.EQ, "pelo_gorro": Color(0.72, 0.66, 0.56), "pluma": R.ORO, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.82, 0.79, 0.74), "crin": Color(0.60, 0.56, 0.50), "barda": "manta"}],
	["khan", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.ORO], "falda": ["equipo", R.EQ, 0.20], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34], "hombros": ["cuero", Color(0.72, 0.66, 0.56)], "brazo": ["equipo", R.EQ], "cana": 0.7, "bota": R.ROJO, "cabeza": "conico", "casco": R.ORO, "cofia": Color(0.34, 0.20, 0.13), "pluma": R.BLANCO, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.82, 0.79, 0.74), "crin": Color(0.60, 0.56, 0.50), "barda": "gualdrapa"}],
	["khan", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.ORO], "falda": ["laminas", R.ORO, 0.19], "capa": ["equipo", R.EQ, 0.36], "hombros": ["laminas", R.ORO], "brazo": ["malla", F.MALLA], "cana": 0.7, "bota": R.ROJO, "cabeza": "conico", "casco": R.ORO, "pluma": R.EQ, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.82, 0.79, 0.74), "crin": Color(0.60, 0.56, 0.50), "barda": "placas"}],
	["khan", 5, {"torso": ["tela", AZAFRAN], "sobre": ["equipo", R.EQ], "falda": ["tela", AZAFRAN, 0.20], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34], "hombros": ["cuero", Color(0.72, 0.66, 0.56)], "botones": true, "brazo": ["tela", AZAFRAN], "cana": 0.8, "bota": R.NEGRO, "cabeza": "piel", "casco": R.ORO, "pelo_gorro": R.NEGRO * 1.5, "pluma": R.BLANCO, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.82, 0.79, 0.74), "crin": Color(0.60, 0.56, 0.50), "barda": "gualdrapa"}],
	["khan", 6, {"torso": ["tela", Color(0.46, 0.39, 0.24)], "sobre": ["equipo", R.EQ], "falda": ["tela", Color(0.46, 0.39, 0.24), 0.14], "capa": ["equipo", R.EQ, 0.24], "correas": F.CUERO, "hombros": ["oro", R.ORO], "brazo": ["tela", Color(0.46, 0.39, 0.24)], "cana": 0.85, "bota": R.NEGRO, "cabeza": "papaja", "pelo_gorro": LOBO, "pelo": PELO, "arma": "arco", "ataque": "arco"}, {"pelo": Color(0.82, 0.79, 0.74), "crin": Color(0.60, 0.56, 0.50), "barda": "manta"}],

	["musketeer", 4, {"torso": ["equipo", R.EQ], "sobre": ["cuero", BAYO], "falda": ["equipo", R.EQ, 0.21], "orla": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.6, "correas": F.CUERO, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": LOBO, "pelo": PELO, "arma": "mosquete", "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, BAYO * 0.8, "piel", R.ROJO, {"pelo_gorro": R.NEGRO * 1.5, "pelo": PELO, "falda": ["equipo", R.EQ, 0.21], "cinto": AZAFRAN, "cana": 0.6}), {}],
	["soldier", 6, R.soldado(Color(0.48, 0.41, 0.26), PIEL), {}],

	["halberdier", 4, {"torso": ["malla", F.MALLA], "sobre": ["laminas", F.ACERO], "falda": ["laminas", R.ORO, 0.21], "hombros": ["laminas", R.ORO], "capa": ["equipo", R.EQ, 0.26], "cinto": AZAFRAN, "brazo": ["equipo", R.EQ], "cana": 0.6, "cabeza": "conico", "cofia": LOBO, "pluma": R.EQ, "pelo": PELO, "arma": "alabarda", "borla": true, "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.18], "hombros": ["cuero", LOBO], "cinto": AZAFRAN, "capa": ["equipo", R.EQ, 0.24], "brazo": ["equipo", R.EQ], "cana": 0.7, "cabeza": "conico", "cofia": F.ACERO * 0.7, "pluma": AZAFRAN, "pelo": PELO, "arma": "sable", "escudo": "rodela"}, {"pelo": BAYO, "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, BAYO * 0.8, "piel", R.ROJO, {"pelo_gorro": R.NEGRO * 1.5, "pelo": PELO, "falda": ["equipo", R.EQ, 0.22], "cinto": AZAFRAN, "cana": 0.6}), {}],
	["dragoon", 5, R.dragon(PIEL, BAYO * 0.8, "piel", CIELO, {"pelo_gorro": LOBO, "pelo": PELO, "falda": ["equipo", R.EQ, 0.18], "cinto": AZAFRAN, "hombros": ["cuero", LOBO], "correas": F.CUERO}), {"pelo": Color(0.46, 0.30, 0.17), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.48, 0.41, 0.26), PIEL), {}],
	["healer", 2, R.curandero(FIELTRO, PIEL, {"cabeza": "piel", "casco": CIELO, "pelo_gorro": LOBO, "pelo": PELO, "cinto": AZAFRAN, "cana": 0.6}), {}],
	["monk", 3, R.monje(Color(0.52, 0.14, 0.10), PIEL, "crin", {"cabeza": "calvo", "barba": false}), {}],
	["monk", 4, R.monje(Color(0.52, 0.14, 0.10), PIEL, "crin", {"cabeza": "piel", "casco": AZAFRAN * 1.2, "pelo_gorro": AZAFRAN, "pelo": PELO, "barba": false, "sobre": ["tela", AZAFRAN * 1.1], "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, BAYO * 0.8, "piel", R.ROJO, {"pelo_gorro": R.NEGRO * 1.5, "pelo": PELO}), {}],
	["medic", 6, R.sanitario(Color(0.48, 0.41, 0.26), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("mongolia", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "mongolia", TROPAS, clave, i, n)
