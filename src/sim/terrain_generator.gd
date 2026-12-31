class_name TerrainGenerator
extends RefCounted
## Relieve del mapa: lagos, río, cordilleras y oasis (agua profunda, vados y montañas). Determinista: su propio RNG se
## siembra con (semilla, tipo de mapa, intento) y no gasta números del RNG del resto del generador.
##
## Nada se espeja: cada mapa reparte agua y montañas donde caigan, aunque una base salga mejor parada que otra. Las zonas de
## inicio (`start_radius`) quedan siempre despejadas. Al final se garantiza un camino por tierra o vado entre las bases
## (`ensure_connected`): si el relieve lo cortase, se abre un paso.

const OPEN: int = 0
const DEEP: int = 1
const FORD: int = 2
const ROCK: int = 3
## Pasos del trazado de ríos y cordilleras (casillas por paso).
const STEP: float = 0.3
## Peso del coste de cruzar agua o montaña al buscar dónde abrir paso (casillas equivalentes por casilla de obstáculo).
const OBSTACLE_COST: float = 6.0
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var w: int = 0
var h: int = 0
## Relieve por casilla (`y * w + x`): OPEN, DEEP, FORD o ROCK.
var relief: PackedByteArray = PackedByteArray()
## 1 = zona de inicio: nunca recibe relieve.
var keep: PackedByteArray = PackedByteArray()
## 1 = anillo de pradera de un oasis.
var oasis_ring: PackedByteArray = PackedByteArray()
var starts: Array[Vector2i] = []
var protect: int = 0
var seed_value: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var cfg: Dictionary = {}


## Genera el relieve de `variant` (el tipo de mapa ya sorteado, `MapTypes.variant`) y lo escribe en `map` (terreno y, en los oasis, bioma). Devuelve el generador, que
## guarda la capa `relief` (para colocar vetas y comprobar caminos).
static func build(map: GameMap, seed_value: int, data: GameData, map_type: String, attempt: int, variant: Dictionary) -> TerrainGenerator:
	var g := TerrainGenerator.new()
	g.w = map.width
	g.h = map.height
	g.cfg = variant
	g.starts = data.start_positions()
	g.protect = data.start_radius()
	g.seed_value = seed_value
	g.rng.seed = seed_hash(seed_value, map_type, attempt)
	g.relief.resize(g.w * g.h)
	g.keep.resize(g.w * g.h)
	g.oasis_ring.resize(g.w * g.h)
	for y in g.h:
		for x in g.w:
			if g._near_start(Vector2(x, y), float(g.protect)):
				g.keep[y * g.w + x] = 1
	if g.cfg.has("lakes"):
		g._lakes(g.cfg["lakes"])
	if g.cfg.has("river"):
		g._river(g.cfg["river"])
	if g.cfg.has("mountains"):
		g._mountains(g.cfg["mountains"])
	if g.cfg.has("oases"):
		g._oases(g.cfg["oases"])
	g.ensure_connected()
	g._write(map, data)
	return g


## Semilla estable (no usa `hash()` de Godot) a partir de la semilla del mapa, el tipo y el intento.
static func seed_hash(seed_value: int, map_type: String, attempt: int) -> int:
	var hv: int = seed_value & 0x7fffffff
	for i in map_type.length():
		hv = (hv * 31 + map_type.unicode_at(i)) & 0x7fffffff
	return (hv * 1000003 + attempt * 7919 + 17) & 0x7fffffff


func is_rock(p: Vector2i) -> bool:
	return relief[p.y * w + p.x] == ROCK


## ¿Se puede llegar de una base a las demás pisando solo tierra y vado?
func connected() -> bool:
	var seen: PackedByteArray = _reach_all(starts[0])
	return starts.all(func(s: Vector2i) -> bool: return seen[s.y * w + s.x] == 1)


# --- Lagos -------------------------------------------------------------------------------------------------------

func _lakes(c: Dictionary) -> void:
	var radius: Array = c["radius"]
	var stretch: float = float(c["stretch"])
	for k in _count(c["count"]):
		for attempt in 60:
			var r: float = rng.randf_range(float(radius[0]), float(radius[1]) + 0.99)
			var a: float = r * rng.randf_range(1.0, stretch)
			var ext: float = a * 1.35 + 1.0
			var center := Vector2(rng.randf_range(2.0, w - 3.0), rng.randf_range(2.0, h - 3.0))
			if _near_start(center, float(protect) + ext):
				continue
			_stamp_lake(center, a, r, rng.randf_range(0.0, PI), rng.randf() < float(c["ford_chance"]))
			break


## Lago elíptico de semiejes `a` (largo) y `b` (corto) girado `angle`, con orilla irregular. Con `ford`, una tira de
## vado de 2 casillas lo cruza por el eje corto.
func _stamp_lake(center: Vector2, a: float, b: float, angle: float, ford: bool) -> void:
	var ca: float = cos(angle)
	var sa: float = sin(angle)
	var p1: float = rng.randf_range(0.0, TAU)
	var p2: float = rng.randf_range(0.0, TAU)
	var ext: int = ceili(a * 1.4) + 1
	for y in range(int(center.y) - ext, int(center.y) + ext + 1):
		for x in range(int(center.x) - ext, int(center.x) + ext + 1):
			var dx: float = x - center.x
			var dy: float = y - center.y
			var u: float = (dx * ca + dy * sa) / a
			var v: float = (-dx * sa + dy * ca) / b
			var rho: float = sqrt(u * u + v * v)
			var phi: float = atan2(v, u)
			var edge: float = 1.0 + 0.16 * sin(3.0 * phi + p1) + 0.10 * sin(5.0 * phi + p2)
			if rho < edge:
				_put(x, y, DEEP)
				if ford and absf(dx * ca + dy * sa) <= 1.0:
					_put_if(x, y, DEEP, FORD)


# --- Río ---------------------------------------------------------------------------------------------------------

func _river(c: Dictionary) -> void:
	var width: Array = c["width"]
	var wmax: float = float(width[1]) * 0.5
	var line: Array[Vector2] = _course(float(c["meander"]), wmax + 1.0)
	_stamp_course(line, width, 3.0, DEEP)
	var length: float = maxf(float(c["ford_length"]) * 0.5, wmax + 1.0)
	_crossings(line, _pick(c["fords"]), length, FORD)


# --- Montañas ----------------------------------------------------------------------------------------------------

func _mountains(c: Dictionary) -> void:
	var pass_r: float = float(c["pass_width"]) * 0.5 + 0.5
	if bool(c.get("central", false)):
		var width: Array = c["central_width"]
		var rmax: float = float(width[1]) * 0.5
		pass_r = maxf(pass_r, rmax + 0.5)
		var line: Array[Vector2] = _course(float(c.get("central_meander", 4.0)), rmax + 1.0)
		_stamp_course(line, width, 2.0, ROCK)
		_crossings(line, _pick(c["central_passes"]), pass_r, OPEN)
	for k in _count(c["ranges"]):
		_range(c, pass_r)


## Una cadena de montañas de 2-3 tramos con un paso, en un sitio alejado de las zonas de inicio.
func _range(c: Dictionary, pass_r: float) -> void:
	var length: Array = c["range_length"]
	var width: Array = c["range_width"]
	var r: float = float(rng.randi_range(int(width[0]), int(width[1]))) * 0.5
	for attempt in 40:
		var total: float = float(rng.randi_range(int(length[0]), int(length[1])))
		var segs: int = rng.randi_range(2, 3)
		var angle: float = rng.randf_range(0.0, TAU)
		var pts: Array[Vector2] = [Vector2(rng.randf_range(2.0, w - 3.0), rng.randf_range(2.0, h - 3.0))]
		for k in segs:
			angle += rng.randf_range(-0.6, 0.6)
			pts.append(pts[k] + Vector2(cos(angle), sin(angle)) * total / float(segs))
		var line: Array[Vector2] = _polyline(pts)
		var ok: bool = true
		for q in line:
			if q.x < 1.0 or q.y < 1.0 or q.x > w - 2.0 or q.y > h - 2.0 or _near_start(q, float(protect) + r + 2.0):
				ok = false
				break
		if not ok:
			continue
		for q in line:
			_stamp_disk(q, r, ROCK)
		_stamp_disk(line[int(line.size() * rng.randf_range(0.3, 0.7))], maxf(pass_r, r + 0.5), OPEN, true)
		return


# --- Oasis -------------------------------------------------------------------------------------------------------

func _oases(c: Dictionary) -> void:
	var radius: Array = c["radius"]
	for k in _count(c["count"]):
		for attempt in 60:
			var r: float = rng.randf_range(float(radius[0]), float(radius[1]) + 0.99)
			var ext: float = r + 3.0
			var center := Vector2(rng.randf_range(2.0, w - 3.0), rng.randf_range(2.0, h - 3.0))
			if _near_start(center, float(protect) + ext):
				continue
			_stamp_disk(center, r + 2.5, OPEN, false, true)
			_stamp_disk(center, r, DEEP)
			break


# --- Utilidades de trazado ---------------------------------------------------------------------------------------

## Un número de los datos: fijo o al azar entre [mín, máx].
func _pick(v: Variant) -> int:
	return rng.randi_range(int(v[0]), int(v[1])) if typeof(v) == TYPE_ARRAY else int(v)


## Cuántos lagos, cadenas u oasis: `_pick`, a escala del mapa.
func _count(v: Variant) -> int:
	return MapTypes.scaled(_pick(v), w, h)


## Trazado de borde a borde de un río o una cordillera, con la dirección y las curvas al azar: pasa entre dos bases y, si puede, a
## `margin` casillas o más de todas las zonas de inicio (si no encuentra por dónde, las zonas lo cortan).
func _course(meander: float, margin: float) -> Array[Vector2]:
	var line: Array[Vector2] = []
	for attempt in 40:
		var a: Vector2 = Vector2(starts[0])
		var b: Vector2 = Vector2(starts[rng.randi_range(1, starts.size() - 1)]) if starts.size() > 1 else Vector2(w, h) * 0.5
		var pivot: Vector2 = a.lerp(b, rng.randf_range(0.35, 0.65))
		var dir: Vector2 = (b - a).normalized().rotated(PI * 0.5 + rng.randf_range(-0.7, 0.7))
		var amp: float = meander * rng.randf_range(0.4, 1.6)
		var waves: Array[float] = [rng.randf_range(0.8, 1.6), rng.randf_range(2.0, 3.5)]
		var phases: Array[float] = [rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU)]
		var reach: float = float(w + h)
		line = []
		for i in int(2.0 * reach / STEP):
			var t: float = i * STEP - reach
			var s: float = TAU * t / float(w)
			var p: Vector2 = pivot + dir * t + dir.orthogonal() * amp * (0.7 * sin(s * waves[0] + phases[0]) + 0.3 * sin(s * waves[1] + phases[1]))
			if p.x > -2.0 and p.y > -2.0 and p.x < w + 1.0 and p.y < h + 1.0:
				line.append(p)
		var clear: bool = true
		for i in range(0, line.size(), 5): # cada casilla y media
			if _near_start(line[i], float(protect) + margin):
				clear = false
				break
		if clear:
			break
	return line


## Estampa `line` con el ancho variando entre `width` [mín, máx] en `waves` ondas.
func _stamp_course(line: Array[Vector2], width: Array, waves: float, v: int) -> void:
	var phase: float = rng.randf_range(0.0, TAU)
	for i in line.size():
		var f: float = 0.5 + 0.5 * sin(TAU * waves * float(i) / float(line.size()) + phase)
		_stamp_disk(line[i], lerpf(float(width[0]), float(width[1]), f) * 0.5, v)


## `count` vados o puertos repartidos a lo largo de `line`, cada uno al azar en su tramo.
func _crossings(line: Array[Vector2], count: int, r: float, v: int) -> void:
	for j in count:
		_stamp_disk(line[int(line.size() * (float(j) + rng.randf_range(0.15, 0.85)) / float(count))], r, v, true)


## ¿`p` está a menos de `dist` (distancia Chebyshev) de alguna zona de inicio?
func _near_start(p: Vector2, dist: float) -> bool:
	for s in starts:
		if maxf(absf(p.x - s.x), absf(p.y - s.y)) <= dist:
			return true
	return false


func _polyline(pts: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var n: int = maxi(int(a.distance_to(b) / STEP), 1)
		for i in n:
			out.append(a.lerp(b, float(i) / float(n)))
	out.append(pts[pts.size() - 1])
	return out


## Disco de radio `r` con `v`. `soft`: solo convierte agua profunda en vado (OPEN: montaña en suelo).
## `ring`: marca el anillo de pradera de un oasis en vez de tocar el relieve.
func _stamp_disk(c: Vector2, r: float, v: int, soft: bool = false, ring: bool = false) -> void:
	var r2: float = r * r
	var ext: int = ceili(r)
	for y in range(int(floor(c.y)) - ext, int(floor(c.y)) + ext + 2):
		for x in range(int(floor(c.x)) - ext, int(floor(c.x)) + ext + 2):
			var dx: float = x - c.x
			var dy: float = y - c.y
			if dx * dx + dy * dy > r2:
				continue
			if ring:
				_mark_ring(x, y)
			elif soft and v == FORD:
				_put_if(x, y, DEEP, FORD)
			elif soft:
				_put_if(x, y, ROCK, OPEN)
			else:
				_put(x, y, v)


func _put(x: int, y: int, v: int) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	var i: int = y * w + x
	if keep[i] == 0:
		relief[i] = v


## Cambia `from` por `to` en la casilla.
func _put_if(x: int, y: int, from: int, to: int) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	var i: int = y * w + x
	if relief[i] == from:
		relief[i] = to


func _mark_ring(x: int, y: int) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	var i: int = y * w + x
	if keep[i] == 0:
		oasis_ring[i] = 1


# --- Conectividad ------------------------------------------------------------------------------------------------

func _passable(i: int) -> bool:
	return relief[i] == OPEN or relief[i] == FORD


## BFS de 4 vecinos (como andan las unidades: no hay diagonales entre esquinas) sobre el relieve: 1 en las casillas a las que se llega desde `a`.
func _reach_all(a: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(w * h)
	var queue := PackedInt32Array([a.y * w + a.x])
	seen[queue[0]] = 1
	var head: int = 0
	while head < queue.size():
		var i: int = queue[head]
		head += 1
		var x: int = i % w
		var y: int = i / w
		for d in DIRS:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var n: int = ny * w + nx
			if seen[n] == 0 and (relief[n] == OPEN or relief[n] == FORD):
				seen[n] = 1
				queue.append(n)
	return seen


func _reach(a: Vector2i, b: Vector2i) -> bool:
	return _reach_all(a)[b.y * w + b.x] == 1


## Si el relieve separa las dos bases, abre un paso (vado en el agua, suelo en la montaña) por el camino más corto.
func ensure_connected() -> void:
	if connected():
		return
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, w, h)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in h:
		for x in w:
			if not _passable(y * w + x):
				grid.set_point_weight_scale(Vector2i(x, y), OBSTACLE_COST)
	for start in starts.slice(1):
		if _reach(starts[0], start):
			continue
		for c in grid.get_id_path(starts[0], start):
			# Paso de 2 casillas de ancho (la propia y la de al lado).
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = c + d
				_put_if(q.x, q.y, DEEP, FORD)
				_put_if(q.x, q.y, ROCK, OPEN)


# --- Salida ------------------------------------------------------------------------------------------------------

func _write(map: GameMap, data: GameData) -> void:
	var ids: Array[String] = data.biome_ids()
	var mild: int = int(BiomeGenerator.climate_index(ids, data).get("mild", 0))
	var table: Array = BiomeGenerator._terrain_table(ids[mild], data)
	for y in h:
		for x in w:
			var i: int = y * w + x
			var p := Vector2i(x, y)
			match relief[i]:
				DEEP:
					map.set_terrain(p, GameMap.TERRAIN_DEEP_WATER)
				FORD:
					map.set_terrain(p, GameMap.TERRAIN_FORD)
				ROCK:
					map.set_terrain(p, GameMap.TERRAIN_MOUNTAIN)
				_:
					if oasis_ring[i] == 1:
						map.set_biome(p, mild)
						map.set_terrain(p, BiomeGenerator._pick_terrain(table, seed_value, p))


# --- Vetas en las montañas ---------------------------------------------------------------------------------------

## Vetas de piedra u oro (`ore_gold_chance`) pegadas a las montañas, fuera de las zonas de inicio.
## `used`: casillas ocupadas (se actualiza). No hace nada si el tipo de mapa no tiene montañas.
func place_ores(s: GameState, data: GameData, used: Dictionary) -> void:
	var c: Dictionary = cfg.get("mountains", {})
	if c.is_empty() or int(c["ore_veins"]) <= 0:
		return
	var margin: float = float(protect + 2)
	var candidates: Array[Vector2i] = []
	for y in h:
		for x in w:
			var p := Vector2i(x, y)
			if relief[y * w + x] == OPEN and s.map.is_buildable_ground(p) and not used.has(p) \
					and not _near_start(Vector2(x, y), margin) and _touches_rock(x, y):
				candidates.append(p)
	if candidates.is_empty():
		return
	var orng := RandomNumberGenerator.new()
	orng.seed = seed_hash(s.seed, "ores", 1)
	var size_range: Array = c["ore_size"]
	for v in MapTypes.scaled(int(c["ore_veins"]), w, h):
		var type: String = "gold" if orng.randf() < float(c["ore_gold_chance"]) else "stone"
		var cells: Array[Vector2i] = [candidates[orng.randi_range(0, candidates.size() - 1)]]
		var want: int = orng.randi_range(int(size_range[0]), int(size_range[1]))
		var tries: int = 0
		while cells.size() < want and tries < 30:
			tries += 1
			var base: Vector2i = cells[orng.randi_range(0, cells.size() - 1)]
			var q: Vector2i = base + DIRS[orng.randi_range(0, 3)]
			if candidates.has(q) and not cells.has(q):
				cells.append(q)
		for p in cells:
			if used.has(p):
				continue
			var r := ResourceNode.new()
			r.id = s.new_id()
			r.type = type
			r.pos = p
			r.remaining = data.resource_amount(type)
			s.resources[r.id] = r
			used[p] = true


func _touches_rock(x: int, y: int) -> bool:
	for d in DIRS:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and ny >= 0 and nx < w and ny < h and relief[ny * w + nx] == ROCK:
			return true
	return false
