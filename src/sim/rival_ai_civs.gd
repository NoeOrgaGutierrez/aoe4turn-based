class_name RivalAICivs
extends RefCounted
## Lo propio de cada civilización en la IA del rival (`docs/diseño/ia.md`): sus edificios (cabaña de caza, ovoo, escuela
## militar), sus unidades de apoyo (funcionario, prelado, general, carro de suministros), la producción doble y las reliquias. Es una parte de `RivalAI`
## (mismas reglas: lee solo lo suyo, da órdenes por `GameSession`, sin memoria ni azar). No pregunta por la civilización:
## mira las reglas de `data/` que tenga (`tree_income`, `extract`, `school`, `tax`, `gather_aura`, `aura`).


## Antes de los aldeanos: edificios propios y unidades de apoyo.
static func build_and_train(ai: RivalAI) -> void:
	if ai._villagers().size() < ai._p("support_after_villagers") or ai._needs_depot:
		return
	_build(ai)
	_train(ai)


## Después de las tropas y la defensa: dónde se pone cada unidad de apoyo.
static func place_units(ai: RivalAI) -> void:
	_place_officials(ai)
	_place_prelates(ai)
	_place_support(ai)


# --- Edificios ---

## Un edificio propio por turno como mucho, con el primer cuartel ya puesto (la madera de ese manda).
static func _build(ai: RivalAI) -> void:
	if ai._own_buildings("barracks").is_empty():
		return
	var civ: String = ai._state.civ_of(ai.who)
	for kind: String in ai._data.buildings:
		var def: Dictionary = ai._data.buildings[kind]
		if String(def.get("civ", "")) != civ or not ai._unlocked(kind) or not ai._can_pay(kind) or ai._count_sites(kind) > 0:
			continue
		var have: int = ai._own_buildings(kind).size()
		if def.has("max_owned") and have >= int(def["max_owned"]):
			continue
		if def.has("tree_income"):
			var tree: ResourceNode = _best_wood(ai, kind, def["tree_income"]) if have < ai._p("max_lodges") else null
			if tree != null:
				ai._place_camp(kind, tree)
				return
		elif def.has("extract"):
			var vein: ResourceNode = ai._target_resource(String(def["extract"]["type"]))
			if vein != null and RivalAI._dist_to(ai._tc, vein.pos) <= ai._p("mill_max_distance"):
				ai._place_camp(kind, vein)
				return
		elif def.has("school"):
			ai._place(kind, ai._tc.origin + ai._tc.size / 2 + ai._toward_enemy(5), false)
			return


## Árbol conocido con más árboles alrededor para una cabaña (al menos los de la mitad de su oro), cerca de la base y lejos de las otras
## cabañas (cada árbol cuenta para una sola). Empate: el más cercano al centro urbano, luego id menor. null si no hay.
static func _best_wood(ai: RivalAI, kind: String, rule: Dictionary) -> ResourceNode:
	var radius: int = int(rule["radius"])
	var near: Array[ResourceNode] = []
	var cells: Dictionary = {}
	for r in ai._known_resources("wood"):
		if RivalAI._dist_to(ai._tc, r.pos) > ai._p("mill_max_distance"):
			continue
		var taken: bool = false
		for b in ai._own_buildings():
			taken = taken or (ai._data.buildings[b.kind].has("tree_income") and RivalAI._dist_to(b, r.pos) <= radius)
		if not taken:
			near.append(r)
			cells[r.pos] = true
	var best: ResourceNode = null
	var top: int = int(rule["per_trees"]) * int(rule["max"])
	var best_trees: int = top / 2 - 1
	var best_d: int = 0
	for r in near:
		var trees: int = 0
		# Un poco menos que el alcance: la cabaña queda al lado del árbol, no encima.
		for y in range(r.pos.y - radius + 1, r.pos.y + radius):
			for x in range(r.pos.x - radius + 1, r.pos.x + radius):
				if cells.has(Vector2i(x, y)):
					trees += 1
		trees = mini(trees, top)
		var d: int = RivalAI._dist_to(ai._tc, r.pos)
		if (trees > best_trees or (best != null and trees == best_trees and d < best_d)) and ai._camp_spot(kind, r) != Pathfinder.NO_CELL:
			best = r
			best_trees = trees
			best_d = d
	return best


# --- Unidades de apoyo y producción ---

## Encarga en el centro urbano la unidad propia que falte (los prelados, hasta `max_prelates`; las demás, hasta su
## `max_owned`), elige qué enseña la escuela y enciende la producción doble si sobra para pagarla.
static func _train(ai: RivalAI) -> void:
	for b in ai._own_buildings():
		if ai._data.buildings[b.kind].has("school") and b.complete and b.school_turns == 0:
			_choose_school(ai, b)
		elif ai._data.is_military_building(b.kind) and b.complete and b.double != _wants_double(ai):
			ai._s.toggle_double(b.id, ai.who)
	if not ai._tc.queue.is_empty() or not ai._threats().is_empty() or ai._own_buildings("barracks").is_empty():
		return
	for kind in ai._data.producible_kinds(ai._tc.kind, ai._age(), ai._state.civ_of(ai.who), ai._state.techs_of(ai.who)):
		var def: Dictionary = ai._data.units[kind]
		if not def.has("max_owned") or not ai._afford(ai._unit_cost(kind)):
			continue
		var limit: int = int(def["max_owned"])
		if def.has("supply") or is_leader(ai._data, kind):
			if Squads.men(ai._soldiers()) < ai._p("support_min_men"):
				continue # sin ejército no tienen a quién ayudar
			if def.has("supply"):
				limit = mini(limit, ai._p("max_wagons"))
		if def.has("gather_aura"):
			limit = mini(limit, ai._p("max_prelates"))
			if _units_with(ai, "gather_aura").size() >= limit:
				continue # el prelado y el ingeniero hacen lo mismo
		if _units_of(ai, kind) < limit and ai._s.queue_unit(ai._tc.id, kind, ai.who):
			return


## General que pelea cuerpo a cuerpo: ayuda siempre a las tropas cercanas y no dispara (el kan sí, y va con los arqueros).
static func is_leader(data: GameData, kind: String) -> bool:
	var def: Dictionary = data.units.get(kind, {})
	return def.has("aura") and not bool(def["aura"].get("when_attacking", false)) and int(def.get("range", 1)) <= 1


## El general y los carros de suministros van con el grueso de la oleada, en una casilla sin enemigos cerca; sin oleada, con las tropas
## que defienden o al punto de reunión.
static func _place_support(ai: RivalAI) -> void:
	var team: Array[Unit] = _units_with(ai, "supply")
	for u in _units_with(ai, "aura"):
		if is_leader(ai._data, u.kind):
			team.append(u)
	if team.is_empty():
		return
	var mem: Dictionary = ai._mem()
	var men: Array[Unit] = ai._soldiers()
	var at: Vector2i = ai._rally_pos()
	if mem.get("wave_active", false):
		var out: Array[Unit] = men.filter(func(u: Unit) -> bool: return mem["wave_ids"].has(u.id))
		if not out.is_empty():
			at = _behind(ai, RivalAIGuerra._front(ai, out))
	elif not ai._threats().is_empty() and not men.is_empty():
		at = _behind(ai, men)
	var ids: Array[int] = []
	ids.assign(team.map(func(u: Unit) -> int: return u.id))
	ai._s.set_retreat(ids, ai._data.retreat_steps().max(), ai.who) # valen más vivos
	for u in team:
		if u.retreat > 0 and u.hp * 100 < u.max_hp * u.retreat and at != ai._rally_pos():
			continue # herido: sigue yendo a casa
		if at != Pathfinder.NO_CELL and (RivalAI._cheb(u.pos, at) > 1 or _in_danger(ai, u.pos)):
			ai._s.order_move([u.id] as Array[int], at, ai.who)


## Dónde estará al acabar el turno la tropa de `men` que está más en el centro sin enemigos encima; si todas los tienen, el punto de reunión.
static func _behind(ai: RivalAI, men: Array[Unit]) -> Vector2i:
	var center: Vector2i = RivalAIGuerra._center(men)
	var best: Unit = null
	for u in men:
		if not _in_danger(ai, u.pos) and (best == null or RivalAI._cheb(u.pos, center) < RivalAI._cheb(best.pos, center)):
			best = u
	if best == null:
		return ai._rally_pos()
	if RivalAI._idle(best) or best.order.type != Order.TYPE_ATTACK_MOVE:
		return best.pos
	var way: Vector2i = best.order.target_pos - best.pos # en marcha: hacia donde va, lo que anda en un turno
	var far: int = maxi(absi(way.x), absi(way.y))
	var next: Vector2i = best.pos + way * mini(best.move_per_turn, far) / maxi(far, 1)
	return next if ai._state.map.in_bounds(next) and not _in_danger(ai, next) else best.pos


## true si un enemigo a la vista puede llegar a pegar en `p` este turno.
static func _in_danger(ai: RivalAI, p: Vector2i) -> bool:
	return RivalAIGuerra.visible_foes(ai).any(func(t: Unit) -> bool:
		return t.attack > 0 and RivalAI._cheb(t.pos, p) <= mini(t.move_per_turn, 3) + ai._data.unit_range(t))


## La tropa más por debajo de su peso, con las mismas cuentas que los cuarteles.
static func _choose_school(ai: RivalAI, b: Building) -> void:
	var weights: Dictionary = ai._data.ai_unit_weights(ai._age())
	var kinds: Array[String] = []
	for k in MilitarySchool.kinds(ai._state, ai._data, b):
		if int(weights.get(k, 0)) > 0:
			kinds.append(k)
	var none: Array[String] = []
	var kind: String = ai._pick_unit(kinds, weights, ai._kind_counts(), none)
	if kind != "" and kind != b.school_kind:
		ai._s.set_school(b.id, kind, ai.who)


## Compensa la producción doble si hay un ovoo en pie y, además de lo reservado, piedra y `double_min_stock` de comida
## y madera para pagar dos escuadras de golpe.
static func _wants_double(ai: RivalAI) -> bool:
	var rule: Dictionary = ai._mods().double_production()
	if rule.is_empty() or not Building.can_double(ai._state, ai._data, ai._tc):
		return false
	return ai._afford({"stone": int(rule["stone"]) * 4, "food": ai._p("double_min_stock"), "wood": ai._p("double_min_stock") / 2})


static func _units_of(ai: RivalAI, kind: String) -> int:
	var n: int = 0
	for u: Unit in ai._state.units.values():
		if u.owner == ai.who and not u.dead and u.kind == kind:
			n += 1
	return n


## Unidades propias vivas cuyo tipo tiene la regla `rule` en `data/units.json`, por id.
static func _units_with(ai: RivalAI, rule: String) -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = ai._state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = ai._state.units[id]
		if u.owner == ai.who and not u.dead and ai._data.units[u.kind].has(rule):
			out.append(u)
	return out


# --- Dónde se ponen ---

## Cada funcionario va junto al edificio desde el que cobra a más edificios que no pagan ya a otro. Uno que ya cobra casi
## lo mismo (una moneda menos) no se mueve.
static func _place_officials(ai: RivalAI) -> void:
	var payers: Array[Building] = []
	for b in ai._own_buildings():
		if b.complete and b.barrier == "":
			payers.append(b)
	var spots: Array[Vector2i] = []
	for b in payers:
		spots.append(b.origin + Vector2i(-1, b.size.y))
	for u in _units_with(ai, "tax"):
		var radius: int = int(ai._data.units[u.kind]["tax"]["radius"])
		var top: int = int(ai._data.units[u.kind]["tax"]["max"])
		var count: Callable = func(p: Vector2i) -> int:
			return mini(top, payers.filter(func(b: Building) -> bool: return RivalAI._dist_to(b, p) <= radius).size())
		_go_to_best(ai, u, spots, count)
		var at: Vector2i = u.order.target_pos if not RivalAI._idle(u) else u.pos
		var left: int = top
		for b in payers.duplicate():
			if left > 0 and RivalAI._dist_to(b, at) <= radius:
				payers.erase(b)
				left -= 1


## Un prelado va a por la reliquia que ya guardan sus tropas; los demás, donde más aldeanos recogen o cultivan.
static func _place_prelates(ai: RivalAI) -> void:
	var priests: Array[Unit] = _units_with(ai, "gather_aura")
	if priests.is_empty():
		return
	var relic: Vector2i = relic_target(ai)
	if relic.x >= 0 and _relic_is_safe(ai, relic):
		var carrier: Unit = priests[0]
		for u in priests:
			if RivalAI._cheb(u.pos, relic) < RivalAI._cheb(carrier.pos, relic):
				carrier = u
		ai._s.order_move([carrier.id] as Array[int], relic, ai.who)
		priests.erase(carrier)
	var work: Array[Vector2i] = []
	for v in ai._villagers():
		if not RivalAI._idle(v) and v.order.type in [Order.TYPE_GATHER, Order.TYPE_FARM] \
				and RivalAI._dist_to(ai._tc, v.order.target_pos) <= ai._p("mill_max_distance"):
			work.append(v.order.target_pos)
	for u in priests:
		var radius: int = int(ai._data.units[u.kind]["gather_aura"]["radius"])
		var count: Callable = func(p: Vector2i) -> int:
			return work.filter(func(w: Vector2i) -> bool: return RivalAI._cheb(w, p) <= radius).size()
		_go_to_best(ai, u, work.duplicate(), count)
		var at: Vector2i = u.order.target_pos if not RivalAI._idle(u) else u.pos
		work = work.filter(func(w: Vector2i) -> bool: return RivalAI._cheb(w, at) > radius)


## Manda a `u` al sitio con más valor (`count`), si gana 2 o más sobre donde está o adonde va, o si ahora no sirve de nada.
static func _go_to_best(ai: RivalAI, u: Unit, spots: Array[Vector2i], count: Callable) -> void:
	var now: int = count.call(u.pos if RivalAI._idle(u) else u.order.target_pos)
	var best: int = 0
	var target := Vector2i(-1, -1)
	for p in spots:
		var n: int = count.call(p)
		if n > best:
			best = n
			target = p
	if best > 0 and (best >= now + 2 or now == 0):
		ai._s.order_move([u.id] as Array[int], target, ai.who)


# --- Reliquias ---

## Reliquia por la que va ahora: la conocida más cercana a su centro urbano, hasta `relic_max_distance`, si tiene un
## prelado y al menos `relic_party` tropas. (-1, -1) si no toca.
static func relic_target(ai: RivalAI) -> Vector2i:
	var best := Vector2i(-1, -1)
	if ai._mods().relics().is_empty() or _units_with(ai, "gather_aura").is_empty() \
			or Squads.men(ai._soldiers()) < ai._p("relic_party") or not ai._threats().is_empty():
		return best
	var best_d: int = ai._p("relic_max_distance") + 1
	for cell: Vector2i in ai._state.relics:
		var d: int = RivalAI._dist_to(ai._tc, cell)
		if d < best_d and (ai._vision == null or ai._vision.is_explored(cell)):
			best = cell
			best_d = d
	return best


## ¿La ve ahora y no hay enemigos cerca?
static func _relic_is_safe(ai: RivalAI, relic: Vector2i) -> bool:
	return (ai._vision == null or ai._vision.is_visible(relic)) \
			and not RivalAIGuerra.visible_foes(ai).any(func(t: Unit) -> bool:
				return RivalAI._cheb(t.pos, relic) <= ai._p("engage_radius"))


## Las tropas van a la reliquia y se quedan allí hasta que un prelado la recoge.
static func escort_relic(ai: RivalAI, soldiers: Array[Unit]) -> bool:
	var relic: Vector2i = relic_target(ai)
	if relic.x < 0:
		return false
	for u in soldiers:
		if RivalAI._idle(u) and RivalAI._cheb(u.pos, relic) > 2:
			ai._s.order_attack_move([u.id] as Array[int], relic, ai.who)
	return true
