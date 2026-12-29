extends RefCounted
## Cómo construye cada civilización en cada edad: muros, cubiertas, puertas y ventanas. Los edificios de `edificios/` ponen
## la planta y los objetos; con otro estilo, la misma planta sale de otra cultura. `S` es el estilo elegido.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Escalas := preload("res://art/codigo/3d/escalas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const NEGRO := Color(0.035, 0.03, 0.028)
const HIERRO := Color(0.10, 0.10, 0.11)
const ORO := Color(0.80, 0.56, 0.18)
const CIVS: Array[String] = ["inglaterra", "francia", "alemania", "rus", "china", "japon", "mongolia", "otomanos"]
const ESTILOS := {
	"inglaterra": [
		{"muro": "zarzo", "muro_c": [Color(0.46, 0.36, 0.24)], "techo": "paja", "techo_c": [Color(0.42, 0.36, 0.20), Color(0.36, 0.32, 0.18), Color(0.48, 0.40, 0.23)],
			"marco": Color(0.36, 0.22, 0.12), "vano": "hueco", "pend": 1.3,
			"piel_c": [Color(0.46, 0.31, 0.19), Color(0.55, 0.40, 0.25), Color(0.38, 0.25, 0.16), Color(0.60, 0.47, 0.32)]},
		{"muro": "zarzo", "muro_c": [Color(0.66, 0.52, 0.34)], "techo": "paja", "techo_c": Piezas.PAJA,
			"marco": Color(0.30, 0.19, 0.11), "vano": "hueco", "pend": 1.2},
		{"muro": "mamposteria", "muro_c": Piezas.PIEDRA, "techo": "paja", "techo_c": Piezas.PAJA, "noble": "pizarra",
			"noble_c": [Color(0.24, 0.27, 0.27), Color(0.30, 0.32, 0.31), Color(0.21, 0.23, 0.25)],
			"marco": Color(0.20, 0.125, 0.08), "vano": "arco", "pend": 1.15},
		{"muro": "entramado", "muro_c": [Color(0.84, 0.76, 0.60)], "techo": "teja",
			"techo_c": [Color(0.40, 0.165, 0.10), Color(0.44, 0.20, 0.125), Color(0.35, 0.14, 0.095), Color(0.47, 0.25, 0.16), Color(0.36, 0.185, 0.13)],
			"marco": Color(0.20, 0.125, 0.08), "vano": "postigo", "pend": 1.1},
		{"muro": "ladrillo", "muro_c": [Color(0.40, 0.19, 0.13), Color(0.34, 0.155, 0.11), Color(0.44, 0.27, 0.19)], "techo": "pizarra",
			"techo_c": [Color(0.20, 0.22, 0.26), Color(0.25, 0.27, 0.31), Color(0.17, 0.19, 0.23), Color(0.28, 0.28, 0.32)],
			"marco": Color(0.78, 0.72, 0.60), "vano": "guillotina", "pend": 0.85},
		{"muro": "hormigon", "muro_c": [Color(0.80, 0.79, 0.76)], "techo": "chapa", "techo_c": [Color(0.34, 0.37, 0.40), Color(0.37, 0.40, 0.43)],
			"marco": Color(0.16, 0.17, 0.19), "vano": "cristal", "pend": 0.28},
	],
	"francia": [
		{"muro": "zarzo", "muro_c": [Color(0.50, 0.38, 0.24)], "techo": "paja", "techo_c": [Color(0.44, 0.37, 0.20), Color(0.38, 0.32, 0.18), Color(0.50, 0.42, 0.24)],
			"marco": Color(0.36, 0.22, 0.12), "vano": "hueco", "pend": 1.3, "choza": "caballete",
			"piel_c": [Color(0.60, 0.44, 0.27), Color(0.68, 0.53, 0.35), Color(0.50, 0.35, 0.21), Color(0.74, 0.62, 0.44)]},
		{"muro": "entramado", "muro_c": [Color(0.74, 0.56, 0.34)], "techo": "paja", "techo_c": [Color(0.55, 0.44, 0.23), Color(0.48, 0.38, 0.20), Color(0.61, 0.50, 0.28), Color(0.43, 0.35, 0.20)],
			"marco": Color(0.27, 0.17, 0.10), "vano": "hueco", "pend": 1.35, "forma": "cuatro"},
		{"muro": "mamposteria", "muro_c": [Color(0.66, 0.59, 0.46), Color(0.59, 0.52, 0.40), Color(0.71, 0.64, 0.50), Color(0.55, 0.50, 0.40)], "techo": "teja",
			"techo_c": [Color(0.42, 0.25, 0.15), Color(0.37, 0.21, 0.13), Color(0.47, 0.29, 0.17), Color(0.33, 0.20, 0.13)], "noble": "pizarra",
			"noble_c": [Color(0.22, 0.26, 0.33), Color(0.27, 0.31, 0.38), Color(0.19, 0.23, 0.29)],
			"marco": Color(0.26, 0.16, 0.10), "vano": "arco", "pend": 1.35},
		{"muro": "sillar", "muro_c": [Color(0.80, 0.73, 0.59), Color(0.76, 0.69, 0.55), Color(0.84, 0.77, 0.64)], "techo": "pizarra",
			"techo_c": [Color(0.20, 0.25, 0.34), Color(0.25, 0.30, 0.39), Color(0.17, 0.21, 0.29), Color(0.29, 0.33, 0.41)],
			"marco": Color(0.86, 0.80, 0.68), "vano": "crucero", "pend": 1.45, "forma": "cuatro", "lima_c": Color(0.36, 0.40, 0.46)},
		{"muro": "sillar", "muro_c": [Color(0.83, 0.76, 0.62), Color(0.80, 0.73, 0.59)], "techo": "pizarra",
			"techo_c": [Color(0.30, 0.34, 0.39), Color(0.34, 0.38, 0.43), Color(0.27, 0.31, 0.36)], "alto_c": [Color(0.46, 0.50, 0.53), Color(0.50, 0.54, 0.57)],
			"marco": Color(0.90, 0.85, 0.74), "vano": "balcon", "pend": 0.9, "forma": "mansarda", "lima_c": Color(0.52, 0.56, 0.60)},
		{"muro": "hormigon", "muro_c": [Color(0.88, 0.86, 0.80)], "techo": "chapa", "techo_c": [Color(0.42, 0.46, 0.49), Color(0.46, 0.50, 0.53)],
			"marco": Color(0.90, 0.89, 0.86), "vano": "cristal", "pend": 0.28},
	],
	"alemania": [
		{"muro": "zarzo", "muro_c": [Color(0.44, 0.35, 0.24)], "techo": "paja", "techo_c": [Color(0.36, 0.33, 0.19), Color(0.31, 0.29, 0.17), Color(0.42, 0.37, 0.22)],
			"marco": Color(0.32, 0.20, 0.12), "vano": "hueco", "pend": 1.3, "choza": "cupula",
			"piel_c": [Color(0.36, 0.27, 0.19), Color(0.44, 0.33, 0.23), Color(0.30, 0.22, 0.16), Color(0.50, 0.41, 0.31)]},
		{"muro": "tabla", "muro_c": [Color(0.40, 0.28, 0.18), Color(0.35, 0.24, 0.15), Color(0.45, 0.33, 0.22)], "techo": "paja",
			"techo_c": [Color(0.45, 0.40, 0.29), Color(0.39, 0.35, 0.26), Color(0.51, 0.45, 0.33), Color(0.35, 0.32, 0.24)],
			"marco": Color(0.24, 0.15, 0.09), "vano": "hueco", "pend": 1.45},
		{"muro": "entramado", "muro_c": [Color(0.88, 0.84, 0.75)], "techo": "teja",
			"techo_c": [Color(0.47, 0.21, 0.13), Color(0.42, 0.18, 0.11), Color(0.52, 0.26, 0.16), Color(0.38, 0.17, 0.11)], "noble": "pizarra",
			"noble_c": [Color(0.27, 0.29, 0.30), Color(0.32, 0.34, 0.35), Color(0.23, 0.25, 0.27)],
			"marco": Color(0.13, 0.085, 0.06), "vano": "postigo", "pend": 1.5},
		{"muro": "estuco", "muro_c": [Color(0.84, 0.66, 0.38)], "techo": "teja",
			"techo_c": [Color(0.46, 0.18, 0.11), Color(0.41, 0.15, 0.10), Color(0.50, 0.23, 0.14), Color(0.36, 0.15, 0.10)],
			"marco": Color(0.74, 0.60, 0.46), "vano": "crucero", "pend": 1.35, "escalon": true},
		{"muro": "ladrillo", "muro_c": [Color(0.60, 0.29, 0.16), Color(0.55, 0.26, 0.15), Color(0.65, 0.35, 0.20)], "techo": "pizarra",
			"techo_c": [Color(0.24, 0.27, 0.27), Color(0.28, 0.31, 0.31), Color(0.21, 0.24, 0.24)],
			"marco": Color(0.80, 0.70, 0.50), "vano": "medio_punto", "pend": 0.75, "forma": "cuatro", "lima_c": Color(0.34, 0.37, 0.37)},
		{"muro": "hormigon", "muro_c": [Color(0.84, 0.85, 0.85)], "techo": "chapa", "techo_c": [Color(0.24, 0.26, 0.28), Color(0.28, 0.30, 0.32)],
			"marco": Color(0.09, 0.09, 0.10), "vano": "cristal", "pend": 0.28},
	],
	"rus": [
		{"muro": "zarzo", "muro_c": [Color(0.50, 0.42, 0.31)], "techo": "paja", "techo_c": [Color(0.40, 0.36, 0.25), Color(0.35, 0.32, 0.22), Color(0.46, 0.41, 0.29)],
			"marco": Color(0.62, 0.54, 0.40), "vano": "hueco", "pend": 1.2, "choza": "cupula", "huesos": true,
			"piel_c": [Color(0.44, 0.35, 0.27), Color(0.54, 0.45, 0.36), Color(0.36, 0.28, 0.22), Color(0.62, 0.55, 0.46)]},
		{"muro": "tronco", "muro_c": [Color(0.45, 0.31, 0.19), Color(0.40, 0.27, 0.16), Color(0.50, 0.36, 0.23)], "techo": "paja",
			"techo_c": [Color(0.42, 0.42, 0.22), Color(0.36, 0.37, 0.19), Color(0.50, 0.47, 0.27), Color(0.31, 0.35, 0.16)],
			"marco": Color(0.27, 0.18, 0.11), "vano": "hueco", "pend": 0.85},
		{"muro": "tronco", "muro_c": [Color(0.52, 0.34, 0.19), Color(0.47, 0.30, 0.17), Color(0.57, 0.39, 0.23)], "techo": "tablilla",
			"techo_c": [Color(0.43, 0.41, 0.37), Color(0.38, 0.36, 0.33), Color(0.48, 0.46, 0.42), Color(0.35, 0.32, 0.28)], "noble": "tablilla",
			"noble_c": [Color(0.40, 0.38, 0.35), Color(0.46, 0.44, 0.40), Color(0.35, 0.33, 0.30)],
			"marco": Color(0.80, 0.72, 0.56), "vano": "postigo", "pend": 1.25},
		{"muro": "ladrillo", "muro_c": [Color(0.52, 0.17, 0.13), Color(0.48, 0.15, 0.11), Color(0.56, 0.22, 0.16)], "techo": "tablilla",
			"techo_c": [Color(0.22, 0.38, 0.26), Color(0.26, 0.43, 0.30), Color(0.19, 0.33, 0.23)],
			"marco": Color(0.88, 0.84, 0.75), "vano": "medio_punto", "pend": 1.15, "forma": "cuatro", "lima_c": Color(0.28, 0.46, 0.32)},
		{"muro": "estuco", "muro_c": [Color(0.24, 0.56, 0.55)], "techo": "pizarra",
			"techo_c": [Color(0.33, 0.42, 0.37), Color(0.37, 0.46, 0.41), Color(0.30, 0.38, 0.34)],
			"marco": Color(0.92, 0.91, 0.86), "vano": "crucero", "pend": 0.62, "forma": "cuatro", "lima_c": Color(0.42, 0.52, 0.46)},
		{"muro": "hormigon", "muro_c": [Color(0.70, 0.70, 0.66)], "techo": "chapa", "techo_c": [Color(0.36, 0.40, 0.44), Color(0.40, 0.44, 0.48)],
			"marco": Color(0.86, 0.86, 0.84), "vano": "cristal", "pend": 0.28},
	],
	"china": [
		{"muro": "zarzo", "muro_c": [Color(0.62, 0.47, 0.30)], "techo": "paja", "techo_c": [Color(0.62, 0.50, 0.27), Color(0.55, 0.43, 0.23), Color(0.68, 0.56, 0.32)],
			"marco": Color(0.38, 0.24, 0.13), "vano": "hueco", "pend": 1.0, "choza": "barro",
			"piel_c": [Color(0.58, 0.44, 0.28), Color(0.50, 0.37, 0.23)]},
		{"muro": "tapial", "muro_c": [Color(0.70, 0.54, 0.34)], "techo": "paja", "techo_c": [Color(0.50, 0.40, 0.23), Color(0.44, 0.35, 0.20), Color(0.56, 0.46, 0.27), Color(0.40, 0.31, 0.18)],
			"marco": Color(0.36, 0.13, 0.08), "vano": "celosia", "pend": 0.95, "forma": "cuatro"},
		{"muro": "columnas", "muro_c": [Color(0.86, 0.81, 0.70)], "techo": "teja",
			"techo_c": [Color(0.22, 0.26, 0.27), Color(0.19, 0.23, 0.24), Color(0.36, 0.41, 0.41)],
			"marco": Color(0.56, 0.13, 0.08), "vano": "celosia", "pend": 0.95, "forma": "irimoya", "lima_c": Color(0.42, 0.46, 0.46), "friso": Color(0.16, 0.38, 0.36), "canal": true},
		{"muro": "columnas", "muro_c": [Color(0.60, 0.19, 0.13)], "techo": "teja",
			"techo_c": [Color(0.56, 0.34, 0.08), Color(0.50, 0.30, 0.07), Color(0.76, 0.49, 0.13)],
			"marco": Color(0.48, 0.09, 0.06), "vano": "celosia", "pend": 0.95, "forma": "irimoya", "lima_c": Color(0.80, 0.55, 0.16), "friso": Color(0.12, 0.32, 0.50), "canal": true},
		{"muro": "ladrillo", "muro_c": [Color(0.44, 0.46, 0.47), Color(0.39, 0.41, 0.42), Color(0.49, 0.51, 0.51)], "techo": "teja",
			"techo_c": [Color(0.17, 0.18, 0.20), Color(0.15, 0.16, 0.18), Color(0.27, 0.29, 0.31)],
			"marco": Color(0.80, 0.75, 0.64), "vano": "medio_punto", "pend": 0.95, "escalon": true, "friso": Color(0.56, 0.22, 0.15), "canal": true},
		{"muro": "hormigon", "muro_c": [Color(0.86, 0.84, 0.80)], "techo": "chapa", "techo_c": [Color(0.28, 0.40, 0.42), Color(0.32, 0.44, 0.46)],
			"marco": Color(0.62, 0.14, 0.10), "vano": "cristal", "pend": 0.28, "friso": Color(0.12, 0.32, 0.50)},
	],
	"japon": [
		{"muro": "zarzo", "muro_c": [Color(0.46, 0.36, 0.24)], "techo": "paja", "techo_c": [Color(0.44, 0.36, 0.23), Color(0.38, 0.31, 0.20), Color(0.50, 0.42, 0.27), Color(0.34, 0.28, 0.18)],
			"marco": Color(0.30, 0.20, 0.12), "vano": "hueco", "pend": 1.2, "choza": "foso",
			"piel_c": [Color(0.46, 0.34, 0.22), Color(0.40, 0.29, 0.19)]},
		{"muro": "tabla", "muro_c": [Color(0.62, 0.45, 0.27), Color(0.57, 0.41, 0.24), Color(0.67, 0.50, 0.31)], "techo": "paja",
			"techo_c": [Color(0.60, 0.48, 0.25), Color(0.53, 0.42, 0.22), Color(0.66, 0.54, 0.30), Color(0.48, 0.38, 0.20)],
			"marco": Color(0.40, 0.26, 0.14), "vano": "hueco", "pend": 1.35, "chigi": true},
		{"muro": "columnas", "muro_c": [Color(0.88, 0.85, 0.77)], "techo": "tablilla",
			"techo_c": [Color(0.30, 0.22, 0.16), Color(0.26, 0.19, 0.14), Color(0.35, 0.26, 0.19)],
			"marco": Color(0.27, 0.16, 0.10), "vano": "celosia", "papel": Color(0.90, 0.87, 0.78), "pend": 0.95, "forma": "irimoya", "lima_c": Color(0.40, 0.32, 0.24)},
		{"muro": "edo", "muro_c": [Color(0.91, 0.89, 0.83)], "techo": "teja",
			"techo_c": [Color(0.17, 0.20, 0.25), Color(0.15, 0.18, 0.22), Color(0.29, 0.33, 0.39)],
			"marco": Color(0.10, 0.08, 0.075), "vano": "celosia", "papel": Color(0.86, 0.82, 0.70), "pend": 0.90, "forma": "irimoya", "lima_c": Color(0.46, 0.50, 0.55), "canal": true},
		{"muro": "tingladillo", "muro_c": [Color(0.70, 0.76, 0.70), Color(0.67, 0.73, 0.67), Color(0.73, 0.79, 0.73)], "techo": "teja",
			"techo_c": [Color(0.24, 0.24, 0.26), Color(0.21, 0.21, 0.23), Color(0.34, 0.35, 0.38)],
			"marco": Color(0.93, 0.91, 0.85), "vano": "guillotina", "pend": 0.72, "forma": "cuatro", "lima_c": Color(0.42, 0.43, 0.46), "canal": true},
		{"muro": "hormigon", "muro_c": [Color(0.74, 0.74, 0.73)], "techo": "chapa", "techo_c": [Color(0.20, 0.22, 0.25), Color(0.24, 0.26, 0.29)],
			"marco": Color(0.50, 0.33, 0.19), "vano": "cristal", "pend": 0.28},
	],
	"mongolia": [
		{"muro": "zarzo", "muro_c": [Color(0.52, 0.44, 0.32)], "techo": "paja", "techo_c": [Color(0.50, 0.44, 0.32), Color(0.44, 0.39, 0.28), Color(0.56, 0.50, 0.38)],
			"marco": Color(0.46, 0.34, 0.22), "vano": "hueco", "pend": 1.3,
			"piel_c": [Color(0.76, 0.70, 0.60), Color(0.68, 0.61, 0.50), Color(0.82, 0.77, 0.68), Color(0.56, 0.47, 0.37)]},
		{"muro": "fieltro", "muro_c": [Color(0.62, 0.56, 0.46)], "techo": "fieltro", "techo_c": [Color(0.54, 0.48, 0.39), Color(0.58, 0.52, 0.42), Color(0.50, 0.44, 0.35)],
			"marco": Color(0.40, 0.25, 0.14), "vano": "hueco", "pend": 0.62, "forma": "ger", "lima_c": Color(0.36, 0.22, 0.13)},
		{"muro": "fieltro", "muro_c": [Color(0.90, 0.87, 0.80)], "techo": "fieltro", "techo_c": [Color(0.86, 0.83, 0.76), Color(0.90, 0.87, 0.80), Color(0.82, 0.79, 0.72)],
			"marco": Color(0.70, 0.26, 0.11), "vano": "postigo", "pend": 0.66, "forma": "ger", "lima_c": Color(0.76, 0.52, 0.16), "friso": Color(0.70, 0.26, 0.11)},
		{"muro": "columnas", "muro_c": [Color(0.88, 0.85, 0.78)], "techo": "teja",
			"techo_c": [Color(0.12, 0.33, 0.28), Color(0.10, 0.29, 0.25), Color(0.22, 0.48, 0.40)],
			"marco": Color(0.58, 0.15, 0.09), "vano": "celosia", "pend": 0.85, "forma": "irimoya", "lima_c": Color(0.80, 0.58, 0.20), "friso": Color(0.80, 0.56, 0.18), "canal": true},
		{"muro": "tibetano", "muro_c": [Color(0.90, 0.88, 0.82)], "techo": "tablilla", "techo_c": [Color(0.42, 0.30, 0.21), Color(0.37, 0.26, 0.18), Color(0.47, 0.34, 0.24)],
			"marco": Color(0.34, 0.12, 0.08), "vano": "celosia", "papel": Color(0.70, 0.62, 0.42), "pend": 0.5, "forma": "azotea", "friso": Color(0.48, 0.13, 0.09)},
		{"muro": "hormigon", "muro_c": [Color(0.80, 0.80, 0.80)], "techo": "chapa", "techo_c": [Color(0.16, 0.34, 0.52), Color(0.20, 0.38, 0.56)],
			"marco": Color(0.90, 0.88, 0.82), "vano": "cristal", "pend": 0.28},
	],
	"otomanos": [
		{"muro": "adobe", "muro_c": [Color(0.74, 0.60, 0.43)], "techo": "paja", "techo_c": [Color(0.60, 0.50, 0.32), Color(0.54, 0.44, 0.28), Color(0.66, 0.56, 0.37)],
			"marco": Color(0.42, 0.28, 0.16), "vano": "hueco", "pend": 0.8, "choza": "cubo"},
		{"muro": "adobe", "muro_c": [Color(0.70, 0.52, 0.36)], "techo": "paja", "techo_c": [Color(0.58, 0.47, 0.30), Color(0.52, 0.42, 0.26), Color(0.64, 0.53, 0.35)],
			"marco": Color(0.34, 0.20, 0.12), "vano": "hueco", "pend": 0.5, "forma": "azotea"},
		{"muro": "sillar", "muro_c": [Color(0.74, 0.61, 0.43), Color(0.69, 0.56, 0.39), Color(0.78, 0.66, 0.48)], "techo": "tablilla", "techo_c": [Color(0.40, 0.29, 0.20), Color(0.45, 0.33, 0.23), Color(0.35, 0.25, 0.17)],
			"marco": Color(0.52, 0.40, 0.27), "vano": "arco", "pend": 0.6, "forma": "cupulas", "cupula_c": Color(0.10, 0.42, 0.46), "friso": Color(0.10, 0.40, 0.46)},
		{"muro": "estuco", "muro_c": [Color(0.90, 0.86, 0.77)], "techo": "teja",
			"techo_c": [Color(0.58, 0.28, 0.17), Color(0.53, 0.24, 0.14), Color(0.66, 0.35, 0.22)],
			"marco": Color(0.36, 0.22, 0.13), "vano": "postigo", "pend": 0.62, "forma": "cuatro", "lima_c": Color(0.70, 0.40, 0.27), "canal": true},
		{"muro": "estuco", "muro_c": [Color(0.80, 0.48, 0.37)], "techo": "teja",
			"techo_c": [Color(0.44, 0.24, 0.18), Color(0.40, 0.21, 0.15), Color(0.51, 0.30, 0.22)],
			"marco": Color(0.94, 0.91, 0.84), "vano": "medio_punto", "pend": 0.55, "forma": "cuatro", "lima_c": Color(0.56, 0.35, 0.27), "canal": true},
		{"muro": "hormigon", "muro_c": [Color(0.88, 0.83, 0.74)], "techo": "chapa", "techo_c": [Color(0.12, 0.40, 0.42), Color(0.15, 0.44, 0.46)],
			"marco": Color(0.10, 0.40, 0.42), "vano": "cristal", "pend": 0.28},
	],
}
var T: Taller
var P: Piezas
var S: Dictionary
var edad := 1
var civ := "inglaterra"


## `clave`: "building/<tipo>_<civ>[_age<N>]".
func _init(taller: Taller, clave: String) -> void:
	T = taller
	P = Piezas.new(T)
	edad = int(clave.get_slice("_age", 1)) if "_age" in clave else 1
	civ = clave.get_slice("_age", 0).get_slice("_", clave.get_slice("_age", 0).get_slice_count("_") - 1)
	S = ESTILOS[civ][edad - 1].duplicate()


## Hojas de un edificio en las seis edades de cada civilización que ya tiene estilo.
static func hojas(tipo: String, opciones := {}, desde := 1) -> Dictionary:
	var r := {}
	for c in CIVS:
		for e in range(desde, 7):
			r["building/%s_%s%s" % [tipo, c, "" if e == 1 else "_age%d" % e]] = opciones
	return r


func _base(u: Vector3) -> Basis:
	return Basis(u, Y, u.cross(Y))


## Pieza plana pegada a una pared: centro `c`, a lo largo de `u`, saliente hacia fuera según `n`.
func placa(mat: String, c: Vector3, u: Vector3, n: Vector3, w: float, h: float, sal: float, color: Color) -> void:
	T.bloque(mat, Transform3D(_base(u), c + n * sal * 0.5), Vector3(w, h, sal), color)


# --- Muros ---


## Acabado de una cara visible: `o` es la esquina de abajo, `u` a lo largo y `n` hacia fuera.
func pano(o: Vector3, u: Vector3, n: Vector3, l: float, h: float) -> void:
	var c: Array = S.muro_c
	match S.muro:
		"mamposteria":
			T.aparejo("piedra", o, u, n, l, h, 0.075, 0.135, c, 0.022)
		"sillar":
			T.aparejo("piedra", o, u, n, l, h, 0.105, 0.19, c, 0.010, 0.12)
		"ladrillo":
			T.aparejo("ladrillo", o, u, n, l, h, 0.044, 0.095, c, 0.008, 0.08)
		"entramado":
			var k := maxi(2, int(round(l / 0.24)))
			var pies: Array = []
			var cruces: Array = []
			for i in k + 1:
				pies.append(float(i) / k)
				if i < k and (i == 0 or i == k - 1) and k > 3:
					cruces.append(i)
			P.entramado(o, u, n, l, h, pies, cruces)
		"tabla":
			var k := int(round(l / 0.065))
			for i in k:
				placa("madera", o + u * l * (i + 0.5) / k + Y * h * 0.5, u, n, l / k - 0.006, h, 0.016 * T.rng.randf_range(0.7, 1.4), T.tono(c[i % c.size()], 0.14))
		"tronco":
			var k := maxi(1, int(round(h / 0.085)))
			for i in k:
				T.miembro("madera", o - u * 0.05 + Y * h * (i + 0.5) / k, o + u * (l + 0.05) + Y * h * (i + 0.5) / k, h / k * 0.54, h / k * 0.50, T.tono(c[i % c.size()], 0.14))
		"zarzo":
			var k := maxi(2, int(round(l / 0.17)))
			for i in k + 1:
				var p := o + u * l * i / k + n * 0.012
				for j in 3:
					T.viga(p + Y * h * j / 3.0, p + Y * h * (j + 1) / 3.0, 0.036, S.marco)
			for j in 4:
				T.viga(o + Y * (0.03 + j * 0.045) + n * (0.012 + 0.012 * (j % 2)), o + u * l + Y * (0.03 + j * 0.045) + n * (0.012 + 0.012 * (j % 2)), 0.026, S.marco * 1.35)
		"hormigon":
			var k := maxi(1, int(round(l / 0.42)))
			var m := maxi(1, int(round(h / 0.36)))
			for i in k:
				for j in m:
					placa("cal", o + u * l * (i + 0.5) / k + Y * h * (j + 0.5) / m, u, n, l / k - 0.008, h / m - 0.008, 0.012, T.tono(c[0], 0.025))
		"tapial": # tierra apisonada: tongadas con la marca de los encofrados
			var k := maxi(2, int(round(h / 0.095)))
			for i in k:
				placa("cal", o + u * l * 0.5 + Y * h * (i + 0.5) / k, u, n, l, h / k - 0.008, 0.012 * T.rng.randf_range(0.6, 1.4), T.tono(c[0], 0.07))
			for i in maxi(2, int(round(l / 0.34))) + 1:
				var p := o + u * clampf(l * i / maxi(2, int(round(l / 0.34))), 0.02, l - 0.02) + n * 0.014
				T.viga(p, p + Y * h, 0.042, S.marco)
		"columnas": # paños lisos entre columnas de madera pintada
			placa("cal", o + u * l * 0.5 + Y * h * 0.5, u, n, l, h, 0.006, c[0])
			var k := maxi(2, int(round(l / 0.32)))
			for i in k + 1:
				T.cilindro("madera", o + u * clampf(l * i / k, 0.02, l - 0.02) + n * 0.008, 0.026, 0.024, h, S.marco, 8)
			T.viga(o + Y * (h - 0.03) + n * 0.014, o + u * l + Y * (h - 0.03) + n * 0.014, 0.05, S.marco)
			if S.has("friso"):
				placa("cal", o + u * l * 0.5 + Y * (h - 0.085), u, n, l, 0.045, 0.022, S.friso)
				for i in k * 2:
					placa("oro", o + u * l * (i + 0.5) / (k * 2) + Y * (h - 0.085), u, n, 0.036, 0.022, 0.030, ORO)
		"edo": # zócalo de tabla quemada y encalado arriba
			placa("cal", o + u * l * 0.5 + Y * h * 0.5, u, n, l, h, 0.006, c[0])
			var z := minf(h * 0.45, 0.34)
			var k := maxi(3, int(round(l / 0.075)))
			for i in k:
				placa("madera", o + u * l * (i + 0.5) / k + Y * z * 0.5, u, n, l / k - 0.007, z, 0.016, T.tono(S.marco * 1.9, 0.14))
			for y: float in [z, h - 0.025]:
				T.viga(o + Y * y + n * 0.014, o + u * l + Y * y + n * 0.014, 0.036, S.marco)
			var m := maxi(1, int(round(l / 0.42)))
			for i in m + 1:
				var p := o + u * clampf(l * i / m, 0.02, l - 0.02) + n * 0.014
				T.viga(p, p + Y * h, 0.040, S.marco)
		"tingladillo": # tablas horizontales pintadas, con esquinas blancas
			var k := maxi(2, int(round(h / 0.062)))
			for i in k:
				T.bloque("cal", Transform3D(Basis(u, Y, n).rotated(u, -0.16), o + u * l * 0.5 + Y * h * (i + 0.5) / k + n * 0.012), Vector3(l, h / k * 1.05, 0.012), T.tono(c[i % c.size()], 0.03))
			for q: float in [0.028, l - 0.028]:
				placa("cal", o + u * q + Y * h * 0.5, u, n, 0.055, h, 0.030, S.marco)
		"adobe": # adobe enlucido a mano, con cabezas de viga arriba
			var k := maxi(2, int(round(h / 0.085)))
			for i in k:
				var m := maxi(2, int(round(l / 0.20)))
				for j in m:
					placa("cal", o + u * l * (j + 0.5) / m + Y * h * (i + 0.5) / k, u, n, l / m + 0.004, h / k + 0.004, 0.012 * T.rng.randf_range(0.5, 1.5), T.tono(c[0], 0.045))
			if h > 0.3:
				for i in maxi(2, int(round(l / 0.17))):
					var p := o + u * l * (i + 0.5) / maxi(2, int(round(l / 0.17))) + Y * (h - 0.07)
					T.miembro("madera", p, p + n * 0.065, 0.022, 0.020, S.marco)
		"fieltro": # paños de fieltro atados con cuerdas y cenefa
			var k := maxi(2, int(round(l / 0.26)))
			for i in k:
				placa("cuero", o + u * l * (i + 0.5) / k + Y * h * 0.5, u, n, l / k + 0.02, h, 0.014 + 0.010 * (i % 2), T.tono(c[0], 0.035))
			for y: float in [0.30, 0.66]:
				T.viga(o + Y * h * y + n * 0.030, o + u * l + Y * h * y + n * 0.030, 0.014, Color(0.44, 0.33, 0.21), "tela")
			placa("tela", o + u * l * 0.5 + Y * (h - 0.035), u, n, l, 0.07, 0.034, S.get("friso", S.marco))
			for i in int(l / 0.09):
				placa("tela", o + u * l * (i + 0.5) / int(l / 0.09) + Y * (h - 0.035), u, n, 0.034, 0.034, 0.040, S.lima_c if S.has("friso") else c[0])
		"tibetano": # encalado con franja granate y remates dorados
			placa("cal", o + u * l * 0.5 + Y * h * 0.5, u, n, l, h, 0.006, c[0])
			placa("paja", o + u * l * 0.5 + Y * (h - 0.05), u, n, l + 0.02, 0.11, 0.024, S.friso)
			for y: float in [h - 0.112, h + 0.004]:
				placa("cal", o + u * l * 0.5 + Y * y, u, n, l + 0.03, 0.018, 0.036, Color(0.92, 0.90, 0.84))
			var m := maxi(1, int(round(l / 0.44)))
			for i in m:
				T.bloque("oro", Transform3D(Basis(u, Y, n), o + u * l * (i + 0.5) / m + Y * (h - 0.05) + n * 0.024), Vector3(0.045, 0.045, 0.014), ORO, 0.004)
		"estuco":
			placa("cal", o + u * l * 0.5 + Y * h * 0.5, u, n, l, h, 0.006, c[0])


func _nucleo() -> Array:
	match S.muro:
		"mamposteria", "sillar":
			return ["piedra", (S.muro_c[0] as Color) * 0.62]
		"ladrillo":
			return ["ladrillo", (S.muro_c[0] as Color) * 0.68]
		"tabla", "tronco":
			return ["madera", (S.muro_c[0] as Color) * 0.5]
	return ["cal", S.muro_c[0]]


## Cuerpo de planta rectangular con el acabado del estilo en sus dos caras visibles.
func cuerpo(a: Vector3, b: Vector3) -> void:
	var m := _nucleo()
	T.caja(m[0], a, b, m[1])
	pano(Vector3(a.x, a.y, b.z), X, Z, b.x - a.x, b.y - a.y)
	pano(Vector3(b.x, a.y, b.z), -Z, X, b.z - a.z, b.y - a.y)


## Zócalo de piedra alrededor de la planta.
func zocalo(a: Vector3, b: Vector3, alto := 0.10, c: Array = Piezas.PIEDRA) -> void:
	T.caja("piedra", Vector3(a.x - 0.02, a.y, a.z - 0.02), Vector3(b.x + 0.02, a.y + alto, b.z + 0.02), (c[0] as Color) * 0.7)
	T.aparejo("piedra", Vector3(a.x - 0.02, a.y, b.z + 0.02), X, Z, b.x - a.x + 0.04, alto, 0.06, 0.13, c, 0.016)
	T.aparejo("piedra", Vector3(b.x + 0.02, a.y, b.z + 0.02), -Z, X, b.z - a.z + 0.04, alto, 0.06, 0.13, c, 0.016)


## Triángulo de un hastial: `c` es el centro de su base, `m` media anchura.
func hastial(c: Vector3, u: Vector3, n: Vector3, m: float, h: float) -> void:
	if S.muro in ["entramado", "zarzo"]:
		P.hastial(c, u, n, m, h)
		return
	var nuc := _nucleo()
	for p: Array in [[c - u * m, c + u * m, c + Y * h], [c + u * m, c - u * m, c + Y * h]]:
		T.cara(nuc[0], p, nuc[1], [Vector3.ZERO, X, Y], 0.2)
	var filas := maxi(2, int(round(h / 0.075)))
	for f in filas:
		var w := m * (1.0 - (f + 0.5) / filas)
		var o := c - u * w + Y * h * f / filas
		var hh := h / filas
		match S.muro:
			"mamposteria", "sillar":
				T.aparejo("piedra", o, u, n, w * 2.0, hh, hh, 0.14, S.muro_c, 0.018)
			"ladrillo":
				T.aparejo("ladrillo", o, u, n, w * 2.0, hh, 0.04, 0.095, S.muro_c, 0.008, 0.08)
			"tabla", "tronco":
				T.viga(o + Y * hh * 0.5 + n * 0.012, o + u * w * 2.0 + Y * hh * 0.5 + n * 0.012, hh * 0.92, S.muro_c[f % S.muro_c.size()], "madera", 0.02)


# --- Cubiertas ---


## Cubierta a dos aguas sobre el rectángulo a-b (a.y es el alero). `eje`: X o Z, la dirección de la cumbrera.
func tejado(a: Vector3, b: Vector3, eje: Vector3, alto: float, alero := 0.09, vuelo := 0.09, noble := false, corte := Callable()) -> void:
	var tipo: String = S.get("noble", S.techo) if noble else S.techo
	var col: Array = S.get("noble_c", S.techo_c) if noble else S.techo_c
	var v := Z if eje == X else X
	var c := (a + b) / 2.0
	c.y = a.y + alto
	var med := (b - a).dot(v) / 2.0
	var largo := (b - a).dot(eje) + vuelo * 2.0
	var o := c - eje * largo / 2.0
	var bajada := Vector2(alto, med).length() + alero
	T.parte("armazon")
	for i in int(largo / 0.22) + 1:
		var p := o + eje * (vuelo + (largo - vuelo * 2.0) * i / int(largo / 0.22))
		for s: float in [-1.0, 1.0]:
			T.viga(p - Y * alto + v * med * s, p - Y * 0.04, 0.036, Piezas.TABLA)
	T.viga(o - Y * 0.04, o + eje * largo - Y * 0.04, 0.04, Piezas.TABLA)
	T.parte("techo")
	for s: float in [1.0, -1.0]:
		var d := (v * med * s - Y * alto).normalized()
		_faldon(tipo, col, o, eje, d, largo, bajada, corte)
		if tipo != "paja" and not corte.is_valid(): # tabla del hastial
			T.viga(o + eje * largo, o + eje * largo + d * bajada, 0.026, S.marco, "cal" if S.marco.r > 0.5 else "madera", 0.065)
	if tipo == "paja":
		T.viga(o - eje * 0.02 + Y * 0.025, o + eje * (largo + 0.02) + Y * 0.025, 0.10, col[1], "paja")
		for s: float in [1.0, -1.0]:
			var d := (v * med * s - Y * alto).normalized()
			for q: float in [0.10, 0.20]:
				T.viga(o + Y * 0.045 + d * q, o + eje * largo + Y * 0.045 + d * q, 0.015, Piezas.TABLA)
		if S.get("chigi", false): # tablas cruzadas en las puntas y rollizos sobre la cumbrera
			for k: float in [0.04, largo - 0.04]:
				for s: float in [1.0, -1.0]:
					var d := (v * med * s - Y * alto).normalized()
					T.viga(o + eje * k + d * 0.10 + Y * 0.05, o + eje * k - d * 0.22 + Y * 0.05, 0.030, S.marco * 1.15)
			var k := maxi(2, int(largo / 0.24))
			for i in k:
				var p := o + eje * largo * (i + 0.5) / k + Y * 0.095
				T.miembro("madera", p - v * 0.10, p + v * 0.10, 0.026, 0.026, S.marco * 1.3)
	else:
		_cumbrera(o + Y * 0.02, eje, largo, col[0], tipo)


func _faldon(tipo: String, col: Array, o: Vector3, eje: Vector3, d: Vector3, largo: float, bajada: float, corte := Callable()) -> void:
	if tipo == "paja":
		T.faldon_paja(o, eje, d, largo, bajada, col, corte)
		return
	var nn := eje.cross(d).normalized()
	if nn.y < 0:
		nn = -nn
	if not corte.is_valid() and (T.dano == 0 or (T.dano < 3 and d.x + d.z < 0)): # tablero, para que no se vea el interior entre las tejas
		T.bloque("madera", Transform3D(Basis(eje, nn, eje.cross(nn)), o + eje * largo / 2 + d * bajada / 2 - nn * 0.012), Vector3(largo - 0.02, 0.025, bajada), Piezas.ROBLE)
	match tipo:
		"chapa":
			var k := int(round(largo / 0.07))
			for i in k:
				var p := o + eje * largo * (i + 0.5) / k + d * bajada / 2
				if corte.is_valid() and not corte.call(p):
					continue
				T.bloque("acero", Transform3D(Basis(d, nn, d.cross(nn)), p + nn * 0.012), Vector3(bajada, 0.016 if i % 2 else 0.030, largo / k * 0.98), T.tono(col[i % col.size()], 0.03))
		"fieltro":
			var k := maxi(2, int(round(largo / 0.24)))
			var m := 6
			for i in k:
				for j in m:
					var p := o + eje * largo * (i + 0.5) / k + d * bajada * (j + 0.5) / m
					if corte.is_valid() and not corte.call(p):
						continue
					T.bloque("cuero", Transform3D(Basis(eje, nn, eje.cross(nn)), p + nn * (0.010 + 0.006 * (i % 2))), Vector3(largo / k + 0.02, 0.018, bajada / m + 0.03), T.tono(col[i % col.size()], 0.03))
			for i in k + 1: # cuerdas
				for j in 10:
					var p0 := o + eje * largo * i / k + d * bajada * j / 10.0 + nn * 0.034
					if not corte.is_valid() or corte.call(p0):
						T.viga(p0, p0 + d * bajada / 10.0, 0.013, Color(0.46, 0.35, 0.22), "tela")
			for q: float in [0.10, 0.20]: # cenefa del borde
				for i in int(largo / 0.07):
					var p := o + eje * largo * (i + 0.5) / int(largo / 0.07) + d * bajada * (1.0 - q * 0.9) + nn * 0.030
					if (not corte.is_valid() or corte.call(p)) and (q < 0.15 or i % 2 == 0):
						T.bloque("tela", Transform3D(Basis(eje, nn, eje.cross(nn)), p), Vector3(largo / int(largo / 0.07), 0.010, 0.045), S.get("friso", S.marco))
		"pizarra":
			T.faldon(o, eje, d, largo, bajada, col, 0.060, 0.056, 0.0, corte, "piedra")
		"tablilla":
			T.faldon(o, eje, d, largo, bajada, col, 0.062, 0.085, 0.004, corte, "madera")
		_:
			T.faldon(o, eje, d, largo, bajada, col, 0.054, 0.060, 0.010, corte)
			if S.get("canal", false) and d.x + d.z > -0.05: # cañones de teja de la cumbrera al alero
				var k := maxi(2, int(round(largo / 0.088)))
				var m := maxi(2, int(ceil(bajada / 0.10)))
				for i in k + 1:
					for j in m:
						var p := o + eje * largo * i / k + nn * 0.026
						if corte.is_valid() and not (corte.call(p + d * bajada * j / m) and corte.call(p + d * bajada * (j + 1) / m)):
							continue
						T.miembro("teja", p + d * bajada * j / m, p + d * bajada * (j + 1) / m, 0.018, 0.020, T.tono((col[2] as Color) * 1.10, 0.05))


func _cumbrera(o: Vector3, eje: Vector3, largo: float, c: Color, tipo: String) -> void:
	if tipo == "chapa":
		T.viga(o, o + eje * largo, 0.035, c, "acero")
		return
	var k := int(round(largo / 0.07))
	for i in k:
		T.bloque("teja" if tipo == "teja" else "piedra", Transform3D(_base(eje), o + eje * largo * (i + 0.5) / k), Vector3(largo / k * 1.08, 0.036, 0.075), T.tono(c, 0.16), 0.004, 0.012)


## Cubierta a cuatro aguas o chapitel sobre una planta rectangular.
func piramide(a: Vector3, b: Vector3, alto: float, alero := 0.07, noble := false) -> void:
	var tipo: String = S.get("noble", S.techo) if noble else S.techo
	var col: Array = S.get("noble_c", S.techo_c) if noble else S.techo_c
	var c := Vector3((a.x + b.x) / 2, a.y + alto, (a.z + b.z) / 2)
	var m := Vector2((b.x - a.x) / 2 + alero, (b.z - a.z) / 2 + alero)
	T.parte("armazon")
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		T.viga(Vector3(c.x + m.x * q.x, a.y, c.z + m.y * q.y), c, 0.036, Piezas.TABLA)
	T.parte("techo")
	for f: Array in [[X, Z, m.x, m.y], [-Z, X, m.y, m.x]]:
		var u: Vector3 = f[0]
		var n: Vector3 = f[1]
		var w: float = f[2]
		var fondo: float = f[3]
		var d := (n * fondo - Y * alto).normalized()
		var bajada := Vector2(alto, fondo).length()
		var e0 := c + d * bajada - u * w
		var e1 := c + d * bajada + u * w
		T.cara("madera", [e0, e1, c], (col[0] as Color) * 0.7, [X, Y, Z], 0.3)
		T.cara("madera", [e1, e0, c], (col[0] as Color) * 0.7, [X, Y, Z], 0.3)
		var dentro := func(p: Vector3) -> bool: return absf((p - c).dot(u)) < w * clampf((c.y - p.y) / alto, 0.0, 1.2) + 0.012
		_faldon(tipo if tipo != "chapa" else "pizarra", col, c - u * w, u, d, w * 2, bajada, dentro)
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
		var e := Vector3(c.x + m.x * q.x, a.y, c.z + m.y * q.y)
		for i in 10: # a trozos, para que la obra suba
			T.viga(e.lerp(c, i / 10.0) + Y * 0.02, e.lerp(c, (i + 1) / 10.0) + Y * 0.02, 0.038, (col[1] as Color) * 0.9, "piedra" if tipo == "pizarra" else ("paja" if tipo == "paja" else "teja"))


## Tronco de cubierta a cuatro aguas: sube `alto` metiéndose `mete` por cada lado (`mete` negativo: hasta la cumbrera).
## Devuelve el rectángulo de arriba.
func faldones(a: Vector3, b: Vector3, alto: float, mete := -1.0, alero := 0.08, noble := false) -> Array:
	var tipo: String = S.get("noble", S.techo) if noble else S.techo
	var col: Array = S.get("noble_c", S.techo_c) if noble else S.techo_c
	var c := Vector3((a.x + b.x) / 2, a.y + alto, (a.z + b.z) / 2)
	var h := Vector2((b.x - a.x) / 2 + alero, (b.z - a.z) / 2 + alero)
	var m := (mete + alero) if mete >= 0.0 else minf(h.x, h.y) - 0.004
	T.parte("armazon")
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		T.viga(Vector3(c.x + h.x * q.x, a.y, c.z + h.y * q.y), Vector3(c.x + (h.x - m) * q.x, c.y, c.z + (h.y - m) * q.y), 0.036, Piezas.TABLA)
	T.parte("techo")
	for f: Array in [[X, Z, h.x, h.y], [-Z, X, h.y, h.x], [-X, -Z, h.x, h.y], [Z, -X, h.y, h.x]]:
		var u: Vector3 = f[0]
		var n: Vector3 = f[1]
		var w: float = f[2]
		var o := c + n * (float(f[3]) - m)
		var d := (n * m - Y * alto).normalized()
		var bajada := Vector2(alto, m).length()
		var tablero := [o + d * bajada - u * w, o + d * bajada + u * w, o + u * (w - m), o - u * (w - m)]
		for t in 6: # a franjas, para que la obra suba y la cubierta pueda curvarse
			var k0 := t / 6.0
			var k1 := (t + 1) / 6.0
			var q := [tablero[0].lerp(tablero[3], k0), tablero[1].lerp(tablero[2], k0), tablero[1].lerp(tablero[2], k1), tablero[0].lerp(tablero[3], k1)]
			for r in 6:
				var v := [q[0].lerp(q[1], r / 6.0), q[0].lerp(q[1], (r + 1) / 6.0), q[3].lerp(q[2], (r + 1) / 6.0), q[3].lerp(q[2], r / 6.0)]
				T.cara("madera", v, (col[0] as Color) * 0.7, [X, Y, Z, X], 0.3)
				v.reverse()
				T.cara("madera", v, (col[0] as Color) * 0.55, [X, Y, Z, X], 0.3)
		if n.x + n.z < 0 and alto > m * 0.75: # las de atrás solo se ven si son muy tendidas
			continue
		var dentro := func(p: Vector3) -> bool: return absf((p - c).dot(u)) < w - m * clampf((p.y - a.y) / alto, -0.2, 1.0) + 0.012
		_faldon(tipo if tipo != "chapa" else "pizarra", col, o - u * w, u, d, w * 2, bajada, dentro)
	var mat := "piedra" if tipo == "pizarra" else ("paja" if tipo == "paja" else ("madera" if tipo == "tablilla" else "teja"))
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
		var e0 := Vector3(c.x + h.x * q.x, a.y, c.z + h.y * q.y)
		var e1 := Vector3(c.x + (h.x - m) * q.x, c.y, c.z + (h.y - m) * q.y)
		for i in 10:
			T.viga(e0.lerp(e1, i / 10.0) + Y * 0.02, e0.lerp(e1, (i + 1) / 10.0) + Y * 0.02, float(S.get("lima", 0.038)), (S.get("lima_c", (col[1] as Color) * 0.9) as Color), mat)
	var arriba := Vector3(h.x - m, 0, h.y - m)
	if mete < 0.0:
		var eje := X if h.x > h.y else Z
		_cumbrera(c - eje * arriba.dot(eje) + Y * 0.02, eje, maxf(arriba.dot(eje) * 2.0, 0.07), S.get("lima_c", col[0]), tipo)
	return [c - arriba, c + arriba]


## Curva la cubierta que se construya hasta `recta()`: se hunde a media pendiente y levanta las esquinas del alero.
func curva(a: Vector3, b: Vector3, alto: float, alero: float, hunde := 0.22, punta := 0.10) -> void:
	var c := (a + b) / 2.0
	var h := Vector2((b.x - a.x) / 2 + alero, (b.z - a.z) / 2 + alero)
	T.deforma = func(p: Vector3) -> Vector3:
		var k := clampf((p.y - a.y) / alto, 0.0, 1.0)
		var q := clampf(absf(p.x - c.x) / h.x, 0.0, 1.1) * clampf(absf(p.z - c.z) / h.y, 0.0, 1.1)
		return p + Y * (-hunde * alto * 4.0 * k * (1.0 - k) + punta * pow(q, 5.0))


## Remates de la cumbrera, con la cola alzada hacia dentro.
func _dragones(c: Vector3, eje: Vector3, m: float) -> void:
	T.parte("techo")
	var col: Color = S.get("lima_c", S.techo_c[0])
	for s: float in [-1.0, 1.0]:
		var p := c + eje * m * s + Y * 0.02
		T.miembro("teja", p, p + Y * 0.075 + eje * 0.012 * s, 0.032, 0.026, col)
		T.miembro("teja", p + Y * 0.075 + eje * 0.012 * s, p + Y * 0.125 - eje * 0.035 * s, 0.026, 0.008, col)


## Galería de columnas delante de una fachada: `o` es la esquina izquierda, en el suelo; `vanos`, los huecos entre columnas.
func galeria(o: Vector3, u: Vector3, n: Vector3, l: float, h: float, vanos: int, sal := 0.16) -> void:
	T.parte("muro")
	var f := o + n * sal
	for i in vanos + 1:
		var p := f + u * l * i / vanos
		T.cilindro("piedra", p, 0.046, 0.040, 0.03, Color(0.66, 0.63, 0.57), 10)
		T.cilindro("madera", p + Y * 0.02, 0.029, 0.026, h - 0.02, S.marco, 10)
		for k in 2: # ménsulas
			T.bloque("madera", Transform3D(_base(u), p + Y * (h + 0.035 + 0.035 * k)), Vector3(0.09 + 0.06 * k, 0.026, 0.05 + 0.03 * k), S.get("friso", S.marco))
	T.viga(f + Y * h, f + u * l + Y * h, 0.042, S.marco)
	if S.has("friso"):
		placa("cal", f + u * l * 0.5 + Y * (h - 0.055), u, n, l, 0.05, 0.018, S.friso)
		for i in vanos:
			placa("oro", f + u * l * (i + 0.5) / vanos + Y * (h - 0.055), u, n, l / vanos * 0.30, 0.022, 0.026, ORO)


## Farol de papel colgado.
func farol(p: Vector3, r := 0.045, c := Color(0.85, 0.16, 0.09)) -> void:
	T.viga(p, p + Y * r * 2.4, 0.008, NEGRO)
	T.bola("luz", Transform3D(Basis(), p), Vector3(r, r * 0.85, r), c, 10)
	for s: float in [-1.0, 1.0]:
		T.cilindro("oro", p + Y * (r * 0.80 * s - 0.006), r * 0.45, r * 0.45, 0.012, ORO, 8)
	T.viga(p - Y * r * 0.8, p - Y * r * 2.0, 0.010, ORO, "tela")


func recta() -> void:
	T.deforma = Callable()


## Cubierta de la civilización sobre el rectángulo a-b, según `forma`: "dos" aguas, "cuatro" aguas, "mansarda", "curva" (cuatro
## aguas de puntas alzadas) o "irimoya" (cuatro aguas con hastial arriba). Devuelve la altura de la cumbrera.
func cubierta(a: Vector3, b: Vector3, eje: Vector3, alto: float, noble := false) -> float:
	var vuela := minf(0.17, minf(b.x - a.x, b.z - a.z) * 0.19) # alero de las cubiertas curvas, menor en los cuerpos pequeños
	match S.get("forma", "dos"):
		"cuatro":
			faldones(a, b, alto, -1.0, 0.09, noble)
		"azotea":
			var h := 0.09
			T.parte("techo")
			var barro := edad < 5
			T.caja("cal", Vector3(a.x, a.y - 0.02, a.z), Vector3(b.x, a.y + 0.02, b.z), Color(0.58, 0.46, 0.32) if barro else Color(0.56, 0.52, 0.45))
			var c: Color = S.muro_c[0]
			for q: Array in [[a.x, b.z - 0.06, b.x, b.z], [b.x - 0.06, a.z, b.x, b.z], [a.x, a.z, b.x, a.z + 0.06], [a.x, a.z, a.x + 0.06, b.z]]:
				T.caja("cal", Vector3(q[0], a.y, q[1]), Vector3(q[2], a.y + h, q[3]), c * 0.96, 0.008 if barro else 0.0)
			if barro: # paja y tinajas al sol
				T.parte("detalle")
				for i in 2:
					P.tinaja(Vector3(lerpf(a.x, b.x, 0.25 + 0.16 * i), a.y + 0.02, lerpf(a.z, b.z, 0.28)), 0.05, Color(0.62, 0.36, 0.22))
			return a.y + h
		"cupulas":
			var m := minf(b.x - a.x, b.z - a.z)
			var l := (b - a).dot(eje)
			var k := maxi(1, int(round(l / m)))
			T.parte("techo")
			T.caja("piedra", Vector3(a.x - 0.05, a.y - 0.01, a.z - 0.05), Vector3(b.x + 0.05, a.y + 0.05, b.z + 0.05), S.muro_c[2 % S.muro_c.size()] * 1.05)
			var c := (a + b) / 2.0
			c.y = a.y + 0.05
			var r := minf(m, l / k) * 0.40
			for i in k:
				var p := c + eje * l * ((i + 0.5) / k - 0.5)
				T.cilindro("piedra", p, r * 1.10, r * 1.06, 0.07, S.muro_c[0], 8, true)
				domo(p + Y * 0.07, r, r * 0.92, S.cupula_c, "teja", 1.0, 8, true)
			return a.y + 0.12 + r * 0.92
		"ger": # techumbre abombada de fieltro con cuerdas y corona de madera
			T.deforma = func(p: Vector3) -> Vector3:
				var k := clampf((p.y - a.y) / alto, 0.0, 1.0)
				return p + Y * 0.55 * alto * k * (1.0 - k)
			var m := minf(b.x - a.x, b.z - a.z) / 2.0
			var r := faldones(a, b, alto, m * 0.70, 0.05, noble)
			recta()
			T.parte("techo")
			var c: Vector3 = (r[0] + r[1]) / 2.0
			var lado := minf(minf(r[1].x - r[0].x, r[1].z - r[0].z), 0.16)
			T.caja("cuero", r[0] - Vector3(0.02, 0.03, 0.02), r[1] + Vector3(0.02, 0.02, 0.02), S.techo_c[1])
			T.cilindro("madera", c, lado * 0.72, lado * 0.66, 0.06, S.marco, 14)
			T.cilindro("vidrio", c + Y * 0.061, lado * 0.46, lado * 0.46, 0.004, NEGRO, 12)
			return a.y + alto + 0.07
		"mansarda":
			var r := faldones(a, b, 0.34, 0.10, 0.05, noble)
			T.caja("cal", r[0] - Vector3(0.03, 0.02, 0.03), r[1] + Vector3(0.03, 0.025, 0.03), S.marco)
			var tipo: String = S.techo
			var col: Array = S.techo_c
			S.techo_c = S.get("alto_c", col)
			faldones(r[0] + Y * 0.025, r[1] + Y * 0.025, 0.13, -1.0, 0.0)
			S.techo = tipo
			S.techo_c = col
			return a.y + 0.50
		"curva":
			curva(a, b, alto, vuela)
			faldones(a, b, alto, -1.0, vuela, noble)
			recta()
			_punteras(a, b, alto, vuela)
		"irimoya":
			curva(a, b, alto, vuela, 0.10, 0.07)
			var med := minf(b.x - a.x, b.z - a.z) / 2.0
			var r := faldones(a, b, alto * 0.52, med * 0.46, vuela, noble)
			var sub: Vector3 = r[1] - r[0]
			var c: Vector3 = (r[0] + r[1]) / 2.0
			T.parte("techo")
			var m2: float = minf(sub.x, sub.z) / 2.0
			if eje == X:
				hastial(Vector3(r[1].x, c.y, c.z), -Z, X, m2, alto * 0.48)
			else:
				hastial(Vector3(c.x, c.y, r[1].z), X, Z, m2, alto * 0.48)
			tejado(r[0], r[1], eje, alto * 0.48, 0.05, 0.05, noble)
			recta()
			_dragones(c + Y * alto * 0.48, eje, sub.dot(eje) / 2.0 + 0.03)
		_:
			tejado(a, b, eje, alto, 0.09, 0.09, noble)
	return a.y + alto


## Remates de las esquinas alzadas.
func _punteras(a: Vector3, b: Vector3, _alto: float, alero: float) -> void:
	T.parte("techo")
	for q: Vector3 in [Vector3(b.x + alero, a.y, b.z + alero), Vector3(a.x - alero, a.y, b.z + alero), Vector3(b.x + alero, a.y, a.z - alero)]:
		var fuera := (q - (a + b) / 2.0) * Vector3(1, 0, 1)
		T.miembro("teja", q + Y * 0.09 - fuera.normalized() * 0.05, q + Y * 0.15 + fuera.normalized() * 0.03, 0.026, 0.012, S.get("lima_c", S.techo_c[0]))


## Cubierta plana con pretil.
func azotea(a: Vector3, b: Vector3, c := Color(0.52, 0.52, 0.50), pretil := 0.07) -> void:
	T.parte("techo")
	T.caja("cal", Vector3(a.x, a.y, a.z), Vector3(b.x, a.y + 0.02, b.z), c)
	for q: Array in [[a.x - 0.02, b.x + 0.02, b.z - 0.03, b.z + 0.025], [a.x - 0.02, b.x + 0.02, a.z - 0.02, a.z + 0.03], [b.x - 0.03, b.x + 0.025, a.z, b.z], [a.x - 0.02, a.x + 0.03, a.z, b.z]]:
		T.caja("cal", Vector3(q[0], a.y, q[2]), Vector3(q[1], a.y + pretil, q[3]), S.marco if S.marco.r > 0.5 else (S.muro_c[0] as Color) * 0.95)


## Almenas alrededor de la planta a-b, con suelo a la altura a.y.
func almenas(a: Vector3, b: Vector3, alto := 0.13, vuelo := 0.04) -> void:
	var c: Array = S.muro_c if S.muro in ["mamposteria", "sillar", "ladrillo"] else Piezas.PIEDRA
	var x0 := a.x - vuelo
	var x1 := b.x + vuelo
	var z0 := a.z - vuelo
	var z1 := b.z + vuelo
	T.caja("piedra", Vector3(x0, a.y - 0.05, z0), Vector3(x1, a.y + 0.01, z1), (c[0] as Color) * 0.75)
	for l: Array in [[Vector3(x0, a.y, z1), X, x1 - x0], [Vector3(x1, a.y, z1), -Z, z1 - z0], [Vector3(x0, a.y, z0), X, x1 - x0], [Vector3(x0, a.y, z1), -Z, z1 - z0]]:
		var o: Vector3 = l[0]
		var u: Vector3 = l[1]
		var largo: float = l[2]
		var dentro := -u.cross(Y) if u == X else u.cross(Y)
		if l[0].z == z0 or (u == -Z and l[0].x == x0):
			dentro = -dentro
		var k := maxi(3, int(round(largo / 0.16)))
		T.bloque("piedra", Transform3D(_base(u), o + u * largo / 2 + Y * 0.035 + dentro * 0.03), Vector3(largo, 0.07, 0.06), T.tono(c[0], 0.05))
		for i in k:
			T.bloque("piedra", Transform3D(_base(u), o + u * largo * (i + 0.5) / k + Y * (0.07 + (alto - 0.07) / 2) + dentro * 0.03), Vector3(largo / k * 0.60, alto - 0.07, 0.06), T.tono(c[i % c.size()], 0.08), 0.003, 0.006)
	var u2 := x0 + 0.05
	while u2 < x1: # canes bajo el vuelo
		T.caja("piedra", Vector3(u2 - 0.02, a.y - 0.10, z1 - vuelo), Vector3(u2 + 0.02, a.y - 0.05, z1), T.tono(c[1 % c.size()], 0.08))
		u2 += 0.10
	u2 = z0 + 0.05
	while u2 < z1:
		T.caja("piedra", Vector3(x1 - vuelo, a.y - 0.10, u2 - 0.02), Vector3(x1, a.y - 0.05, u2 + 0.02), T.tono(c[1 % c.size()], 0.08))
		u2 += 0.10


## Nave completa: muros, hastiales y cubierta a dos aguas. Devuelve la altura de la cumbrera.
func nave(a: Vector3, b: Vector3, eje: Vector3, pend := -1.0, noble := false, corte := Callable()) -> float:
	var v := Z if eje == X else X
	var med := (b - a).dot(v) / 2.0
	var alto := med * (float(S.pend) if pend < 0 else pend)
	T.parte("muro")
	cuerpo(a, b)
	if S.get("forma", "dos") != "dos" and not corte.is_valid():
		return cubierta(Vector3(a.x, b.y, a.z), b, eje, alto, noble)
	var c := (a + b) / 2.0
	c.y = b.y
	if eje == X:
		hastial(Vector3(b.x - 0.002, b.y, c.z), -Z, X, med, alto - 0.01)
	else:
		hastial(Vector3(c.x, b.y, b.z - 0.002), X, Z, med, alto - 0.01)
	tejado(Vector3(a.x, b.y, a.z), b, eje, alto, 0.09, 0.0 if S.get("escalon", false) else 0.09, noble, corte)
	if S.get("escalon", false):
		escalones(Vector3(b.x, b.y, c.z) if eje == X else Vector3(c.x, b.y, b.z), -Z if eje == X else X, eje, med, alto)
	return b.y + alto


## Suelo del edificio: en la edad moderna, una losa de hormigón con juntas; antes, nada (el juego pone tierra pisada).
func solar(a: Vector3, b: Vector3) -> void:
	if edad < 6:
		return
	T.parte("cimiento")
	T.caja("cal", a, Vector3(b.x, 0.025, b.z), Color(0.54, 0.53, 0.50))
	var n := int(round((b.x - a.x) / 0.46))
	for i in n:
		for j in n:
			T.caja("piedra", Vector3(lerpf(a.x, b.x, float(i) / n) + 0.006, 0.025, lerpf(a.z, b.z, float(j) / n) + 0.006),
				Vector3(lerpf(a.x, b.x, (i + 1.0) / n) - 0.006, 0.030, lerpf(a.z, b.z, (j + 1.0) / n) - 0.006), T.tono(Color(0.60, 0.59, 0.56), 0.04))


## Cuerpo de edificio corriente de la edad: chozas, casa larga, nave con zócalo, nave con impostas o caja con azotea.
## `a.y` es el suelo y `b.y` el alero. Devuelve la altura de la cumbrera.
func pabellon(a: Vector3, b: Vector3, eje: Vector3) -> float:
	match edad:
		1:
			var r := minf(b.x - a.x, b.z - a.z) / 2.0
			choza((a + b) / 2.0 * Vector3(1, 0, 1), r, r * 1.9, 0.9)
			return r * 1.9
		6:
			T.parte("muro")
			cuerpo(a + Y * 0.03, b)
			azotea(Vector3(a.x, b.y, a.z), b)
			T.parte("detalle")
			var c := Vector3(lerpf(a.x, b.x, 0.3), b.y + 0.02, lerpf(a.z, b.z, 0.35))
			T.caja("acero", c, c + Vector3(0.22, 0.12, 0.18), Color(0.62, 0.63, 0.64)) # climatización
			T.cilindro("vidrio", c + Vector3(0.11, 0.121, 0.09), 0.06, 0.06, 0.003, Color(0.10, 0.10, 0.11), 12)
			return b.y + 0.14
	T.parte("cimiento")
	var alto_z := 0.12 if edad > 2 else 0.05
	zocalo(a, b, alto_z)
	var cum := nave(a + Y * alto_z * 0.8, b, eje)
	if edad == 5:
		T.parte("muro")
		for y: float in [b.y - 0.05]:
			T.caja("cal", Vector3(a.x - 0.015, y, b.z), Vector3(b.x + 0.03, y + 0.045, b.z + 0.03), S.marco)
			T.caja("cal", Vector3(b.x, y, a.z - 0.015), Vector3(b.x + 0.03, y + 0.045, b.z + 0.03), S.marco)
	return cum


# --- Huecos ---


## Hueco con arco (`punta` lo hace ojival) y dovelas; `c` es el centro del umbral.
func arco(c: Vector3, u: Vector3, n: Vector3, w: float, h: float, relleno: Color, punta := true, mat := "vidrio", dovela := Color(0.62, 0.58, 0.50)) -> void:
	var rec := h - w * (0.75 if punta else 0.5)
	placa(mat, c + Y * rec / 2, u, n, w, rec, 0.028, relleno)
	var filas := 7
	var antes := [c - u * (w / 2 + 0.018) + Y * rec, c + u * (w / 2 + 0.018) + Y * rec]
	for i in filas:
		var k := (i + 0.5) / filas
		var f := func(t: float) -> float: return (1.0 - pow(t, 1.5)) if punta else sqrt(maxf(0.0, 1.0 - t * t))
		placa(mat, c + Y * (rec + (h - rec) * k), u, n, w * f.call(k), (h - rec) / filas + 0.002, 0.028, relleno)
		var k1 := (i + 1.0) / filas
		for s in 2:
			var ancho: float = w / 2 * f.call(k1) + 0.018
			var q := c + u * ancho * (1.0 if s else -1.0) + Y * (rec + (h - rec + 0.018) * k1)
			T.viga(antes[s] + n * 0.022, q + n * 0.022, 0.038, dovela, "piedra", 0.045)
			antes[s] = q
	for s: float in [-1.0, 1.0]:
		T.viga(c + u * s * (w / 2 + 0.018) + n * 0.022, c + u * s * (w / 2 + 0.018) + n * 0.022 + Y * rec, 0.038, dovela, "piedra", 0.045)


## Puerta del estilo, con el color del jugador; `c` es el centro del umbral, en la cara del muro.
func puerta(c: Vector3, u: Vector3, n: Vector3, w := 0.26, h := 0.42) -> void:
	if h < 0.50: # las grandes ya lo son
		h = minf(h * Escalas.PUERTA.y, 0.52)
		w *= Escalas.PUERTA.x
	match S.vano:
		"hueco":
			placa("vidrio", c + Y * h / 2, u, n, w, h, 0.02, NEGRO)
			for s: float in [-1.0, 1.0]:
				T.viga(c + u * s * w / 2 + n * 0.03, c + u * s * w / 2 + n * 0.03 + Y * h, 0.05, S.marco)
			T.viga(c - u * (w / 2 + 0.05) + n * 0.03 + Y * h, c + u * (w / 2 + 0.05) + n * 0.03 + Y * h, 0.055, S.marco)
			placa("equipo", c + u * w * 0.28 + Y * h * 0.48, u, n, w * 0.42, h * 0.92, 0.035, Piezas.EQUIPO)
		"arco", "crucero", "medio_punto":
			arco(c, u, n, w, h * 1.12, Piezas.EQUIPO, S.vano == "arco", "equipo", S.marco if S.vano != "arco" else Color(0.62, 0.58, 0.50))
			placa("vidrio", c + Y * h * 0.5, u, n, 0.008, h * 0.95, 0.032, NEGRO)
			for q: float in [0.25, 0.62]:
				for s: float in [-1.0, 1.0]:
					placa("acero", c + u * s * w * 0.27 + Y * h * q, u, n, w * 0.38, 0.022, 0.036, HIERRO)
		"guillotina", "balcon":
			placa("cal", c + Y * h * 0.58, u, n, w + 0.10, h * 1.16, 0.03, S.marco)
			placa("equipo", c + Y * h * 0.45, u, n, w, h * 0.9, 0.045, Piezas.EQUIPO)
			for q: Vector2 in [Vector2(-0.24, 0.24), Vector2(0.24, 0.24), Vector2(-0.24, 0.66), Vector2(0.24, 0.66)]:
				placa("equipo", c + u * q.x * w + Y * h * q.y, u, n, w * 0.34, h * 0.30, 0.052, Piezas.EQUIPO * 0.7)
			placa("vidrio", c + Y * h * 1.0, u, n, w, h * 0.13, 0.04, Color(0.62, 0.52, 0.28))
			for k in 2:
				placa("piedra", c + Y * (0.02 + 0.025 * (1 - k)), u, n, w + 0.12, 0.05 - 0.025 * k, 0.09 + 0.06 * k, Piezas.PIEDRA[2])
		"cristal":
			placa("equipo", c + Y * h * 0.54, u, n, w + 0.06, h * 1.08, 0.022, Piezas.EQUIPO)
			P.cristal(c + Y * h * 0.49 + n * 0.026, u, n, w, h * 0.96, 2)
		_:
			var k := h / 0.42
			for i in 6:
				placa("equipo", c + u * w * ((i + 0.5) / 6 - 0.5) + Y * h / 2, u, n, w / 6 - 0.005, h, 0.022, T.tono(Piezas.EQUIPO, 0.12))
			for q: float in [0.22, 0.75]:
				placa("acero", c + Y * h * q, u, n, w * 0.94, 0.02, 0.030, HIERRO)
			for s: float in [-1.0, 1.0]:
				T.viga(c + u * s * (w / 2 + 0.02) + n * 0.02, c + u * s * (w / 2 + 0.02) + n * 0.02 + Y * (h + 0.02), 0.044 * k, S.marco)
			T.viga(c - u * (w / 2 + 0.06) + n * 0.025 + Y * (h + 0.02), c + u * (w / 2 + 0.06) + n * 0.025 + Y * (h + 0.02), 0.05 * k, S.marco)


## Ventana del estilo; `c` es su centro, en la cara del muro.
func ventana(c: Vector3, u: Vector3, n: Vector3, w := 0.17, h := 0.22) -> void:
	match S.vano:
		"hueco":
			placa("vidrio", c, u, n, w * 0.8, h * 0.7, 0.012, NEGRO)
			T.viga(c - u * w * 0.5 + Y * h * 0.4 + n * 0.02, c + u * w * 0.5 + Y * h * 0.4 + n * 0.02, 0.03, S.marco)
			T.viga(c - u * w * 0.5 - Y * h * 0.4 + n * 0.02, c + u * w * 0.5 - Y * h * 0.4 + n * 0.02, 0.03, S.marco)
		"arco":
			arco(c - Y * h / 2, u, n, w * 0.62, h * 1.1, Color(0.10, 0.13, 0.17))
			placa("piedra", c, u, n, 0.014, h, 0.034, Color(0.62, 0.58, 0.50))
		"medio_punto": # arco redondo con parteluz
			arco(c - Y * h * 0.5, u, n, w * 0.84, h * 1.08, Color(0.11, 0.15, 0.19), false, "vidrio", S.marco)
			placa("cal", c, u, n, 0.016, h * 0.9, 0.034, S.marco)
			placa("cal", c - Y * (h * 0.5 + 0.012), u, n, w * 1.15, 0.026, 0.05, S.marco)
		"crucero": # ventana renacentista: cruz de piedra y guardapolvo
			placa("cal", c, u, n, w + 0.07, h + 0.07, 0.022, S.marco)
			placa("vidrio", c, u, n, w, h, 0.026, Color(0.10, 0.14, 0.19))
			placa("cal", c, u, n, 0.022, h, 0.038, S.marco)
			placa("cal", c + Y * h * 0.16, u, n, w, 0.022, 0.038, S.marco)
			placa("cal", c + Y * (h * 0.5 + 0.045), u, n, w + 0.11, 0.028, 0.05, S.marco)
		"balcon": # ventana alta con contraventanas y barandilla de forja
			placa("cal", c, u, n, w + 0.05, h + 0.06, 0.022, S.marco)
			placa("vidrio", c, u, n, w * 0.86, h, 0.026, Color(0.13, 0.17, 0.22))
			placa("cal", c, u, n, 0.014, h, 0.032, S.marco)
			for s: float in [-1.0, 1.0]:
				placa("madera", c + u * s * w * 0.70, u, n, w * 0.36, h * 1.0, 0.024, Color(0.50, 0.54, 0.55))
			placa("piedra", c - Y * (h * 0.5 + 0.018), u, n, w * 1.5, 0.026, 0.07, S.marco)
			for y: float in [-0.40, -0.18]:
				placa("acero", c + Y * h * y + n * 0.055, u, n, w * 1.4, 0.012, 0.012, HIERRO)
			for i in 7:
				placa("acero", c + u * w * 1.4 * (i / 6.0 - 0.5) - Y * h * 0.32 + n * 0.055, u, n, 0.009, h * 0.30, 0.010, HIERRO)
		"celosia": # enrejado de madera sobre papel
			placa("madera", c, u, n, w + 0.045, h + 0.045, 0.024, S.marco)
			placa("cal", c, u, n, w, h, 0.028, S.get("papel", Color(0.74, 0.66, 0.48)))
			for i in 4:
				placa("madera", c + u * w * (i / 3.0 - 0.5) * 0.8, u, n, 0.012, h, 0.036, S.marco * 0.8)
				placa("madera", c + Y * h * (i / 3.0 - 0.5) * 0.8, u, n, w, 0.012, 0.036, S.marco * 0.8)
		"guillotina":
			P.guillotina(c + n * 0.012, u, n, S.marco)
		"cristal":
			P.cristal(c + n * 0.016, u, n, w * 1.35, h * 1.2, maxi(1, int(round(w / 0.12))))
		_:
			P.ventana(c + n * 0.012, u, n, w, h, maxi(2, int(round(w / 0.09))))


## Fila de ventanas repartidas a lo largo de una pared.
func ventanas(o: Vector3, u: Vector3, n: Vector3, l: float, cuantas: int, w := 0.17, h := 0.22) -> void:
	for i in cuantas:
		ventana(o + u * l * (i + 0.5) / cuantas, u, n, w, h)


# --- Piezas grandes ---


## Torre cuadrada: `remate` "almenas", "chapitel" o "plano".
func torre(c: Vector3, lado: float, h: float, remate: String, alto_remate := 0.6) -> void:
	var a := c - Vector3(lado / 2, 0, lado / 2)
	var b := c + Vector3(lado / 2, h, lado / 2)
	T.parte("muro")
	cuerpo(a, b)
	match remate:
		"almenas":
			almenas(Vector3(a.x, b.y, a.z), b)
		"chapitel":
			piramide(Vector3(a.x, b.y, a.z), b, alto_remate, 0.06, true)
		"plano":
			azotea(Vector3(a.x, b.y, a.z), b)


## Muro redondo de sillares o ladrillos, de radio `r0` abajo y `r1` arriba.
func rollo(c: Vector3, r0: float, r1: float, h: float, col: Array, mat := "piedra", hil := 0.07, lad := 0.14) -> void:
	T.cilindro(mat, c, r0, r1, h, (col[0] as Color) * 0.72, 28)
	var filas := maxi(1, int(round(h / hil)))
	var hh := h / filas
	for f in filas:
		var r := lerpf(r0, r1, (f + 0.5) / filas)
		var n := maxi(6, int(round(TAU * r / lad)))
		for i in n:
			var a := TAU * (i + (0.5 if f % 2 else 0.0)) / n
			var d := Vector3(cos(a), 0, sin(a))
			T.bloque(mat, Transform3D(Basis(Vector3(-d.z, 0, d.x), Y, -d), c + d * (r + 0.004) + Y * hh * (f + 0.5)),
				Vector3(TAU * r / n - 0.007, hh - 0.007, 0.022), T.tono(col[T.rng.randi() % col.size()], 0.10), 0.003)


## Almenas sobre un muro redondo.
func corona(c: Vector3, r: float, col: Array, alto := 0.13, mat := "piedra") -> void:
	T.cilindro(mat, c - Y * 0.05, r - 0.03, r + 0.03, 0.05, (col[0] as Color) * 0.8, 28)
	T.cilindro(mat, c, r + 0.03, r + 0.03, 0.012, (col[0] as Color) * 0.75, 28)
	var n := maxi(8, int(round(TAU * r / 0.17)))
	for i in n * 2:
		var a := TAU * i / (n * 2)
		var d := Vector3(cos(a), 0, sin(a))
		var h := alto if i % 2 == 0 else 0.055
		T.bloque(mat, Transform3D(Basis(Vector3(-d.z, 0, d.x), Y, -d), c + d * r + Y * h / 2), Vector3(TAU * r / (n * 2) * 1.12, h, 0.055), T.tono(col[i % col.size()], 0.08), 0.002)


## Asta con bandera del jugador.
func bandera(p: Vector3, alto := 0.5, u := Vector3(1, 0, 0), largo := 0.26) -> void:
	T.viga(p, p + Y * alto, 0.020, S.marco if edad < 5 else Color(0.80, 0.80, 0.80), "madera" if edad < 5 else "acero")
	T.bola("oro", Transform3D(Basis(), p + Y * alto), Vector3.ONE * 0.022, ORO, 6)
	var n := 5
	for i in n:
		var z := 0.022 * sin(i * 1.5)
		T.bloque("equipo", Transform3D(_base(u), p + u * largo * (i + 0.5) / n + Y * (alto - 0.09 - 0.008 * i) + u.cross(Y) * z), Vector3(largo / n * 1.05, 0.15 - 0.012 * i, 0.010), Piezas.EQUIPO * (1.0 if i % 2 else 0.85))


## Choza cónica de varas y pieles, con la entrada hacia `ang`.
func choza(c: Vector3, r: float, alto: float, ang: float, banda := true) -> void:
	T.parte("cimiento")
	var n := int(r * 34)
	for i in n:
		var a := TAU * i / n
		if absf(angle_difference(a, ang)) > 0.34:
			T.bola("piedra", Transform3D(Basis(Y, a), c + Vector3(cos(a) * (r + 0.04), 0.025, sin(a) * (r + 0.04))), Vector3(0.075, 0.06, 0.07) * T.rng.randf_range(0.8, 1.2), T.tono(Piezas.PIEDRA[i % 4], 0.15), 8)
	match S.get("choza", "cono"):
		"caballete":
			tienda(c, r, alto, ang, banda)
			return
		"cupula":
			cupula(c, r, alto, ang, banda)
			return
		"barro":
			barro(c, r, alto, ang, banda)
			return
		"foso":
			foso(c, r, alto, ang, banda)
			return
		"cubo":
			cubo(c, r, alto, ang, banda)
			return
	T.cilindro("tierra", c, r, r, 0.012, Color(0.24, 0.17, 0.11), 24)
	T.parte("varas")
	for i in 11:
		var a := TAU * (i + 0.5) / 11
		var pie := c + Vector3(cos(a), 0, sin(a)) * r * 0.97
		var punta := c + Vector3(-cos(a) * 0.09, alto + 0.08 + T.rng.randf() * 0.10, -sin(a) * 0.09)
		for k in 6:
			T.viga(pie.lerp(punta, k / 6.0), pie.lerp(punta, (k + 1) / 6.0), 0.032, Piezas.TABLA)
	T.parte("techo")
	var entrada := func(a: float, rr: float) -> bool: return absf(angle_difference(a, ang)) < 0.20 / r and rr > r * 0.62
	T.cono_paja(c + Y * 0.03, r, alto - 0.06, S.techo_c, int(alto * 10), entrada)
	var piel: Array = S.get("piel_c", [Color(0.46, 0.31, 0.19)])
	var k := maxi(6, int(r * 14))
	var abre := 0.36 / r
	for i in k:
		var a := ang + abre + (TAU - abre * 2) * i / (k - 1.0)
		for f in 2:
			P.piel(c, r, alto, a + 0.30 * f, 0.10 + 0.36 * f + T.rng.randf_range(-0.03, 0.03), Vector2(TAU * r / k * 0.95, alto * 0.30) * T.rng.randf_range(0.85, 1.1), T.tono(piel[(i + f * 2) % piel.size()], 0.10))
	T.parte("detalle")
	if banda:
		var m := int(r * 62)
		for i in m:
			P.piel(c, r + 0.05, alto + 0.05, TAU * i / m, 0.47, Vector2(0.066, 0.085), Piezas.EQUIPO * (1.0 if i % 4 else 0.7), "equipo")
	var d := Vector3(cos(ang), 0, sin(ang))
	var l := Vector3(-d.z, 0, d.x)
	var q := c + d * (r + 0.02)
	placa("vidrio", c + d * r * 0.74 + Y * 0.20, l, d, 0.24, 0.40, 0.03, NEGRO)
	for s: float in [-1.0, 1.0]:
		T.viga(q + l * 0.17 * s, q + l * 0.13 * s - d * 0.10 + Y * 0.46, 0.042, Piezas.TABLA)
	T.viga(q - l * 0.19 - d * 0.09 + Y * 0.45, q + l * 0.19 - d * 0.09 + Y * 0.45, 0.042, Piezas.TABLA)
	T.bloque("equipo", Transform3D(_base(l).rotated(d, 0.16), q + l * 0.12 - d * 0.03 + Y * 0.22), Vector3(0.09, 0.40, 0.02), Piezas.EQUIPO, 0.008)


## Buhardilla: ventana con frontón que sale de la cubierta; `c` es el centro de su base, en el plano de la fachada.
func lucarna(c: Vector3, u: Vector3, n: Vector3, w := 0.24, h := 0.30, fondo := 0.30) -> void:
	T.parte("techo")
	T.bloque("cal", Transform3D(_base(u), c + Y * h / 2 - n * fondo / 2), Vector3(w, h, fondo), S.marco)
	placa("vidrio", c + Y * h * 0.50, u, n, w * 0.58, h * 0.74, 0.010, Color(0.10, 0.14, 0.19))
	placa("cal", c + Y * h * 0.50, u, n, 0.014, h * 0.74, 0.016, S.marco)
	placa("cal", c + Y * h, u, n, w + 0.05, 0.026, 0.025, S.marco)
	var p := c + Y * (h + 0.012)
	T.cara("cal", [p + n * 0.012 - u * w * 0.56, p + n * 0.012 + u * w * 0.56, p + n * 0.012 + Y * w * 0.62], S.marco, [X, Y, Z], 0.2)
	T.cara("cal", [p + n * 0.012 + u * w * 0.56, p + n * 0.012 - u * w * 0.56, p + n * 0.012 + Y * w * 0.62], S.marco, [X, Y, Z], 0.2)
	for s: float in [-1.0, 1.0]:
		var d := (u * s * w * 0.60 - Y * w * 0.62).normalized()
		var nn := n.cross(d).normalized()
		if nn.y < 0:
			nn = -nn
		T.bloque("piedra", Transform3D(Basis(n, nn, n.cross(nn)), p + Y * w * 0.62 + d * w * 0.46 - n * (fondo / 2 - 0.03)), Vector3(fondo + 0.03, 0.022, w * 0.94), S.techo_c[0])


## Torrecilla redonda con chapitel cónico. `y0` es donde arranca (con ménsula si está en el aire).
func torreon(c: Vector3, r: float, h: float, alto: float, vuela := false) -> void:
	T.parte("muro")
	if vuela:
		T.torno("cal", Transform3D(Basis(), c - Y * r * 1.3), [[0.0, 0.02, 0.02], [r * 0.6, r * 0.55, r * 0.55], [r * 1.3, r, r]], (S.muro_c[0] as Color) * 0.95, 18)
	rollo(c, r, r, h, S.muro_c, "piedra", 0.075, 0.13)
	T.cilindro("cal", c + Y * (h - 0.03), r + 0.025, r + 0.035, 0.05, S.marco if S.marco.r > 0.5 else (S.muro_c[0] as Color), 18, true)
	T.parte("techo")
	T.cilindro("piedra", c + Y * h, r + 0.05, 0.01, alto, (S.get("noble_c", S.techo_c)[0] as Color) * 0.8, 18, true)
	T.cono_paja(c + Y * h, r + 0.06, alto, S.get("noble_c", S.techo_c), maxi(5, int(alto / 0.075)), Callable(), "piedra")
	T.parte("detalle")
	T.viga(c + Y * (h + alto - 0.03), c + Y * (h + alto + 0.12), 0.014, ORO, "oro")
	T.bola("oro", Transform3D(Basis(), c + Y * (h + alto + 0.05)), Vector3.ONE * 0.022, ORO, 8)


## Hastial escalonado que sobresale de la cubierta; `c` es el centro de su base.
func escalones(c: Vector3, u: Vector3, n: Vector3, m: float, h: float, filas := 5) -> void:
	T.parte("muro")
	var nuc := _nucleo()
	for f in filas:
		var w := m * (1.0 - float(f) / filas) + 0.02
		var y := h * f / filas
		var p := c + Y * (y + h / filas * 0.55)
		T.bloque(nuc[0], Transform3D(_base(u), p - n * 0.02), Vector3(w * 2.0, h / filas * 1.1, 0.09), nuc[1])
		if S.muro in ["ladrillo", "sillar", "mamposteria"]:
			pano(c - u * w + Y * y + n * 0.024, u, n, w * 2.0, h / filas * 1.1)
		for s: float in [-1.0, 1.0]:
			var w1 := m * (1.0 - (f + 1.0) / filas) + 0.02 if f < filas - 1 else 0.0
			T.bloque("cal", Transform3D(_base(u), c + u * s * (w + w1) / 2.0 + Y * (y + h / filas * 1.1) - n * 0.02), Vector3(w - w1 + 0.03, 0.028, 0.13), S.marco)
	T.bola("cal", Transform3D(Basis(), c + Y * (h * 1.02 + 0.07)), Vector3.ONE * 0.04, S.marco, 8)


## Media naranja, o bulbo si `bulbo` es mayor que 1, con remate dorado. `c` es el centro de su base.
func domo(c: Vector3, r: float, alto: float, color: Color, mat := "acero", bulbo := 1.0, nervios := 0, remate := true) -> void:
	T.parte("techo")
	var p: Array = []
	for j in 11:
		var k := j / 10.0
		var w := cos(k * PI / 2) if bulbo <= 1.0 else (1.0 + (bulbo - 1.0) * sin(minf(k * 2.6, 1.0) * PI)) * pow(1.0 - k, 0.62)
		p.append([alto * (sin(k * PI / 2) if bulbo <= 1.0 else k), maxf(r * w, 0.004), maxf(r * w, 0.004)])
	T.torno(mat, Transform3D(Basis(), c), p, color, 24)
	for i in nervios:
		var a := TAU * i / nervios
		var antes := c + Vector3(cos(a), 0, sin(a)) * float(p[0][1])
		for j in range(1, 11):
			var q := c + Vector3(cos(a), 0, sin(a)) * float(p[j][1]) + Y * float(p[j][0])
			T.viga(antes, q, 0.018, color * 0.8, mat)
			antes = q
	if remate:
		T.parte("detalle")
		T.viga(c + Y * (alto - 0.02), c + Y * (alto + r * 0.5 + 0.06), 0.014, ORO, "oro")
		T.bola("oro", Transform3D(Basis(), c + Y * (alto + 0.05)), Vector3.ONE * (0.016 + r * 0.05), ORO, 8)


## Tambor redondo con ventanas estrechas y cúpula de bulbo con cruz: `c` es el centro de su base; `h`, la altura del tambor.
func cupulin(c: Vector3, r: float, h: float, color: Color, mat := "acero", muro := Color(0.88, 0.85, 0.78), bulbo := 1.35) -> void:
	T.parte("muro")
	T.cilindro("cal", c, r, r, h, muro, 18, true)
	T.cilindro("cal", c + Y * (h - 0.035), r + 0.018, r + 0.018, 0.035, S.marco if S.marco.r > 0.5 else muro, 18, true)
	T.parte("detalle")
	for i in 8:
		var d := Vector3(cos(TAU * i / 8 + 0.39), 0, sin(TAU * i / 8 + 0.39))
		if d.x + d.z > -0.2:
			placa("vidrio", c + d * r + Y * h * 0.48, Vector3(d.z, 0, -d.x), d, r * 0.20, h * 0.58, 0.008, Color(0.09, 0.10, 0.13))
	domo(c + Y * h, r * 1.02, r * 2.5, color, mat, bulbo, 10, false)
	var p := c + Y * (h + r * 2.45)
	T.parte("detalle")
	T.viga(p, p + Y * (0.10 + r * 0.7), 0.012, ORO, "oro")
	T.viga(p - X * 0.035 * (1 + r) + Y * (0.05 + r * 0.45), p + X * 0.035 * (1 + r) + Y * (0.05 + r * 0.45), 0.011, ORO, "oro")


## Remate de tablas caladas en un hastial de madera, con el gallo o caballo de la cumbrera. `c` es el centro de la base.
func calado(c: Vector3, u: Vector3, n: Vector3, m: float, h: float, color := Color(0.88, 0.82, 0.68)) -> void:
	T.parte("detalle")
	var o := c + n * 0.10
	for s: float in [-1.0, 1.0]:
		var a := o + u * s * (m + 0.07) - Y * 0.07
		var b := o + Y * (h + 0.02)
		T.viga(a, b, 0.024, color, "madera", 0.060)
		var k := maxi(4, int(m / 0.055))
		for i in k:
			T.bloque("madera", Transform3D(_base(u).rotated(n, 0.785), a.lerp(b, (i + 0.5) / k) - Y * 0.045), Vector3(0.032, 0.032, 0.014), color)
	T.bloque("madera", Transform3D(_base(u), o + Y * (h - 0.05)), Vector3(0.05, 0.17, 0.018), color)
	T.miembro("madera", o + Y * (h + 0.03) - n * 0.06, o + Y * (h + 0.14) + n * 0.04, 0.030, 0.018, color * 0.8)


## Choza abovedada de ramas curvadas, cubierta de pieles; con `S.huesos`, sobre un zócalo de huesos de mamut.
func cupula(c: Vector3, r: float, alto: float, ang: float, banda := true) -> void:
	var h := minf(alto * 0.72, r * 1.15)
	T.cilindro("tierra", c, r, r, 0.012, Color(0.24, 0.17, 0.11), 24)
	var en := func(a: float, k: float, sal := 0.0) -> Vector3: # punto de la bóveda: ángulo y fracción de arco
		return c + Vector3(cos(a) * cos(k * PI / 2), 0, sin(a) * cos(k * PI / 2)) * (r + sal) + Y * sin(k * PI / 2) * (h + sal)
	T.parte("varas")
	for i in 12:
		var a := TAU * (i + 0.5) / 12
		for k in 7:
			T.viga(en.call(a, k / 7.0), en.call(a, (k + 1) / 7.0), 0.030, Piezas.TABLA)
	T.parte("techo")
	var piel: Array = S.get("piel_c", [Color(0.46, 0.31, 0.19)])
	var filas := 5
	for f in filas:
		var k := (f + 0.45) / filas
		var n := maxi(5, int(round(TAU * r * cos(k * PI / 2) / 0.28)))
		for i in n:
			var a := TAU * (i + 0.5 * (f % 2)) / n
			if f < 2 and absf(angle_difference(a, ang)) < 0.22 / r:
				continue
			var p: Vector3 = en.call(a, k, 0.022 - f * 0.002)
			var nn := ((p - c) * Vector3(1.0 / r, r / (h * h), 1.0 / r)).normalized()
			var u := Vector3(-sin(a), 0, cos(a))
			var b := Basis(u, nn, u.cross(nn)).rotated(nn, T.rng.randf_range(-0.12, 0.12))
			T.bloque("cuero", Transform3D(b, p), Vector3(TAU * r * cos(k * PI / 2) / n * 1.28, 0.024, 0.5 * PI * lerpf(r, h, 0.5) / filas * 1.34), T.tono(piel[(i * 2 + f) % piel.size()], 0.10), 0.018, 0.008)
	T.bloque("cuero", Transform3D(Basis(), c + Y * (h + 0.02)), Vector3(r * 0.42, 0.03, r * 0.42), piel[0], 0.03)
	T.parte("detalle")
	if banda:
		var m := int(r * 62)
		for i in m:
			var a := TAU * i / m
			if absf(angle_difference(a, ang)) < 0.26 / r:
				continue
			var p: Vector3 = en.call(a, 0.42, 0.045)
			var u := Vector3(-sin(a), 0, cos(a))
			var nn := ((p - c) * Vector3(1.0 / r, r / (h * h), 1.0 / r)).normalized()
			T.bloque("equipo", Transform3D(Basis(u, nn, u.cross(nn)), p), Vector3(TAU * r / m * 0.86, 0.014, 0.08), Piezas.EQUIPO * (1.0 if i % 4 else 0.7))
	if S.get("huesos", false): # quijadas y colmillos de mamut al pie
		var hueso := Color(0.80, 0.73, 0.58)
		var m := int(r * 15)
		for i in m:
			var a := TAU * i / m
			if absf(angle_difference(a, ang)) < 0.30 / r:
				continue
			var d := Vector3(cos(a), 0, sin(a))
			var u := Vector3(-d.z, 0, d.x)
			for f in 2:
				var p := c + d * (r + 0.05 - f * 0.02) + Y * (0.07 + f * 0.11)
				T.miembro("cal", p - u * 0.12, p + u * 0.02 + Y * 0.03, 0.034, 0.046, T.tono(hueso, 0.10))
				T.miembro("cal", p + u * 0.02 + Y * 0.03, p + u * 0.13 - Y * 0.02, 0.046, 0.026, T.tono(hueso, 0.10))
	else:
		for i in int(r * 20):
			var a := TAU * i / int(r * 20)
			if absf(angle_difference(a, ang)) > 0.30 / r:
				T.bola("piedra", Transform3D(Basis(Y, a), c + Vector3(cos(a), 0, sin(a)) * (r + 0.05) + Y * 0.02), Vector3(0.06, 0.05, 0.055) * T.rng.randf_range(0.8, 1.2), T.tono(Piezas.PIEDRA[i % 4], 0.12), 8)
	var d := Vector3(cos(ang), 0, sin(ang)) # boca con dos colmillos o ramas en arco
	var l := Vector3(-d.z, 0, d.x)
	var q := c + d * (r + 0.03)
	var w := 0.15 + r * 0.05
	placa("vidrio", c + d * (r * 0.90) + Y * w * 1.35, l, d, w * 2.0, w * 2.7, 0.03, NEGRO)
	var antes := [q - l * w * 1.15, q + l * w * 1.15]
	for i in 6:
		var t := (i + 1) / 6.0 * PI / 2
		for s in 2:
			var p := q + l * w * 1.15 * cos(t) * (1.0 if s else -1.0) + Y * w * 2.9 * sin(t) - d * 0.05 * t
			T.miembro("cal" if S.get("huesos", false) else "madera", antes[s], p, 0.036, 0.032, Color(0.86, 0.79, 0.64) if S.get("huesos", false) else Piezas.TABLA)
			antes[s] = p
	T.bloque("equipo", Transform3D(_base(l), q + l * w * 0.55 + Y * w * 1.1 - d * 0.01), Vector3(w * 0.85, w * 2.2, 0.02), Piezas.EQUIPO, 0.008)


## Casa cúbica de adobe con azotea, a la que se entra por el tejado con una escala.
func cubo(c: Vector3, r: float, alto: float, ang: float, banda := true) -> void:
	var m := r * 0.80
	var h := alto * 0.50
	var a := c - Vector3(m, 0, m * 0.92)
	var b := c + Vector3(m, h, m * 0.92)
	T.parte("muro")
	cuerpo(a, b)
	T.parte("techo")
	T.caja("cal", Vector3(a.x + 0.03, h - 0.02, a.z + 0.03), Vector3(b.x - 0.03, h + 0.015, b.z - 0.03), Color(0.60, 0.48, 0.33))
	for q: Array in [[a.x, b.z - 0.07, b.x, b.z], [b.x - 0.07, a.z, b.x, b.z], [a.x, a.z, b.x, a.z + 0.07], [a.x, a.z, a.x + 0.07, b.z]]:
		T.caja("cal", Vector3(q[0], h - 0.02, q[1]), Vector3(q[2], h + 0.09, q[3]), S.muro_c[0], 0.012)
	T.parte("detalle")
	placa("vidrio", Vector3(lerpf(a.x, b.x, 0.62), h + 0.017, lerpf(a.z, b.z, 0.55)), X, Y, m * 0.36, m * 0.30, 0.006, NEGRO) # boca en la azotea
	var d := Z if sin(ang) > cos(ang) else X
	var l := X if d == Z else -Z
	var f := c + d * (m * (0.92 if d == Z else 1.0) + 0.012)
	for s: float in [-0.055, 0.055]: # escala
		T.viga(f - l * m * 0.48 + l * s + d * 0.17, f - l * m * 0.48 + l * s + Y * (h + 0.26), 0.024, S.marco * 1.2)
	for i in 6:
		var t := (i + 0.6) / 6.5
		T.viga(f - l * m * 0.48 - l * 0.055 + d * 0.17 * (1.0 - t) + Y * (h + 0.26) * t, f - l * m * 0.48 + l * 0.055 + d * 0.17 * (1.0 - t) + Y * (h + 0.26) * t, 0.018, S.marco * 1.4)
	placa("vidrio", f + l * m * 0.34 + Y * 0.17, l, d, 0.19, 0.33, 0.016, NEGRO)
	placa("equipo", f + l * (m * 0.34 + 0.04) + Y * 0.16, l, d, 0.11, 0.30, 0.03, Piezas.EQUIPO)
	T.viga(f + l * (m * 0.34 - 0.13) + Y * 0.35, f + l * (m * 0.34 + 0.13) + Y * 0.35, 0.036, S.marco)
	if banda: # cenefa pintada en zigzag
		for g: Array in [[Vector3(a.x, 0, b.z + 0.012), X, Z, b.x - a.x], [Vector3(b.x + 0.012, 0, b.z), -Z, X, b.z - a.z]]:
			var k := int(float(g[3]) / 0.062)
			for i in k:
				placa("equipo", g[0] + (g[1] as Vector3) * float(g[3]) * (i + 0.5) / k + Y * (h * 0.74 + (0.016 if i % 2 else -0.016)), g[1], g[2], float(g[3]) / k * 1.04, 0.055, 0.014, Piezas.EQUIPO * (1.0 if i % 4 else 0.75))
	T.parte("techo") # cobertizo de cañas en la azotea
	var p := Vector3(a.x + m * 0.10, h, a.z + m * 0.10)
	for q: Vector2 in [Vector2(0, 0), Vector2(m * 0.7, 0), Vector2(0, m * 0.6), Vector2(m * 0.7, m * 0.6)]:
		T.viga(p + Vector3(q.x, 0, q.y), p + Vector3(q.x, alto * 0.24, q.y), 0.026, S.marco)
	for i in 7:
		T.caja("paja", p + Vector3(-0.04 + i * m * 0.112, alto * 0.24, -0.04), p + Vector3(-0.04 + (i + 1.05) * m * 0.112, alto * 0.24 + 0.03, m * 0.6 + 0.05), T.tono(S.techo_c[i % 3], 0.08))
	P.tinaja(Vector3(b.x - m * 0.3, h + 0.01, a.z + m * 0.4), 0.05, Color(0.62, 0.36, 0.22))


## Yurta redonda: pared de fieltro, techumbre abombada con cenefas, corona y puerta de madera pintada hacia `ang`.
func ger(c: Vector3, r: float, ang: float, adorno := true, col := Color(0.90, 0.87, 0.80)) -> float:
	var h := r * 0.62
	var alto := r * 0.62
	T.parte("muro")
	T.cilindro("cuero", c, r, r, h, col * 0.97, 28, true)
	var m := int(r * 34)
	for i in m:
		var a := TAU * i / m
		var d := Vector3(cos(a), 0, sin(a))
		T.viga(c + d * (r + 0.006), c + d * (r + 0.006) + Y * h, 0.012, Color(0.50, 0.38, 0.24), "tela")
	for y: float in [0.34, 0.66]:
		P.aro(c + Y * h * y, r + 0.008, 0.014, Color(0.46, 0.34, 0.21), "tela")
	T.parte("techo")
	T.torno("cuero", Transform3D(Basis(), c + Y * h), [[-0.03, r * 1.05, r * 1.05], [0.02, r * 1.04, r * 1.04], [alto * 0.30, r * 0.80, r * 0.80], [alto * 0.62, r * 0.48, r * 0.48], [alto * 0.80, r * 0.22, r * 0.22]], col, 28)
	for i in int(r * 22):
		var a := TAU * i / int(r * 22)
		var d := Vector3(cos(a), 0, sin(a))
		T.viga(c + d * r * 1.05 + Y * (h + 0.02), c + d * r * 0.81 + Y * (h + alto * 0.32), 0.012, Color(0.50, 0.38, 0.24), "tela")
		T.viga(c + d * r * 0.81 + Y * (h + alto * 0.32), c + d * r * 0.24 + Y * (h + alto * 0.82), 0.012, Color(0.50, 0.38, 0.24), "tela")
	T.cilindro("madera", c + Y * (h + alto * 0.78), r * 0.22, r * 0.20, 0.05, S.marco, 14)
	T.cilindro("vidrio", c + Y * (h + alto * 0.78 + 0.051), r * 0.15, r * 0.15, 0.004, NEGRO, 12)
	T.parte("detalle")
	var k := int(r * 66)
	for i in k: # cenefa del color del jugador
		var a := TAU * i / k
		var d := Vector3(cos(a), 0, sin(a))
		if d.x + d.z > -0.8:
			placa("equipo", c + d * (r * 1.045) + Y * (h - 0.025), Vector3(d.z, 0, -d.x), d, TAU * r / k * 1.05, r * 0.14, 0.012, Piezas.EQUIPO * (1.0 if i % 3 else 0.72))
	if adorno: # cordón de color sobre el fieltro
		P.aro(c + Y * (h + 0.02 + alto * 0.10), r * 0.965, 0.030, S.get("friso", S.marco), "tela")
	var d := Vector3(cos(ang), 0, sin(ang))
	var u := Vector3(d.z, 0, -d.x)
	placa("madera", c + d * (r - 0.01) + Y * h * 0.46, u, d, r * 0.46 + 0.05, h * 0.92 + 0.03, 0.05, S.marco)
	placa("equipo", c + d * (r + 0.02) + Y * h * 0.44, u, d, r * 0.46 - 0.02, h * 0.80, 0.035, Piezas.EQUIPO)
	placa("vidrio", c + d * (r + 0.03) + Y * h * 0.44, u, d, 0.010, h * 0.78, 0.030, NEGRO)
	return h + alto


## Casa de foso: cubierta de paja hasta el suelo, con un tejadillo a dos aguas arriba por donde sale el humo.
func foso(c: Vector3, r: float, alto: float, ang: float, banda := true) -> void:
	var e := X if cos(ang) > sin(ang) else Z
	var v := Z if e == X else X
	var m := e * r * 0.92 + v * r * 0.78
	var h := alto * 0.62
	T.caja("tierra", c - m - (e + v) * 0.05, c + m + (e + v) * 0.05 + Y * 0.035, Color(0.34, 0.26, 0.17), 0.01)
	var pend: float = S.pend
	var forma: Variant = S.get("forma")
	S.erase("forma")
	var q := faldones(c - m + Y * 0.10, c + m + Y * 0.10, h, r * 0.44, 0.06)
	var a: Vector3 = q[0]
	var b: Vector3 = q[1]
	T.parte("techo")
	T.caja("vidrio", a + Vector3(0.02, -0.03, 0.02), b + Vector3(-0.02, 0.05, -0.02), NEGRO)
	var ancho := (b - a).dot(v) * 0.5 * v
	tejado(a - ancho * 0.35 + Y * 0.05, b + ancho * 0.35 + Y * 0.05, e, alto * 0.24, 0.05, 0.07)
	S.pend = pend
	if forma != null:
		S.forma = forma
	T.parte("detalle")
	for s: float in [-1.0, 1.0]: # varas cruzadas
		var p := (a + b) / 2.0 + e * ((b - a).dot(e) * 0.5 + 0.06) * s
		p.y = c.y + 0.12 + h + alto * 0.24
		for t: float in [-1.0, 1.0]:
			T.viga(p + v * 0.10 * t - Y * 0.10, p - v * 0.08 * t + Y * 0.12, 0.026, S.marco)
	if banda: # paños teñidos sobre la paja
		for f: Array in [[v, m.dot(v), e, m.dot(e)], [e, m.dot(e), v, m.dot(v)]]:
			var k := int(float(f[3]) * 26)
			for i in k:
				var t := (i + 0.5) / k * 2.0 - 1.0
				var en := 0.40
				var fuera: float = float(f[1]) + 0.06 - (r * 0.44 + 0.06) * en
				var lado: float = (float(f[3]) + 0.06 - (r * 0.44 + 0.06) * en) * t
				var dir := (Y * h + (f[0] as Vector3) * -(r * 0.44 + 0.06)).normalized()
				var u: Vector3 = f[2]
				T.bloque("equipo", Transform3D(Basis(u, dir, u.cross(dir)), c + Y * (0.13 + h * en) + (f[0] as Vector3) * (fuera + 0.045) + u * lado), Vector3(float(f[3]) * 1.7 / k, 0.10, 0.02), Piezas.EQUIPO * (1.0 if i % 4 else 0.7))
	var d := e
	var l := Vector3(-d.z, 0, d.x)
	var o := c + d * (r * 0.98)
	placa("vidrio", o + Y * 0.19, l, d, 0.25, 0.38, 0.02, NEGRO)
	for s: float in [-1.0, 1.0]:
		T.viga(o + l * 0.15 * s + d * 0.10, o + l * 0.15 * s + d * 0.10 + Y * 0.40, 0.036, S.marco)
	T.viga(o - l * 0.19 + d * 0.10 + Y * 0.40, o + l * 0.19 + d * 0.10 + Y * 0.40, 0.034, S.marco)
	for s: float in [-1.0, 1.0]: # tejadillo de la entrada
		for g in 2:
			var t := [o + l * 0.24 * s + Y * 0.36 + d * 0.15, o + Y * 0.52 + d * 0.15, o + Y * 0.56 - d * 0.26, o + l * 0.24 * s + Y * 0.40 - d * 0.26]
			if g:
				t.reverse()
			T.cara("paja", t, S.techo_c[1 + g], [X, Y, Z, X], 0.4)
	T.bloque("equipo", Transform3D(_base(l), o + l * 0.07 + Y * 0.21 + d * 0.08), Vector3(0.13, 0.32, 0.02), Piezas.EQUIPO, 0.008)


## Cabaña redonda de barro con cubierta cónica de paja que casi llega al suelo.
func barro(c: Vector3, r: float, alto: float, ang: float, banda := true) -> void:
	var h := minf(0.34, alto * 0.30)
	var rm := r * 0.84
	T.parte("muro")
	T.cilindro("cal", c, rm, rm * 0.97, h, S.muro_c[0], 26, true)
	var m := int(rm * 46)
	for i in m: # trenzado que asoma y banda pintada
		var a := TAU * i / m
		var d := Vector3(cos(a), 0, sin(a))
		if i % 3 == 0:
			T.viga(c + d * rm, c + d * rm + Y * h, 0.026, S.marco)
		if banda:
			placa("equipo", c + d * rm + Y * h * 0.42, Vector3(d.z, 0, -d.x), d, TAU * rm / m * 0.98, h * 0.26, 0.016, Piezas.EQUIPO * (1.0 if i % 4 else 0.7))
	T.parte("techo")
	var entrada := func(a: float, rr: float) -> bool: return absf(angle_difference(a, ang)) < 0.15 / r and rr > r - 0.13
	T.cono_paja(c + Y * (h - 0.05), r * 1.10, alto * 0.86 - h, S.techo_c, maxi(6, int(alto * 9)), entrada)
	T.cilindro("paja", c + Y * (alto * 0.76), r * 0.24, 0.02, alto * 0.18, S.techo_c[2], 12, true) # caperuza del humo
	P.aro(c + Y * alto * 0.78, r * 0.20, 0.022, S.marco, "tela")
	P.aro(c + Y * lerpf(h, alto * 0.8, 0.45), r * 0.68, 0.018, S.marco, "tela")
	T.parte("detalle")
	var d := Vector3(cos(ang), 0, sin(ang)) # porche de entrada
	var l := Vector3(-d.z, 0, d.x)
	var q := c + d * (r * 1.06)
	placa("vidrio", c + d * (rm + 0.01) + Y * 0.19, l, d, 0.24, 0.38, 0.03, NEGRO)
	for s: float in [-1.0, 1.0]:
		T.viga(q + l * 0.16 * s, q + l * 0.16 * s + Y * 0.40, 0.040, S.marco)
		T.cara("paja", [q + l * 0.22 * s + Y * 0.34 + d * 0.04, q + Y * 0.52 + d * 0.04, q + Y * 0.60 - d * 0.30, q + l * 0.22 * s + Y * 0.42 - d * 0.30], S.techo_c[0], [X, Y, Z, X], 0.4)
		T.cara("paja", [q + l * 0.22 * s + Y * 0.42 - d * 0.30, q + Y * 0.60 - d * 0.30, q + Y * 0.52 + d * 0.04, q + l * 0.22 * s + Y * 0.34 + d * 0.04], S.techo_c[1], [X, Y, Z, X], 0.4)
	T.viga(q - l * 0.19 + Y * 0.40, q + l * 0.19 + Y * 0.40, 0.036, S.marco)
	T.bloque("equipo", Transform3D(_base(l), q + l * 0.07 + Y * 0.22 - d * 0.02), Vector3(0.13, 0.33, 0.02), Piezas.EQUIPO, 0.008)


## Tienda alargada de pieles tendidas sobre un caballete de varas cruzadas. La boca mira a +x o a +z, lo más cercano a `ang`.
func tienda(c: Vector3, r: float, alto: float, ang: float, banda := true) -> void:
	var e := X if cos(ang) > sin(ang) else Z # a lo largo
	var v := Z if e == X else X
	var l := r * 0.98
	var m := r * 0.80
	var h := alto * 0.80
	T.caja("tierra", c - e * l - v * m, c + e * l + v * m + Y * 0.012, Color(0.24, 0.17, 0.11))
	T.parte("varas")
	for i in 5:
		var o := c + e * l * (i / 2.0 - 1.0)
		for s: float in [-1.0, 1.0]:
			var pie := o + v * m * s
			var punta := o - v * m * 0.16 * s + Y * h * 1.16 + e * T.rng.randf_range(-0.03, 0.03)
			for k in 6:
				T.viga(pie.lerp(punta, k / 6.0), pie.lerp(punta, (k + 1) / 6.0), 0.034, Piezas.TABLA)
	T.viga(c - e * (l + 0.10) + Y * h, c + e * (l + 0.10) + Y * h, 0.04, Piezas.TABLA)
	T.parte("techo")
	var col: Array = S.get("piel_c", [Color(0.46, 0.31, 0.19)])
	var baj := Vector2(h, m).length()
	for s: float in [-1.0, 1.0]:
		var d := (v * m * s - Y * h).normalized()
		var n := e.cross(d).normalized()
		if n.y < 0:
			n = -n
		var filas := 4
		var cols := maxi(3, int(round(l * 2.0 / 0.30)))
		for f in range(filas - 1, -1, -1): # pieles cosidas, montadas unas sobre otras
			for i in cols:
				var q := c + Y * h + e * l * ((i + 0.5) * 2.0 / cols - 1.0) + d * baj * (f + 0.5) / filas
				var b := Basis(e, n, e.cross(n)).rotated(n, T.rng.randf_range(-0.10, 0.10))
				T.bloque("cuero", Transform3D(b, q + n * (0.022 + 0.006 * (filas - f))), Vector3(l * 2.0 / cols * 1.18, 0.022, baj / filas * 1.30), T.tono(col[(i * 2 + f * 3) % col.size()], 0.09), 0.018, 0.008)
		if banda:
			var k := int(l * 2.0 / 0.06)
			for i in k:
				T.bloque("equipo", Transform3D(Basis(e, n, e.cross(n)), c + Y * h + e * l * ((i + 0.5) * 2.0 / k - 1.0) + d * baj * 0.52 + n * 0.062), Vector3(l * 2.0 / k * 1.02, 0.012, 0.085), Piezas.EQUIPO * (1.0 if i % 4 else 0.7))
	T.parte("detalle")
	var f := c + e * (l + 0.012) # boca: triángulo en sombra con la piel recogida
	T.cara("vidrio", [f - v * m * 0.93, f + v * m * 0.93, f + Y * h * 0.95], NEGRO, [X, Y, Z], 0.2)
	T.cara("vidrio", [f + v * m * 0.93, f - v * m * 0.93, f + Y * h * 0.95], NEGRO, [X, Y, Z], 0.2)
	for s: float in [-1.0, 1.0]:
		var q := [f + e * 0.015 + v * m * 0.98 * s, f + e * 0.015 + v * m * 0.34 * s, f + e * 0.015 + v * m * 0.12 * s + Y * h * 0.82, f + e * 0.015 + v * m * 0.1 * s + Y * h * 0.88]
		for g in 2:
			T.cara("cuero", q, T.tono(col[1 if s > 0 else 0], 0.06), [X, Y, Z, X], 0.4)
			q.reverse()
	placa("equipo", f + e * 0.02 + v * m * 0.32 + Y * h * 0.24, -v if e == X else v, e, m * 0.22, h * 0.48, 0.02, Piezas.EQUIPO)
	for i in 14: # piedras que sujetan los bordes
		var s := 1.0 if i % 2 else -1.0
		T.bola("piedra", Transform3D(Basis(Y, i), c + e * l * (i / 6.5 - 1.0) + v * (m + 0.05) * s + Y * 0.02), Vector3(0.06, 0.045, 0.05) * T.rng.randf_range(0.8, 1.2), T.tono(Piezas.PIEDRA[i % 4], 0.12), 8)


## Casa redonda: muro de zarzo y barro y cubierta cónica de paja con alero.
func redonda(c: Vector3, r: float, h: float, alto: float, ang: float) -> void:
	T.parte("cimiento")
	T.cilindro("piedra", c, r + 0.07, r + 0.05, 0.05, Color(0.40, 0.37, 0.32), 26, true)
	T.parte("muro")
	T.cilindro("cal", c, r, r, h, S.muro_c[0], 30, true)
	var n := int(r * 42)
	for i in n:
		var a := TAU * i / n
		var p := c + Vector3(cos(a), 0, sin(a)) * (r + 0.012)
		for k in 3:
			T.viga(p + Y * h * k / 3, p + Y * h * (k + 1) / 3, 0.034, Piezas.TABLA)
	for f in 4:
		P.aro(c + Y * (0.05 + f * 0.045), r + 0.016 + (0.010 if f % 2 else 0.0), 0.024, Color(0.40, 0.28, 0.16), "madera")
	var rt := r * 1.36
	var y0 := h - 0.12
	T.parte("armazon")
	for i in 14:
		var a := TAU * i / 14
		T.viga(c + Vector3(cos(a), 0, sin(a)) * rt + Y * y0, c + Y * alto, 0.03, Piezas.TABLA)
	for k: float in [0.25, 0.5, 0.72]:
		P.aro(c + Y * lerpf(y0, alto, k), rt * (1.0 - k), 0.02, Piezas.TABLA * 1.2, "madera")
	T.parte("techo")
	var porche := func(a: float, rr: float) -> bool: return absf(angle_difference(a, ang)) < 0.17 / r and rr > r * 0.98
	T.cono_paja(c + Y * y0, rt, alto - y0, S.techo_c, int((alto - y0) * 12), porche)
	T.cilindro("paja", c + Y * (alto - 0.08), 0.095, 0.03, 0.15, S.techo_c[1], 10, true)
	P.aro(c + Y * (alto - 0.08), 0.10, 0.026, Color(0.36, 0.25, 0.13), "tela")
	P.aro(c + Y * lerpf(y0, alto, 0.7), rt * 0.3 + 0.03, 0.018, Color(0.36, 0.25, 0.13), "tela")
	T.parte("detalle")
	var d := Vector3(cos(ang), 0, sin(ang))
	puerta(c + d * (r + 0.02), Vector3(d.z, 0, -d.x), d, 0.28, h - 0.04)


## Chimenea de ladrillo o piedra.
func chimenea(p: Vector3, alto: float, lado := 0.17, tubos := 2) -> void:
	if edad == 6: # conducto de acero
		T.cilindro("acero", p, lado * 0.42, lado * 0.42, alto, Color(0.62, 0.64, 0.66), 14)
		for y: float in [0.25, 0.65]:
			T.cilindro("acero", p + Y * alto * y, lado * 0.47, lado * 0.47, 0.02, Color(0.45, 0.47, 0.49), 14)
		T.cilindro("acero", p + Y * (alto + 0.03), lado * 0.62, 0.01, 0.06, Color(0.50, 0.52, 0.54), 14)
		return
	var lad: bool = edad >= 4
	var c: Array = [Color(0.40, 0.19, 0.13), Color(0.34, 0.155, 0.11), Color(0.44, 0.27, 0.19)] if lad else Piezas.PIEDRA
	var m := "ladrillo" if lad else "piedra"
	T.caja(m, p - Vector3(lado / 2, 0, lado / 2), p + Vector3(lado / 2, alto, lado / 2), (c[0] as Color) * 0.7)
	T.aparejo(m, p + Vector3(-lado / 2, 0, lado / 2), X, Z, lado, alto, 0.038, 0.075, c, 0.009, 0.1)
	T.aparejo(m, p + Vector3(lado / 2, 0, lado / 2), -Z, X, lado, alto, 0.038, 0.075, c, 0.009, 0.1)
	T.caja(m, p + Vector3(-lado * 0.65, alto - 0.05, -lado * 0.65), p + Vector3(lado * 0.65, alto, lado * 0.65), c[2 % c.size()])
	for i in tubos:
		var x := lado * ((i + 0.5) / tubos - 0.5)
		T.cilindro("teja", p + Vector3(x, alto, 0), 0.034, 0.026, 0.10, Color(0.47, 0.25, 0.16), 9)


# --- Objetos ---


## Banda pintada o tapiz con el color del jugador, colgado de una pared; `c` es el centro de arriba.
func tapiz(c: Vector3, u: Vector3, n: Vector3, w: float, h: float) -> void:
	T.viga(c - u * w * 0.6 + n * 0.03, c + u * w * 0.6 + n * 0.03, 0.022, ORO if edad > 2 else S.marco, "oro" if edad > 2 else "madera")
	placa("equipo", c - Y * h * 0.5, u, n, w, h, 0.028, Piezas.EQUIPO)
	placa("oro" if edad > 2 else "tela", c - Y * h * 0.45, u, n, w * 0.42, w * 0.42, 0.034, ORO if edad > 2 else Color(0.78, 0.70, 0.52))


## Toldo a rayas apoyado en la pared: `o` esquina alta, `u` a lo largo.
func toldo(o: Vector3, u: Vector3, n: Vector3, l: float, sal := 0.30, cae := 0.12) -> void:
	var k := maxi(3, int(round(l / 0.075)))
	for i in k:
		var raya := i % 2 == 0
		var c := Piezas.EQUIPO if raya else Color(0.78, 0.72, 0.58)
		var p := o + u * l * (i + 0.5) / k
		T.viga(p, p + n * sal - Y * cae, 0.012, c, "equipo" if raya else "tela", l / k)
		placa("equipo" if raya else "tela", p + n * sal - Y * (cae + 0.022), u, n, l / k, 0.05, 0.010, c)
	for s: float in [0.02, l - 0.02]:
		var q := o + u * s + n * (sal - 0.02)
		T.viga(Vector3(q.x, 0, q.z), q - Y * cae, 0.028, Piezas.TABLA)


## Puesto de mercado: mesa con género y toldo.
func puesto(p: Vector3, l := 0.46) -> void:
	for q: Vector2 in [Vector2(0, 0), Vector2(l, 0), Vector2(0, 0.26), Vector2(l, 0.26)]:
		T.viga(p + Vector3(q.x, 0, q.y), p + Vector3(q.x, 0.42 if q.y == 0 else 0.34, q.y), 0.026, Piezas.TABLA)
	var k := int(l / 0.07)
	for i in k:
		var raya := i % 2 == 0
		var x := p + X * (l * (i + 0.5) / k)
		T.viga(x + Vector3(0, 0.44, -0.05), x + Vector3(0, 0.34, 0.32), 0.012, Piezas.EQUIPO if raya else Color(0.78, 0.72, 0.58), "equipo" if raya else "tela", l / k)
	T.caja("madera", p + Vector3(0.0, 0.15, 0.04), p + Vector3(l, 0.18, 0.28), Piezas.TABLA)
	var frutas := [Color(0.62, 0.10, 0.05), Color(0.72, 0.42, 0.06), Color(0.24, 0.42, 0.08), Color(0.70, 0.60, 0.30)]
	for i in 4:
		for j in 9:
			T.bola("fruta", Transform3D(Basis(), p + Vector3(l * (i + 0.5) / 4 + T.rng.randf_range(-0.035, 0.035), 0.195 + T.rng.randf() * 0.015, 0.16 + T.rng.randf_range(-0.08, 0.08))), Vector3.ONE * 0.018, T.tono(frutas[i], 0.15), 6)


func caja(p: Vector3, s := 0.13, c := Color(0.42, 0.29, 0.16)) -> void:
	T.caja("madera", p - Vector3(s / 2, 0, s / 2), p + Vector3(s / 2, s, s / 2), c)
	for y: float in [0.1, 0.9]:
		T.viga(p + Vector3(-s / 2, s * y, s / 2 + 0.004), p + Vector3(s / 2, s * y, s / 2 + 0.004), 0.018, c * 0.7)
		T.viga(p + Vector3(s / 2 + 0.004, s * y, s / 2), p + Vector3(s / 2 + 0.004, s * y, -s / 2), 0.018, c * 0.7)


func saco(p: Vector3, r := 0.06, c := Color(0.62, 0.52, 0.36)) -> void:
	T.torno("tela", Transform3D(Basis(), p), [[0.0, r * 0.8, r * 0.8], [r * 0.6, r, r], [r * 1.4, r * 0.8, r * 0.8], [r * 1.75, r * 0.25, r * 0.25], [r * 2.0, r * 0.4, r * 0.4]], T.tono(c, 0.08), 10)


## Diana de paja sobre caballete, mirando a `ang`.
func diana(p: Vector3, ang: float, r := 0.17) -> void:
	var n := Vector3(cos(ang), 0, sin(ang))
	var u := Vector3(n.z, 0, -n.x)
	for s: float in [-1.0, 1.0]:
		T.viga(p + u * s * r * 0.8, p + u * s * r * 0.4 + Y * r * 2.4 - n * 0.04, 0.028, Piezas.TABLA)
	T.viga(p - n * 0.20, p + Y * r * 2.2 - n * 0.05, 0.024, Piezas.TABLA)
	var t := Transform3D(Basis(u, n, u.cross(n)), p + Y * r * 1.45)
	for a: Array in [[0.0, 1.0, "paja", Color(0.66, 0.52, 0.27)], [0.045, 0.86, "tela", Color(0.84, 0.80, 0.68)], [0.050, 0.60, "equipo", Piezas.EQUIPO], [0.055, 0.36, "tela", Color(0.84, 0.80, 0.68)], [0.060, 0.17, "equipo", Piezas.EQUIPO]]:
		T.torno(a[2], t, [[a[0], r * a[1], r * a[1]], [a[0] + (0.044 if a[1] == 1.0 else 0.004), r * a[1], r * a[1]], [a[0] + (0.045 if a[1] == 1.0 else 0.005), 0.001, 0.001]], a[3], 18)
	for i in 3:
		var q := p + Y * r * (1.45 + T.rng.randf_range(-0.4, 0.4)) + u * r * T.rng.randf_range(-0.4, 0.4) + n * 0.05
		T.viga(q, q + n * 0.13 + Y * 0.01, 0.009, Piezas.TABLA * 1.4)


## Armero con lanzas y escudos, a lo largo de `u`.
func armero(p: Vector3, u: Vector3, n: Vector3, l := 0.42) -> void:
	T.tamano(p + u * l / 2.0, 1.3)
	for s: float in [0.0, l]:
		T.viga(p + u * s, p + u * s + Y * 0.30, 0.03, Piezas.TABLA)
	T.viga(p - u * 0.03 + Y * 0.27, p + u * (l + 0.03) + Y * 0.27, 0.028, Piezas.TABLA)
	for i in 5:
		var q := p + u * l * (i + 0.5) / 5
		if edad < 5:
			T.viga(q + n * 0.09, q + Y * 0.46 - n * 0.02, 0.014, Piezas.TABLA * 1.4)
			T.viga(q + Y * 0.45 - n * 0.02, q + Y * 0.53 - n * 0.035, 0.022, Color(0.62, 0.62, 0.62) if edad > 1 else Color(0.25, 0.25, 0.27), "acero" if edad > 1 else "piedra", 0.008)
		else: # fusiles
			T.viga(q + n * 0.09, q + Y * 0.13 + n * 0.055, 0.026, Piezas.TABLA, "madera", 0.016)
			T.viga(q + Y * 0.13 + n * 0.055, q + Y * 0.37, 0.012, HIERRO, "acero")
	if edad < 5:
		for i in 2:
			P.escudo(p + u * l * (0.25 + 0.5 * i) + n * 0.10 + Y * 0.12, (n + Y * 0.3).normalized(), 0.09)
	T.tamano()


## Muñeco de entrenamiento.
func muneco(p: Vector3) -> void:
	T.tamano(p, 1.35)
	T.viga(p, p + Y * 0.40, 0.036, Piezas.TABLA)
	T.viga(p + Vector3(-0.13, 0.27, 0), p + Vector3(0.13, 0.27, 0), 0.028, Piezas.TABLA)
	T.torno("paja", Transform3D(Basis(), p + Y * 0.15), [[0.0, 0.045, 0.045], [0.04, 0.07, 0.07], [0.12, 0.065, 0.065], [0.16, 0.03, 0.03]], Piezas.PAJA[0], 10)
	T.bola("tela", Transform3D(Basis(), p + Y * 0.40), Vector3(0.05, 0.055, 0.05), Color(0.70, 0.58, 0.38), 10)
	T.torno("equipo", Transform3D(Basis(), p + Y * 0.20), [[0.0, 0.073, 0.073], [0.03, 0.073, 0.073]], Piezas.EQUIPO, 10)
	T.tamano()


func heno(p: Vector3, r := 0.17) -> void:
	T.cono_paja(p, r, r * 1.5, [Color(0.70, 0.56, 0.26), Color(0.62, 0.48, 0.22)], 6)


func pozo(p: Vector3) -> void:
	T.cilindro("piedra", p, 0.13, 0.13, 0.15, Piezas.PIEDRA[0], 14, true)
	T.cilindro("vidrio", p + Y * 0.151, 0.095, 0.095, 0.002, Color(0.05, 0.09, 0.13), 14)
	for s: float in [-1.0, 1.0]:
		T.viga(p + X * 0.12 * s + Y * 0.1, p + X * 0.12 * s + Y * 0.42, 0.028, Piezas.TABLA)
		T.viga(p + Vector3(0, 0.50, 0), p + Vector3(0, 0.40, 0.14 * s), 0.02, Piezas.TABLA * 1.2, "madera", 0.32)
	T.viga(p + Vector3(-0.12, 0.33, 0), p + Vector3(0.12, 0.33, 0), 0.035, Piezas.TABLA)


func arbol(p: Vector3, alto := 0.45, c := Color(0.22, 0.40, 0.11)) -> void:
	T.viga(p, p + Y * alto * 0.6, 0.032, Piezas.TABLA)
	for q: Vector3 in [Vector3(0, 0.80, 0), Vector3(0.18, 0.66, 0.1), Vector3(-0.18, 0.70, -0.06), Vector3(0, 0.98, 0), Vector3(0.05, 0.68, -0.18)]:
		T.mata(p + q * alto, 0.27 * alto, c, 60)


## Oveja o cabra pastando, mirando a `ang` (0 = +x).
func oveja(p: Vector3, ang: float, c := Color(0.86, 0.83, 0.76)) -> void:
	T.tamano(p, 1.35)
	var b := Basis(Y, -ang)
	T.bola("tela", Transform3D(b, p + Y * 0.115), Vector3(0.095, 0.062, 0.058), c, 11)
	T.bola("cuero", Transform3D(b, p + b * Vector3(0.105, 0.105, 0)), Vector3(0.036, 0.028, 0.024), Color(0.16, 0.12, 0.10), 9)
	for x: float in [-0.055, 0.055]:
		for z: float in [-0.028, 0.028]:
			T.viga(p + b * Vector3(x, 0, z), p + b * Vector3(x, 0.08, z), 0.016, Color(0.16, 0.12, 0.10), "cuero")
	T.tamano()


## Ciprés en huso.
func cipres(p: Vector3, alto := 0.7) -> void:
	T.viga(p, p + Y * alto * 0.15, 0.035, Color(0.30, 0.21, 0.14))
	for i in 7:
		var k := i / 6.0
		T.mata(p + Y * alto * (0.14 + 0.74 * k), alto * (0.13 * sin(PI * (0.22 + 0.70 * k))), T.tono(Color(0.11, 0.25, 0.10), 0.10), 38)


## Alminar de fuste acanalado con balcones y chapitel de plomo.
func minarete(p: Vector3, r: float, h: float, balcones := 1, color := Color(0.80, 0.77, 0.69), punta := Color(0.34, 0.38, 0.42)) -> void:
	T.parte("muro")
	T.caja("piedra", p - Vector3(r * 1.5, 0, r * 1.5), p + Vector3(r * 1.5, h * 0.18, r * 1.5), color * 0.96)
	T.cilindro("piedra", p + Y * h * 0.18, r * 1.42, r, h * 0.06, color, 12)
	T.cilindro("piedra", p + Y * h * 0.24, r, r * 0.84, h * 0.76, color, 12, true)
	for i in balcones:
		var y := h * (0.88 - 0.26 * i)
		T.cilindro("piedra", p + Y * (y - 0.07), r * 0.9, r * 1.55, 0.07, color * 0.92, 12)
		T.cilindro("piedra", p + Y * y, r * 1.62, r * 1.62, 0.055, color * 1.06, 12)
		T.cilindro("vidrio", p + Y * (y + 0.056), r * 1.45, r * 1.45, 0.003, color * 0.55, 12)
	T.parte("techo")
	T.cilindro("teja", p + Y * h, r * 1.05, r * 0.05, r * 4.6, punta, 12)
	T.parte("detalle")
	T.viga(p + Y * (h + r * 4.4), p + Y * (h + r * 4.4 + 0.09), 0.012, ORO, "oro")
	T.bola("oro", Transform3D(Basis(), p + Y * (h + r * 4.4 + 0.04)), Vector3.ONE * 0.018, ORO, 7)


func farola(p: Vector3) -> void:
	T.cilindro("acero", p, 0.032, 0.02, 0.08, HIERRO, 8)
	T.viga(p, p + Y * 0.60, 0.022, HIERRO, "acero")
	if edad < 6:
		T.bloque("luz", Transform3D(Basis(), p + Y * 0.66), Vector3(0.06, 0.09, 0.06), Color(1.0, 0.86, 0.50))
		T.cilindro("acero", p + Y * 0.705, 0.052, 0.004, 0.05, HIERRO, 8)
	else:
		T.viga(p + Y * 0.60, p + Vector3(0.12, 0.62, 0.0), 0.018, HIERRO, "acero")
		T.bloque("luz", Transform3D(Basis(), p + Vector3(0.12, 0.61, 0)), Vector3(0.07, 0.014, 0.035), Color(1.0, 0.95, 0.80))


## Esfera de reloj en una pared.
func reloj(c: Vector3, u: Vector3, n: Vector3, r: float) -> void:
	var t := Transform3D(Basis(u, n, u.cross(n)), c)
	T.torno("oro", t, [[0.0, r, r], [0.02, r, r], [0.021, 0.001, 0.001]], ORO, 20)
	T.torno("tela", t, [[0.022, r * 0.84, r * 0.84], [0.024, 0.001, 0.001]], Color(0.92, 0.90, 0.82), 20)
	T.viga(c + n * 0.03, c + n * 0.03 + Y * r * 0.66, r * 0.10, NEGRO, "vidrio", 0.006)
	T.viga(c + n * 0.03, c + n * 0.03 + u * r * 0.44 + Y * r * 0.1, r * 0.13, NEGRO, "vidrio", 0.006)
