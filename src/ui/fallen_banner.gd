class_name FallenBanner
extends VBoxContainer
## Aviso grande, arriba en el centro, de quién acaba de quedar fuera de la partida: la calavera y su nombre, con su color.
## Se va solo y no tapa los clics. Quién ha caído se saca del estado, no de los eventos: así vale igual para quien cae al
## acabar el turno y para quien se rinde en red a mitad de uno.

const SECONDS := 6.0
const FADE := 0.6

## Los que han caído en el turno `_turn`, para las novedades.
var _latest: Array[String] = []
var _known: Array[String] = []
var _turn: int = 0


## Qué ha pasado con `who`, visto por `me`.
static func text(state: GameState, data: GameData, who: String, me: String) -> String:
	if who == me:
		return "Has quedado fuera de la partida"
	var many: bool = state.named_after_civ(who, data)
	var name: String = state.name_of(who, data)
	var what: Array = ["se rinden", "se rinde"] if TurnResolver.resigns(state, who) \
		else ["quedan fuera de la partida", "queda fuera de la partida"]
	return "Los %s %s" % [name.to_lower(), what[0]] if many else "%s %s" % [name, what[1]]


## Líneas para las novedades del turno: en rojo si era un aliado. No llevan a ningún sitio.
static func rows(state: GameState, data: GameData, fallen: Array[String], me: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cells: Array[Vector2i] = []
	for who in fallen:
		out.append({"text": "{death} %s" % ("Tú" if who == me else state.name_of(who, data)), "bad": state.allied(who, me),
			"help": text(state, data, who, me), "cells": cells})
	return out


func _init() -> void:
	name = "FallenBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)


## Los que ya estaban fuera al empezar a mirar no son novedad.
func start(state: GameState) -> void:
	_known = state.eliminated.duplicate()
	_latest = []
	_turn = state.turn


## Los que han caído desde la última vez. Si se han saltado turnos (volver a una partida en red), no se cuenta lo de entonces.
func take(state: GameState) -> Array[String]:
	var out: Array[String] = state.eliminated.filter(func(who: String) -> bool: return not _known.has(who))
	if state.turn != _turn:
		_latest = []
	if state.turn > _turn + 1:
		out.clear()
	_turn = state.turn
	_known = state.eliminated.duplicate()
	_latest.append_array(out)
	return out


func latest() -> Array[String]:
	return _latest


func announce(state: GameState, data: GameData, fallen: Array[String], me: String) -> void:
	for who in fallen:
		var line: PanelContainer = _line(text(state, data, who, me), state.color_of(who, data))
		add_child(line)
		UiAnim.pop_in(line)
		var tw: Tween = line.create_tween()
		tw.tween_interval(SECONDS)
		tw.tween_property(line, "modulate:a", 0.0, FADE)
		tw.tween_callback(line.queue_free)


func _line(what: String, color: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style: StyleBoxFlat = HudStyle.plate()
	style.set_content_margin_all(10.0)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.set_border_width_all(2)
	style.border_color = color
	box.add_theme_stylebox_override("panel", style)
	var label := IconText.new(24)
	label.show_text("{death}  " + what, color.lightened(0.35))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box
