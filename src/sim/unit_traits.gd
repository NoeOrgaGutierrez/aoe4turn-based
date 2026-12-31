class_name UnitTraits
extends RefCounted
## Rasgos de combate de las unidades propias de una civilización (`data/units.json`, `docs/diseño/combate.md`):
## `still` (suma ataque o quita daño recibido el turno que no se mueve), `aura` (suma a las tropas cercanas), `shots` (varios disparos) y `splash`
## (daño alrededor del objetivo), `pair` (suma junto a otra igual) y `deflect` (reduce el primer golpe del turno). La carga propia (`charge`) está en `Modifiers` y `shoots_moving` en `TurnResolver`.


## Daño del golpe de `a` a la unidad `t` con los rasgos de las dos: el de cada figura en pie y, si tira varias veces, el de cada
## disparo. Lo que salpica (`splash`) hiere también a otras figuras de la misma escuadra.
static func damage(state: GameState, data: GameData, a: Unit, t: Unit) -> int:
	var all: int = _one(state, data, a, t) * a.figures()
	var rule: Dictionary = data.units.get(a.kind, {}).get("splash", {})
	return braced(state, data, all if rule.is_empty() else all + int(all * float(rule["value"])) * (_splashed(rule, t) - 1), t)


## Lo que le queda por recibir a `t` de un golpe de `damage`: menos si se defiende y por los rasgos que quitan daño (`guard`, en %).
static func braced(state: GameState, data: GameData, damage: int, t: Unit) -> int:
	var pct: int = (100 - _bonus(state, data, t, "guard")) * (int(data.defend_rules()["taken_pct"]) if t.defending else 100)
	return damage if pct == 10000 else maxi(damage * pct / 10000, data.min_damage())


## Lo que pega `u` al responder a `t`: más si se defiende.
static func answer(state: GameState, data: GameData, u: Unit, t: Unit) -> int:
	return damage(state, data, u, t) * (int(data.defend_rules()["answer_pct"]) if u.defending else 100) / 100


static func _one(state: GameState, data: GameData, a: Unit, t: Unit) -> int:
	var shots: int = int(data.units.get(a.kind, {}).get("shots", 1))
	return shots * data.damage_vs(a.kind, attack_of(state, data, a), t.kind)


## Figuras de `t` a las que alcanza lo que salpica un golpe.
static func _splashed(rule: Dictionary, t: Unit) -> int:
	return clampi(int(rule.get("figures", 1)), 1, maxi(t.figures(), 1))


## Daño del golpe de `a` a un edificio.
static func building_damage(state: GameState, data: GameData, a: Unit, b: Building) -> int:
	var shots: int = int(data.units.get(a.kind, {}).get("shots", 1))
	return a.figures() * shots * data.damage_vs_building(a.kind, attack_of(state, data, a))


static func attack_of(state: GameState, data: GameData, u: Unit) -> int:
	return u.attack + _bonus(state, data, u, "attack")


## Unidades enemigas de `a` que alcanza de rebote su golpe a `t`, por id, con el daño que reciben.
static func splash_hits(state: GameState, data: GameData, a: Unit, t: Unit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rule: Dictionary = data.units.get(a.kind, {}).get("splash", {})
	if rule.is_empty():
		return out
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var o: Unit = state.units[id]
		if o.id != t.id and not o.dead and not state.allied(o.owner, a.owner) and data.can_target(a, o) \
				and _distance(o.pos, t.pos) <= int(rule["radius"]):
			out.append({"unit": o, "damage": braced(state, data, maxi(int(_one(state, data, a, o) * a.figures() * float(rule["value"])) * _splashed(rule, o), data.min_damage()), o)})
	return out


## Recolección en milésimas de un aldeano: 1000, o más si tiene cerca a un prelado (`gather_aura`; varios no se suman).
static func gather_permille(state: GameState, data: GameData, u: Unit) -> int:
	var best: int = 1000
	for s: Unit in state.units.values():
		var aura: Dictionary = data.units.get(s.kind, {}).get("gather_aura", {})
		if not aura.is_empty() and s.owner == u.owner and not s.dead and _distance(s.pos, u.pos) <= int(aura["radius"]):
			best = maxi(best, int(round(float(aura["value"]) * 1000.0)))
	return best


## Fin de turno: quien tiene `heal` cura a las tropas propias cercanas (varios no se suman) y recoge una reliquia
## si está en ella o al lado y su civilización las usa.
static func end_turn(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.units.keys()
	ids.sort()
	var healed: Dictionary = {}
	for id in ids:
		var h: Unit = state.units[id]
		var rule: Dictionary = data.units.get(h.kind, {}).get("heal", {})
		if rule.is_empty() or h.dead:
			continue
		for u: Unit in state.units.values():
			if u.owner == h.owner and not u.dead and not healed.has(u.id) and data.is_military(u.kind) \
					and u.hp < u.max_hp and _distance(u.pos, h.pos) <= int(rule["radius"]):
				u.hp = mini(u.hp + int(rule["hp"]) * u.men(), u.max_hp)
				healed[u.id] = true
		if state.mods_of(h.owner, data).relics().is_empty():
			continue
		for cell: Vector2i in state.relics.duplicate():
			if _distance(cell, h.pos) <= 1:
				state.relics.erase(cell)
				state.relics_held[h.owner] = int(state.relics_held.get(h.owner, 0)) + 1
				out.append({"type": "relic", "owner": h.owner, "pos": cell})
	return out


static func _bonus(state: GameState, data: GameData, u: Unit, stat: String) -> int:
	var n: int = 0
	if u.steps_moved_this_turn == 0:
		n += int(data.units.get(u.kind, {}).get("still", {}).get(stat, 0))
	if not data.is_military(u.kind):
		return n
	var pair: Dictionary = data.units[u.kind].get("pair", {})
	if pair.has(stat) and state.units.values().any(func(o: Unit) -> bool:
			return o.id != u.id and o.kind == u.kind and o.owner == u.owner and not o.dead \
				and _distance(o.pos, u.pos) <= int(pair["radius"])):
		n += int(pair[stat])
	if stat == "attack":
		n += _alarm(state, data, u)
	var best: int = 0 # varias auras no se suman: cuenta la mayor
	var auras: Dictionary = data.auras()
	for s: Unit in state.units.values():
		if not auras.has(s.kind):
			continue
		var aura: Dictionary = auras[s.kind]
		if s.id == u.id or s.dead or s.owner != u.owner \
				or _distance(s.pos, u.pos) > int(aura["radius"]):
			continue
		if bool(aura.get("when_attacking", false)) and s.attack_unit_id < 0 and s.attack_building_id < 0:
			continue
		best = maxi(best, int(aura.get(stat, 0)))
	return n + best


## Ataque de más cerca de un edificio que da la alarma. No hace falta mirar si hay enemigos a la vista: solo cuenta al
## golpear, y para golpear hay que ver a uno.
static func _alarm(state: GameState, data: GameData, u: Unit) -> int:
	var rule: Dictionary = state.mods_of(u.owner, data).alarm(u.kind)
	if rule.is_empty():
		return 0
	for b: Building in state.buildings.values():
		if b.owner == u.owner and b.complete and not b.is_ruined() and b.kind in rule["buildings"] \
				and CivIncome._distance(u.pos, b.origin, b.size) <= int(rule["radius"]):
			return int(rule["attack"])
	return 0


## Parte del golpe que recibe `u`: menos de 1 si aún puede desviarlo (samurái, el primero de cada turno).
static func parry(data: GameData, u: Unit) -> float:
	return 1.0 if u.parried else float(data.units[u.kind].get("deflect", 1.0))


## Quien puede desviar un golpe (`parry`) desvía de `hits` el del paso más temprano y, en el mismo paso, el del atacante de id menor.
static func deflect(data: GameData, hits: Array[Dictionary]) -> void:
	var first: Dictionary = {}
	for h in hits:
		if h.has("unit") and parry(data, h["unit"]) < 1.0:
			var id: int = h["unit"].id
			if not first.has(id) or int(h["step"]) < int(first[id]["step"]):
				first[id] = h
	for h: Dictionary in first.values():
		h["damage"] = floori(int(h["damage"]) * parry(data, h["unit"]))
		(h["unit"] as Unit).parried = true


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
