class_name Ranks
extends RefCounted
## Formación (`docs/diseño/unidades.md`, «Formación»): al orientar a unas tropas, las de cuerpo a cuerpo llegan a las primeras filas y las
## que tiran de lejos detrás. Solo dice el puesto de cada una: cada tropa anda hasta el suyo a su paso.

const NONE := Vector2i(-1, -1)
## ¿Va detrás? Las que tiran de lejos.
static func is_back(data: GameData, u: Unit) -> bool:
	return data.unit_range(u) > 1


## Puesto de cada una de `men` con la primera fila centrada en `anchor` y mirando a `face`: id -> casilla. `taken`: casilla -> unidades
## que no son de `men`. Una que no quepa no sale.
static func places(map: GameMap, data: GameData, men: Array[Unit], anchor: Vector2i, face: Vector2i, taken: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if men.is_empty():
		return out
	var front: Array[Unit] = men.filter(func(u: Unit) -> bool: return not is_back(data, u))
	var back: Array[Unit] = men.filter(func(u: Unit) -> bool: return is_back(data, u))
	var near: Array[Vector2i] = _near(map, anchor, men.size() + 6, men[0].owner)
	var free: Dictionary = {}
	for c in near:
		if not Squads.full(int(taken.get(c, 0))):
			free[c] = true
	var row: int = 0
	for group: Array[Unit] in [front, back]:
		if group.is_empty():
			continue
		var cells: Array[Vector2i] = []
		while cells.size() < group.size() and row < men.size() + 3:
			for c in _row(anchor, face, row, data.troop_rules()["row"]):
				if cells.size() >= group.size():
					break
				if free.has(c):
					cells.append(c)
					free.erase(c)
			row += 1
		for c in near: # sin sitio en las filas (un paso estrecho, la orilla): lo más cerca que haya
			if cells.size() >= group.size():
				break
			if free.has(c):
				cells.append(c)
				free.erase(c)
		out.merge(_share_out(group, cells))
	return out


## Casillas de la fila `n` (0 = la primera), desde el centro hacia los lados.
static func _row(anchor: Vector2i, face: Vector2i, n: int, width: int) -> Array[Vector2i]:
	var side := Vector2i(-face.y, face.x)
	var center: Vector2i = anchor - face * n
	if face.x != 0 and face.y != 0: # en diagonal las filas se encajan una en otra, sin dejar huecos
		center = anchor - Vector2i(face.x * ((n + 1) / 2), face.y * (n / 2))
	var out: Array[Vector2i] = []
	for i in width:
		out.append(center + side * ((i + 1) / 2 * (1 if i % 2 == 1 else -1)))
	return out


## Casillas a las que se llega andando desde `from` en `limit` pasos, de más cerca a más lejos.
static func _near(map: GameMap, from: Vector2i, limit: int, who: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not map.is_walkable_for(from, who):
		return out
	var seen: Dictionary = {from: 0}
	out.append(from)
	var i: int = 0
	while i < out.size():
		var p: Vector2i = out[i]
		i += 1
		if int(seen[p]) >= limit:
			continue
		for d in Pathfinder.NEIGHBORS:
			var q: Vector2i = p + d
			if seen.has(q) or not map.is_walkable_for(q, who) or (d.x != 0 and d.y != 0 and not (
					map.is_walkable_for(p + Vector2i(d.x, 0), who) and map.is_walkable_for(p + Vector2i(0, d.y), who))):
				continue
			seen[q] = int(seen[p]) + 1
			out.append(q)
	return out


## Reparte `cells` entre `group` para que nadie ande mucho: id -> casilla.
static func _share_out(group: Array[Unit], cells: Array[Vector2i]) -> Dictionary:
	var at: Array[Vector2i] = []
	var left: Array[Vector2i] = cells.duplicate()
	for u in group:
		var best: int = -1
		for i in left.size():
			if best < 0 or _d2(u.pos, left[i]) < _d2(u.pos, left[best]):
				best = i
		at.append(left[best] if best >= 0 else NONE)
		if best >= 0:
			left.remove_at(best)
	var better: bool = true
	while better: # cambios de dos en dos mientras se ahorre
		better = false
		for i in group.size():
			for j in range(i + 1, group.size()):
				if at[i] != NONE and at[j] != NONE and _d2(group[i].pos, at[j]) + _d2(group[j].pos, at[i]) \
						< _d2(group[i].pos, at[i]) + _d2(group[j].pos, at[j]):
					var c: Vector2i = at[i]
					at[i] = at[j]
					at[j] = c
					better = true
	var out: Dictionary = {}
	for i in group.size():
		if at[i] != NONE:
			out[group[i].id] = at[i]
	return out


## Lo que cuesta ir de `a` a `b`: los pasos al cuadrado (mejor dos cortos que uno largo) y, a igualdad, en línea recta.
static func _d2(a: Vector2i, b: Vector2i) -> int:
	var d: Vector2i = (b - a).abs()
	var steps: int = maxi(d.x, d.y)
	return steps * steps * 64 + mini(d.x, d.y)


## Una de las 8 direcciones: la que más se parece a `v`.
static func toward(v: Vector2i) -> Vector2i:
	if v == Vector2i.ZERO:
		return Vector2i(1, 0)
	var a: Vector2i = v.abs()
	return Vector2i(signi(v.x) if a.x * 2 >= a.y else 0, signi(v.y) if a.y * 2 >= a.x else 0)


## Puestos de `men` al mandarlas a `target` mirando a `look` por el mapa `map` (el que conoce su dueño): id -> casilla. La primera fila se
## centra en `target`.
static func final_places(data: GameData, map: GameMap, men: Array[Unit], target: Vector2i, taken: Dictionary, look: Vector2i) -> Dictionary:
	var goal: Vector2i = Pathfinder.nearest_with_room(map, target, taken, men[0].owner)
	return {} if goal == Pathfinder.NO_CELL else places(map, data, men, goal, look, taken)
