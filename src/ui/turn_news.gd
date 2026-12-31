class_name TurnNews
extends VBoxContainer
## Lo que te ha pasado en el último turno, encima del minimapa: ataques, bajas, edificios perdidos, obras, tropas y mejoras
## terminadas. Clic en una línea: lleva al sitio (otra vez: al siguiente). Duran hasta que acaba el turno siguiente.

signal place_requested(cell: Vector2i)

const MAX_LINES := 7
const NEWS_COLOR := Color(0.9, 0.87, 0.78)


## Líneas de `events` para `me`, primero lo malo: `{text, bad, help, cells}`.
static func rows(events: Array[Dictionary], state: GameState, data: GameData, me: String) -> Array[Dictionary]:
	var hit := {"troops": [], "buildings": [], "lost": {}, "ruined": {}, "spawned": {}, "built": {}, "techs": [], "won": []}
	var seen: Dictionary = {}
	var mine_hit: Dictionary = {} # a quién ha pegado algo tuyo
	for e in events:
		match String(e["type"]):
			"attacked", "defense_shot":
				var key: String = "u%d" % int(e["victim_id"]) if e.has("victim_id") else "b%d" % int(e["building_id"])
				var by: Variant = state.units.get(int(e["attacker_id"])) if e.has("attacker_id") else state.buildings.get(int(e["building_id"]))
				if by != null and by.owner == me and e.has("victim_id"):
					mine_hit[int(e["victim_id"])] = true
				if seen.has(key):
					continue
				seen[key] = true
				if e.has("victim_id"):
					var u: Unit = state.units.get(int(e["victim_id"]))
					if u != null and u.owner == me and not u.dead:
						hit["troops"].append(u.pos)
				else:
					var b: Building = state.buildings.get(int(e["building_id"]))
					if b != null and b.owner == me and not b.is_ruined():
						hit["buildings"].append(b.origin)
			"died":
				if e["owner"] == me:
					_count(hit["lost"], data.display_name(e["kind"]), e["pos"])
				elif mine_hit.has(int(e["victim_id"])):
					hit["won"].append(e["pos"])
			"ruined":
				var b: Building = state.buildings.get(int(e["building_id"]))
				if b != null and b.owner == me:
					_count(hit["ruined"], state.building_name(b, data), e["pos"])
			"built":
				var b: Building = state.buildings.get(int(e["building_id"]))
				if b != null and b.owner == me:
					_count(hit["built"], data.monument_name(state.civ_of(me), b.monument_age) if b.monument_age > 0 else state.building_name(b, data), e["pos"])
			"spawned":
				var u: Unit = state.units.get(int(e["unit_id"]))
				if u != null and u.owner == me and not u.dead:
					_count(hit["spawned"], data.display_name(u.kind), e["pos"])
			"researched":
				if e["owner"] == me:
					hit["techs"].append([data.tech_name(e["tech"], state.civ_of(me)), e["pos"]])
	var out: Array[Dictionary] = []
	for name: String in hit["ruined"]:
		out.append(_row("{alert} %s en ruinas" % _times(name, hit["ruined"][name]), true, "Edificio perdido", hit["ruined"][name]))
	for name: String in hit["lost"]:
		out.append(_row("{death} %s" % _times(name, hit["lost"][name]), true, "Tropas perdidas", hit["lost"][name]))
	if not hit["buildings"].is_empty():
		out.append(_row("{attack} Te atacan {town_center} %d" % hit["buildings"].size(), true, "Edificios tuyos atacados", hit["buildings"]))
	if not hit["troops"].is_empty():
		out.append(_row("{attack} Te atacan {population} %d" % hit["troops"].size(), true, "Unidades tuyas atacadas", hit["troops"]))
	if not hit["won"].is_empty():
		out.append(_row("{death} Enemigos %d" % hit["won"].size(), false, "Enemigos abatidos", hit["won"]))
	for tech: Array in hit["techs"]:
		out.append(_row("{techs} %s" % tech[0], false, "Mejora terminada", [tech[1]]))
	for name: String in hit["built"]:
		out.append(_row("{repair} %s" % _times(name, hit["built"][name]), false, "Obra terminada", hit["built"][name]))
	for name: String in hit["spawned"]:
		out.append(_row("{population} +%d %s" % [hit["spawned"][name].size(), name], false, "Unidades nuevas", hit["spawned"][name]))
	return out


## Órdenes tuyas que ya no se podían hacer (`GameSession.lost_orders`): hay que volver a decir qué hacen.
static func lost_rows(lost: Array[Dictionary], me: String) -> Array[Dictionary]:
	var attacks: Array = []
	var others: Array = []
	for l in lost:
		if l["owner"] == me:
			(attacks if l["attack"] else others).append(l["pos"])
	var out: Array[Dictionary] = []
	if not attacks.is_empty():
		out.append(_row("{attack_move} Sin objetivo %d" % attacks.size(), true, "El enemigo se ha ido o no se llega a él: vuelve a decir qué hacen", attacks))
	if not others.is_empty():
		out.append(_row("{alert} Orden anulada %d" % others.size(), true, "Ya no se puede hacer: vuelve a decir qué hacen", others))
	return out


## Escuadras a medias de tus ejércitos que se han juntado (`GameSession.merged`).
static func merged_rows(merged: Array[Dictionary], me: String) -> Array[Dictionary]:
	var cells: Array = []
	for m in merged:
		if m["owner"] == me:
			cells.append(m["pos"])
	var out: Array[Dictionary] = []
	if not cells.is_empty():
		out.append(_row("{population} Se juntan %d" % cells.size(), false, "Escuadras a medias de un ejército que ahora son una sola", cells))
	return out


## Grupos de aldeanos tuyos con un enemigo cerca (`HandWork.in_danger`): no se apartan solos.
static func risk_rows(villagers: Array[Unit]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not villagers.is_empty():
		out.append(_row("{villager} En peligro %d" % villagers.size(), true, "Aldeanos con un enemigo cerca: muévelos o ponlos a salvo",
			villagers.map(func(u: Unit) -> Vector2i: return u.pos)))
	return out


## Sitios donde te han atacado, para señalarlos en el minimapa.
static func danger_cells(list: Array[Dictionary]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in list:
		if r["bad"]:
			out.append_array(r["cells"])
	return out


static func _count(to: Dictionary, name: String, cell: Vector2i) -> void:
	(to.get_or_add(name, []) as Array).append(cell)


static func _times(name: String, cells: Array) -> String:
	return name if cells.size() == 1 else "%d × %s" % [cells.size(), name]


static func _row(text: String, bad: bool, help: String, cells: Array) -> Dictionary:
	return {"text": text, "bad": bad, "help": help, "cells": Array(cells, TYPE_VECTOR2I, "", null)}


func _init() -> void:
	name = "TurnNews"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)


func show_rows(list: Array[Dictionary]) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for r in list.slice(0, MAX_LINES):
		add_child(_line(r))
	if list.size() > MAX_LINES:
		var more := Label.new()
		more.text = "y %d más" % (list.size() - MAX_LINES)
		more.tooltip_text = "\n".join(list.slice(MAX_LINES).map(func(r: Dictionary) -> String: return "%s: %s" % [r["help"], plain(r["text"])]))
		more.mouse_filter = Control.MOUSE_FILTER_PASS
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.add_theme_font_size_override("font_size", 13)
		add_child(more)


## El texto de una línea sin sus iconos.
static func plain(text: String) -> String:
	return RegEx.create_from_string("\\{[a-z_]+\\} ?").sub(text, "", true)


func _line(r: Dictionary) -> PanelContainer:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_END
	var style: StyleBoxFlat = HudStyle.plate()
	style.set_content_margin_all(3.0)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.set_border_width_all(0)
	style.border_width_right = 3
	style.border_color = HudStyle.BAD if r["bad"] else HudStyle.GOOD
	box.add_theme_stylebox_override("panel", style)
	var goes: bool = not (r["cells"] as Array).is_empty()
	box.tooltip_text = "%s." % r["help"]
	if goes:
		box.tooltip_text += " Clic para ir%s." % ("" if (r["cells"] as Array).size() == 1 else "; otra vez, al siguiente sitio")
		box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var text := IconText.new(14)
	text.show_text(r["text"], HudStyle.BAD.lightened(0.25) if r["bad"] else NEWS_COLOR)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(text)
	if not goes:
		return box
	var at: Array[int] = [0]
	box.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			place_requested.emit(r["cells"][at[0] % (r["cells"] as Array).size()])
			at[0] += 1
			box.accept_event())
	return box
