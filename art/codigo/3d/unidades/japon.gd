extends RefCounted
## Unidades japonesas en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.DORADA
const PELO := Color(0.07, 0.06, 0.06)
const INDIGO := Color(0.13, 0.18, 0.33)
const CANAMO := Color(0.66, 0.57, 0.42)
const LACA := Color(0.30, 0.09, 0.07)
const CAQUI := Color(0.56, 0.48, 0.28)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(Color(0.55, 0.42, 0.28), PIEL, {"cabeza": "mono", "pelo": PELO, "falda": ["cuero", Color(0.55, 0.42, 0.28), 0.17], "orla": R.EQ, "sobre": ["equipo", R.EQ]}), {}],
	["villager", 2, {"torso": ["tela", R.BLANCO], "falda": ["tela", R.BLANCO, 0.12], "cinto": R.EQ, "hombros": ["equipo", R.EQ], "brazo": ["tela", R.BLANCO], "pierna": ["tela", CANAMO], "cana": 0.3, "bota": Color(0.64, 0.52, 0.32), "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "metal": F.BRONCE}, {}],
	["villager", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.12], "brazo": ["equipo", R.EQ], "remangado": true, "pierna": ["tela", CANAMO], "cana": 0.35, "bota": Color(0.64, 0.52, 0.32), "cabeza": "cono", "casco": Color(0.70, 0.60, 0.38), "paja": true, "pelo": PELO, "barba": false, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", INDIGO], "sobre": ["equipo", R.EQ], "falda": ["tela", INDIGO, 0.13], "brazo": ["tela", INDIGO], "remangado": true, "pierna": ["piel", PIEL], "cana": 0.35, "bota": R.BLANCO * 0.8, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.13], "orla": R.BLANCO, "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.0, "bota": R.NEGRO, "cabeza": "sombrero", "casco": Color(0.70, 0.60, 0.38), "paja": true, "pelo": PELO, "barba": false, "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.50, 0.54, 0.58), PIEL, Color(0.90, 0.90, 0.88)), {}],
	["scout", 1, R.pieles(Color(0.55, 0.42, 0.28), PIEL, {"cabeza": "mono", "banda": true, "pelo": PELO, "capa": ["equipo", R.EQ, 0.28], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", R.BLANCO], "falda": ["equipo", R.EQ, 0.12], "capa": ["equipo", R.EQ, 0.28], "brazo": ["tela", R.BLANCO], "pierna": ["tela", CANAMO], "cana": 0.6, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "ataque": "estocada", "metal": F.BRONCE}, {"pelo": Color(0.46, 0.30, 0.17), "barda": ""}],
	["scout", 3, {"torso": ["tela", INDIGO], "sobre": ["equipo", R.EQ], "falda": ["tela", INDIGO, 0.14], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.6, "espalda": "estandarte", "cabeza": "cono", "casco": R.NEGRO * 1.5, "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.34, 0.21, 0.13), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.06], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.ROJO], "cana": 0.85, "bota": R.NEGRO, "correas": R.BLANCO, "botones": true, "cabeza": "quepis", "casco": INDIGO * 0.8, "pelo": PELO, "barba": false, "arma": "sable"}, {"pelo": Color(0.36, 0.21, 0.12), "barda": "manta"}],

	["clubman", 1, R.pieles(Color(0.55, 0.42, 0.28), PIEL, {"cabeza": "melena", "pelo": PELO, "hombros": ["cuero", R.PIELES], "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(Color(0.62, 0.50, 0.34), PIEL, {"cabeza": "mono", "banda": true, "pelo": PELO, "falda": ["cuero", Color(0.62, 0.50, 0.34), 0.16], "orla": R.EQ, "sobre": ["equipo", R.EQ], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["tela", R.BLANCO], "sobre": ["laminas", F.BRONCE], "falda": ["equipo", R.EQ, 0.14], "brazo": ["tela", R.BLANCO], "pierna": ["tela", CANAMO], "cana": 0.4, "bota": Color(0.64, 0.52, 0.32), "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {}],
	["spearman", 3, {"torso": ["tela", INDIGO], "sobre": ["laminas", R.NEGRO * 2.2], "falda": ["laminas", R.EQ, 0.14], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.5, "bota": R.NEGRO * 2.0, "cabeza": "cono", "casco": R.NEGRO * 1.8, "banda": true, "pelo": PELO, "barba": false, "arma": "guja", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["tela", INDIGO], "sobre": ["laminas", LACA], "falda": ["laminas", R.EQ, 0.15], "hombros": ["laminas", LACA], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.5, "bota": R.NEGRO * 2.0, "espalda": "estandarte", "cabeza": "cono", "casco": LACA, "banda": true, "pelo": PELO, "barba": false, "arma": "pica", "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", R.BLANCO], "falda": ["equipo", R.EQ, 0.14], "brazo": ["tela", R.BLANCO], "pierna": ["tela", CANAMO], "cana": 0.4, "bota": Color(0.64, 0.52, 0.32), "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "arco_largo", "ataque": "arco"}, {}],
	["archer", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.NEGRO * 2.2], "falda": ["laminas", R.EQ, 0.15], "brazo": ["equipo", R.EQ], "pierna": ["tela", INDIGO], "cana": 0.5, "bota": R.NEGRO * 2.0, "cabeza": "cono", "casco": R.NEGRO * 1.8, "banda": true, "pelo": PELO, "barba": false, "arma": "arco_largo", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["tela", INDIGO], "sobre": ["equipo", R.EQ], "falda": ["laminas", R.NEGRO * 2.2, 0.14], "brazo": ["tela", INDIGO], "pierna": ["tela", CANAMO], "cana": 0.5, "bota": R.NEGRO * 2.0, "cabeza": "cono", "casco": R.NEGRO * 1.8, "banda": true, "pelo": PELO, "barba": false, "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["tela", INDIGO], "sobre": ["laminas", LACA], "falda": ["laminas", R.EQ, 0.14], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.5, "bota": R.NEGRO * 2.0, "espalda": "estandarte", "cabeza": "cono", "casco": LACA, "banda": true, "pelo": PELO, "barba": false, "arma": "ballesta", "ataque": "ballesta"}, {}],

	["samurai", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.EQ], "falda": ["laminas", R.EQ, 0.17], "orla": R.ORO, "hombros": ["laminas", R.EQ], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.6, "bota": R.NEGRO * 2.0, "guante": R.NEGRO * 1.8, "cabeza": "kabuto", "casco": R.NEGRO * 1.9, "barba": false, "arma": "katana", "ataque": "dos_manos"}, {}],
	["samurai", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", LACA], "falda": ["laminas", LACA, 0.18], "orla": R.ORO, "hombros": ["laminas", R.EQ], "brazo": ["acero", R.NEGRO * 2.4], "pierna": ["tela", INDIGO], "cana": 0.6, "bota": R.NEGRO * 2.0, "guante": R.NEGRO * 1.8, "espalda": "estandarte", "cabeza": "kabuto", "casco": LACA, "barba": false, "arma": "katana", "ataque": "dos_manos"}, {}],

	["horseman", 2, {"torso": ["tela", R.BLANCO], "sobre": ["laminas", F.BRONCE], "falda": ["equipo", R.EQ, 0.12], "capa": ["equipo", R.EQ, 0.24], "brazo": ["tela", R.BLANCO], "pierna": ["tela", CANAMO], "cana": 0.6, "cabeza": "mono", "banda": true, "pelo": PELO, "barba": false, "arma": "lanza", "ataque": "estocada", "metal": Color(0.62, 0.44, 0.20)}, {"pelo": Color(0.46, 0.30, 0.17), "barda": ""}],
	["horseman", 3, {"torso": ["tela", INDIGO], "sobre": ["laminas", R.EQ], "falda": ["laminas", R.EQ, 0.14], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.6, "cabeza": "cono", "casco": R.NEGRO * 1.8, "banda": true, "pelo": PELO, "barba": false, "arma": "guja", "ataque": "estocada"}, {"pelo": Color(0.34, 0.21, 0.13), "barda": "manta"}],
	["horseman", 4, {"torso": ["tela", INDIGO], "sobre": ["laminas", LACA], "falda": ["laminas", LACA, 0.14], "hombros": ["laminas", R.EQ], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.6, "espalda": "estandarte", "cabeza": "cono", "casco": LACA, "banda": true, "pelo": PELO, "barba": false, "arma": "guja", "ataque": "estocada"}, {"pelo": Color(0.13, 0.10, 0.09), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.06], "brazo": ["equipo", R.EQ], "capa": ["tela", CAQUI, 0.18], "pierna": ["tela", R.ROJO], "cana": 0.9, "bota": R.NEGRO, "correas": F.CUERO, "botones": true, "cabeza": "quepis", "casco": CAQUI, "pelo": PELO, "barba": false, "arma": "sable"}, {"pelo": Color(0.22, 0.14, 0.10), "barda": "manta"}],
	["knight", 3, {"torso": ["equipo", R.EQ], "sobre": ["laminas", R.EQ], "falda": ["laminas", R.EQ, 0.16], "hombros": ["laminas", R.EQ], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.6, "bota": R.NEGRO * 2.0, "guante": R.NEGRO * 1.8, "cabeza": "kabuto", "casco": R.NEGRO * 1.9, "barba": false, "arma": "guja", "ataque": "estocada"}, {"pelo": Color(0.16, 0.11, 0.09), "barda": "gualdrapa"}],
	["knight", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", LACA], "falda": ["laminas", LACA, 0.17], "hombros": ["laminas", R.EQ], "brazo": ["acero", R.NEGRO * 2.4], "pierna": ["tela", INDIGO], "cana": 0.6, "bota": R.NEGRO * 2.0, "guante": R.NEGRO * 1.8, "espalda": "estandarte", "cabeza": "kabuto", "casco": LACA, "barba": false, "arma": "lanza_caballeria", "ataque": "estocada"}, {"pelo": Color(0.70, 0.66, 0.60), "crin": Color(0.30, 0.26, 0.23), "barda": "gualdrapa"}],
	["knight", 5, {"torso": ["tela", INDIGO], "sobre": ["equipo", R.EQ], "falda": ["tela", INDIGO, 0.07], "hombros": ["oro", R.ORO], "botones": true, "brazo": ["tela", INDIGO], "pierna": ["tela", R.BLANCO], "cana": 0.95, "bota": R.NEGRO, "guante": R.BLANCO, "cabeza": "quepis", "casco": INDIGO * 0.7, "pluma": R.BLANCO, "pelo": PELO, "arma": "sable"}, {"pelo": Color(0.70, 0.66, 0.60), "barda": "manta"}],

	["musketeer", 4, {"torso": ["tela", INDIGO], "sobre": ["laminas", R.NEGRO * 2.2], "falda": ["laminas", R.EQ, 0.14], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.5, "bota": R.NEGRO * 2.0, "correas": R.ORO, "espalda": "estandarte", "cabeza": "cono", "casco": R.NEGRO * 1.8, "banda": true, "pelo": PELO, "barba": false, "arma": "mosquete", "ataque": "fusil"}, {}],
	["ozutsu", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", LACA], "falda": ["laminas", R.EQ, 0.17], "orla": R.ORO, "hombros": ["laminas", LACA], "brazo": ["tela", INDIGO], "pierna": ["tela", CANAMO], "cana": 0.5, "bota": R.NEGRO * 2.0, "cabeza": "mono", "banda": true, "pelo": PELO, "arma": "canon_mano", "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, CAQUI, "quepis", CAQUI, {"cana": 0.5, "bota": CAQUI * 0.7, "pelo": PELO}), {}],
	["soldier", 6, R.soldado(Color(0.32, 0.33, 0.21), PIEL), {}],

	["halberdier", 4, {"torso": ["tela", INDIGO], "sobre": ["laminas", R.NEGRO * 2.4], "falda": ["laminas", R.EQ, 0.18], "orla": R.ORO, "hombros": ["laminas", R.EQ], "brazo": ["tela", INDIGO], "pierna": ["tela", INDIGO], "cana": 0.6, "bota": R.NEGRO * 2.0, "guante": R.NEGRO * 1.8, "cabeza": "kabuto", "casco": R.NEGRO * 2.2, "barba": false, "arma": "alabarda", "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["equipo", R.EQ], "sobre": ["acero", F.ACERO], "falda": ["laminas", R.NEGRO * 2.4, 0.16], "hombros": ["laminas", R.EQ], "cinto": R.ORO, "brazo": ["acero", R.NEGRO * 2.4], "pierna": ["tela", INDIGO], "cana": 0.7, "bota": R.NEGRO * 2.0, "guante": R.NEGRO * 1.8, "capa": ["equipo", R.EQ, 0.24], "cabeza": "kabuto", "casco": F.ACERO * 0.8, "barba": false, "arma": "katana"}, {"pelo": Color(0.24, 0.14, 0.09), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, CAQUI, "quepis", CAQUI, {"cana": 0.5, "bota": CAQUI * 0.7, "pelo": PELO}), {}],
	["dragoon", 5, R.dragon(PIEL, CAQUI, "quepis", CAQUI, {"pelo": PELO, "barba": false, "correas": F.CUERO}), {"pelo": Color(0.34, 0.21, 0.13), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.32, 0.33, 0.21), PIEL), {}],
	["healer", 2, R.curandero(R.BLANCO, PIEL, {"cabeza": "mono", "pelo": PELO, "barba": false, "pierna": ["tela", INDIGO]}), {}],
	["monk", 3, R.monje(R.GRIS * 0.9, PIEL, "anillos", {"cabeza": "cono", "casco": Color(0.70, 0.58, 0.36), "paja": true, "banda": false, "pelo": PELO, "barba": false}), {}],
	["monk", 4, R.monje(INDIGO, PIEL, "anillos", {"cabeza": "calvo", "barba": false, "sobre": ["tela", Color(0.74, 0.48, 0.16)], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, CAQUI, "quepis", CAQUI, {"pelo": PELO, "barba": false}), {}],
	["medic", 6, R.sanitario(Color(0.32, 0.33, 0.21), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("japon", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "japon", TROPAS, clave, i, n)
