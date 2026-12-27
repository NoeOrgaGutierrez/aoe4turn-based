class_name ArmyPanel
extends PanelContainer
## Recuento del ejército, arriba a la izquierda: una fila por tipo de tropa con cuántas hay, su vida, las que esperan
## órdenes y las que se están entrenando. Clic en una fila: selecciona esas tropas; otra vez: lleva la cámara a la siguiente.

## Seleccionar `ids` y mirar a la unidad `focus`.
signal troops_requested(ids: Array[int], focus: int)

const PORTRAIT_PX := 28
## Filas por columna: con más tipos, otra columna, para no pisar la placa de la edad.
const ROWS := 9
const IDLE_COLOR := Color(1.0, 0.82, 0.35)
const DIM_COLOR := Color(0.65, 0.63, 0.58)
const TEXT_COLOR := Color(0.9, 0.87, 0.78)

var art: ArtCatalog
## Lo pintado, para no rehacer las filas si nada ha cambiado.
var _shown: Array = []
var _open: bool = true
var _box: VBoxContainer
var _header: Button
var _columns: HBoxContainer
var _last_kind: String = ""
var _step: int = 0


## Filas del ejército de `who`, en el orden de `data/units.json`: `{kind, name, count, idle, hp, training, ids, cells}`.
## `hp`: vida que les queda, de 0 a 1. `training`: en cola; un tipo puede salir solo con las que se entrenan.
## `cells`: casilla -> una de las que están en ella.
static func rows(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var by_kind: Dictionary = {}
	for u: Unit in state.units.values():
		if u.owner != who or u.dead or not data.is_military(u.kind):
			continue
		var r: Dictionary = by_kind.get_or_add(u.kind, _row(data, u.kind))
		r["count"] += 1
		r["idle"] += int(PendingOrders.needs_orders(state, u))
		r["hp_now"] += u.hp
		r["hp_max"] += u.max_hp
		(r["ids"] as Array[int]).append(u.id)
		(r["cells"] as Dictionary).get_or_add(u.pos, u.id)
	for b: Building in state.buildings.values():
		if b.owner != who:
			continue
		for e in b.queue:
			var kind: String = String(e.get("unit_kind", ""))
			if kind != "" and data.is_military(kind):
				(by_kind.get_or_add(kind, _row(data, kind)) as Dictionary)["training"] += int(e.get("count", 1))
	var out: Array[Dictionary] = []
	for kind: String in data.units:
		if by_kind.has(kind):
			var r: Dictionary = by_kind[kind]
			(r["ids"] as Array[int]).sort()
			r["hp"] = float(r["hp_now"]) / maxf(1.0, float(r["hp_max"]))
			out.append(r)
	return out


static func _row(data: GameData, kind: String) -> Dictionary:
	return {"kind": kind, "name": data.display_name(kind), "count": 0, "idle": 0, "hp_now": 0, "hp_max": 0, "training": 0,
		"ids": [] as Array[int], "cells": {}}


static func total(list: Array[Dictionary], key: String) -> int:
	return list.reduce(func(n: int, r: Dictionary) -> int: return n + int(r[key]), 0)


func _init(catalog: ArtCatalog = null) -> void:
	art = catalog
	name = "Army"
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.09, 0.11, 0.86)
	style.border_color = Color(0.45, 0.38, 0.24)
	style.set_border_width_all(1)
	style.set_content_margin_all(6.0)
	add_theme_stylebox_override("panel", style)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)
	_header = _flat_button("ArmyHeader")
	_header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_header.add_theme_font_size_override("font_size", 13)
	_header.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
	_header.icon = IconText.texture("army_form")
	_header.tooltip_text = "Ejército: mostrar u ocultar el desglose"
	_header.pressed.connect(func() -> void:
		_open = not _open
		_columns.visible = _open
		_header.text = _title()
		reset_size())
	_box.add_child(_header)
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", 10)
	_box.add_child(_columns)


func refresh(session: GameSession) -> void:
	var list: Array[Dictionary] = rows(session.state, session.data, session.me)
	visible = not list.is_empty()
	var look: Array = [list, session.age_of()]
	if look == _shown:
		return
	_shown = look
	_header.text = _title()
	for c in _columns.get_children():
		_columns.remove_child(c)
		c.queue_free()
	var column: VBoxContainer = null
	for i in list.size():
		if i % ROWS == 0:
			column = VBoxContainer.new()
			column.add_theme_constant_override("separation", 1)
			_columns.add_child(column)
		column.add_child(_troop_row(list[i], session))
	reset_size()


func _title() -> String:
	var list: Array[Dictionary] = _shown[0]
	return "%d %s" % [total(list, "count"), "▾" if _open else "▸"]


func _troop_row(r: Dictionary, session: GameSession) -> Button:
	var ids: Array[int] = r["ids"]
	var b: Button = _flat_button("Troop_" + String(r["kind"]))
	b.custom_minimum_size = Vector2(136, PORTRAIT_PX + 2)
	b.disabled = ids.is_empty()
	b.tooltip_text = tooltip(r)
	b.pressed.connect(func() -> void: _on_pressed(String(r["kind"]), ids, (r["cells"] as Dictionary).values()))
	var line := HBoxContainer.new()
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 5)
	b.add_child(line)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(PORTRAIT_PX, PORTRAIT_PX)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _portrait(String(r["kind"]), session)
	line.add_child(icon)
	_add_label(line, str(r["count"]), TEXT_COLOR if int(r["count"]) > 0 else DIM_COLOR, 20).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_theme_constant_override("separation", 0)
	line.add_child(middle)
	if int(r["count"]) > 0:
		middle.add_child(_hp_bar(float(r["hp"])))
	if int(r["idle"]) > 0:
		var idle := IconText.new(13)
		idle.show_text("{alert}%d" % int(r["idle"]), IDLE_COLOR)
		idle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		idle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(idle)
	if int(r["training"]) > 0:
		_add_label(line, "+%d" % int(r["training"]), DIM_COLOR, 0)
	return b


## Lo mismo que la fila, con palabras.
static func tooltip(r: Dictionary) -> String:
	var out: String = "%s: %d" % [r["name"], r["count"]]
	if int(r["count"]) > 0:
		out += "\nVida: %d %%" % roundi(float(r["hp"]) * 100.0)
	if int(r["idle"]) > 0:
		out += "\nSin órdenes: %d" % int(r["idle"])
	if int(r["training"]) > 0:
		out += "\nEntrenándose: %d" % int(r["training"])
	return out + ("\nClic: seleccionarlas. Otra vez: ir a la siguiente." if int(r["count"]) > 0 else "")


## El primer clic mira a la primera; los siguientes en la misma fila, a la siguiente que esté en otra casilla.
func _on_pressed(kind: String, ids: Array[int], stops: Array) -> void:
	_step = _step + 1 if kind == _last_kind else 0
	_last_kind = kind
	troops_requested.emit(ids, int(stops[_step % stops.size()]))


func _portrait(kind: String, session: GameSession) -> Texture2D:
	var key: String = VisualState.portrait_key(kind, session.civ_of(), session.age_of(), art, session.data.sprite_kind(kind, session.civ_of()))
	if key != "":
		return art.portrait_texture(key, session.state.color_of(session.me, session.data), PORTRAIT_PX)
	key = session.data.portrait_key(kind)
	return art.get_texture(key) if art.has_entry(key) else null


func _hp_bar(part: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.01
	bar.value = part
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.7) if side == "background" else Color(0.85, 0.25, 0.2).lerp(Color(0.35, 0.8, 0.35), part)
		bar.add_theme_stylebox_override(side, style)
	return bar


func _add_label(to: Control, text: String, color: Color, width: int) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(width, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	to.add_child(l)
	return l


func _flat_button(node_name: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 1, 1, 0.12 if st == "hover" else 0.2 if st == "pressed" else 0.0)
		b.add_theme_stylebox_override(st, style)
	return b
