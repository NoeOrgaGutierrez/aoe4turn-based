extends RefCounted
## Colores y trajes que comparten las unidades de varias civilizaciones (`unidades/<civ>.gd`).
const F := preload("res://art/codigo/3d/figura.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const EQ := Color(0.60, 0.60, 0.60)
const PIEDRA := Piezas.PIEDRA[0] # `metal` de las armas de la edad de piedra
const PIELES := Color(0.42, 0.28, 0.17)
const CREMA := Color(0.82, 0.76, 0.62)
const BLANCO := Color(0.88, 0.86, 0.80)
const NEGRO := Color(0.09, 0.09, 0.10)
const GRIS := Color(0.33, 0.33, 0.35)
const ORO := Color(0.76, 0.58, 0.20)
const ROJO := Color(0.55, 0.13, 0.09)
const CUERDA := Color(0.74, 0.62, 0.40)
const CUERO_CLARO := Color(0.50, 0.34, 0.20)
const TRANS := Color(0, 0, 0, 0)
## Tonos de piel.
const CLARA := Color(0.72, 0.46, 0.31)
const TRIGUENA := Color(0.62, 0.38, 0.23)
const DORADA := Color(0.70, 0.46, 0.27)


## Traje de pieles de la edad 1: `c` es el cuero y `piel` el tono de piel.
static func pieles(c: Color, piel: Color, cambios := {}) -> Dictionary:
	return {"piel": piel, "torso": ["cuero", c], "falda": ["cuero", c, 0.12], "brazo": ["piel", piel], "pierna": ["piel", piel], "cana": 0.55, "bota": c * 0.8, "cabeza": "melena", "metal": PIEDRA}.merged(cambios, true)


## Trabajador actual: casco de obra, chaleco del color del jugador y bandas reflectantes.
static func obrero(tela: Color, piel: Color, casco := Color(0.90, 0.66, 0.08)) -> Dictionary:
	return {"piel": piel, "torso": ["tela", tela], "sobre": ["equipo", EQ * 1.15], "brazo": ["tela", tela], "pierna": ["tela", tela * 0.7], "cana": 0.35, "bota": Color(0.42, 0.28, 0.13), "cabeza": "obrero", "casco": casco, "barba": false, "correas": Color(0.92, 0.92, 0.70), "guante": Color(0.50, 0.40, 0.24), "metal": F.ACERO}


## Soldado actual con uniforme de camuflaje `c`.
static func soldado(c: Color, piel: Color) -> Dictionary:
	return {"piel": piel, "torso": ["tela", c], "sobre": ["cuero", c * 0.75], "brazo": ["tela", c * 1.15], "hombros": ["equipo", EQ], "pierna": ["tela", c * 1.1], "cana": 0.40, "bota": Color(0.20, 0.16, 0.11), "guante": NEGRO, "cabeza": "kevlar", "casco": c * 1.1, "barba": false, "mochila": c * 0.8, "arma": "fusil_moderno", "ataque": "fusil"}


## Infante del siglo XIX: casaca del jugador, pantalón `pantalon` y tocado `cabeza` de color `casco`.
static func fusilero(piel: Color, pantalon: Color, cabeza: String, casco: Color, cambios := {}) -> Dictionary:
	return {"piel": piel, "torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.09], "brazo": ["equipo", EQ], "pierna": ["tela", pantalon], "cana": 0.45, "bota": NEGRO, "correas": Color(0.40, 0.27, 0.15), "cabeza": cabeza, "casco": casco, "barba": false, "botones": true, "mochila": Color(0.36, 0.27, 0.17), "arma": "fusil", "bayoneta": true, "ataque": "fusil"}.merged(cambios, true)


## Ametrallador del siglo XIX tardío: el infante de `fusilero` con gabán, cintas de cartuchos y ametralladora de tambor.
static func ametrallador(piel: Color, pantalon: Color, cabeza: String, casco: Color, cambios := {}) -> Dictionary:
	return fusilero(piel, pantalon, cabeza, casco, {"falda": ["equipo", EQ, 0.17], "correas": TRANS, "cananas": true, "hombros": ["cuero", Color(0.36, 0.27, 0.17)],
		"botones": false, "bayoneta": false, "arma": "ametralladora"}).merged(cambios, true)


## Dragón: jinete con casaca del jugador, botas altas y carabina.
static func dragon(piel: Color, pantalon: Color, cabeza: String, casco: Color, cambios := {}) -> Dictionary:
	return {"piel": piel, "torso": ["equipo", EQ], "falda": ["equipo", EQ, 0.10], "brazo": ["equipo", EQ], "pierna": ["tela", pantalon], "cana": 0.95, "bota": NEGRO, "guante": CREMA, "correas": BLANCO,
		"hombros": ["oro", ORO], "botones": true, "cabeza": cabeza, "casco": casco, "arma": "carabina", "ataque": "fusil"}.merged(cambios, true)


## Anticarro actual: el soldado con lanzagranadas al hombro y cohetes a la espalda.
static func anticarro(c: Color, piel: Color, cambios := {}) -> Dictionary:
	return soldado(c, piel).merged({"mochila": TRANS, "espalda": "cohetes", "falda": ["cuero", c * 0.7, 0.05], "arma": "lanzagranadas", "ataque": "cohete"}, true).merged(cambios, true)


# --- Los que curan (del templo) ---


## Curandero de la edad 2: túnica `tela`, zurrón con la cruz y manojo de hierbas.
static func curandero(tela: Color, piel: Color, cambios := {}) -> Dictionary:
	return {"piel": piel, "torso": ["tela", tela], "falda": ["tela", tela, 0.27], "orla": EQ, "cinto": CUERDA, "sobre": ["equipo", EQ], "brazo": ["tela", tela], "pierna": ["tela", tela * 0.7], "cana": 0.0,
		"bolsa": CUERO_CLARO, "arma": "ramo", "ataque": "cura"}.merged(cambios, true)


## Monje de las edades 3 y 4: hábito largo `tela`, hombros del jugador y vara.
static func monje(tela: Color, piel: Color, remate: String, cambios := {}) -> Dictionary:
	return {"piel": piel, "torso": ["tela", tela], "falda": ["tela", tela, 0.34], "cinto": CUERDA, "brazo": ["tela", tela], "hombros": ["equipo", EQ], "sobre": ["equipo", EQ], "pierna": ["tela", tela], "cana": 0.0,
		"bolsa": CUERO_CLARO, "arma": "vara", "remate": remate, "ataque": "cura"}.merged(cambios, true)


## Médico de campaña del siglo XIX: bata blanca con la cruz, mangas del jugador y maletín.
static func medico(piel: Color, pantalon: Color, cabeza: String, casco: Color, cambios := {}) -> Dictionary:
	return {"piel": piel, "torso": ["tela", BLANCO], "falda": ["tela", BLANCO, 0.22], "cruz": true, "cinto": NEGRO, "brazo": ["equipo", EQ], "pierna": ["tela", pantalon], "cana": 0.45, "bota": NEGRO,
		"cabeza": cabeza, "casco": casco, "arma": "maletin", "ataque": "cura"}.merged(cambios, true)


## Médico de campaña actual: uniforme `c`, chaleco y casco blancos con la cruz, mochila de botiquín.
static func sanitario(c: Color, piel: Color, cambios := {}) -> Dictionary:
	return soldado(c, piel).merged({"sobre": ["tela", BLANCO], "cruz": true, "hombros": ["equipo", EQ], "casco": BLANCO, "mochila": TRANS, "guante": Color(0.45, 0.62, 0.70), "arma": "maletin", "ataque": "cura"}, true).merged(cambios, true)
