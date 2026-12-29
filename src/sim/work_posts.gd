class_name WorkPosts
extends RefCounted
## Puestos de trabajo de los bosques y las minas, que no se acaban: cada depósito da trabajo a tantos aldeanos como permiten los
## árboles o las minas que cubre (`gather_reach` casillas), con un tope. Un recurso cuenta solo para el depósito más cercano, así que dos
## campamentos juntos no suman el doble. Lo que sí se agota (bayas, caza, hallazgos) no tiene puestos. Solo con lo que conoce su dueño.

const NONE := -1

var _data: GameData
var _depots: Dictionary = {} # tipo -> depósitos de su dueño que lo aceptan, por id
var _of: Dictionary = {} # id de recurso -> id del depósito que lo cubre
var _covered: Dictionary = {} # tipo -> {id de depósito: cuántos recursos cubre}
var _finds: Dictionary = {} # tipo -> hallazgos conocidos que se agotan


## `extra`: un depósito que aún no existe, como si ya estuviera hecho: {kind, origin} (su id es `NONE`).
func _init(state: GameState, data: GameData, who: String, extra: Dictionary = {}) -> void:
	_data = data
	var ids: Array = state.buildings.keys()
	ids.sort()
	var mods: Modifiers = state.mods_of(who, data)
	for type in WorkSplit.TYPES:
		_depots[type] = [] as Array[Array]
		_covered[type] = {}
		_finds[type] = 0
		if not data.has_posts(type):
			continue
		for id: int in ids:
			var b: Building = state.buildings[id]
			if b.owner == who and b.complete and not b.is_ruined() and mods.accepts_type(b.kind, type):
				_add(type, id, b.kind, b.origin, b.size)
		if not extra.is_empty() and mods.accepts_type(String(extra["kind"]), type):
			_add(type, NONE, extra["kind"], extra["origin"], data.building_size(extra["kind"]))
	var vision: Vision = state.vision_of(who)
	for id: int in state.resources:
		var r: ResourceNode = state.resources[id]
		if not data.has_posts(r.type) or (vision != null and not vision.knows_resource(id)):
			continue
		if not data.is_endless(r.type, r.kind):
			_finds[r.type] += 1
			continue
		var best: Array = []
		var best_d: int = 0
		for d: Array in _depots[r.type]:
			var box: Rect2i = d[1]
			var gap: int = maxi(maxi(box.position.x - r.pos.x, r.pos.x - box.end.x + 1), maxi(box.position.y - r.pos.y, r.pos.y - box.end.y + 1))
			if gap <= int(d[2]) and (best.is_empty() or gap < best_d):
				best = d
				best_d = gap
		if not best.is_empty():
			_of[id] = best[0]
			_covered[r.type][best[0]] = int(_covered[r.type].get(best[0], 0)) + 1


func _add(type: String, id: int, kind: String, origin: Vector2i, size: Vector2i) -> void:
	_depots[type].append([id, Rect2i(origin, size), _data.gather_reach(kind)])


## ¿Cubre algún depósito el recurso `id`?
func covers(id: int) -> bool:
	return _of.has(id)


## Depósito que cubre el recurso `id`; `NONE` si ninguno.
func depot_of(id: int) -> int:
	return int(_of.get(id, NONE))


## Puestos de `type` que da el depósito `depot`.
func at(type: String, depot: int) -> int:
	return _data.posts_for(type, int(_covered[type].get(depot, 0)))


## Puestos de `type` en total, contando los hallazgos que se agotan. -1 si ese recurso no tiene tope (la comida).
func total(type: String) -> int:
	if not _data.has_posts(type):
		return -1
	var out: int = int(_finds[type]) * _data.find_posts()
	for depot: int in _covered[type]:
		out += at(type, depot)
	return out


## Tipos con puestos que recibe un edificio de `kind` de `who`; vacío si no es un depósito de esos.
static func types_of(state: GameState, data: GameData, who: String, kind: String) -> Array[String]:
	return WorkSplit.TYPES.filter(func(type: String) -> bool: return data.has_posts(type) and state.mods_of(who, data).accepts_type(kind, type))


## Depósito que se construye para tener más puestos de `type`: el que solo recoge.
static func camp_for(data: GameData, type: String) -> String:
	for kind in data.buildable_kinds():
		if data.accepts_type(kind, type) and data.auto_work(kind) == "gather":
			return kind
	return ""


## Recursos que cubre el depósito `depot`, por id.
func nodes(depot: int) -> Array[int]:
	var out: Array[int] = []
	for id: int in _of:
		if int(_of[id]) == depot:
			out.append(id)
	out.sort()
	return out


## Aldeanos de `who` que recogen lo que cubre cada depósito: {id de depósito: {tipo: cuántos}}.
func workers(state: GameState, who: String) -> Dictionary:
	var out: Dictionary = {}
	for u in WorkSplit.villagers(state, who):
		var type: String = WorkSplit.work_of(u)
		if type != "" and u.order.type == Order.TYPE_GATHER and covers(u.order.target_resource_id):
			var depot: int = depot_of(u.order.target_resource_id)
			if not out.has(depot):
				out[depot] = {}
			out[depot][type] = int(out[depot].get(type, 0)) + 1
	return out
