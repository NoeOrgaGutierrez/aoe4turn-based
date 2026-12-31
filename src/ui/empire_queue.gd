class_name EmpireQueue
extends PanelContainer
## Todo lo que está en marcha en el imperio, bajo el recuento del ejército: tropas, mejoras y obras, un icono por clase con cuántas
## van, su avance y los turnos que faltan para la primera. Clic: lleva al edificio (otra vez: al siguiente). Solo lee el estado.

signal building_requested(id: int)

const COLUMNS := 6

var _grid := OrderGrid.new()
var _title := IconText.new(13)
## Por cuál de sus edificios va cada icono: id de la entrada -> índice.
var _next: Dictionary = {}


## Entradas para `OrderButton`, lo que antes acaba primero: además de lo de `OrderList.queue_of`, `count`, `progress` (0 a 1) y
## `ids` (los edificios donde está).
static func entries(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var by_id: Dictionary = {}
	for b: Building in state.buildings.values():
		if b.owner != who or b.is_ruined() and not b.repairing:
			continue
		if not b.complete or b.repairing:
			_add(by_id, "work:%s%s" % [b.kind, ":%d" % b.monument_age if b.monument_age > 0 else ""], _site(state, data, b, who), b.id, 1)
			continue
		var queue: Array[Dictionary] = OrderList.queue_of(state, data, b.id, false, who)
		for i in queue.size():
			var job: Dictionary = b.queue[i]
			var tech: String = String(job.get("tech", ""))
			var kind: String = String(job.get("unit_kind", ""))
			var total: int = maxi(data.tech_turns(tech) if tech != "" else state.mods_of(who, data).train_turns(kind), 1)
			var e: Dictionary = queue[i]
			if tech == "":
				e["name"] = data.display_name(kind)
			e["progress"] = clampf(1.0 - (float(job["remaining"]) - (b.ticked if i == 0 else 0.0)) / total, 0.0, 1.0)
			_add(by_id, "tech:" + tech if tech != "" else "unit:" + kind, e, b.id, int(job.get("count", 1)))
	var out: Array[Dictionary] = []
	for id: String in by_id:
		var e: Dictionary = by_id[id]
		e["id"] = id
		e["enabled"] = true
		e["reason"] = ""
		e["description"] = "%s Clic para ir." % when_text(int(e["turns"]), int(e["count"]))
		out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: int = int(a["turns"]) if int(a["turns"]) > 0 else 9999 # las obras paradas, al final
		var tb: int = int(b["turns"]) if int(b["turns"]) > 0 else 9999
		return ta < tb if ta != tb else String(a["id"]) < String(b["id"]))
	return out


static func when_text(turns: int, count: int) -> String:
	if turns <= 0:
		return "Nadie trabaja en ello."
	return "%s en %s." % ["Listo" if count == 1 else "%d en marcha; el primero," % count, IconText.wait_text(turns)]


static func _site(state: GameState, data: GameData, b: Building, who: String) -> Dictionary:
	var tended: bool = not WorkSplit.builders(state, who, b.id).is_empty()
	return {"icon": data.portrait_key(b.kind), "kind": b.kind, "sprite": data.sprite_kind(b.kind, state.civ_of(who)), "civ": state.civ_of(who),
		"age": b.monument_age if b.monument_age > 0 else maxi(state.age_of(who), data.kind_age(b.kind)), "color": state.color_of(who, data),
		"name": ("Reparar: %s" if b.repairing else "%s") % (data.monument_name(state.civ_of(who), b.monument_age) if b.monument_age > 0 \
			else state.building_name(b, data)),
		"turns": WorkSplit.turns_left(state, data, b) if tended else 0, "progress": clampf(float(b.progress) / maxi(b.effort, 1), 0.0, 1.0)}


## Junta lo de la misma clase: se queda con lo que antes acaba.
static func _add(to: Dictionary, id: String, e: Dictionary, building_id: int, count: int) -> void:
	if not to.has(id):
		e["count"] = count
		e["ids"] = [building_id] as Array[int]
		to[id] = e
		return
	var old: Dictionary = to[id]
	var ids: Array[int] = old["ids"]
	if not ids.has(building_id):
		ids.append(building_id)
	count += int(old["count"])
	if int(e["turns"]) > 0 and (int(old["turns"]) <= 0 or int(e["turns"]) < int(old["turns"])):
		ids.erase(building_id)
		ids.push_front(building_id)
		to[id] = e
	to[id]["count"] = count
	to[id]["ids"] = ids


func _init(art: ArtCatalog = null) -> void:
	name = "EmpireQueue"
	visible = false
	add_theme_stylebox_override("panel", HudStyle.plate())
	if art != null:
		_grid.art = art
	_grid.columns = COLUMNS
	_grid.order_pressed.connect(_on_pressed)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	_title.tooltip_text = "En marcha en todo tu imperio: tropas, mejoras y obras, con lo que les falta"
	box.add_child(_title)
	box.add_child(_grid)


func refresh(session: GameSession) -> void:
	var list: Array[Dictionary] = entries(session.state, session.data, session.me)
	visible = not list.is_empty()
	_title.show_text(("{turn}  %d" if IconText.turn_seconds > 0.0 else "{turn} %d") % list.reduce(func(n: int, e: Dictionary) -> int: return n + int(e["count"]), 0), Color(0.85, 0.72, 0.42))
	_grid.show_orders(list)
	reset_size()


func _on_pressed(id: String) -> void:
	for b in _grid.get_children():
		if (b as OrderButton).order_id == id:
			var ids: Array[int] = (b as OrderButton).entry["ids"]
			var at: int = int(_next.get(id, 0)) % ids.size()
			_next[id] = at + 1
			building_requested.emit(ids[at])
			return
