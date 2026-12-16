class_name TurnAnimator
extends RefCounted
## Animación de un turno resuelto (FR-021/022/033). Cola PURA construida desde los eventos de
## `turn_resolved`: todas las unidades se mueven a la vez, a velocidad constante, y al terminar
## su ruta hacen su acción y muestran textos y efectos. No toca la simulación ni el árbol de
## escenas: la posición del mundo se obtiene con un `Callable` (casilla -> Vector2).
##
## Cada paso: `{unit_id, cells, path_points, length, move_time, action, carry, effects[], popups[]}`.
## `unit_id = -1` agrupa textos de eventos sin unidad.

const SPEEDS: Array[String] = ["normal", "fast", "skip"]
## Velocidad de marcha en px/s cuando hay tiempo de sobra (4 casillas ≈ 144 px).
const WALK_SPEED := 150.0
## Parte del tiempo total reservada a la acción y a los textos tras caminar.
const WORK_FRACTION := 0.3
## Tope de la fase de acción/textos en segundos.
const WORK_MAX := 0.6
## Texto al terminar cada edificio (mismos nombres que los botones de construir).
const BUILT_TEXTS := {
	"house": "¡Casa terminada!",
	"lumber_camp": "¡Campamento maderero terminado!",
	"mill": "¡Molino terminado!",
	"farm": "¡Granja terminada!",
	"mining_camp": "¡Campamento minero terminado!",
	"barracks": "¡Cuartel terminado!",
}

var steps: Array[Dictionary] = []
var speed: String = "normal"
## Duración total de la animación (0 con `skip`).
var duration: float = 0.0
var move_phase: float = 0.0
var time: float = 0.0
var _by_unit: Dictionary = {}


## Construye la animación. `unit_hints` = {unit_id: {"carry": tipo}} con la carga final de la
## unidad (la sabe quien dibuja, no los eventos); `total_seconds` sale de `visual_states.json`.
static func build(events: Array[Dictionary], cell_to_world: Callable, speed_name: String,
		total_seconds: float, unit_hints: Dictionary = {}) -> TurnAnimator:
	var a := TurnAnimator.new()
	a.speed = speed_name
	var order: Array[int] = []
	var raw: Dictionary = {}
	for ev in events:
		var uid: int = event_unit(ev)
		if not raw.has(uid):
			raw[uid] = _new_step(uid)
			order.append(uid)
		_apply_event(raw[uid], ev, cell_to_world)
	order.sort()
	for uid in order:
		var st: Dictionary = raw[uid]
		var hint: Dictionary = unit_hints.get(uid, {})
		if String(st["carry"]) == "" and not bool(st["_work"]) and not (st["cells"] as Array).is_empty():
			st["carry"] = String(hint.get("carry", ""))
		_finish_step(st, cell_to_world)
		a.steps.append(st)
		a._by_unit[uid] = st
	a._schedule(maxf(total_seconds, 0.0))
	return a


## Unidad a la que anima un evento: la que se mueve, la que golpea (`attacked`) o la que muere (`died`).
static func event_unit(ev: Dictionary) -> int:
	match String(ev["type"]):
		"attacked":
			return int(ev["attacker_id"])
		"died":
			return int(ev["victim_id"])
	return int(ev.get("unit_id", -1))


static func _new_step(uid: int) -> Dictionary:
	return {"unit_id": uid, "cells": [], "path_points": [], "length": 0.0, "move_time": 0.0,
		"action": "walk", "carry": "", "effects": [], "popups": [], "_work": false}


static func _apply_event(st: Dictionary, ev: Dictionary, cell_to_world: Callable) -> void:
	match String(ev["type"]):
		"moved":
			var cells: Array = [ev["from"]]
			cells.append_array(ev["path"])
			st["cells"] = cells
		"gathered":
			st["_work"] = true
			st["action"] = gather_action(String(ev["resource_type"]), int(ev.get("resource_id", 0)))
			st["popups"].append({"pos": cell_to_world.call(ev["pos"]), "text": "+%d" % int(ev["amount"]),
				"color": IsoMapView.RESOURCE_COLORS[String(ev["resource_type"])].lightened(0.4)})
			var fx: String = WorldEffects.type_for_action(String(st["action"]))
			if fx != "":
				st["effects"].append({"type": fx, "pos": cell_to_world.call(ev["pos"])})
		"deposited":
			st["_work"] = true
			st["action"] = "deposit"
			st["carry"] = String(ev["resource_type"])
			st["popups"].append({"pos": cell_to_world.call(ev["pos"]), "text": WorldMarkers.deposit_text(String(ev["resource_type"]), int(ev["amount"])),
				"color": Color(1, 1, 1), "icon": "icon/" + String(ev["resource_type"]),
				"resource_type": String(ev["resource_type"])})
		"built":
			st["popups"].append({"pos": cell_to_world.call(ev["pos"]), "text": BUILT_TEXTS.get(String(ev.get("kind", "")), "¡Obra terminada!"),
				"color": Color(1.0, 0.9, 0.5)})
			st["effects"].append({"type": "dust", "pos": cell_to_world.call(ev["pos"])})
		"attacked":
			st["_work"] = true
			st["action"] = "attack"
			st["face"] = (ev["to"] as Vector2i) - (ev["from"] as Vector2i)
			st["popups"].append({"pos": cell_to_world.call(ev["to"]), "text": "-%d" % int(ev["damage"]),
				"color": Color(1.0, 0.4, 0.35)})
		"died":
			st["_work"] = true
			st["action"] = "die"
			st["cells"] = [ev["pos"]]
		"spawned":
			st["cells"] = [ev["pos"]]
			st["effects"].append({"type": "dust", "pos": cell_to_world.call(ev["pos"])})
			st["popups"].append({"pos": cell_to_world.call(ev["pos"]), "text": "¡Nuevo aldeano!",
				"color": Color(0.6, 1.0, 0.6)})


## Animación de trabajo según el recurso (id -1 = granja).
static func gather_action(resource_type: String, resource_id: int) -> String:
	match resource_type:
		"wood":
			return "chop"
		"food":
			return "farm" if resource_id < 0 else "berries"
		_:
			return "mine"


static func _finish_step(st: Dictionary, cell_to_world: Callable) -> void:
	var pts: Array = []
	for c: Vector2i in st["cells"]:
		pts.append(cell_to_world.call(c))
	st["path_points"] = pts
	var len_px: float = 0.0
	for i in range(1, pts.size()):
		len_px += (pts[i - 1] as Vector2).distance_to(pts[i])
	st["length"] = len_px


## Reparte el tiempo: ruta más larga a velocidad v (no menor que WALK_SPEED) de modo que
## movimiento + acción ≤ `total`. Todas las unidades arrancan en t=0 y comparten v.
func _schedule(total: float) -> void:
	duration = 0.0
	if total <= 0.0 or steps.is_empty():
		for st in steps:
			st["move_time"] = 0.0
		return
	var work: float = minf(total * WORK_FRACTION, WORK_MAX)
	var longest: float = 0.0
	var any_work: bool = false
	for st in steps:
		longest = maxf(longest, float(st["length"]))
		any_work = any_work or not (st["popups"] as Array).is_empty() or not (st["effects"] as Array).is_empty() \
			or bool(st["_work"])
	var v: float = WALK_SPEED
	if longest > 0.0:
		v = maxf(WALK_SPEED, longest / (total - work))
	move_phase = longest / v if longest > 0.0 else 0.0
	for st in steps:
		st["move_time"] = float(st["length"]) / v
	duration = move_phase + (work if any_work else 0.0)
	duration = minf(duration, total)
	move_phase = minf(move_phase, duration)


## Segundos desde que arranca el trabajo y los textos (los textos se desvanecen en `work_time()`).
func work_time() -> float:
	return maxf(duration - move_phase, 0.0)


func advance(delta: float) -> void:
	time = minf(time + delta, duration)


func skip() -> void:
	time = duration


func is_finished() -> bool:
	return time >= duration


func has_unit(uid: int) -> bool:
	return _by_unit.has(uid)


func step_of(uid: int) -> Dictionary:
	return _by_unit.get(uid, {})


## Posición en el mundo de la unidad en el instante actual: interpola su ruta a velocidad
## constante y se queda en la última casilla al llegar. `Vector2.INF` si no tiene ruta.
func position_of(uid: int) -> Vector2:
	var st: Dictionary = _by_unit.get(uid, {})
	if st.is_empty() or (st["path_points"] as Array).is_empty():
		return Vector2.INF
	var pts: Array = st["path_points"]
	var mt: float = float(st["move_time"])
	if mt <= 0.0 or time >= mt:
		return pts[pts.size() - 1]
	var dist: float = float(st["length"]) * (time / mt)
	return _point_at(pts, dist)[0]


## Vector lógico de casilla (-1..1 por eje) del tramo que recorre la unidad ahora (cero si parada).
func facing_of(uid: int) -> Vector2i:
	var st: Dictionary = _by_unit.get(uid, {})
	var pts: Array = st.get("path_points", [])
	if pts.size() < 2:
		return Vector2i.ZERO
	var cells: Array = st["cells"]
	var mt: float = float(st["move_time"])
	var seg: int = pts.size() - 2
	if mt > 0.0 and time < mt:
		seg = _point_at(pts, float(st["length"]) * (time / mt))[1]
	elif mt <= 0.0:
		return Vector2i.ZERO
	var d: Vector2i = (cells[seg + 1] as Vector2i) - (cells[seg] as Vector2i)
	return Vector2i(signi(d.x), signi(d.y))


## Hacia dónde mira un golpe (vector de casilla hacia su objetivo); cero si no golpea.
func strike_facing_of(uid: int) -> Vector2i:
	var f: Vector2i = _by_unit.get(uid, {}).get("face", Vector2i.ZERO)
	return Vector2i(signi(f.x), signi(f.y))


## Progreso 0..1 de la fase de acción (golpe, muerte): para animaciones que no se repiten.
func work_progress() -> float:
	if time < move_phase:
		return 0.0
	return clampf((time - move_phase) / maxf(work_time(), 0.0001), 0.0, 1.0)


## Animación a mostrar ahora: caminar (con carga si la hay) durante la marcha y la acción después.
func anim_of(uid: int) -> String:
	var st: Dictionary = _by_unit.get(uid, {})
	if st.is_empty():
		return "idle"
	var walking: bool = float(st["move_time"]) > 0.0 and time < float(st["move_time"])
	if walking:
		return "walk_" + String(st["carry"]) if String(st["carry"]) != "" else "walk"
	if bool(st["_work"]) and String(st["action"]) != "deposit":
		return String(st["action"])
	return "idle"


## Efectos activos (polvo, etc.) con su progreso 0..1 en la fase de trabajo.
func active_effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if time < move_phase:
		return out
	var wt: float = maxf(work_time(), 0.0001)
	var t: float = clampf((time - move_phase) / wt, 0.0, 1.0)
	for st in steps:
		for e: Dictionary in st["effects"]:
			out.append({"type": e["type"], "pos": e["pos"], "t": t})
	return out


## Textos activos con progreso 0..1 (solo en la fase de trabajo).
func active_popups() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if time < move_phase:
		return out
	var wt: float = maxf(work_time(), 0.0001)
	var t: float = clampf((time - move_phase) / wt, 0.0, 1.0)
	for st in steps:
		for p: Dictionary in st["popups"]:
			out.append({"pos": p["pos"], "text": p["text"], "color": p["color"], "t": t,
				"icon": p.get("icon", ""), "resource_type": p.get("resource_type", "")})
	return out


## Punto a `dist` px del inicio y índice del tramo.
static func _point_at(pts: Array, dist: float) -> Array:
	var left: float = dist
	for i in range(1, pts.size()):
		var seg: float = (pts[i - 1] as Vector2).distance_to(pts[i])
		if left <= seg or i == pts.size() - 1:
			var f: float = 0.0 if seg <= 0.0 else clampf(left / seg, 0.0, 1.0)
			return [(pts[i - 1] as Vector2).lerp(pts[i], f), i - 1]
		left -= seg
	return [pts[0], 0]
