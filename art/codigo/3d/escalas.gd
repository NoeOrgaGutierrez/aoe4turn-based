extends RefCounted
## Proporciones entre lo que se ve en el mapa (docs/diseño/arte.md, "Escala"). La medida es una persona: 0,95 casillas de alto (37 píxeles).
##
## Los edificios se modelan con las medidas de su archivo y al fotografiarlos se estiran a lo alto con `ALTO`: así crece todo a la vez
## (muros, cubierta, chimeneas) sin salirse de la huella. Lo que se compara con una persona (animales, muñecos, coches) usa
## `Taller.tamano()`, que lo agranda por igual y deshace el estirado.

## Cuánto se estira cada edificio; lo que no está, nada (la muralla y la puerta ya se modelan a su tamaño).
const ALTO := {
	"house": 1.10, "town_center": 1.25, "lumber_camp": 1.20, "mining_camp": 1.20, "mill": 1.10, "barracks": 1.22, "archery_range": 1.25,
	"stable": 1.25, "blacksmith": 1.12, "siege_workshop": 1.20, "airfield": 1.20, "market": 1.20, "trading_post": 1.20,
	"military_school": 1.25, "hunting_lodge": 1.20, "ovoo": 1.10, "monument": 1.12, "tower": 1.15,
}
## Civilizaciones de edificios más bajos: las yurtas no llegaban a la altura de una persona.
const ALTO_CIV := {"house_mongolia": 1.40, "town_center_mongolia": 1.40, "monument_mongolia": 1.25, "tower_mongolia": 1.45}
## Alto y ancho de las puertas de los edificios respecto a lo que pide cada modelo.
const PUERTA := Vector2(1.10, 1.22)
## Vehículos de la edad 6: con este tamaño, un soldado llega a la torreta del tanque.
const VEHICULO := 1.5
const CAZA := 1.35


## Estirado de una hoja "building/<edificio>_<civ>[_age<N>]".
static func alto(clave: String) -> float:
	var nombre := clave.get_slice("/", 1).get_slice("_age", 0)
	if ALTO_CIV.has(nombre):
		return ALTO_CIV[nombre]
	if not clave.begins_with("building/"):
		return 1.0
	for tipo: String in ALTO:
		if nombre == tipo or nombre.begins_with(tipo + "_"):
			return ALTO[tipo]
	return 1.0


## Cuánto se agranda la hoja de una unidad: los vehículos eran de juguete al lado de un soldado.
static func unidad(clave: String) -> float:
	if clave.contains("/fighter_"):
		return CAZA
	if clave.contains("/tank_") or clave.contains("/rocket_launcher_") or ((clave.contains("/scout_") or clave.contains("/general_")) and clave.ends_with("_age6")):
		return VEHICULO
	return 1.35 if clave.contains("_camion_") else 1.0
