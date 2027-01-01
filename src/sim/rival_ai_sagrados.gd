class_name RivalAISagrados
extends RefCounted
## Lugares sagrados de la IA (`HolySites`, docs/diseño/ia.md), en los dos modos: pone una guarnición en los que conoce más cerca de su base, la
## refuerza si puede con quien se la disputa y la retira si no, o si hace falta en casa. Es una parte de `RivalAI` (mismas reglas): solo
## sabe quién hay en un sitio si lo ve. En su memoria, `holy` (número de sitio -> ids) y `holy_away` (número -> turno hasta el que no vuelve).

const NONE := Pathfinder.NO_CELL
## Casillas alrededor del sitio en las que un enemigo lo disputa.
const NEAR := 7


## Las tropas que ahora guardan o van a guardar un sitio (ids).
static func posted(ai: RivalAI) -> Array:
	var out: Array = []
	for men: Array in ai._mem().get("holy", {}).values():
		out.append_array(men)
	return out


## Reparte las guarniciones y devuelve sus tropas: no cuentan para oleadas ni defensa. `fight`: Callable(tropas, enemigos, sitio) que las manda
## a pelear, distinto en cada modo.
static func run(ai: RivalAI, soldiers: Array[Unit], threats: Array[Unit], fight: Callable) -> Array[Unit]:
	var out: Array[Unit] = []
	var mem: Dictionary = ai._mem()
	if ai._state.holy_sites.is_empty() or ai._p("holy_sites") <= 0:
		return out
	var had: Dictionary = mem.get("holy", {})
	var away: Dictionary = mem.get("holy_away", {})
	var army: int = Squads.men(soldiers)
	var now: Dictionary = {}
	if army >= ai._p("holy_from") and not _needed_home(ai, soldiers, threats):
		var busy: Array = mem.get("wave_ids", []) + mem.get("raid_ids", [])
		var free: Array[Unit] = soldiers.filter(func(u: Unit) -> bool:
			return not busy.has(u.id) and u.kind != "khan" and not u.flying and ai._data.building_bonus(u.kind) <= 1.0)
		for i: int in _targets(ai, away):
			var site: Vector2i = ai._state.holy_sites[i]
			var men: Array[Unit] = free.filter(func(u: Unit) -> bool: return (had.get(str(i), []) as Array).has(u.id))
			var others: Array[Unit] = RivalAIGuerra._fit(ai, free).filter(func(u: Unit) -> bool:
				return not men.has(u) and not had.values().any(func(ids: Array) -> bool: return ids.has(u.id)))
			others.sort_custom(func(a: Unit, b: Unit) -> bool:
				var da: int = RivalAI._cheb(a.pos, site)
				var db: int = RivalAI._cheb(b.pos, site)
				return da < db if da != db else a.id < b.id)
			var foes: Array[Unit] = RivalAIGuerra.visible_foes(ai).filter(func(t: Unit) -> bool:
				return ai._data.is_military(t.kind) and RivalAI._cheb(t.pos, site) <= NEAR)
			var enough: int = ai._p("attack_pct") if men.is_empty() else ai._p("retreat_pct")
			while not others.is_empty() and Squads.men(out) + Squads.men(men) + others[0].men() <= army * ai._p("holy_pct") / 100 \
					and (Squads.men(men) < ai._p("holy_men") or RivalAIGuerra.ratio(ai, men, foes) < ai._p("attack_pct")):
				men.append(others.pop_front())
			if men.is_empty():
				continue
			if RivalAIGuerra.ratio(ai, men, foes) < enough: # no puede con ellos: se va y tarda en volver
				away[str(i)] = ai._state.turn + ai._p("holy_patience")
				continue
			now[str(i)] = RivalAIGuerra._ids(men)
			out.append_array(men)
			for u in men:
				free.erase(u)
			if foes.is_empty():
				_settle(ai, men, site)
			else:
				fight.call(men, foes, site)
	_store(mem, "holy", now)
	_store(mem, "holy_away", away)
	return out


static func _store(mem: Dictionary, key: String, value: Dictionary) -> void:
	if value.is_empty():
		mem.erase(key)
	else:
		mem[key] = value


## ¿Hacen falta en casa? Con enemigos en la base a los que los demás no ganan.
static func _needed_home(ai: RivalAI, soldiers: Array[Unit], threats: Array[Unit]) -> bool:
	if threats.is_empty():
		return false
	var held: Array = posted(ai)
	return RivalAIGuerra.ratio(ai, soldiers.filter(func(u: Unit) -> bool: return not held.has(u.id)), threats) < ai._p("attack_pct")


## Los sitios que quiere, el más cercano a su centro urbano primero: conocidos, fuera de las bases y torres enemigas que recuerda y sin un aliado.
static func _targets(ai: RivalAI, away: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var held: Dictionary = HolySites.presence(ai._state, ai._data, func(u: Unit) -> bool:
		return u.owner != ai.who and ai._state.allied(u.owner, ai.who))
	var base: EnemyBase = EnemyBase.of(ai._state, ai._data, ai.who)
	for i in ai._state.holy_sites.size():
		var site: Vector2i = ai._state.holy_sites[i]
		if ai._state.turn < int(away.get(str(i), 0)):
			continue
		away.erase(str(i))
		if (ai._vision == null or ai._vision.is_explored(site)) and not held.has(i) and not base.has(site) \
				and RivalAI._dist_to(ai._tc, site) <= ai._p("holy_distance") and RivalAIGuerra._towers_near(ai, site, NEAR).is_empty():
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		var da: int = RivalAI._dist_to(ai._tc, ai._state.holy_sites[a])
		var db: int = RivalAI._dist_to(ai._tc, ai._state.holy_sites[b])
		return da < db if da != db else a < b)
	return out.slice(0, ai._p("holy_sites"))


## Cada una, a una casilla del sitio; las que ya están, a defenderla. No repite la orden a quien ya va.
static func _settle(ai: RivalAI, men: Array[Unit], site: Vector2i) -> void:
	var cells: Array[Vector2i] = HolySites.cells(site)
	var late: Array[Unit] = []
	for u in men:
		var at: Vector2i = u.pos if u.is_idle() else u.order.target_pos
		if cells.has(at) and (u.is_idle() or u.order.type == Order.TYPE_MOVE):
			cells.erase(at)
			if u.is_idle():
				u.post = u.pos
				ai._s.defend([u.id] as Array[int], ai.who)
		else:
			late.append(u)
	for u in late:
		if cells.is_empty():
			return
		ai._s.order_move([u.id] as Array[int], cells.pop_front(), ai.who)
