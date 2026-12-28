class_name Frontier
extends RefCounted
## Fronteras. Cada edificio terminado y en pie da a su dueño el terreno que tiene a `frontier` casillas o menos
## (`data/buildings.json`); el centro urbano, el que más, y crece con la edad. Donde llegan los de varios jugadores, la casilla es
## del que llega con más fuerza: el radio menos la distancia. Sale solo de los edificios: no se guarda con la partida.
## Es la que conoce un jugador (`of`): los edificios ajenos cuentan como los vio la última vez, así no delata nada de la niebla.

## Fronteras calculadas que se guardan: las de cada jugador y las de las copias del plan del turno.
const CACHE_SIZE := 24
## Precisión de las distancias (partes de casilla): enteros, para que sea igual en todas las máquinas.
const PRECISION := 16

static var _cache: Array[Array] = [] # [clave, Frontier], la más reciente al final
static var _stamps: Dictionary = {} # Vector3i(ancho, alto, radio) -> casillas y fuerza que da un edificio así

var width: int = 0
var height: int = 0
## Por casilla (`y * width + x`): plaza del dueño (`GameState.SEATS`) más uno; 0 = tierra de nadie.
var cells: PackedByteArray = PackedByteArray()
var _seated: Dictionary = {} # plazas con centro urbano en pie


## La frontera que conoce `who`. `extra`: edificio que aún no está, para ver cuánto crecería.
static func of(state: GameState, data: GameData, who: String, extra: Building = null) -> Frontier:
	var key: Array[int] = [state.map.width, state.map.height]
	var vision: Vision = state.vision_of(who)
	var ids: Array = state.buildings.keys()
	if vision != null:
		for id: int in vision.seen_buildings:
			if not state.buildings.has(id):
				ids.append(id)
	ids.sort()
	for id: int in ids:
		var b: Building = state.buildings.get(id)
		if vision == null or (b != null and b.owner == who):
			if b.complete and not b.is_ruined():
				_add_key(key, state, data, b.owner, b.kind, b.origin, b.size)
		elif vision.seen_buildings.has(id):
			var seen: Dictionary = vision.seen_buildings[id]
			# Lo recordado como propio y ya no lo es (conquistado o caído) no cuenta.
			if String(seen.get("owner", Unit.OWNER_PLAYER)) != who and seen["complete"] and not seen.get("ruined", false):
				_add_key(key, state, data, String(seen.get("owner", Unit.OWNER_PLAYER)), seen["kind"], seen["origin"], seen["size"])
	if extra != null:
		_add_key(key, state, data, extra.owner, extra.kind, extra.origin, extra.size)
	for i in range(_cache.size() - 1, -1, -1):
		if _cache[i][0] == key:
			_cache.append(_cache.pop_at(i))
			return _cache[-1][1]
	var f := Frontier.new()
	f._build(key)
	_cache.append([key, f])
	if _cache.size() > CACHE_SIZE:
		_cache.pop_front()
	return f


static func _add_key(key: Array[int], state: GameState, data: GameData, owner: String, kind: String, origin: Vector2i, size: Vector2i) -> void:
	var seat: int = GameState.SEATS.find(owner)
	if seat >= 0:
		key.append_array([seat, data.frontier_radius(kind, state.age_of(owner)), origin.x, origin.y, size.x, size.y,
			1 if kind == "town_center" else 0])


func _build(key: Array[int]) -> void:
	width = key[0]
	height = key[1]
	cells.resize(width * height)
	var strength := PackedInt32Array()
	strength.resize(width * height)
	for i in range(2, key.size(), 7):
		var owner: int = key[i] + 1
		if key[i + 6] == 1:
			_seated[key[i]] = true
		var stamp: PackedInt32Array = _stamp(Vector2i(key[i + 4], key[i + 5]), key[i + 1])
		for j in range(0, stamp.size(), 3):
			var x: int = key[i + 2] + stamp[j]
			var y: int = key[i + 3] + stamp[j + 1]
			if x < 0 or y < 0 or x >= width or y >= height:
				continue
			var at: int = y * width + x
			# A igual fuerza se queda el edificio más antiguo (van por id).
			if stamp[j + 2] > strength[at]:
				strength[at] = stamp[j + 2]
				cells[at] = owner


## Casillas (desde la esquina) a `radius` o menos de una huella de `size`, con su fuerza: x, y, fuerza, x, y, fuerza...
static func _stamp(size: Vector2i, radius: int) -> PackedInt32Array:
	var key := Vector3i(size.x, size.y, radius)
	if _stamps.has(key):
		return _stamps[key]
	var out := PackedInt32Array()
	for y in range(-radius, size.y + radius):
		for x in range(-radius, size.x + radius):
			var dx: int = maxi(maxi(-x, 0), x - size.x + 1)
			var dy: int = maxi(maxi(-y, 0), y - size.y + 1)
			if dx * dx + dy * dy <= radius * radius:
				out.append_array([x, y, (radius + 1) * PRECISION - int(sqrt(float(dx * dx + dy * dy)) * PRECISION)])
	_stamps[key] = out
	return out


## Dueño de la casilla ("" = de nadie).
func owner_at(cell: Vector2i) -> String:
	if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height:
		return ""
	var seat: int = cells[cell.y * width + cell.x]
	return "" if seat == 0 else GameState.SEATS[seat - 1]


## Casillas de `who`.
func size_of(who: String) -> int:
	return cells.count(GameState.SEATS.find(who) + 1)


## ¿Pueden recoger ahí los aldeanos de `who`? Solo en su frontera; sin ningún centro urbano en pie, también en tierra de nadie,
## para que pueda rehacerse.
func can_gather(who: String, cell: Vector2i) -> bool:
	var owner: String = owner_at(cell)
	return owner == who or (owner == "" and not _seated.has(GameState.SEATS.find(who)))


## Motivo por el que `who` no puede poner en `cell` un edificio de `kind` ("" = puede): solo en su frontera o en la de un aliado. En
## tierra de nadie, los que fundan (`GameData.builds_outside`) y, sin ningún centro urbano en pie, todos.
func build_reason(state: GameState, data: GameData, who: String, kind: String, cell: Vector2i) -> String:
	var owner: String = owner_at(cell)
	if owner == "":
		return "" if data.builds_outside(kind) or not _seated.has(GameState.SEATS.find(who)) else "build_outside_frontier"
	return "" if state.allied(owner, who) else "enemy_frontier"


## ¿Cabe ahí entera la huella de `size`? Ver `build_reason`.
func allows(state: GameState, data: GameData, who: String, kind: String, origin: Vector2i, size: Vector2i) -> bool:
	for y in size.y:
		for x in size.x:
			if build_reason(state, data, who, kind, origin + Vector2i(x, y)) != "":
				return false
	return true


## ¿Es de un enemigo de `who`?
func hostile(state: GameState, who: String, cell: Vector2i) -> bool:
	var owner: String = owner_at(cell)
	return owner != "" and not state.allied(owner, who)
