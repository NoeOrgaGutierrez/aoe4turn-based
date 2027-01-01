class_name Healing
extends RefCounted
## Curanderos (`cure` de `data/units.json`, `docs/diseño/combate.md`): devuelven parte de su vida a una tropa de al lado que no haya peleado
## hace poco. Por turnos gastan en ello su acción (`act`); en tiempo real lo hacen solos (`RtsHealing`).

## Lo que no se cura con vendas: máquinas de asedio, tanques y aviones.
const MACHINES: Array[String] = ["siege", "armor", "air"]


static func is_healer(data: GameData, kind: String) -> bool:
	return data.units.get(kind, {}).has("cure")


## Por qué `h` no puede curar a `t`, aunque llegue a su lado: `not_found`, `not_ally`, `machine` o `healthy`; "" si puede.
static func refusal(state: GameState, data: GameData, h: Unit, t: Unit) -> String:
	if t == null or t.dead or t == h or not is_healer(data, h.kind):
		return "not_found"
	if not state.allied(t.owner, h.owner):
		return "not_ally"
	if data.unit_class(t.kind) in MACHINES:
		return "machine"
	return "healthy" if t.hp >= t.max_hp else ""


## ¿Ha peleado `t` hace poco? Por turnos, si ha dado o recibido un golpe desde que acabó el último turno de su dueño.
static func in_fight(state: GameState, t: Unit) -> bool:
	return t.fought if state.rts == null else state.rts.in_fight(t)


## Vida que devuelve `h` a `t` en un turno.
static func amount(data: GameData, h: Unit, t: Unit) -> int:
	return mini(maxi(t.max_hp * int(data.units[h.kind]["cure"]["pct"]) / 100, 1), t.max_hp - t.hp)


static func apply(h: Unit, t: Unit, life: int) -> Dictionary:
	var before: int = t.figures()
	t.hp = mini(t.hp + life, t.max_hp)
	return {"type": "healed", "unit_id": h.id, "patient_id": t.id, "amount": life, "back": t.figures() - before, "hp": t.hp,
		"from": h.pos, "pos": t.pos, "owner": h.owner}


## Apunta quién ha peleado en `events`.
static func note(state: GameState, events: Array[Dictionary]) -> void:
	for ev in events:
		if String(ev["type"]) in ["attacked", "defense_shot"]:
			for id: int in [int(ev.get("attacker_id", -1)), int(ev.get("victim_id", -1))]:
				if state.units.has(id):
					(state.units[id] as Unit).fought = true


# --- Por turnos ---

## Casilla desde la que `u` cura a `t`: la suya si ya está a su lado, o la libre a la que antes llega. NO_CELL si no hay.
static func _spot(state: GameState, u: Unit, t: Unit, occupied: Dictionary) -> Vector2i:
	if TurnResolver._cheb(u.pos, t.pos) == 1:
		return u.pos
	var goals: Array[Vector2i] = TurnResolver._free_neighbors(state.map, t.pos).filter(func(c: Vector2i) -> bool:
		return not Squads.full(int(occupied.get(c, 0))))
	var path: Array[Vector2i] = TurnResolver._best_path(state, u.pos, goals, {}, false, u.owner)
	return Pathfinder.NO_CELL if path.is_empty() else path.back()


## Lo que anda este turno un curandero hacia quien va a curar: nada si ya está a su lado. Como `TurnResolver._explore_unit`.
static func walk(state: GameState, data: GameData, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var o: Order = u.order
	var t: Unit = state.units.get(o.target_unit_id)
	if refusal(state, data, u, t) != "":
		_finish(u)
		return []
	var cell: Vector2i = _spot(state, u, t, occupied)
	if cell == u.pos:
		u.path.clear()
		return []
	if cell == Pathfinder.NO_CELL:
		if TurnResolver._free_neighbors(state.map, t.pos).is_empty():
			TurnResolver._cancel(u)
		return [] # todo cogido a su alrededor: espera a que haya sitio
	if o.target_pos != cell:
		u.path.clear()
	o.target_pos = cell
	o.type = Order.TYPE_MOVE
	var ev: Dictionary = TurnResolver._move_unit(state, u, occupied, steps)
	o.type = Order.TYPE_HEAL
	if o.status == Order.STATUS_COMPLETED: # ha llegado, pero aún tiene que curar
		o.status = Order.STATUS_IN_PROGRESS
	return [ev] if not ev.is_empty() else []


## Hace, uno tras otro, las órdenes de curar de `healers`: van hasta él y, si llegan y no ha peleado, gastan su acción en curarlo. La
## orden sigue hasta que está sano: si hoy no se puede, se quedan a su lado.
static func act(state: GameState, data: GameData, healers: Array[int], out: Array[Dictionary]) -> void:
	for id in healers:
		var h: Unit = state.units[id]
		TroopTurns._walk(state, data, [id] as Array[int], out)
		if h.dead or h.is_idle() or h.acted == Unit.ACT_STRUCK:
			continue
		var t: Unit = state.units.get(h.order.target_unit_id)
		if refusal(state, data, h, t) != "" or TurnResolver._cheb(h.pos, t.pos) != 1 or in_fight(state, t):
			continue
		out.append(apply(h, t, amount(data, h, t)))
		h.acted = Unit.ACT_STRUCK
		if t.hp >= t.max_hp:
			_finish(h)


static func _finish(u: Unit) -> void:
	u.order.status = Order.STATUS_COMPLETED
	u.path.clear()
	u.state = Unit.State.IDLE
