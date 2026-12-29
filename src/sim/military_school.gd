class_name MilitarySchool
extends RefCounted
## Escuela militar y visires otomanos (`docs/diseño/civilizaciones.md`). La escuela (`school` en `data/buildings.json`)
## entrega gratis una tropa cada `every` turnos; los visires (`viziers`) se nombran al producir tropas.


## Tropas que puede enseñar `b` con la edad de su dueño, en el orden de datos.
static func kinds(state: GameState, data: GameData, b: Building) -> Array[String]:
	var out: Array[String] = []
	var rule: Dictionary = data.buildings[b.kind].get("school", {})
	for from in rule.get("from", []):
		for kind in data.producible_kinds(String(from), state.age_of(b.owner), state.civ_of(b.owner), state.techs_of(b.owner)):
			if not out.has(kind) and not rule.get("except", []).has(kind):
				out.append(kind)
	return out


## Tropa que enseña ahora: la elegida o, si no hay o ha quedado anticuada, la primera que pueda.
static func current(state: GameState, data: GameData, b: Building) -> String:
	var options: Array[String] = kinds(state, data, b)
	if options.has(b.school_kind):
		return b.school_kind
	return options[0] if not options.is_empty() else ""


## Turnos que tarda la escuela `b` en entregar `kind`: `every` por cada figura de la escuadra.
static func every(data: GameData, b: Building, kind: String) -> int:
	return int(data.buildings[b.kind]["school"]["every"]) * maxi(data.squad(kind), 1)


## Fin de turno: cada escuela avanza y, al cumplir su plazo, entrega la tropa. Sin población o sin sitio, espera.
static func advance(state: GameState, data: GameData, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		var rule: Dictionary = data.buildings[b.kind].get("school", {})
		if rule.is_empty() or not b.complete or b.is_ruined() or b.relocate_remaining > 0:
			continue
		var kind: String = current(state, data, b)
		b.school_turns = mini(b.school_turns + 1, every(data, b, kind))
		if kind == "" or b.school_turns < every(data, b, kind) \
				or Population.current(state, b.owner) + maxi(data.squad(kind), 1) > Population.maximum(state, data, b.owner):
			continue
		var event: Dictionary = TurnResolver.spawn(state, data, b, kind, occupied)
		if not event.is_empty():
			b.school_turns = 0
			out.append(event)
	return out


# --- Visires ---

## Visires que `owner` puede nombrar ya y aún no ha nombrado.
static func pending_viziers(state: GameState, data: GameData, owner: String) -> int:
	var earned: int = 0
	for t in data.vizier_thresholds(state.civ_of(owner)):
		if int(state.troops_made.get(owner, 0)) >= int(t):
			earned += 1
	return earned - state.viziers.get(owner, []).size()


## Opciones que le quedan a `owner`, con id, nombre, descripción y efectos.
static func vizier_options(state: GameState, data: GameData, owner: String) -> Array:
	return data.vizier_options(state.civ_of(owner)).filter(func(v: Dictionary) -> bool:
		return not state.viziers.get(owner, []).has(v["id"]))


static func name_vizier(state: GameState, data: GameData, owner: String, id: String) -> bool:
	if pending_viziers(state, data, owner) <= 0 \
			or not vizier_options(state, data, owner).any(func(v: Dictionary) -> bool: return v["id"] == id):
		return false
	state.viziers[owner] = state.viziers.get(owner, []) + [id]
	state.refresh_units(owner, data)
	return true
