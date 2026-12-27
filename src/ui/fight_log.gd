class_name FightLog
extends RefCounted
## Cuenta un combate golpe a golpe: quién pega a quién, cuánto le quita y cómo queda. Lógica pura.

const MINE := Color(0.62, 0.88, 0.55)
const THEIRS := Color(1.0, 0.58, 0.5)
const OTHERS := Color(0.9, 0.87, 0.78)


## Una línea por golpe, con iconos de `IconText`, de `events` (en el orden de `TurnAnimator.blow_groups`): `{text, color}`.
static func lines(events: Array[Dictionary], state: GameState, data: GameData, me: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var names: Dictionary = _names(events, state, data, me)
	var left: Dictionary = {} # objetivo -> vida antes del siguiente golpe
	var taken: Dictionary = {} # edificios conquistados este turno
	for ev in events:
		if String(ev["type"]) == "captured":
			taken["b%d" % int(ev["building_id"])] = true # los demás de su ciudad, no: siguen con su vida
		var key: String = _target(ev)
		if key != "" and not left.has(key):
			left[key] = _hp_before(ev, events, state, me)
	for group in TurnAnimator.blow_groups(events):
		for ev: Dictionary in group:
			var key: String = _target(ev)
			left[key] = maxi(int(left[key]) - int(ev["damage"]), 0)
			var by: String = "b%d" % int(ev["building_id"]) if String(ev["type"]) == "defense_shot" else "u%d" % int(ev["attacker_id"])
			var end: String = "{life} %d" % left[key]
			if int(left[key]) == 0:
				end = "{death}" if key.begins_with("u") else "conquistado" if taken.has(key) else "queda en ruinas"
			var text: String = "%s%s {attack} %s: −%d  %s" % ["responde " if ev.has("counter") else "", names[by][0], names[key][0],
				int(ev["damage"]), end]
			out.append({"text": text.left(1).to_upper() + text.substr(1),
				"color": MINE if names[by][1] == me else (THEIRS if names[key][1] == me else OTHERS)})
	return out


static func _target(ev: Dictionary) -> String:
	if not String(ev["type"]) in ["attacked", "defense_shot"]:
		return ""
	return "u%d" % int(ev["victim_id"]) if ev.has("victim_id") else "b%d" % int(ev["building_id"])


## Vida del objetivo de `ev`, su primer golpe. Los golpes dados al dar la orden no traen la vida: se saca de la que le queda.
static func _hp_before(ev: Dictionary, events: Array[Dictionary], state: GameState, me: String) -> int:
	if ev.has("hp") and int(ev["hp"]) > 0:
		return int(ev["hp"]) + int(ev["damage"])
	var total: int = 0
	var dead: bool = false
	for other in events:
		if _target(other) == _target(ev):
			total += int(other["damage"])
		dead = dead or (String(other["type"]) == "captured" and ev.has("building_id") and int(other["building_id"]) == int(ev["building_id"]))
		dead = dead or (String(other["type"]) == "died" and ev.has("victim_id") and int(other["victim_id"]) == int(ev["victim_id"]))
	var thing: Variant = state.units.get(int(ev["victim_id"])) if ev.has("victim_id") else state.buildings.get(int(ev["building_id"]))
	return total + (0 if dead or thing == null else int(thing.hp))


## Nombre y dueño de cada uno: `u<id>` o `b<id>` -> [texto, bando]. Se numeran si hay varios iguales.
static func _names(events: Array[Dictionary], state: GameState, data: GameData, me: String) -> Dictionary:
	var who: Dictionary = {} # clave -> [tipo, bando]
	var before: Dictionary = Conquest.owners_before(events)
	for ev in events:
		match String(ev["type"]):
			"attacked", "defense_shot":
				for id_key: String in ["attacker_id", "victim_id"]:
					if ev.has(id_key) and state.units.has(int(ev[id_key])):
						var u: Unit = state.units[int(ev[id_key])]
						who["u%d" % u.id] = [u.kind, u.owner]
				if ev.has("building_id"):
					var b: Building = state.buildings.get(int(ev["building_id"]))
					who["b%d" % int(ev["building_id"])] = [b.kind, before.get(b.id, b.owner)] if b != null else ["wall", ""]
			"captured": # va detrás de los golpes: se nombra por quien lo tenía
				who["b%d" % int(ev["building_id"])] = [String(ev["kind"]), String(ev["from"])]
			"died":
				who["u%d" % int(ev["victim_id"])] = [String(ev["kind"]), String(ev["owner"])]
	for ev in events: # quien ya no está y no se sabe quién era
		for id_key: String in ["attacker_id", "victim_id"]:
			if ev.has(id_key) and not who.has("u%d" % int(ev[id_key])):
				who["u%d" % int(ev[id_key])] = ["", ""]
	var same: Dictionary = {} # [tipo, bando] -> claves
	for key: String in who:
		if not same.has(who[key]):
			same[who[key]] = []
		same[who[key]].append(key)
	var out: Dictionary = {}
	for kind: Array in same:
		var keys: Array = same[kind]
		keys.sort_custom(func(a: String, b: String) -> bool: return int(a.substr(1)) < int(b.substr(1)))
		for i in keys.size():
			var name: String = "alguien" if kind[0] == "" else data.display_name(kind[0]).to_lower()
			if keys.size() > 1:
				name += " %d" % (i + 1)
			out[keys[i]] = [("tu " + name) if kind[1] == me else (name + state.of_whom(kind[1], data)), kind[1]]
	return out
