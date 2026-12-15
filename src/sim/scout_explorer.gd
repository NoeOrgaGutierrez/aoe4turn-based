class_name ScoutExplorer
extends RefCounted
## Exploración automática del explorador (#187). Elige, sin azar y sin cambiar el estado, adónde ir este
## turno para descubrir casillas nunca vistas (`Vision.explored == 0`). Usa el mapa real (la ruta no
## revela nada). Las casillas inalcanzables (agua, cercadas) no cuentan como pendientes.

const KIND_NONE := "none"
const KIND_VISIT := "visit"
const KIND_HOME := "home"


## Decisión para `u`: {"kind": KIND_VISIT, "target": Vector2} o {"kind": KIND_HOME, "target": Vector2}
## (nada alcanzable por descubrir: volver al centro urbano) o {"kind": KIND_NONE} (sin centro urbano o
## sin niebla: la orden termina).
static func choose(state: GameState, data: GameData, u: Unit) -> Dictionary:
	if state.vision == null:
		return {"kind": KIND_NONE}
	var nav: NavGrid = state.map.nav(u.radius)
	var field: PackedFloat32Array = nav.distance_field(u.pos, INF)
	var vision: Vision = state.vision
	var sub: int = state.map.nav_subdivision
	var nw: int = nav.node_width()
	var radius: float = float(data.vision_radius(u.kind))
	var best: int = -1
	var best_gain: int = 0
	var best_dist: float = 0.0
	var near: int = -1 # casilla nunca vista más cercana por ruta (si nada a alcance descubre)
	var near_dist: float = 0.0
	for i in field.size():
		var d: float = field[i]
		if d < 0.0 or (i % nw) % sub != sub / 2 or (i / nw) % sub != sub / 2:
			continue # solo nodos que son centro de casilla
		var p: Vector2 = nav.node_pos(i)
		if not vision.is_explored(Vector2i(floori(p.x), floori(p.y))) and (near < 0 or d < near_dist - 1e-6):
			near = i
			near_dist = d
		if d > u.move_per_turn + 1e-6:
			continue
		var gain: int = 0
		for c in Vision.cells_seen_from(p, radius, vision.width, vision.height):
			if vision.explored[c.y * vision.width + c.x] == 0:
				gain += 1
		if gain > best_gain or (gain == best_gain and gain > 0 and d < best_dist - 1e-6):
			best = i
			best_gain = gain
			best_dist = d
	if best >= 0:
		return {"kind": KIND_VISIT, "target": nav.node_pos(best)}
	if near >= 0:
		return {"kind": KIND_VISIT, "target": nav.node_pos(near)}
	var home: Building = town_center(state)
	if home == null:
		return {"kind": KIND_NONE}
	var c: Vector2 = Vector2(home.origin) + Vector2(home.size) / 2.0
	return {"kind": KIND_HOME, "target": c}


static func town_center(state: GameState) -> Building:
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		if state.buildings[id].kind == "town_center":
			return state.buildings[id]
	return null
