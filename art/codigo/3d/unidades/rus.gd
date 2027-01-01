extends RefCounted
## Unidades rus en cada edad.
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const F := preload("res://art/codigo/3d/figura.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const PIEL := R.CLARA
const RUBIO := Color(0.52, 0.34, 0.15)
const LINO := Color(0.80, 0.74, 0.62)
const OSO := Color(0.28, 0.18, 0.11)
const CAMPO := Color(0.42, 0.43, 0.27)
## [tipo, edad, traje, montura]. Sin montura es de a pie.
var TROPAS := [
	["villager", 1, R.pieles(OSO * 1.5, PIEL, {"pelo": RUBIO, "cabeza": "piel", "casco": OSO * 1.3, "pelo_gorro": OSO * 2.0, "pierna": ["cuero", OSO * 1.7], "brazo": ["cuero", OSO * 1.7], "capa": ["equipo", R.EQ, 0.18]}), {}],
	["villager", 2, {"torso": ["tela", LINO], "falda": ["tela", LINO, 0.15], "orla": R.ROJO, "cinto": R.EQ, "brazo": ["tela", LINO], "hombros": ["equipo", R.EQ], "pierna": ["tela", Color(0.46, 0.40, 0.32)], "cana": 0.5, "bota": Color(0.64, 0.50, 0.30), "cabeza": "melena", "pelo": RUBIO, "metal": Color(0.34, 0.35, 0.37)}, {}],
	["villager", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "orla": LINO, "brazo": ["equipo", R.EQ], "pierna": ["tela", LINO * 0.8], "cana": 0.5, "bota": Color(0.64, 0.50, 0.30), "cabeza": "piel", "casco": Color(0.48, 0.34, 0.20), "pelo_gorro": OSO, "pelo": RUBIO, "metal": Color(0.36, 0.37, 0.39)}, {}],
	["villager", 4, {"torso": ["tela", LINO], "sobre": ["cuero", Color(0.60, 0.44, 0.27)], "falda": ["equipo", R.EQ, 0.15], "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.24, 0.28, 0.38)], "cana": 0.7, "bota": F.CUERO, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": OSO, "pelo": RUBIO, "metal": F.ACERO}, {}],
	["villager", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.14], "sobre": ["tela", Color(0.24, 0.21, 0.19)], "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.24, 0.24, 0.26)], "cana": 0.8, "bota": R.NEGRO, "cabeza": "gorra", "casco": Color(0.14, 0.15, 0.19), "pelo": RUBIO, "metal": F.ACERO}, {}],
	["villager", 6, R.obrero(Color(0.24, 0.30, 0.36), PIEL, Color(0.86, 0.34, 0.08)), {}],
	["scout", 1, R.pieles(OSO * 1.5, PIEL, {"cabeza": "piel_lobo", "casco": Color(0.44, 0.42, 0.40), "capa": ["equipo", R.EQ, 0.30], "pierna": ["cuero", OSO * 1.7], "arma": "lanza", "ataque": "estocada"}), {}],
	["scout", 2, {"torso": ["tela", LINO], "falda": ["tela", LINO, 0.12], "orla": R.ROJO, "capa": ["equipo", R.EQ, 0.30], "brazo": ["tela", LINO], "cabeza": "melena", "pelo": RUBIO, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.56, 0.42, 0.26), "barda": ""}],
	["scout", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.14], "capa": ["cuero", OSO * 1.3, 0.28], "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.40, 0.34, 0.26)], "cana": 0.8, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": OSO, "arma": "lanza", "ataque": "estocada"}, {"pelo": Color(0.40, 0.24, 0.13), "barda": "manta"}],
	["scout", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.22, 0.25, 0.34)], "cana": 0.9, "bota": R.NEGRO, "correas": F.CUERO, "cabeza": "papaja", "pelo_gorro": Color(0.62, 0.60, 0.56), "arma": "sable"}, {"pelo": Color(0.42, 0.25, 0.13), "barda": "manta"}],

	["clubman", 1, R.pieles(OSO * 1.4, PIEL, {"cabeza": "piel_lobo", "casco": OSO * 1.2, "pelo": RUBIO, "pierna": ["cuero", OSO * 1.8], "capa": ["equipo", R.EQ, 0.16], "arma": "garrote"}), {}],
	["slinger", 1, R.pieles(OSO * 1.9, PIEL, {"cabeza": "piel", "casco": OSO * 1.5, "pelo_gorro": OSO * 2.2, "sobre": ["equipo", R.EQ], "arma": "honda", "ataque": "honda"}), {}],

	["spearman", 2, {"torso": ["tela", LINO], "sobre": ["cuero", F.CUERO * 1.6], "falda": ["equipo", R.EQ, 0.14], "brazo": ["tela", LINO], "pierna": ["tela", Color(0.46, 0.40, 0.32)], "cana": 0.5, "bota": Color(0.64, 0.50, 0.30), "cabeza": "normando", "pelo": RUBIO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada", "metal": Color(0.46, 0.47, 0.49)}, {}],
	["spearman", 3, {"torso": ["malla", F.MALLA], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.16], "orla": R.ORO, "brazo": ["malla", F.MALLA], "pierna": ["tela", R.ROJO], "cana": 0.7, "cabeza": "conico", "arma": "lanza", "escudo": "cometa", "ataque": "estocada"}, {}],
	["spearman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.20], "orla": LINO, "brazo": ["equipo", R.EQ], "pierna": ["tela", LINO], "cana": 0.8, "bota": R.ROJO, "cabeza": "conico", "arma": "berdiche", "ataque": "estocada"}, {}],

	["archer", 2, {"torso": ["tela", LINO], "falda": ["equipo", R.EQ, 0.13], "brazo": ["tela", LINO], "pierna": ["tela", Color(0.46, 0.40, 0.32)], "cana": 0.5, "bota": Color(0.64, 0.50, 0.30), "cabeza": "melena", "pelo": RUBIO, "arma": "arco", "ataque": "arco"}, {}],
	["archer", 3, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.16], "orla": LINO, "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.40, 0.34, 0.26)], "cana": 0.6, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": OSO, "arma": "arco", "ataque": "arco"}, {}],
	["crossbowman", 3, {"torso": ["malla", F.MALLA], "falda": ["equipo", R.EQ, 0.15], "sobre": ["equipo", R.EQ], "brazo": ["malla", F.MALLA], "pierna": ["tela", LINO * 0.8], "cana": 0.6, "cabeza": "conico", "arma": "ballesta", "ataque": "ballesta"}, {}],
	["crossbowman", 4, {"torso": ["equipo", R.EQ], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.18], "brazo": ["equipo", R.EQ], "pierna": ["tela", LINO], "cana": 0.8, "bota": F.CUERO, "cabeza": "capacete", "arma": "ballesta", "ataque": "ballesta"}, {}],

	["swordsman", 3, {"torso": ["malla", F.MALLA], "sobre": ["laminas", F.ACERO], "falda": ["laminas", F.ACERO, 0.17], "capa": ["equipo", R.EQ, 0.32], "brazo": ["malla", F.MALLA], "pierna": ["tela", R.ROJO], "cana": 0.7, "hombros": ["laminas", F.ACERO], "cabeza": "conico", "casco": R.ORO * 0.95, "arma": "espada", "escudo": "cometa"}, {}],
	["swordsman", 4, {"torso": ["malla", F.MALLA], "sobre": ["acero", F.ACERO], "falda": ["malla", F.MALLA, 0.20], "capa": ["equipo", R.EQ, 0.32], "brazo": ["malla", F.MALLA], "guante": F.ACERO, "pierna": ["tela", R.ROJO], "cana": 0.8, "bota": Color(0.55, 0.40, 0.18), "hombros": ["acero", F.ACERO], "cabeza": "conico", "pluma": R.EQ, "arma": "sable", "escudo": "redondo"}, {}],

	["horseman", 2, {"torso": ["tela", LINO], "sobre": ["cuero", F.CUERO * 1.6], "falda": ["equipo", R.EQ, 0.12], "capa": ["equipo", R.EQ, 0.26], "brazo": ["tela", LINO], "pierna": ["tela", Color(0.46, 0.40, 0.32)], "cana": 0.6, "cabeza": "normando", "pelo": RUBIO, "arma": "lanza", "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.56, 0.42, 0.26), "barda": ""}],
	["horseman", 3, {"torso": ["malla", F.MALLA], "falda": ["equipo", R.EQ, 0.15], "sobre": ["equipo", R.EQ], "brazo": ["malla", F.MALLA], "pierna": ["tela", R.ROJO], "cana": 0.8, "cabeza": "conico", "arma": "lanza", "escudo": "cometa", "ataque": "estocada"}, {"pelo": Color(0.40, 0.24, 0.13), "barda": "manta"}],
	["horseman", 4, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "orla": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["tela", LINO], "cana": 0.9, "bota": R.ROJO, "cabeza": "piel", "casco": R.ROJO, "pelo_gorro": OSO, "pluma": R.BLANCO, "arma": "sable", "escudo": "redondo"}, {"pelo": Color(0.72, 0.68, 0.62), "barda": "manta"}],
	["horseman", 5, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.18], "capa": ["cuero", R.NEGRO * 1.6, 0.34], "brazo": ["equipo", R.EQ], "pierna": ["tela", Color(0.18, 0.20, 0.28)], "cana": 0.9, "bota": R.NEGRO, "correas": F.CUERO, "cabeza": "papaja", "pelo_gorro": R.NEGRO * 1.4, "arma": "sable"}, {"pelo": Color(0.30, 0.17, 0.09), "barda": "manta"}],
	["knight", 3, {"torso": ["malla", F.MALLA], "sobre": ["laminas", R.ORO], "falda": ["laminas", F.ACERO, 0.16], "capa": ["equipo", R.EQ, 0.34], "brazo": ["malla", F.MALLA], "pierna": ["malla", F.MALLA], "cana": 0.6, "bota": R.ROJO, "hombros": ["laminas", F.ACERO], "cabeza": "conico", "casco": R.ORO, "arma": "lanza_caballeria", "pendon": true, "escudo": "cometa", "ataque": "estocada"}, {"pelo": Color(0.72, 0.68, 0.62), "crin": Color(0.42, 0.38, 0.34), "barda": "gualdrapa"}],
	["knight", 4, {"torso": ["malla", F.MALLA], "sobre": ["acero", F.ACERO], "falda": ["malla", F.MALLA, 0.18], "capa": ["equipo", R.EQ, 0.34], "brazo": ["malla", F.MALLA], "guante": F.ACERO, "pierna": ["malla", F.MALLA], "cana": 0.6, "bota": R.ROJO, "hombros": ["oro", R.ORO], "cabeza": "conico", "casco": R.ORO, "pluma": R.EQ, "arma": "lanza_caballeria", "pendon": true, "escudo": "redondo", "ataque": "estocada"}, {"pelo": Color(0.16, 0.11, 0.09), "barda": "gualdrapa"}],
	["knight", 5, {"torso": ["tela", R.BLANCO], "sobre": ["oro", R.ORO], "falda": ["equipo", R.EQ, 0.06], "hombros": ["equipo", R.EQ], "brazo": ["tela", R.BLANCO], "pierna": ["tela", R.BLANCO], "cana": 0.98, "bota": R.NEGRO, "guante": R.BLANCO, "cabeza": "coracero", "casco": R.ORO, "pluma": R.BLANCO, "arma": "sable"}, {"pelo": Color(0.12, 0.08, 0.07), "barda": "manta"}],
	["warrior_monk", 3, {"torso": ["tela", R.NEGRO * 1.8], "sobre": ["malla", F.MALLA], "falda": ["tela", R.NEGRO * 1.8, 0.22], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34], "brazo": ["tela", R.NEGRO * 1.8], "pierna": ["tela", R.NEGRO * 1.8], "cana": 0.6, "cabeza": "cogulla", "casco": R.NEGRO * 1.7, "pelo": Color(0.46, 0.40, 0.34), "arma": "maza", "escudo": "cometa"}, {"pelo": Color(0.72, 0.68, 0.62), "crin": Color(0.42, 0.38, 0.34), "barda": "manta"}],
	["warrior_monk", 4, {"torso": ["tela", R.NEGRO * 1.8], "sobre": ["laminas", F.ACERO], "falda": ["tela", R.NEGRO * 1.8, 0.22], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.36], "hombros": ["laminas", F.ACERO], "brazo": ["malla", F.MALLA], "pierna": ["tela", R.NEGRO * 1.8], "cana": 0.6, "cabeza": "cogulla", "casco": R.NEGRO * 1.7, "pelo": Color(0.60, 0.56, 0.50), "arma": "maza", "escudo": "cometa"}, {"pelo": Color(0.80, 0.77, 0.72), "crin": Color(0.52, 0.48, 0.44), "barda": "gualdrapa"}],

	["strelets", 4, {"torso": ["equipo", R.EQ], "falda": ["equipo", R.EQ, 0.24], "orla": R.ORO, "brazo": ["equipo", R.EQ], "pierna": ["tela", LINO], "cana": 0.8, "bota": Color(0.72, 0.52, 0.16), "correas": Color(0.60, 0.42, 0.22), "botones": true, "cabeza": "piel", "casco": R.EQ, "pelo_gorro": OSO, "pelo": RUBIO, "arma": "mosquete", "ataque": "fusil"}, {}],
	["rifleman", 5, R.fusilero(PIEL, Color(0.20, 0.24, 0.30), "quepis", Color(0.18, 0.26, 0.20), {"falda": ["equipo", R.EQ, 0.16], "cana": 0.85, "barba": true, "pelo": RUBIO}), {}],
	["soldier", 6, R.soldado(Color(0.23, 0.30, 0.18), PIEL), {}],

	["halberdier", 4, {"torso": ["malla", F.MALLA], "sobre": ["laminas", F.ACERO], "falda": ["equipo", R.EQ, 0.21], "orla": R.ORO, "capa": ["equipo", R.EQ, 0.30], "brazo": ["malla", F.MALLA], "guante": F.ACERO, "pierna": ["tela", R.ROJO], "cana": 0.8, "bota": Color(0.55, 0.40, 0.18), "hombros": ["laminas", F.ACERO], "cabeza": "conico", "casco": R.ORO, "pelo": RUBIO, "arma": "alabarda", "ataque": "estocada", "hoja": 1.45}, {}],
	["cuirassier", 4, {"torso": ["malla", F.MALLA], "sobre": ["acero", F.ACERO * 1.1], "falda": ["laminas", F.ACERO, 0.16], "cinto": R.ROJO, "hombros": ["cuero", OSO], "brazo": ["equipo", R.EQ], "pierna": ["tela", R.ROJO], "cana": 0.9, "bota": Color(0.55, 0.40, 0.18), "capa": ["equipo", R.EQ, 0.30], "cabeza": "conico", "pluma": R.EQ, "pelo": RUBIO, "arma": "sable"}, {"pelo": Color(0.24, 0.14, 0.09), "barda": "manta"}],
	["machine_gunner", 5, R.ametrallador(PIEL, Color(0.20, 0.24, 0.30), "papaja", R.NEGRO, {"pelo_gorro": OSO * 1.2, "cana": 0.85, "barba": true, "pelo": RUBIO}), {}],
	["dragoon", 5, R.dragon(PIEL, Color(0.20, 0.24, 0.30), "papaja", R.NEGRO, {"pelo_gorro": R.NEGRO * 1.4, "pelo": RUBIO, "falda": ["equipo", R.EQ, 0.16]}), {"pelo": Color(0.56, 0.50, 0.44), "barda": "manta"}],
	["anti_tank", 6, R.anticarro(Color(0.23, 0.30, 0.18), PIEL), {}],
	["healer", 2, R.curandero(LINO, PIEL, {"orla": R.ROJO, "cabeza": "melena", "pelo": Color(0.62, 0.60, 0.56), "hombros": ["cuero", OSO]}), {}],
	["monk", 3, R.monje(R.NEGRO * 1.7, PIEL, "cruz", {"cabeza": "cogulla", "casco": R.NEGRO * 1.7, "pelo": Color(0.42, 0.30, 0.18)}), {}],
	["monk", 4, R.monje(R.NEGRO * 1.7, PIEL, "cruz", {"cabeza": "cogulla", "casco": R.NEGRO * 1.7, "pelo": Color(0.62, 0.60, 0.56), "orla": R.ORO, "capa": ["equipo", R.EQ, 0.34]}), {}],
	["medic", 5, R.medico(PIEL, Color(0.20, 0.24, 0.30), "quepis", Color(0.18, 0.26, 0.20), {"pelo": RUBIO}), {}],
	["medic", 6, R.sanitario(Color(0.23, 0.30, 0.18), PIEL), {}],
]
## Máquinas: [tipo, edades].
const MAQUINAS := {"catapult": [3], "cannon": [4, 5], "artillery": [5, 6], "tank": [6], "rocket_launcher": [6], "fighter": [6], "scout": [6]}


func hojas() -> Dictionary:
	return Tropa.hojas("rus", TROPAS, MAQUINAS)


func construir(taller: RefCounted, clave: String, i: int, n: int) -> void:
	Tropa.new().construir(taller, "rus", TROPAS, clave, i, n)
