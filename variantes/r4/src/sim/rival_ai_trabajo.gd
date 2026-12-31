class_name RivalAITrabajo
extends RefCounted
## Aldeanos de la IA del rival: usa el mismo reparto que el jugador (`WorkSplit`): dice cuántos quiere en cada recurso y en cada obra, y
## van solos al mejor sitio, huyen y vuelven. Es una parte de `RivalAI` (mismas reglas). Con `plan_ahead`, los números salen de lo que
## piensa gastar en los `plan_turns` siguientes; sin él (fácil), del reparto fijo de `data/ai.json`.


## Grupos de aldeanos, también los que están a salvo dentro de un edificio.
static func groups(ai: RivalAI) -> int:
	return ai._villagers().size() + Refuge.count_inside(ai._state, ai.who)


## Aldeanos, a grupo completo: en ellos van los umbrales de `data/ai.json`.
static func count(ai: RivalAI) -> int:
	return groups(ai) * ai._data.squad("villager")


## Fija cuántos grupos quiere en cada recurso. Pide uno más por centro urbano mientras deba crecer: se encargan solos.
static func run(ai: RivalAI) -> void:
	_care_for_sites(ai)
	var goal: Dictionary = split(ai, _wanted(ai))
	if ai._p("plan_ahead") > 0 and not ai._own_buildings(ai._camp_for("wood")).is_empty():
		# Quien iría a por comida al otro lado del mapa corta leña para la granja siguiente.
		var far: int = clampi(int(goal["food"]) - maxi(ai._food_room(), 1), 0, int(goal["food"]) / 2)
		goal["food"] = int(goal["food"]) - far
		goal["wood"] = int(goal["wood"]) + far
		ai._waiting_farms = far
	ai._s.set_work_goals(_smooth(ai, goal), ai.who)


## Acerca el reparto de ahora a `goal` sin vaivenes: quien cambia de recurso pierde el viaje, así que solo pasa uno por turno y si la
## diferencia es de más de uno o no hay nadie en ese recurso (con diez grupos, uno en el oro es toda la diferencia). Los nuevos van a lo que más falta, y nadie se queda en lo que ya no se quiere.
static func _smooth(ai: RivalAI, goal: Dictionary) -> Dictionary:
	var now: Dictionary = ai._state.work_split.get(ai.who, {})
	if ai._p("plan_ahead") <= 0 or now.is_empty():
		return goal
	var out: Dictionary = {}
	var spare: int = 0
	for type in WorkSplit.TYPES:
		out[type] = int(now.get(type, 0)) if int(goal[type]) > 0 else 0
		spare += int(goal[type]) - int(out[type])
	while spare != 0:
		var type: String = _most_apart(goal, out, signi(spare))
		out[type] += signi(spare)
		spare -= signi(spare)
	var less: String = _most_apart(goal, out, 1)
	var more: String = _most_apart(goal, out, -1)
	if int(goal[less]) - int(out[less]) > (1 if int(out[less]) > 0 else 0) and int(out[more]) - int(goal[more]) > 0:
		out[less] += 1
		out[more] -= 1
	return out


## El recurso con más gente de menos (`way` 1) o de más (-1) que en `goal`.
static func _most_apart(goal: Dictionary, now: Dictionary, way: int) -> String:
	var best: String = WorkSplit.TYPES[0]
	for type in WorkSplit.TYPES:
		if (int(goal[type]) - int(now[type])) * way > (int(goal[best]) - int(now[best])) * way:
			best = type
	return best


## Grupos en total: los que hay y los encargados, y uno por centro urbano libre si toca crecer.
static func _wanted(ai: RivalAI) -> int:
	var have: int = groups(ai)
	var free: int = 0
	for b in ai._own_buildings("town_center"):
		if b.complete:
			var queued: int = WorkSplit._queued(b)
			have += queued
			if queued == 0:
				free += 1
	var most: int = ceili(float(ai._villager_target()) / ai._data.squad("villager"))
	if have >= most or not grows(ai):
		return have
	return mini(have + free, most)


## ¿Gasta comida en aldeanos? No si la necesita antes para la tropa que falta.
static func grows(ai: RivalAI) -> bool:
	var cost: Dictionary = ai._unit_cost("villager")
	var kept: int = ai._p("alarm_food") if ai._alarm() else (ai._p("army_food") if ai._army_short() else 0)
	return ai._afford(cost) and (kept <= 0 or ai._stock("food") >= int(cost.get("food", 0)) + kept)


## Reparte `total` grupos según los pesos (`weights`): a cada paso, uno al recurso más por debajo de su parte.
static func split(ai: RivalAI, total: int) -> Dictionary:
	var shares: Dictionary = weights(ai)
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for _i in total:
		var best: String = ""
		for type in WorkSplit.TYPES:
			if int(shares[type]) > 0 and (best == "" \
					or int(shares[type]) * (int(out[best]) + 1) > int(shares[best]) * (int(out[type]) + 1)):
				best = type
		if best == "":
			break
		out[best] += 1
	return out


## Peso de cada recurso en el reparto. Oro y piedra, solo con `gold_after_villagers` aldeanos y si tiene dónde sacarlos a mano.
static func weights(ai: RivalAI) -> Dictionary:
	if ai._weights.is_empty():
		var out: Dictionary = ai._share()
		if ai._p("plan_ahead") > 0:
			out = _planned(ai, out)
			if count(ai) < ai._villager_target(): # mientras crece, comida: cada grupo nuevo se paga solo en unos diez turnos
				out["food"] = int(out["food"]) * (100 + ai._p("growth_food_pct")) / 100
		for type in ["gold", "stone"]:
			if count(ai) < ai._p("gold_after_villagers") or not ai._at_hand(type):
				out[type] = 0
		ai._weights = out
	return ai._weights


## Mezcla el reparto fijo con lo que falta para lo que piensa gastar: ni deja un recurso a cero por un pico, ni acumula lo que sobra.
static func _planned(ai: RivalAI, fixed: Dictionary) -> Dictionary:
	var need: Dictionary = _spending(ai)
	var total: int = 0
	for type in WorkSplit.TYPES:
		need[type] = maxi(int(need[type]) - ai._stock(type), 0) \
			+ maxi(int(ai._reserved.get(type, 0)) - ai._stock(type), 0) * ai._p("age_pull") # lo que falta para la edad, lo primero
		total += int(need[type])
	if total == 0:
		return fixed
	var pull: int = ai._p("plan_pct")
	var out: Dictionary = {}
	for type in WorkSplit.TYPES:
		var plan: int = int(need[type]) * 100 / total
		out[type] = (int(fixed[type]) * (100 - pull) + plan * pull) / 10
		if int(need[type]) == 0 and ai._stock(type) >= ai._p("hoard_limit"):
			out[type] = 0 # le sobra: nadie lo recoge
	if int(out["food"]) + int(out["wood"]) == 0: # quizá no haya oro ni piedra a mano: mejor recoger de más que estar parados
		out["food"] = 1
		out["wood"] = 1
	return out


## Lo que quiere gastar en `plan_turns` turnos: aldeanos, tropas de cada edificio militar, casas, granjas, mejoras, la edad y las obras.
static func _spending(ai: RivalAI) -> Dictionary:
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var turns: int = ai._p("plan_turns")
	var births: int = 0
	if count(ai) < ai._villager_target():
		births = ai._own_buildings("town_center").size() * turns / maxi(ai._mods().train_turns("villager"), 1)
		_add(out, ai._unit_cost("villager"), births)
	var table: Dictionary = ai._data.ai_unit_weights(ai._age())
	for b in ai._military_buildings():
		var kinds: Array[String] = ai._candidates(b, table)
		var sum: int = 0
		for k in kinds:
			sum += int(table[k])
		for k in kinds:
			var made: int = turns * 100 * int(table[k]) / (sum * maxi(ai._mods().train_turns(k), 1))
			_add(out, ai._unit_cost(k), made, 100)
			births += made / 100
	if not ai._at_population_cap():
		_add(out, ai._mods().building_cost("house"), births / maxi(ai._data.building_population("house"), 1) + 1)
	if ai._farm_phase():
		var farms: int = mini(ai._p("max_farms"), groups(ai) * int(ai._share()["food"]) / 100)
		_add(out, ai._mods().building_cost("farm"), clampi(farms - ai._own_buildings("farm").size(), 0, 2))
	var next: int = ai._age() + 1
	if next <= ai._last_age() and ai._state.turn + turns >= ai._age_turn(next) \
			and not Progress.monument_in_progress(ai._state, ai.who):
		_add(out, ai._data.age_cost(next), 1)
	for tech in ai._tech_wishes().slice(0, 1):
		_add(out, ai._data.tech_cost(tech), 1)
	for kind in ai._wishes():
		_add(out, ai._mods().building_cost(kind), 1)
	return out


static func _add(to: Dictionary, cost: Dictionary, times: int, div: int = 1) -> void:
	for type in cost:
		to[type] = int(to[type]) + int(cost[type]) * times / div


## Obras sin nadie (murieron o no las lleva el reparto): vuelve a mandar gente. De una muralla, solo si ya nadie la levanta.
static func _care_for_sites(ai: RivalAI) -> void:
	var walls: bool = ai._villagers().any(func(u: Unit) -> bool:
		return not u.is_idle() and u.order.type == Order.TYPE_BUILD and ai._state.buildings.has(u.order.target_building_id) \
			and (ai._state.buildings[u.order.target_building_id] as Building).barrier != "")
	for site in ai._own_buildings():
		if site.complete or site.crew > 0:
			continue
		if site.barrier != "":
			if walls:
				continue
			walls = true
		elif not WorkSplit.builders(ai._state, ai.who, site.id).is_empty():
			continue
		ai._s.shift_crew(site.id, 1, ai.who)


## Grupos para una obra de `kind`.
static func crew(ai: RivalAI, kind: String) -> int:
	return ai._p("monument_builders" if ai._data.is_monument(GameData.base_kind(kind)) or kind == "town_center" else "builders_per_site")
