extends RefCounted
## Unidades chinas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.DORADA
const PELO := Color(0.07, 0.06, 0.06)
const ANIL := Color(0.17, 0.25, 0.42)
const JADE := Color(0.20, 0.38, 0.31)
const CANAMO := Color(0.68, 0.58, 0.40)
const CARMIN := Color(0.60, 0.12, 0.09)
const LACA := Color(0.24, 0.10, 0.08)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(Color(0.60, 0.48, 0.30), PIEL, {"cabeza": "mono", "pelo": PELO, "barba": false, "torso": ["piel", PIEL], "falda": ["equipo", R.EQ, 0.13]}), {}],
	["villager", 2, {"torso": ["tela", CANAMO], "sobre": ["equipo", R.EQ], "falda": ["tela", CANAMO, 0.17], "cinto": R.EQ, "orla": R.EQ, "brazo": ["tela", CANAMO], "pierna": ["tela", CANAMO * 0.8], "cana": 0.0, "bota": Color(0.30, 0.22, 0.15), "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "metal": F.BRONCE}, {}],
	["villager", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "orla": R.CREMA, "brazo": ["equipo", R.EQ], "remangado": true, "pierna": ["tela", R.CREMA * 0.9], "cana": 0.3, "bota": Color(0.22, 0.17, 0.13), "cabeza": "cono", "casco": Color(0.74, 0.62, 0.36), "paja": true, "pelo": PELO, "barba": false, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", ANIL], "sobre": ["equipo", R.EQ], "falda": ["tela", ANIL, 0.13], "brazo": ["tela", ANIL], "pierna": ["tela", R.BLANCO * 0.85], "cana": 0.35, "bota": R.NEGRO, "cabeza": "cono", "casco": Color(0.74, 0.62, 0.36), "paja": true, "banda": true, "pelo": PELO, "barba": false, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.10], "botones": true, "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.16, 0.19, 0.28)], "cana": 0.0, "bota": R.NEGRO, "cabeza": "cono", "casco": Color(0.70, 0.58, 0.33), "paja": true, "pelo": PELO, "barba": false, "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.18, 0.27, 0.44), PIEL, Color(0.80, 0.14, 0.08)), {}],
	["scout", 1, R.pieles(Color(0.60, 0.48, 0.30), PIEL, {"cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "capa": ["equipo", R.EQ, 0.28], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", CANAMO], "falda": ["tela", CANAMO, 0.14], "capa": ["equipo", R.EQ, 0.28], "cinto": R.EQ, "brazo": ["tela", CANAMO], "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "ataque": "estocada", "metal": F.BRONCE}, {"pelo": Color(0.52, 0.34, 0.19), "barda": ""}],
	["scout", 3, {"torso": ["tela", JADE], "falda": ["tela", JADE, 0.15], "capa": ["equipo", R.EQ, 0.32], "brazo": ["tela", JADE], "cana": 0.8, "bota": R.NEGRO, "cabeza": "cono", "casco": Color(0.70, 0.58, 0.33), "paja": true, "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.62, 0.56, 0.48), "barda": "manta"}],
	["scout", 5, {"torso": ["tela", ANIL], "sobre": ["equipo", R.EQ], "falda": ["tela", ANIL, 0.16], "brazo": ["tela", ANIL], "cana": 0.8, "bota": R.NEGRO, "cabeza": "cono", "casco": CARMIN, "banda": false, "paja": true, "pelo": PELO, "barba": false, "arma": "sable"}, {"pelo": Color(0.42, 0.26, 0.15), "barda": "manta"}],

	["clubman", 1, R.pieles(Color(0.60, 0.48, 0.30), PIEL, {"cabeza": "mono", "pelo": PELO, "banda": true, "barba": false, "hombros": ["cuero", R.PIELES], "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(Color(0.52, 0.40, 0.25), PIEL, {"cabeza": "mono", "pelo": PELO, "banda": true, "barba": false, "torso": ["piel", PIEL], "falda": ["equipo", R.EQ, 0.13], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["tela", CANAMO], "sobre": ["laminas", F.BRONCE], "falda": ["equipo", R.EQ, 0.15], "brazo": ["tela", CANAMO], "pierna": ["tela", CARMIN], "cana": 0.0, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "borla": true, "escudo": "redondo", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {}],
	["spearman", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.15], "hombros": ["laminas", F.ACERO], "brazo": ["equipo", R.EQ], "pierna": ["tela", CARMIN], "cana": 0.5, "bota": R.NEGRO, "cabeza": "conico", "cofia": Color(0.38, 0.16, 0.10), "pluma": CARMIN, "barba": false, "arma": "lanza", "borla": true, "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.ORO], "falda": ["equipo", R.EQ, 0.20], "orla": R.ORO, "hombros": ["laminas", R.ORO], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.BLANCO * 0.8], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "cofia": LACA, "pluma": R.EQ, "barba": false, "arma": "guja", "borla": true, "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", CANAMO], "falda": ["equipo", R.EQ, 0.16], "orla": R.CREMA, "brazo": ["tela", CANAMO], "pierna": ["tela", CARMIN], "cana": 0.0, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "arco", "ataque": "arco"}, {}],
	["archer", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", LACA], "falda": ["equipo", R.EQ, 0.17], "orla": R.CREMA, "brazo": ["equipo", R.EQ], "pierna": ["tela", R.CREMA], "cana": 0.5, "bota": R.NEGRO, "cabeza": "conico", "cofia": LACA, "barba": false, "arma": "arco", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["tela", JADE], "sobre": ["equipo", R.EQ], "falda": ["tela", JADE, 0.17], "brazo": ["tela", JADE], "pierna": ["tela", R.CREMA], "cana": 0.5, "bota": R.NEGRO, "cabeza": "cono", "casco": Color(0.40, 0.42, 0.45), "banda": true, "pelo": PELO, "barba": false, "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["tela", R.CREMA], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "cofia": LACA, "pluma": CARMIN, "barba": false, "arma": "ballesta", "ataque": "ballesta"}, {}],
	["zhuge_nu", 3, {"torso": ["tela", CARMIN], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "orla": R.ORO, "hombros": ["laminas", LACA * 1.6], "brazo": ["tela", CARMIN], "pierna": ["tela", R.CREMA], "cana": 0.5, "bota": R.NEGRO, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "repetidora", "ataque": "ballesta"}, {}],
	["zhuge_nu", 4, {"torso": ["tela", CARMIN], "sobre": ["laminas", R.ORO], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "hombros": ["laminas", R.ORO], "brazo": ["tela", CARMIN], "pierna": ["tela", R.CREMA], "cana": 0.6, "bota": R.NEGRO, "cabeza": "cono", "casco": Color(0.40, 0.42, 0.45), "banda": true, "pelo": PELO, "barba": false, "arma": "repetidora", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.19], "capa": ["equipo", R.EQ, 0.30], "hombros": ["laminas", F.ACERO], "brazo": ["equipo", R.EQ], "pierna": ["tela", CARMIN], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "cofia": F.ACERO * 0.7, "pluma": CARMIN, "barba": false, "arma": "sable", "escudo": "redondo"}, {}],
	["swordsman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.ORO], "falda": ["laminas", R.ORO, 0.21], "capa": ["equipo", R.EQ, 0.32], "hombros": ["laminas", R.ORO], "brazo": ["equipo", R.EQ], "pierna": ["tela", CARMIN], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "casco": R.ORO, "cofia": LACA, "pluma": R.EQ, "barba": false, "arma": "sable", "escudo": "redondo"}, {}],

	["horseman", 2, {"torso": ["tela", CANAMO], "sobre": ["laminas", F.BRONCE], "falda": ["equipo", R.EQ, 0.13], "capa": ["equipo", R.EQ, 0.24], "brazo": ["tela", CANAMO], "pierna": ["tela", CARMIN], "cana": 0.6, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "borla": true, "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {"pelo": Color(0.52, 0.34, 0.19), "barda": ""}],
	["horseman", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.16], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.CREMA], "cana": 0.8, "bota": R.NEGRO, "cabeza": "conico", "cofia": LACA, "pluma": CARMIN, "barba": false, "arma": "lanza", "borla": true, "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.62, 0.56, 0.48), "barda": "manta"}],
	["horseman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", LACA * 1.5], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "hombros": ["laminas", LACA * 1.5], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.CREMA], "cana": 0.8, "bota": R.NEGRO, "cabeza": "conico", "cofia": LACA, "pluma": R.EQ, "barba": false, "arma": "sable", "escudo": "redondo"}, {"pelo": Color(0.36, 0.22, 0.13), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "orla": R.ORO, "botones": true, "brazo": ["equipo", R.EQ], "pierna": ["tela", ANIL], "cana": 0.85, "bota": R.NEGRO, "correas": F.CUERO, "cabeza": "piel", "casco": CARMIN, "pelo_gorro": R.NEGRO * 1.4, "pelo": PELO, "barba": false, "arma": "sable"}, {"pelo": Color(0.70, 0.66, 0.60), "barda": "manta"}],
	["knight", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.17], "capa": ["equipo", R.EQ, 0.30], "hombros": ["laminas", F.ACERO], "brazo": ["acero", F.ACERO], "pierna": ["malla", F.MALLA], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "cofia": F.ACERO * 0.7, "pluma": CARMIN, "barba": false, "arma": "lanza_caballeria", "borla": true, "ataque": "estocada"}, {"pelo": Color(0.20, 0.13, 0.10), "barda": "placas"}],
	["knight", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.ORO], "falda": ["laminas", R.ORO, 0.19], "capa": ["equipo", R.EQ, 0.32], "hombros": ["laminas", R.ORO], "brazo": ["equipo", R.EQ], "pierna": ["oro", R.ORO], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "casco": R.ORO, "cofia": LACA, "pluma": R.EQ, "barba": false, "arma": "guja", "borla": true, "ataque": "estocada"}, {"pelo": Color(0.74, 0.70, 0.64), "crin": Color(0.40, 0.36, 0.32), "barda": "placas"}],
	["knight", 5, {"torso": ["tela", CARMIN], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "hombros": ["oro", R.ORO], "botones": true, "brazo": ["tela", CARMIN], "pierna": ["tela", R.CREMA], "cana": 0.85, "bota": R.NEGRO, "cabeza": "conico", "casco": R.ORO, "cofia": CARMIN, "pluma": R.EQ, "barba": false, "arma": "lanza_caballeria", "pendon": true, "ataque": "estocada"}, {"pelo": Color(0.74, 0.70, 0.64), "crin": Color(0.40, 0.36, 0.32), "barda": "gualdrapa"}],

	["musketeer", 4, {"torso": ["tela", CARMIN], "sobre": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.17], "orla": R.ORO, "brazo": ["tela", CARMIN], "pierna": ["tela", R.CREMA], "cana": 0.6, "bota": R.NEGRO, "correas": F.CUERO, "cabeza": "cono", "casco": Color(0.40, 0.42, 0.45), "banda": true, "pelo": PELO, "barba": false, "arma": "mosquete", "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, ANIL, "cono", Color(0.72, 0.60, 0.35), {"paja": true, "pelo": PELO, "falda": ["equipo", R.EQ, 0.14], "cana": 0.35, "sobre": ["tela", ANIL], "botones": false}), {}],
	["soldier", 6, R.soldado(Color(0.35, 0.39, 0.20), PIEL), {}],

	["official", 1, R.pieles(Color(0.60, 0.48, 0.30), PIEL, {"falda": ["equipo", R.EQ, 0.30], "sobre": ["equipo", R.EQ], "cabeza": "mono", "pelo": Color(0.55, 0.53, 0.50), "banda": false, "hombros": ["cuero", Color(0.66, 0.50, 0.34)], "arma": ""}), {}],
	["official", 2, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.33], "orla": R.CREMA, "cinto": CARMIN, "brazo": ["equipo", R.EQ], "pierna": ["equipo", R.EQ], "cana": 0.0, "bota": R.NEGRO, "cabeza": "mono", "pelo": PELO, "arma": ""}, {}],
	["official", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.35], "orla": R.ORO, "cinto": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["equipo", R.EQ], "cana": 0.0, "bota": R.NEGRO, "cabeza": "mandarin", "casco": R.NEGRO * 1.3, "pelo": PELO, "arma": ""}, {}],
	["official", 4, {"torso": ["equipo", R.EQ], "sobre": ["oro", R.ORO], "falda": ["equipo", R.EQ, 0.35], "orla": R.ORO, "cinto": CARMIN, "hombros": ["tela", CARMIN], "brazo": ["equipo", R.EQ], "pierna": ["equipo", R.EQ], "cana": 0.0, "bota": R.NEGRO, "cabeza": "mandarin", "casco": R.NEGRO * 1.3, "pelo": Color(0.55, 0.53, 0.50), "arma": ""}, {}],
	["official", 5, {"torso": ["tela", ANIL * 0.8], "sobre": ["equipo", R.EQ], "falda": ["tela", ANIL * 0.8, 0.34], "orla": R.ORO, "brazo": ["tela", ANIL * 0.8], "pierna": ["tela", ANIL], "cana": 0.0, "bota": R.NEGRO, "botones": true, "cabeza": "piel", "casco": CARMIN, "pelo_gorro": R.NEGRO * 1.4, "pelo": PELO, "arma": ""}, {}],
	["official", 6, {"torso": ["tela", R.GRIS * 0.6], "sobre": ["equipo", R.EQ], "falda": ["tela", R.GRIS * 0.6, 0.09], "botones": true, "brazo": ["tela", R.GRIS * 0.6], "pierna": ["tela", R.GRIS * 0.6], "cana": 0.0, "bota": R.NEGRO, "cabeza": "pelo", "pelo": PELO, "barba": false, "arma": ""}, {}],

	["halberdier", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", R.ORO, 0.21], "hombros": ["laminas", R.ORO], "capa": ["equipo", R.EQ, 0.28], "brazo": ["acero", F.ACERO], "pierna": ["tela", CARMIN], "cana": 0.6, "bota": R.NEGRO, "cabeza": "conico", "casco": R.ORO, "cofia": F.ACERO * 0.7, "pluma": CARMIN, "barba": false, "arma": "alabarda", "borla": true, "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.18], "hombros": ["laminas", F.ACERO], "cinto": R.ORO, "capa": ["equipo", R.EQ, 0.28], "brazo": ["equipo", R.EQ], "pierna": ["tela", CARMIN], "cana": 0.8, "bota": R.NEGRO, "cabeza": "conico", "cofia": LACA, "pluma": R.EQ, "barba": false, "arma": "sable", "escudo": "rodela"}, {"pelo": Color(0.34, 0.20, 0.12), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, ANIL, "cono", Color(0.72, 0.60, 0.35), {"paja": true, "pelo": PELO, "cana": 0.35}), {}],
	["dragoon", 5, R.dragon(PIEL, ANIL, "piel", CARMIN, {"pelo_gorro": R.NEGRO * 1.4, "pelo": PELO, "barba": false, "falda": ["equipo", R.EQ, 0.16], "correas": F.CUERO}), {"pelo": Color(0.40, 0.25, 0.14), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.35, 0.39, 0.20), PIEL), {}],
	["healer", 2, R.curandero(CANAMO, PIEL, {"cabeza": "cono", "casco": Color(0.72, 0.60, 0.35), "paja": true, "pelo": PELO}), {}],
	["monk", 3, R.monje(Color(0.78, 0.50, 0.14), PIEL, "anillos", {"cabeza": "calvo", "barba": false}), {}],
	["monk", 4, R.monje(Color(0.78, 0.50, 0.14), PIEL, "anillos", {"cabeza": "calvo", "barba": false, "sobre": ["tela", CARMIN], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, ANIL, "piel", CARMIN, {"pelo_gorro": R.NEGRO * 1.4, "pelo": PELO, "cana": 0.0}), {}],
	["medic", 6, R.sanitario(Color(0.35, 0.39, 0.20), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "nest_of_bees": [4], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("china", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "china", TROPAS, clave, i, n)
