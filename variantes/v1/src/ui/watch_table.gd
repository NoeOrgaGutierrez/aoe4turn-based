class_name WatchTable
extends PanelContainer
## Cómo va cada jugador, para quien mira una partida entre máquinas: edad, aldeanos, tropas y reservas. Solo lee el estado.

## Se ha pulsado un jugador: hay que llevar la cámara a su base.
signal player_pressed(who: String)

const HEADS := {"villagers": ["ui/villager", "Aldeanos"], "troops": ["ui/attack", "Tropas"], "food": ["ui/food", "Comida"],
	"wood": ["ui/wood", "Madera"], "gold": ["ui/gold", "Oro"], "stone": ["ui/stone", "Piedra"]}

var _grid: GridContainer
var _art: ArtCatalog


## Una fila por jugador, por orden de plaza: `{who, name, age, out, villagers, troops, food, wood, gold, stone}`.
static func rows(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_owner: Dictionary = {}
	for who in state.players:
		var row: Dictionary = {"who": who, "name": state.name_of(who, data), "age": IconText.roman(state.age_of(who)), "age_name": data.age_name(state.age_of(who)),
			"out": state.eliminated.has(who), "villagers": 0, "troops": 0}
		if state.teams.has(who):
			row["name"] += " (%d)" % int(state.teams[who])
		for type: String in GameData.RESOURCE_TYPES:
			row[type] = int(state.stocks_of(who)[type])
		by_owner[who] = row
		out.append(row)
	for u: Unit in state.units.values():
		if u.dead or not by_owner.has(u.owner):
			continue
		if u.kind == "villager":
			by_owner[u.owner]["villagers"] += 1
		elif data.is_military(u.kind):
			by_owner[u.owner]["troops"] += 1
	return out


func _init(art: ArtCatalog) -> void:
	name = "WatchTable"
	_art = art
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	_grid = GridContainer.new()
	_grid.columns = 2 + HEADS.size()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 2)
	margin.add_child(_grid)


func refresh(state: GameState, data: GameData) -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_grid.add_child(Control.new())
	_head("ui/age", "Edad")
	for key: String in HEADS:
		_head(HEADS[key][0], HEADS[key][1])
	for row in rows(state, data):
		var who: String = row["who"]
		var alpha: float = 0.45 if row["out"] else 1.0
		var b := Button.new()
		b.name = "Watch_" + who
		b.flat = true
		b.text = row["name"]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = "%sIr a su base" % ("" if row["out"] else String(row["age_name"]) + ". ")
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = row["out"]
		b.add_theme_font_size_override("font_size", 13)
		for st: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			b.add_theme_color_override("font_color" if st == "normal" else "font_%s_color" % st,
				state.color_of(who, data).lightened(0.35 if st != "hover" else 0.6))
		b.modulate.a = alpha
		b.pressed.connect(func() -> void: player_pressed.emit(who))
		_grid.add_child(b)
		_cell("×" if row["out"] else String(row["age"]), alpha, HORIZONTAL_ALIGNMENT_CENTER)
		for key: String in HEADS:
			_cell(str(row[key]), alpha, HORIZONTAL_ALIGNMENT_CENTER)


func _head(key: String, help: String) -> void:
	var icon := TextureRect.new()
	icon.texture = _art.get_texture(key)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(34, 20)
	icon.tooltip_text = help
	_grid.add_child(icon)


func _cell(text: String, alpha: float, align: HorizontalAlignment) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.modulate.a = alpha
	l.add_theme_font_size_override("font_size", 13)
	_grid.add_child(l)
