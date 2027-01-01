class_name RivalAIGuerra
extends RefCounted
## Tropas de la IA del rival: comparar fuerzas, repartir golpes, oleadas, incursiones, defensa propia y de los aliados, tesoros y
## campamentos. Es una parte de `RivalAI` (mismas reglas). Solo cuenta lo que ve o recuerda haber visto (`seen` en su memoria).

const NONE := Pathfinder.NO_CELL
## Fuerza de sobra: no hay nadie enfrente.
const ALONE := 1000000
## Lo que se deja para el final al elegir objetivo: casas, granjas y depósitos.
const ECONOMY := 1000
## Casillas alrededor de un grupo en las que un enemigo cuenta para saber si gana.
const LOCAL := 12


static func run(ai: RivalAI) -> void:
	_remember(ai)
	var soldiers: Array[Unit] = ai._soldiers()
	var mem: Dictionary = ai._mem()
	if soldiers.is_empty():
		if mem.get("wave_active", false):
			_end_wave(ai, soldiers)
		mem.erase("raid_ids")
		return
	if ai._p("focus") > 0 and ai._s.merge_squads(_ids(soldiers), ai.who):
		soldiers = soldiers.filter(func(u: Unit) -> bool: return ai._state.units.has(u.id))
	var escort: Array[Unit] = RivalAICivs.escort_relic(ai, soldiers)
	soldiers = soldiers.filter(func(u: Unit) -> bool: return not escort.has(u))
	var threats: Array[Unit] = _threats(ai)
	var posted: Array[Unit] = RivalAISagrados.run(ai, soldiers, threats, func(men: Array[Unit], foes: Array[Unit], _site: Vector2i) -> void:
		engage(ai, men, foes))
	soldiers = soldiers.filter(func(u: Unit) -> bool: return not posted.has(u))
	var home: Array[Unit] = _wave(ai, soldiers, threats)
	home = _raid(ai, home, threats)
	_posts(ai, soldiers, home)
	if not _reacts(ai, threats):
		return
	_defend(ai, home, threats)


## Los de casa guardan el sitio donde están: no salen detrás del primero que pase. Los que están fuera, sin puesto.
static func _posts(ai: RivalAI, soldiers: Array[Unit], home: Array[Unit]) -> void:
	if ai._p("focus") <= 0:
		return
	for u in soldiers:
		if not home.has(u):
			u.post = Unit.NO_POST
		elif u.is_idle() and u.post == Unit.NO_POST:
			u.post = u.pos


## Los que están en forma para salir: con el `heal_pct` de su vida o más, o sin nadie que los cure donde están.
static func _fit(ai: RivalAI, men: Array[Unit]) -> Array[Unit]:
	return men.filter(func(u: Unit) -> bool: return u.hp * 100 >= u.max_hp * ai._p("heal_pct") or not _healer_near(ai, u))


## ¿Tiene donde está, o en `at`, quien cure a `u`: un curandero a mano o un prelado (`cure` y `heal` de `data/units.json`)?
static func _healer_near(ai: RivalAI, u: Unit, at: Vector2i = NONE) -> bool:
	if at == NONE:
		at = u.pos
	return ai._state.units.values().any(func(h: Unit) -> bool:
		if h.owner != ai.who or h.dead:
			return false
		var rule: Dictionary = ai._data.units.get(h.kind, {}).get("heal", {})
		return RivalAI._cheb(h.pos, at) <= int(rule["radius"]) if not rule.is_empty() \
			else RivalAI._cheb(h.pos, at) <= RivalAIApoyo.REACH and Healing.refusal(ai._state, ai._data, h, u) == "")


# --- Lo que ve y lo que recuerda ---

## Enemigos a la vista, por id.
static func visible_foes(ai: RivalAI) -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = ai._state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = ai._state.units[id]
		if not t.dead and not ai._state.allied(t.owner, ai.who) and (ai._vision == null or ai._vision.is_visible(t.pos)):
			out.append(t)
	return out


## Apunta dónde vio por última vez a cada unidad de otro jugador (`seen`: id -> [tipo, turno, x, y]). La olvida a los `memory_turns`
## turnos o si ve esa casilla y ya no está.
static func _remember(ai: RivalAI) -> void:
	if ai._vision == null:
		return
	var seen: Dictionary = ai._mem().get("seen", {})
	for id: String in seen.keys():
		var s: Array = seen[id]
		if ai._state.turn - int(s[1]) > ai._p("memory_turns") or ai._vision.is_visible(Vector2i(s[2], s[3])):
			seen.erase(id)
	for t in visible_foes(ai):
		seen[str(t.id)] = [t.kind, ai._state.turn, t.pos.x, t.pos.y]
	if seen.is_empty():
		ai._mem().erase("seen")
	else:
		ai._mem()["seen"] = seen


## Tropas enemigas que recuerda, como unidades de mentira con la vida y el ataque de los datos.
static func _remembered_army(ai: RivalAI) -> Array[Unit]:
	var out: Array[Unit] = []
	var seen: Dictionary = ai._mem().get("seen", {})
	for id: String in seen:
		var kind: String = seen[id][0]
		if ai._data.is_military(kind):
			out.append(Unit.create(-1, kind, Vector2i(seen[id][2], seen[id][3]), ai._data))
	return out


## Tropas enemigas a la vista a `defend_radius` casillas o menos de un edificio suyo.
static func _home_foes(ai: RivalAI) -> Array[Unit]:
	var own: Array[Building] = ai._own_buildings()
	return visible_foes(ai).filter(func(t: Unit) -> bool:
		return t.attack > 0 and ai._data.is_military(t.kind) and own.any(func(b: Building) -> bool: return RivalAI._dist_to(b, t.pos) <= ai._p("defend_radius")))


## ¿Le gana con claridad lo que ha visto del enemigo a todo lo que tiene?
static func outmatched(ai: RivalAI) -> bool:
	if not ai._mem().has("seen"):
		return false
	return ratio(ai, ai._soldiers(), _remembered_army(ai)) < ai._p("outmatched_pct")


## Última casilla en la que vio a alguien de otro jugador; si puede ser, a un aldeano. NONE si no recuerda a nadie.
static func _last_sighting(ai: RivalAI, workers_only: bool = false) -> Vector2i:
	var best: Vector2i = NONE
	var best_key: int = -1
	var seen: Dictionary = ai._mem().get("seen", {})
	for id: String in seen:
		var worker: bool = ai._data.can_work(seen[id][0])
		if workers_only and not worker:
			continue
		var key: int = int(seen[id][1]) * 2 + (1 if worker else 0)
		if key > best_key:
			best_key = key
			best = Vector2i(seen[id][2], seen[id][3])
	return best


# --- Fuerzas ---

## Quién ganaría, en tanto por ciento: 100 = igualados, 200 = `men` valen el doble. Compara vida por daño de los dos lados, con las
## ventajas entre tropas, el alcance y las torres enemigas (`towers`).
static func ratio(ai: RivalAI, men: Array[Unit], foes: Array[Unit], towers: Array[Building] = []) -> int:
	var them: Array[Unit] = foes.filter(func(u: Unit) -> bool: return u.attack > 0 and ai._data.is_military(u.kind))
	if them.is_empty() and towers.is_empty():
		return ALONE
	if men.is_empty():
		return 0
	var hurt: int = _punch(ai, them, men)
	var life: int = 0
	for u in them:
		life += u.hp
	for b in towers:
		var one: int = 0
		for u in men:
			one += ai._data.defense_damage(b.kind, u.kind)
		hurt += one * 100 / men.size() # una torre tira una flecha
		life += b.max_hp / 8
	var ours: int = _punch(ai, men, them) if not them.is_empty() else Squads.men(men) * 500
	var hp: int = 0
	for u in men:
		hp += u.hp
	return mini(ours * hp / maxi(hurt * life / 100, 1), ALONE)


## Daño por turno (en centésimas) de `men` repartido entre `foes`. Quien tira de lejos pega antes: cuenta más por casilla de alcance.
static func _punch(ai: RivalAI, men: Array[Unit], foes: Array[Unit]) -> int:
	var kinds: Dictionary = {} # tipo -> [cuántos, una de ellas]
	for f in foes:
		if kinds.has(f.kind):
			kinds[f.kind][0] += 1
		else:
			kinds[f.kind] = [1, f]
	var total: int = 0
	var known: Dictionary = {}
	for u in men:
		var key: String = "%s:%d" % [u.kind, u.attack]
		if not known.has(key):
			var sum: int = 0
			for k: String in kinds:
				var f: Unit = kinds[k][1]
				if ai._data.can_target(u, f):
					sum += ai._data.damage_vs(u.kind, u.attack, k) * int(ai._data.units[u.kind].get("shots", 1)) * int(kinds[k][0])
			known[key] = sum * (92 + 8 * ai._data.unit_range(u)) / maxi(foes.size(), 1)
		total += int(known[key]) * u.figures()
	return total


static func _near(men: Array[Unit], p: Vector2i, radius: int) -> Array[Unit]:
	return men.filter(func(u: Unit) -> bool: return RivalAI._cheb(u.pos, p) <= radius)


## Torres enemigas que recuerda en pie a `radius` o menos de `p`.
static func _towers_near(ai: RivalAI, p: Vector2i, radius: int) -> Array[Building]:
	return CombatForecast._known_towers(ai._state, ai._data, ai._vision, ai.who).filter(func(b: Building) -> bool:
		return RivalAI._dist_to(b, p) <= radius)


## El del grupo que está más en medio (menos distancia a los demás): el grupo está «donde él».
static func _center(men: Array[Unit]) -> Vector2i:
	var sum := Vector2i.ZERO
	for u in men:
		sum += u.pos
	var mean: Vector2i = sum / men.size()
	var best: Unit = men[0]
	for u in men:
		if RivalAI._cheb(u.pos, mean) < RivalAI._cheb(best.pos, mean):
			best = u
	return best.pos


## El grueso de vanguardia de la oleada: los que están con el más adelantado hacia el enemigo. Los refuerzos que vienen detrás no
## cuentan para saber si gana.
static func _front(ai: RivalAI, members: Array[Unit]) -> Array[Unit]:
	var enemy: Vector2i = ai._enemy_start()
	if enemy == NONE or ai._p("focus") <= 0:
		return members
	var first: Unit = members[0]
	for u in members:
		if RivalAI._cheb(u.pos, enemy) < RivalAI._cheb(first.pos, enemy):
			first = u
	return _near(members, first.pos, LOCAL)


static func _ids(men: Array[Unit]) -> Array[int]:
	var out: Array[int] = []
	for u in men:
		out.append(u.id)
	return out


# --- Reparto de golpes ---

## Manda a `men` contra `foes`. Con `focus`, primero tumba este turno a los que pueda, con los golpes justos y empezando por el que más daño
## hace para la vida que le queda; los que sobran van cada uno al que mejor castiga.
static func engage(ai: RivalAI, men: Array[Unit], foes: Array[Unit]) -> void:
	if ai._p("tactics") > 0:
		RivalAITactica.fight(ai, men, foes)
	else:
		spread(ai, men, foes)


## El reparto de `engage`.
static func spread(ai: RivalAI, men: Array[Unit], foes: Array[Unit]) -> void:
	var free: Array[Unit] = men.duplicate()
	var left: Array[Unit] = foes.duplicate()
	if ai._p("focus") > 0:
		for u in men:
			if ai._data.units[u.kind].get("shoots_moving", false) and _shoot_and_run(ai, u, foes):
				free.erase(u)
		var order: Array[Unit] = foes.duplicate()
		order.sort_custom(func(a: Unit, b: Unit) -> bool:
			var va: int = (a.attack + 1) * a.figures() * 1000 / maxi(a.hp, 1)
			var vb: int = (b.attack + 1) * b.figures() * 1000 / maxi(b.hp, 1)
			return va > vb if va != vb else a.id < b.id)
		for t in order:
			var able: Array = [] # [daño, unidad]
			var sum: int = 0
			for u in free:
				if ai._data.can_target(u, t) and RivalAI._cheb(u.pos, t.pos) <= u.move_per_turn + ai._data.unit_range(u):
					var hit: int = UnitTraits.damage(ai._state, ai._data, u, t)
					able.append([hit, u])
					sum += hit
			if sum < t.hp:
				continue
			able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1].id < b[1].id)
			var hp: int = t.hp
			var picked: Array[Unit] = []
			for a: Array in able:
				if hp <= 0:
					break
				hp -= int(a[0])
				picked.append(a[1])
				free.erase(a[1])
			ai._s.order_attack(_ids(picked), t.id, ai.who)
			left.erase(t)
	for u in free:
		var best: Unit = best_target(ai, u, left)
		if best == null:
			best = best_target(ai, u, foes)
		if best != null:
			ai._s.order_attack([u.id] as Array[int], best.id, ai.who)


## Reparte los golpes que sobran: cada tropa manda los suyos a quien más figuras le tumban para lo que esas figuras pegan; empate: el
## que más daño recibe, luego id menor. Los que no llegan a tumbar a nadie se reparten solos.
static func share_spare(ai: RivalAI) -> void:
	if ai._p("focus") <= 0 or not ai._soldiers().any(func(u: Unit) -> bool: return not u.is_idle() and u.order.type == Order.TYPE_ATTACK and u.order.target_unit_id >= 0):
		return
	var plan: Dictionary = TurnResolver.preview_side(ai._state, ai._data, ai.who)["spare"]
	for id: int in plan:
		var best: int = -1
		var best_worth: Array = [0, 0]
		for to: int in plan[id].get("targets", {}):
			var t: Unit = ai._state.units.get(to)
			if t == null:
				continue
			var damage: int = plan[id]["targets"][to]
			var worth: Array = [(t.figures() - t.figures(maxi(t.hp - damage, 0))) * (t.attack + 1), damage]
			if worth[0] > 0 and worth > best_worth:
				best = to
				best_worth = worth
		if best >= 0:
			ai._s.order_spare(id, best, ai.who)


## De los enemigos que `u` puede golpear (a un caza solo lo alcanza el que tira de lejos o tiene bonus contra el aire), el que más daño
## recibe por golpe entre los que no están a más de 3 casillas de más que el más cercano; empate: el más cercano, luego id
## menor. null si ninguno.
static func best_target(ai: RivalAI, u: Unit, foes: Array[Unit]) -> Unit:
	var nearest: int = ALONE
	for t in foes:
		if ai._data.can_target(u, t):
			nearest = mini(nearest, RivalAI._cheb(u.pos, t.pos))
	var best: Unit = null
	var best_dmg: int = -1
	var best_d: int = 0
	for t in foes:
		var d: int = RivalAI._cheb(u.pos, t.pos)
		if d > nearest + 3 or not ai._data.can_target(u, t):
			continue
		var dmg: int = ai._data.damage_vs(u.kind, u.attack, t.kind)
		if best == null or dmg > best_dmg or (dmg == best_dmg and (d < best_d or (d == best_d and t.id < best.id))):
			best = t
			best_dmg = dmg
			best_d = d
	return best


## Quien dispara andando (mangudai) se aparta de los que pegan cuerpo a cuerpo si acaba fuera de su alcance: dispara y no recibe.
static func _shoot_and_run(ai: RivalAI, u: Unit, foes: Array[Unit]) -> bool:
	var close: int = ALONE
	for t in foes:
		if ai._data.is_military(t.kind) and ai._data.unit_range(t) > 1:
			return false
		close = mini(close, RivalAI._cheb(u.pos, t.pos))
	if close > ai._data.unit_range(u) or close == ALONE:
		return false
	var best: Vector2i = NONE
	var best_gap: int = 0
	for d in Pathfinder.NEIGHBORS:
		var c: Vector2i = u.pos + d * (u.move_per_turn - 1)
		if not ai._state.map.in_bounds(c) or not ai._state.map.is_walkable(c):
			continue
		var gap: int = ALONE
		for t in foes:
			gap = mini(gap, RivalAI._cheb(c, t.pos) - t.move_per_turn)
		if gap > best_gap and gap > 1:
			best = c
			best_gap = gap
	if best == NONE:
		return false
	ai._s.order_move([u.id] as Array[int], best, ai.who)
	return true


# --- Defensa ---

## Enemigos que amenazan lo suyo. Un explorador no es una amenaza para quien sabe calcular.
static func _threats(ai: RivalAI) -> Array[Unit]:
	var out: Array[Unit] = ai._threats()
	if ai._p("focus") > 0:
		out = out.filter(func(t: Unit) -> bool: return t.attack > 0)
	return out


## Retraso al reaccionar (dificultad): la amenaza debe llevar `react_delay` turnos a la vista antes de defender.
static func _reacts(ai: RivalAI, threats: Array[Unit]) -> bool:
	var mem: Dictionary = ai._mem()
	if threats.is_empty():
		mem.erase("threat_since")
	elif not mem.has("threat_since"):
		mem["threat_since"] = ai._state.turn
	return threats.is_empty() or ai._state.turn - int(mem["threat_since"]) >= ai._p("react_delay")


## Los de casa: contra lo que amenaza su base; si no hay nada, la de un aliado; si no, tesoros y campamentos; y si no, a la reunión.
static func _defend(ai: RivalAI, home: Array[Unit], threats: Array[Unit]) -> void:
	if home.is_empty():
		return
	if not threats.is_empty():
		# En clara desventaja espera junto a las suyas a los refuerzos, salvo que ya estén encima.
		var weak: bool = ratio(ai, home, threats) < ai._p("hold_pct")
		var fighters: Array[Unit] = home
		if weak:
			var rally: Vector2i = ai._tc.origin + ai._tc.size / 2
			var close: Array[Unit] = threats.filter(func(t: Unit) -> bool: return RivalAI._dist_to(ai._tc, t.pos) <= 6)
			if close.is_empty():
				_gather(ai, home, rally)
				return
			threats = close
		engage(ai, fighters, threats)
		return
	var free: Array[Unit] = home.filter(func(u: Unit) -> bool: return RivalAI._idle(u) or u.order.type != Order.TYPE_ATTACK or u.order.target_unit_id < 0)
	var fit: Array[Unit] = _fit(ai, free)
	if free.is_empty() or (not fit.is_empty() and (_help_ally(ai, fit) or _loot(ai, fit))):
		return
	_gather(ai, free, ai._rally_pos())


static func _gather(ai: RivalAI, men: Array[Unit], at: Vector2i) -> void:
	for u in men:
		var going: bool = not RivalAI._idle(u) and RivalAI._cheb(u.order.target_pos, at) <= 4
		if RivalAI._cheb(u.pos, at) > 4 and not going:
			ai._s.order_move([u.id] as Array[int], at, ai.who)


## Acude si ve enemigos junto a los edificios de un aliado y puede con ellos.
static func _help_ally(ai: RivalAI, men: Array[Unit]) -> bool:
	if ai._p("help_allies") <= 0 or ai._state.teams.is_empty():
		return false
	var foes: Array[Unit] = []
	for t in visible_foes(ai):
		if t.attack <= 0:
			continue
		for b: Building in ai._state.buildings.values():
			if b.owner != ai.who and ai._state.allied(b.owner, ai.who) and not b.is_ruined() and RivalAI._dist_to(b, t.pos) <= ai._p("defend_radius"):
				foes.append(t)
				break
	if foes.is_empty() or ratio(ai, men, foes) < ai._p("attack_pct") * 3 / 4:
		return false
	var near: Array[Unit] = foes.filter(func(t: Unit) -> bool: return RivalAI._cheb(t.pos, _center(men)) <= LOCAL)
	if near.is_empty():
		_march(ai, men, foes[0].pos)
	else:
		engage(ai, men, near)
	return true


## Un tesoro lo recoge el más rápido. Solo los que ha descubierto.
static func _loot(ai: RivalAI, men: Array[Unit]) -> bool:
	if ai._p("loot_distance") <= 0:
		return false
	var best: Vector2i = NONE
	var best_d: int = ai._p("loot_distance") + 1
	for t: Dictionary in ai._state.treasures:
		var cell: Vector2i = t["pos"]
		var d: int = RivalAI._dist_to(ai._tc, cell)
		if d >= best_d or Treasures.taken_by(t, ai.who) or (ai._vision != null and not ai._vision.is_explored(cell)) \
				or not _towers_near(ai, cell, 7).is_empty() or EnemyBase.of(ai._state, ai._data, ai.who).has(cell):
			continue
		best = cell
		best_d = d
	if best == NONE:
		return false
	var runner: Unit = men[0]
	for u in men:
		if RivalAI._cheb(u.pos, best) * runner.move_per_turn < RivalAI._cheb(runner.pos, best) * u.move_per_turn:
			runner = u
	ai._s.order_move([runner.id] as Array[int], best, ai.who)
	var rest: Array[Unit] = men.duplicate()
	rest.erase(runner)
	_gather(ai, rest, ai._rally_pos())
	return true


## El grupo va hacia `at`; no repite la orden a quien ya va. Si una muralla enemiga que ha visto le cierra el paso, la derriba. A quien se
## encuentre por el camino lo ataca al turno siguiente (`engage`).
static func _march(ai: RivalAI, men: Array[Unit], at: Vector2i) -> void:
	if men.is_empty():
		return
	var wall: Building = _wall_in_way(ai, men[0], at)
	if wall != null:
		ai._s.order_attack_building(_ids(men.filter(func(u: Unit) -> bool: return RivalAI._idle(u) or u.order.target_building_id != wall.id)), wall.id, ai.who)
		return
	var late: bool = men.any(func(u: Unit) -> bool:
		return RivalAI._idle(u) or u.order.type != Order.TYPE_MOVE or RivalAI._cheb(u.order.target_pos, at) > 4)
	var ranked: bool = ai._p("focus") > 0 and men.size() > 1 and _march_in_ranks(ai, men, at)
	if late and not ranked:
		ai._s.order_move(_ids(men), at, ai.who)
	if ai._p("tactics") > 0:
		RivalAITactica.look_ahead(ai, men, at)


## Marcha en formación, turno a turno: la primera fila va a donde llega la tropa más lenta y mira hacia `at`. false si ya está tan cerca que
## llega este turno, o no hay camino.
static func _march_in_ranks(ai: RivalAI, men: Array[Unit], at: Vector2i) -> bool:
	var slow: int = men[0].move_per_turn
	var first: Unit = men[0]
	for u in men:
		if u.flying:
			return false
		slow = mini(slow, u.move_per_turn)
		if RivalAI._cheb(u.pos, at) < RivalAI._cheb(first.pos, at):
			first = u
	var path: Array[Vector2i] = TurnResolver._route(ai._state.map, first.pos, at, false, ai.who)
	if path.size() <= slow:
		return false
	var stop: Vector2i = path[slow - 1]
	ai._s.order_move(_ids(men), stop, ai.who, Ranks.toward(path[mini(slow + 3, path.size() - 1)] - first.pos))
	return true


## El tramo de muralla que no deja llegar a `u` hasta `at`, si lo conoce. null si hay camino.
static func _wall_in_way(ai: RivalAI, u: Unit, at: Vector2i) -> Building:
	if u.flying or u.pos == at or not Defensas.has_enemy_barrier(ai._state, ai.who) \
			or not TurnResolver._route(ai._state.map, u.pos, at, false, ai.who).is_empty():
		return null
	var wall: Building = Defensas.blocking_barrier(ai._state, u, at)
	return wall if wall != null and (ai._vision == null or ai._vision.seen_buildings.has(wall.id)) else null


# --- Oleadas ---

## Lanza, dirige o retira la oleada. Devuelve los soldados que se quedan en casa.
static func _wave(ai: RivalAI, soldiers: Array[Unit], threats: Array[Unit]) -> Array[Unit]:
	var mem: Dictionary = ai._mem()
	if not mem.get("wave_active", false):
		var guards: Array[Unit] = _guards(ai, soldiers, threats)
		var ready: Array[Unit] = _fit(ai, soldiers).filter(func(u: Unit) -> bool: return not guards.has(u))
		if not _can_launch(ai, ready, threats):
			return soldiers
		mem["wave_active"] = true
		mem["wave_ids"] = _ids(ready)
		mem["wave_start"] = Squads.men(ready)
		mem["wave_number"] = int(mem.get("wave_number", 0))
	var members: Array[Unit] = soldiers.filter(func(u: Unit) -> bool: return mem["wave_ids"].has(u.id))
	var home: Array[Unit] = soldiers.filter(func(u: Unit) -> bool: return not mem["wave_ids"].has(u.id) and not mem.get("raid_ids", []).has(u.id))
	var raiders: Array[Unit] = soldiers.filter(func(u: Unit) -> bool: return mem.get("raid_ids", []).has(u.id))
	for u in _hurt(ai, members):
		members.erase(u)
		home.append(u)
		mem["wave_start"] = int(mem["wave_start"]) - u.figures()
	# Refuerzos: cuando los que esperan son tantos como la primera oleada y al menos un tercio de la que está fuera, salen a unirse a ella.
	var fit: Array[Unit] = _fit(ai, home)
	if Squads.men(fit) >= maxi(ai._p("wave_size"), Squads.men(members) / 3) and threats.is_empty():
		members.append_array(fit)
		home = home.filter(func(u: Unit) -> bool: return not fit.has(u))
		mem["wave_start"] = Squads.men(members)
	mem["wave_ids"] = _ids(members)
	if members.is_empty() or _should_retreat(ai, members):
		_end_wave(ai, members)
		return home + raiders
	if _should_recall(ai, members, home, threats):
		return members + home + raiders # la defensa los usa y luego siguen
	_advance(ai, members)
	return home + raiders


## Los que se quedan a echar a los enemigos que hay en casa cuando sale una oleada: los más cercanos a ellos, hasta ganarles con claridad
## (`attack_pct`). Ninguno sin enemigos.
static func _guards(ai: RivalAI, soldiers: Array[Unit], threats: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	if threats.is_empty():
		return out
	var near: Array[Unit] = soldiers.duplicate()
	near.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da: int = RivalAI._cheb(a.pos, threats[0].pos)
		var db: int = RivalAI._cheb(b.pos, threats[0].pos)
		return da < db if da != db else a.id < b.id)
	for u in near:
		if not out.is_empty() and ratio(ai, out, threats) >= ai._p("attack_pct"):
			break
		out.append(u)
	return out


## Los malheridos (menos del `hurt_pct` de su vida) a los que nadie alcanza este turno: vuelven a casa si allí hay quien los cure.
static func _hurt(ai: RivalAI, members: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = members.filter(func(u: Unit) -> bool: return u.hp * 100 < u.max_hp * ai._p("hurt_pct"))
	if not out.is_empty():
		var home: Vector2i = ai._rally_pos()
		out = out.filter(func(u: Unit) -> bool: return _healer_near(ai, u, home))
	if out.is_empty():
		return out
	var foes: Array[Unit] = visible_foes(ai)
	out = out.filter(func(u: Unit) -> bool: return not foes.any(func(t: Unit) -> bool:
		return t.attack > 0 and RivalAI._cheb(t.pos, u.pos) <= t.move_per_turn + ai._data.unit_range(t)))
	if not out.is_empty():
		ai._s.order_move(_ids(out), ai._rally_pos(), ai.who)
	return out


## Sale con `wave_size` tropas, más las de cada oleada anterior y las de cada edad (y al menos `wave_pct` por cada 100 aldeanos), si cree que gana a lo que ha visto
## (`attack_pct`); tras `wave_patience` turnos sin salir se conforma con menos. Con enemigos en casa no sale, salvo que le sobre fuerza (`finish_pct`).
static func _can_launch(ai: RivalAI, soldiers: Array[Unit], threats: Array[Unit]) -> bool:
	var mem: Dictionary = ai._mem()
	var need: int = mini(ai._p("max_soldiers"), ai._p("wave_size") + ai._p("wave_growth") * int(mem.get("wave_number", 0)) \
		+ ai._p("wave_per_age") * (ai._age() - 1))
	need = maxi(need, RivalAITrabajo.count(ai) * ai._p("wave_pct") / 100)
	if ai._p("focus") > 0:
		# Pedir más tropas de las que va a tener es no salir nunca; y si le saca mucha ventaja al enemigo, no le deja rehacerse.
		need = mini(need, maxi(ai._army_goal() * ai._p("wave_goal_pct") / 100, ai._p("wave_size")))
		var foes: Array[Unit] = _remembered_army(ai)
		if not foes.is_empty() and ratio(ai, soldiers, foes) >= ai._p("finish_pct"):
			need = mini(need, ai._p("wave_size") * 2)
	if ai._state.turn < ai._paced("first_attack_turn") or Squads.men(soldiers) < mini(need, ai._p("wave_max")) \
			or (not threats.is_empty() and (ai._p("focus") <= 0 or ratio(ai, soldiers, threats) < ai._p("finish_pct"))):
		return false
	var late: bool = ai._state.turn - int(mem.get("wave_end", 0)) >= ai._paced("wave_patience")
	return ratio(ai, soldiers, _remembered_army(ai)) >= (ai._p("retreat_pct") * 5 / 4 if late else ai._p("attack_pct"))


## Se retira si ha perdido a más de la mitad, salvo que esté ganando, o si lo que tiene delante le supera claramente.
static func _should_retreat(ai: RivalAI, members: Array[Unit]) -> bool:
	var r: int = _odds(ai, members)
	if Squads.men(members) * 2 < int(ai._mem()["wave_start"]):
		return ai._p("focus") <= 0 or r < 150 or r == ALONE
	return r < ai._p("retreat_pct") and not _regroup(ai, members)


## Cómo le va a la vanguardia contra lo que tiene delante (`ratio`).
static func _odds(ai: RivalAI, members: Array[Unit]) -> int:
	var front: Array[Unit] = _front(ai, members)
	var at: Vector2i = _center(front)
	var foes: Array[Unit] = visible_foes(ai).filter(func(t: Unit) -> bool: return RivalAI._cheb(t.pos, at) <= LOCAL)
	return ratio(ai, front, foes, _towers_near(ai, at, 7))


## ¿Ganaría si esperase a los que vienen detrás? Entonces la vanguardia retrocede hasta ellos en vez de volverse a casa.
static func _regroup(ai: RivalAI, members: Array[Unit]) -> bool:
	var front: Array[Unit] = _front(ai, members)
	var at: Vector2i = _center(front)
	var foes: Array[Unit] = visible_foes(ai).filter(func(t: Unit) -> bool: return RivalAI._cheb(t.pos, at) <= LOCAL)
	return front.size() * 3 < members.size() * 2 and ratio(ai, members, foes, _towers_near(ai, at, 7)) >= ai._p("attack_pct")


## Vuelve a defender si el centro urbano peligra o, con `focus`, si los de casa no pueden solos y la oleada está más cerca de casa que del objetivo.
static func _should_recall(ai: RivalAI, members: Array[Unit], home: Array[Unit], threats: Array[Unit]) -> bool:
	if ai._tc.hp * 100 < ai._tc.max_hp * ai._p("recall_hp_pct") and not threats.is_empty():
		return true
	if ai._p("focus") <= 0 or threats.is_empty() or ratio(ai, home, threats) >= 100:
		return false
	var at: Vector2i = _center(members)
	var enemy: Vector2i = ai._enemy_start()
	return enemy == NONE or RivalAI._dist_to(ai._tc, at) < RivalAI._cheb(at, enemy)


static func _end_wave(ai: RivalAI, members: Array[Unit]) -> void:
	if not members.is_empty():
		ai._s.order_move(_ids(members), ai._rally_pos(), ai.who)
	var mem: Dictionary = ai._mem()
	mem["wave_active"] = false
	mem["wave_ids"] = []
	mem["wave_start"] = 0
	mem["wave_number"] = int(mem.get("wave_number", 0)) + 1
	mem["wave_end"] = ai._state.turn


## La oleada: primero las unidades que tiene cerca, luego el objetivo. De lejos avanza junta; ya encima, cada uno ataca.
static func _advance(ai: RivalAI, members: Array[Unit]) -> void:
	if _odds(ai, members) < ai._p("retreat_pct"): # `_regroup`: la vanguardia va al encuentro de los refuerzos
		var front: Array[Unit] = _front(ai, members)
		var back: Array[Unit] = members.filter(func(u: Unit) -> bool: return not front.has(u))
		ai._s.order_move(_ids(front), _center(back), ai.who)
		_march(ai, back, _center(front))
		return
	var at: Vector2i = _center(_front(ai, members))
	var foes: Array[Unit] = visible_foes(ai).filter(func(t: Unit) -> bool:
		return RivalAI._cheb(t.pos, at) <= ai._p("engage_radius") + 2 and (ai._data.is_military(t.kind) or RivalAI._cheb(t.pos, at) <= 3))
	var target: Dictionary = _objective(ai, at)
	if foes.is_empty() and _wait_for_all(ai, members, at, target):
		return
	if ai._p("focus") > 0 and not target.get("center", false) and _last_sighting(ai, true) != NONE:
		target = {} # sin centro urbano a la vista, lo que le queda al enemigo son sus aldeanos: a por ellos (`_search`)
	var free: Array[Unit] = members.duplicate()
	if not foes.is_empty():
		var fighters: Array[Unit] = members.filter(func(u: Unit) -> bool: return foes.any(func(t: Unit) -> bool:
			return RivalAI._cheb(u.pos, t.pos) <= ai._p("engage_radius")))
		if not target.is_empty(): # el asedio sigue con los edificios que tiene a tiro
			fighters = fighters.filter(func(u: Unit) -> bool: return ai._data.building_bonus(u.kind) <= 1.0 \
				or RivalAI._cheb(u.pos, target["origin"]) > ai._data.unit_range(u) + u.move_per_turn)
		engage(ai, fighters, foes)
		for u in fighters:
			free.erase(u)
	if free.is_empty():
		return
	if target.is_empty():
		_search(ai, members, free)
		return
	var far: Array[Unit] = free.filter(func(u: Unit) -> bool: return RivalAI._cheb(u.pos, target["origin"]) > ai._p("siege_distance"))
	if ai._p("focus") > 0:
		_march(ai, far, target["origin"])
		for u in far:
			free.erase(u)
	for u in free:
		var o: Order = u.order
		if RivalAI._idle(u) or o.type != Order.TYPE_ATTACK or o.target_unit_id >= 0 or o.target_building_id != int(target["id"]):
			ai._s.order_attack_building([u.id] as Array[int], int(target["id"]), ai.who)


## Una oleada estirada llega de tres en tres y cae de tres en tres: mientras no estén juntos `together_pct` de cada 100, la vanguardia
## espera a los demás. No si ya está encima del objetivo.
static func _wait_for_all(ai: RivalAI, members: Array[Unit], at: Vector2i, target: Dictionary) -> bool:
	if ai._p("focus") <= 0 or (not target.is_empty() and RivalAI._cheb(at, target["origin"]) <= ai._p("siege_distance")):
		return false
	var together: Array[Unit] = _near(members, at, LOCAL)
	if together.size() * 100 >= members.size() * ai._p("together_pct"):
		return false
	var late: Array[Unit] = members.filter(func(u: Unit) -> bool: return not together.has(u))
	_march(ai, late, at)
	_gather(ai, together, at)
	return true


## Edificio enemigo que ha visto y le conviene más: cerca, con el centro urbano por delante de los demás (decide la partida) y mejor sin torres alrededor. Las murallas solo si no conoce otra cosa. {} si no conoce ninguno.
static func _objective(ai: RivalAI, at: Vector2i) -> Dictionary:
	var best: Dictionary = {}
	var best_key: int = 0
	if ai._vision == null:
		return best
	var ids: Array = ai._vision.seen_buildings.keys()
	ids.sort()
	var smart: bool = ai._p("focus") > 0
	for id: int in ids:
		var s: Dictionary = ai._vision.seen_buildings[id]
		var kind: String = String(s["kind"])
		var center: bool = kind == "town_center"
		if ai._state.allied(String(s["owner"]), ai.who) or s["owner"] == Unit.OWNER_NEUTRAL:
			continue
		if s.get("ruined", false):
			continue
		var key: int = RivalAI._cheb(at, s["origin"])
		if ai._data.is_barrier(kind):
			key += 10000
		elif smart:
			var armed: bool = ai._data.is_military_building(kind) or ai._data.is_defensive(kind)
			key += 0 if center else (25 if armed else ECONOMY)
			key += _towers_near(ai, s["origin"], 8).size() * 6
		if best.is_empty() or key < best_key:
			best = {"id": id, "origin": s["origin"], "size": s["size"], "center": center}
			best_key = key
	if best_key >= ECONOMY and smart and ai._enemy_start() != NONE and not ai._vision.is_explored(ai._enemy_start()):
		return {} # aún no ha visto la base: no se entretiene por el camino
	return best


## Sin nada conocido que atacar: va a donde vio a alguien por última vez; si no, a la zona de inicio del contrario; y si allí no
## hay nada, a lo más cercano a ella que le quede sin explorar. Vuelve cuando no queda nada que buscar.
static func _search(ai: RivalAI, members: Array[Unit], free: Array[Unit]) -> void:
	var goal: Vector2i = _last_sighting(ai, true)
	if goal == NONE:
		goal = _last_sighting(ai)
	if goal == NONE:
		goal = _zone_target(ai)
		if ai._vision != null and ai._vision.is_explored(ai._enemy_start()) and ai._p("focus") > 0:
			goal = _unexplored_near(ai, ai._enemy_start())
	if goal == NONE:
		_end_wave(ai, members)
		return
	if _near(members, goal, 3).size() * 2 >= members.size():
		_end_wave(ai, members)
		return
	_march(ai, free, goal)


## Casilla a la que marcha una oleada que aún no ha visto la base: junto a la zona del otro lado, lo bastante cerca para descubrirla.
static func _zone_target(ai: RivalAI) -> Vector2i:
	var enemy: Vector2i = ai._enemy_start()
	if ai._known_enemy() == NONE and enemy != NONE:
		return enemy
	return (enemy if enemy != NONE else ai._tc.origin) - ai._toward_enemy(3)


static func _unexplored_near(ai: RivalAI, p: Vector2i) -> Vector2i:
	var field: PackedInt32Array = Pathfinder.distance_field(ai._state.map, ai._tc.adjacent_cells()[0], ai.who)
	var best: Vector2i = NONE
	var best_d: int = ALONE
	for i in field.size():
		if field[i] < 0 or ai._vision.explored[i] == 1:
			continue
		var c := Vector2i(i % ai._state.map.width, i / ai._state.map.width)
		if c.distance_squared_to(p) < best_d:
			best = c
			best_d = c.distance_squared_to(p)
	return best


# --- Incursiones ---

## Con `raid_size` jinetes en casa y sin amenazas, salen a por aldeanos enemigos; huyen si les superan. Devuelve los de casa sin ellos.
static func _raid(ai: RivalAI, home: Array[Unit], threats: Array[Unit]) -> Array[Unit]:
	var size: int = ai._p("raid_size")
	var mem: Dictionary = ai._mem()
	if size <= 0:
		return home
	var men: Array[Unit] = home.filter(func(u: Unit) -> bool: return mem.get("raid_ids", []).has(u.id))
	var goal: Vector2i = _last_sighting(ai, true)
	if men.is_empty() and threats.is_empty() and goal != NONE and ai._state.turn >= ai._paced("first_attack_turn"):
		men = home.filter(func(u: Unit) -> bool: return ai._data.unit_class(u.kind) == "cavalry" and u.kind != "khan")
		var riders: Array[Unit] = []
		for u in men if Squads.men(men) >= size else ([] as Array[Unit]):
			if Squads.men(riders) < size * 2:
				riders.append(u)
		men = riders
	if men.is_empty() or not threats.is_empty():
		mem.erase("raid_ids")
		return home
	var at: Vector2i = _center(men)
	var foes: Array[Unit] = visible_foes(ai).filter(func(t: Unit) -> bool: return RivalAI._cheb(t.pos, at) <= LOCAL)
	var prey: Array[Unit] = foes.filter(func(t: Unit) -> bool: return ai._data.can_work(t.kind))
	if goal == NONE or ratio(ai, men, foes, _towers_near(ai, at, 8)) < 120:
		mem.erase("raid_ids")
		ai._s.order_move(_ids(men), ai._rally_pos(), ai.who)
		return home.filter(func(u: Unit) -> bool: return not men.has(u))
	mem["raid_ids"] = _ids(men)
	if not prey.is_empty():
		engage(ai, men, prey)
	elif not foes.is_empty():
		engage(ai, men, foes)
	else:
		_march(ai, men, goal)
	return home.filter(func(u: Unit) -> bool: return not men.has(u))


# --- Aldeanos a salvo ---

## Mete a los aldeanos en el centro urbano si la mitad está huyendo de un enemigo que supera a los suyos, y los saca cuando ya no hay
## nadie cerca o a los `shelter_turns` turnos: dentro no trabajan.
static func shelter(ai: RivalAI) -> void:
	if ai._p("shelter_turns") <= 0:
		return
	var mem: Dictionary = ai._mem()
	var threats: Array[Unit] = _threats(ai)
	if ai._state.sheltering.has(ai.who):
		if threats.is_empty() or ai._state.turn - int(mem.get("shelter_since", 0)) >= ai._p("shelter_turns"):
			ai._s.set_shelter(0, ai.who)
		return
	if Squads.men(threats) < 3 or ai._state.turn - int(mem.get("shelter_since", -100)) < ai._p("shelter_turns") * 3:
		return
	var running: int = ai._villagers().filter(Flee.running).size()
	if running * 2 >= ai._villagers().size() and ratio(ai, ai._soldiers(), threats) < 70:
		mem["shelter_since"] = ai._state.turn
		ai._s.set_shelter(1, ai.who)
