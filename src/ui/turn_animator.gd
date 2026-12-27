class_name TurnAnimator
extends RefCounted
## Animación de un turno resuelto (FR-021/022/033). Cola PURA construida desde los eventos de
## `turn_resolved`: todas las unidades se mueven a la vez **por pasos** (#243, parte 2): cada paso de la
## simulación dura lo mismo para todas, así que en el instante `k · step_time` cada unidad está en la casilla
## del paso `k` (`cells[k]`), igual que en la resolución. El golpe sale en el paso en que se apuntó (evento
## `attacked` con `step`); el resto de acciones, textos y efectos, al acabar de andar. No toca la simulación
## ni el árbol de escenas: la posición del mundo se obtiene con un `Callable` (casilla -> Vector2).
##
## Cada entrada: `{unit_id, cells, path_points, length, move_time, action, carry, effects[]}` y, si golpea,
## `strike_step` (paso del golpe), `face` y `shot`. `unit_id = -1` agrupa textos de eventos sin unidad.

const SPEEDS: Array[String] = ["normal", "fast", "skip"]
## Duración de un paso (una casilla) cuando hay tiempo de sobra; con muchos pasos se acorta para caber.
const STEP_TIME := 0.25
## Parte del tiempo total reservada a la acción y a los textos tras caminar.
const WORK_FRACTION := 0.3
## Tope de la fase de acción/textos en segundos.
const WORK_MAX := 0.6

var steps: Array[Dictionary] = []
var speed: String = "normal"
## Duración total de la animación (0 con `skip`).
var duration: float = 0.0
var move_phase: float = 0.0
## Segundos que dura cada paso (todas las unidades a la vez).
var step_time: float = 0.0
## Segundos que dura una acción (golpe, muerte, trabajo).
var action_time: float = 0.0
var time: float = 0.0
var _by_unit: Dictionary = {}
## Combate golpe a golpe: `n` del evento -> paso en que sale. Vacío = cada uno en el paso en que se resolvió.
var _blow_step: Dictionary = {}


## Construye la animación. `unit_hints` = {unit_id: {"carry": tipo}} con la carga final de la
## unidad (la sabe quien dibuja, no los eventos); `total_seconds` sale de `visual_states.json`.
static func build(events: Array[Dictionary], cell_to_world: Callable, speed_name: String,
		total_seconds: float, unit_hints: Dictionary = {}, one_by_one: bool = false) -> TurnAnimator:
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
	for st in a.steps:
		a._place_strike(st, cell_to_world)
	if one_by_one:
		a._line_up(events, cell_to_world)
	else:
		a._place_deaths(events)
	a._schedule(maxf(total_seconds, 0.0))
	a.sync_blows()
	return a


## Unidad a la que anima un evento: la que se mueve, la que golpea (`attacked`) o la que muere (`died`).
static func event_unit(ev: Dictionary) -> int:
	match String(ev["type"]):
		"attacked":
			return int(ev["attacker_id"])
		"died":
			return int(ev["victim_id"])
	return int(ev.get("unit_id", -1))


## Los sucesos tal y como se enseñan: quien muere en el turno no acaba su paseo. Se queda en la casilla en la que da o recibe su
## último golpe y cae ahí; los golpes, la caída, la cámara y el sonido van a esa casilla. No cambia `events` (la simulación
## resuelve los golpes después de andar, así que sus sucesos traen el recorrido entero).
static func halt_fallen(events: Array[Dictionary]) -> Array[Dictionary]:
	var halt: Dictionary = {} # caído -> pasos que llega a andar
	for ev in events:
		if String(ev["type"]) == "died":
			halt[int(ev["victim_id"])] = -1
	var down: Dictionary = {} # a quienes ya han tumbado los golpes: el disparo de una torre, que va después, no cuenta
	for ev in events:
		if not String(ev["type"]) in ["attacked", "defense_shot"] or ev.has("counter"):
			continue
		var victim: int = int(ev.get("victim_id", -1))
		if String(ev["type"]) == "defense_shot" and down.has(victim):
			continue
		if victim >= 0 and int(ev.get("hp", 1)) <= 0:
			down[victim] = true
		var step: int = int(ev.get("step", -1))
		for uid: int in [event_unit(ev), victim]:
			if halt.has(uid):
				halt[uid] = maxi(int(halt[uid]), step if step >= 0 else 1 << 20) # sin paso: donde acaba
	var out: Array[Dictionary] = []
	var left: Dictionary = halt.duplicate()
	var fell: Dictionary = {} # caído que no acaba su paseo -> casilla en la que se queda
	for ev in events:
		var uid: int = int(ev.get("unit_id", -1))
		if String(ev["type"]) != "moved" or int(halt.get(uid, -1)) < 0:
			out.append(ev)
			continue
		var path: Array = ev["path"]
		var steps_left: int = left[uid]
		left[uid] = maxi(steps_left - path.size(), 0)
		if path.size() <= steps_left:
			out.append(ev)
			continue
		if not fell.has(uid):
			fell[uid] = path[steps_left - 1] if steps_left > 0 else ev["from"]
		if steps_left > 0:
			var short: Dictionary = ev.duplicate()
			short["path"] = path.slice(0, steps_left)
			short["to"] = fell[uid]
			out.append(short)
	if fell.is_empty():
		return events
	# El trabajo al que iba tampoco se ve.
	out = out.filter(func(ev: Dictionary) -> bool:
		return not (String(ev["type"]) in ["gathered", "deposited"] and fell.has(int(ev["unit_id"]))))
	for i in out.size():
		var type: String = String(out[i]["type"])
		if not type in ["attacked", "defense_shot", "died"]:
			continue
		var ev: Dictionary = out[i].duplicate()
		var victim: int = int(ev.get("victim_id", -1))
		if fell.has(victim):
			ev["pos" if type == "died" else "to"] = fell[victim]
		out[i] = ev
	return out


static func _new_step(uid: int) -> Dictionary:
	return {"unit_id": uid, "cells": [], "path_points": [], "length": 0.0, "move_time": 0.0,
		"action": "walk", "carry": "", "effects": [], "_work": false}


static func _apply_event(st: Dictionary, ev: Dictionary, cell_to_world: Callable) -> void:
	match String(ev["type"]):
		"moved":
			# Una casilla por paso; si la unidad tiene varios tramos, se encadenan.
			var cells: Array = st["cells"]
			if cells.is_empty() or st.has("_died") or cells[cells.size() - 1] != ev["from"]:
				cells = [ev["from"]]
			cells.append_array(ev["path"])
			st["cells"] = cells
		"gathered":
			st["_work"] = true
			st["action"] = gather_action(String(ev["resource_type"]), int(ev.get("resource_id", 0)))
			var fx: String = WorldEffects.type_for_action(String(st["action"]))
			if fx != "":
				st["effects"].append({"type": fx, "pos": cell_to_world.call(ev["pos"])})
		"deposited":
			st["_work"] = true
			st["action"] = "deposit"
			st["carry"] = String(ev["resource_type"])
		"built":
			st["effects"].append({"type": "dust", "pos": cell_to_world.call(ev["pos"])})
		"attacked":
			st["_work"] = true
			st["action"] = "attack"
			st["face"] = (ev["to"] as Vector2i) - (ev["from"] as Vector2i)
			st["strike_step"] = int(ev.get("step", -1))
			st["strike_from"] = ev["from"]
			st["strike_to"] = ev["to"]
			st["victim"] = int(ev.get("victim_id", -1))
			if bool(ev.get("ranged", false)):
				# Disparo (#221): una flecha de la casilla del tirador a la del objetivo.
				st["shot"] = {"from": cell_to_world.call(ev["from"]), "to": cell_to_world.call(ev["to"])}
		"died":
			st["_work"] = true
			st["action"] = "die"
			var cells: Array = st["cells"]
			if cells.is_empty():
				cells = [ev["pos"]]
			elif cells[cells.size() - 1] != ev["pos"]:
				cells.append(ev["pos"])
			st["cells"] = cells
			st["_died"] = true
		"spawned", "came_out":
			st["cells"] = [ev["pos"]]
			st["effects"].append({"type": "dust", "pos": cell_to_world.call(ev["pos"])})


## Golpes de un turno en el orden en que se cuentan: cada uno y, detrás, la respuesta de quien lo recibe. Los que salen a la vez
## (un disparo que da a varios, o todos los que atacan al mismo edificio) van en el mismo grupo. Van por el paso en que se dieron;
## las torres, que apuntan al final, las últimas.
static func blow_groups(events: Array[Dictionary]) -> Array[Array]:
	var out: Array[Array] = []
	var answers: Array[Dictionary] = []
	var sieges: Dictionary = {} # edificio atacado -> su grupo
	for ev in events:
		if ev.has("counter"):
			answers.append(ev)
		elif String(ev["type"]) == "attacked" and ev.has("building_id"):
			if sieges.has(ev["building_id"]):
				(sieges[ev["building_id"]] as Array).append(ev)
			else:
				sieges[ev["building_id"]] = [ev]
				out.append(sieges[ev["building_id"]])
		elif String(ev["type"]) == "defense_shot" or (String(ev["type"]) == "attacked" \
				and (out.is_empty() or int(out[-1][0].get("attacker_id", -1)) != int(ev["attacker_id"]))):
			out.append([ev])
		elif String(ev["type"]) == "attacked":
			out[-1].append(ev)
	var when: Dictionary = {} # golpe que abre el grupo -> [paso, puesto]
	for i in out.size():
		var steps_of: Array = out[i].map(func(ev: Dictionary) -> int: return int(ev.get("step", -1)))
		when[out[i][0]] = [1 << 20 if steps_of.has(-1) else int(steps_of.max()), i]
	out.sort_custom(func(a: Array, b: Array) -> bool: return when[a[0]] < when[b[0]])
	for answer in answers:
		var at: int = out.size()
		for i in out.size():
			if not out[i][0].has("counter") and int(out[i][0].get("attacker_id", -1)) == int(answer.get("victim_id", -2)) \
					and out[i].any(func(ev: Dictionary) -> bool: return int(ev.get("victim_id", -1)) == int(answer["attacker_id"])):
				at = i + 1
				break
		out.insert(at, [answer])
	return out


## Pasos entre un golpe y el siguiente: menos si hay muchos.
static func blow_gap(count: int) -> int:
	return 5 if count <= 6 else (4 if count <= 12 else 3)


## Pasos que se queda quieto quien da un golpe y quien lo recibe, para que se vea entero antes de que siga andando o caiga.
const HOLD_GIVEN := 3
const HOLD_TAKEN := 2


## Coloca los golpes uno detrás de otro. Cada uno sale con los dos en la casilla en la que estaban cuando se dio: andan hasta ella,
## esperan a que les toque y después siguen su camino; quien muere cae tras su último golpe.
func _line_up(events: Array[Dictionary], cell_to_world: Callable) -> void:
	var groups: Array[Array] = blow_groups(events)
	var at: int = 0
	var index: Dictionary = {} # unidad -> por qué casilla de su recorrido va
	var free: Dictionary = {} # unidad -> paso del reloj en el que puede seguir
	var shown: Dictionary = {} # unidad -> casilla en cada paso del reloj, con las esperas
	for st in steps:
		st.erase("strike_step")
		st.erase("shot")
	for group in groups:
		var goes: Dictionary = {} # unidad -> casilla de su recorrido en la que da o recibe este golpe
		for ev: Dictionary in group:
			for uid: int in [event_unit(ev), int(ev.get("victim_id", -1))]:
				if uid < 0 or not _by_unit.has(uid):
					continue
				var now: int = int(index.get(uid, 0))
				goes[uid] = maxi(int(goes.get(uid, now)), now if ev.has("counter") else _step_in_walk(uid, ev))
		for uid: int in goes:
			at = maxi(at, int(free.get(uid, 0)) + int(goes[uid]) - int(index.get(uid, 0)))
		for uid: int in goes:
			_walk_to(uid, goes[uid], index, free, shown)
		for ev: Dictionary in group:
			_blow_step[int(ev["n"])] = at
			var by: int = event_unit(ev)
			var st: Dictionary = _by_unit[by]
			var from: Vector2i = _cell_at(by, index, ev["from"])
			var to: Vector2i = _cell_at(int(ev.get("victim_id", -1)), index, ev["to"])
			var blow: Dictionary = {"step": at, "face": to - from}
			if bool(ev.get("ranged", false)) or String(ev["type"]) == "defense_shot":
				blow["shot"] = {"from": cell_to_world.call(from), "to": cell_to_world.call(to)}
			if not st.has("blows"):
				st["blows"] = []
			st["blows"].append(blow)
			free[int(ev.get("victim_id", -1))] = maxi(int(free.get(int(ev.get("victim_id", -1)), 0)), at + HOLD_TAKEN)
			free[by] = at + HOLD_GIVEN
		at += blow_gap(groups.size())
	for st in steps:
		var uid: int = int(st["unit_id"])
		if st.has("_died"):
			st["die_step"] = int(free.get(uid, at))
		if index.has(uid) and not (st["cells"] as Array).is_empty():
			var end: int = (st["cells"] as Array).size() - 1
			if not st.has("_died") and int(index[uid]) < end:
				_walk_to(uid, end, index, free, shown)
			st["cells"] = shown[uid]
			_finish_step(st, cell_to_world)


## Casilla de su recorrido en la que está `uid` cuando se da el golpe `ev`.
func _step_in_walk(uid: int, ev: Dictionary) -> int:
	var end: int = maxi((_by_unit[uid]["cells"] as Array).size() - 1, 0)
	var step: int = int(ev.get("step", -1))
	return end if step < 0 else mini(step, end)


## Hace andar a `uid` hasta la casilla `to` de su recorrido, esperando antes donde está hasta que quede libre.
func _walk_to(uid: int, to: int, index: Dictionary, free: Dictionary, shown: Dictionary) -> void:
	var cells: Array = _by_unit[uid]["cells"]
	var from: int = int(index.get(uid, 0))
	index[uid] = to
	if cells.is_empty():
		return
	if not shown.has(uid):
		shown[uid] = [cells[0]]
	var out: Array = shown[uid]
	if to > from:
		while out.size() <= int(free.get(uid, 0)):
			out.append(out[-1])
		out.append_array(cells.slice(from + 1, to + 1))


## Casilla en la que está `uid` mientras duran sus golpes.
func _cell_at(uid: int, index: Dictionary, fallback: Vector2i) -> Vector2i:
	var cells: Array = _by_unit.get(uid, {}).get("cells", [])
	return fallback if uid < 0 or cells.is_empty() else cells[mini(int(index.get(uid, cells.size() - 1)), cells.size() - 1)]


## Sin golpe a golpe: quien muere da antes el suyo, si lo da, y cae tras el último que da o recibe.
func _place_deaths(events: Array[Dictionary]) -> void:
	for ev in events:
		if not String(ev["type"]) in ["attacked", "defense_shot"]:
			continue
		var victim: Dictionary = _by_unit.get(int(ev.get("victim_id", -1)), {})
		if victim.has("_died"):
			victim["die_step"] = maxi(int(victim.get("die_step", 0)), _step_in_walk(int(ev["victim_id"]), ev) + HOLD_TAKEN)
	for st in steps:
		if st.has("_died") and st.has("strike_step"):
			var blow: Dictionary = {"step": st["strike_step"], "face": st["face"]}
			if st.has("shot"):
				blow["shot"] = st["shot"]
			st["blows"] = [blow]
			st["die_step"] = maxi(int(st.get("die_step", 0)), int(st["strike_step"]) + HOLD_GIVEN)


## Deja en cada unidad con varios golpes, o que pega y muere, lo que le toca ahora.
func sync_blows() -> void:
	for st in steps:
		if not st.has("blows"):
			continue
		var now: Dictionary = st["blows"][0]
		for blow: Dictionary in st["blows"]:
			if time >= step_time * float(blow["step"]):
				now = blow
		st["strike_step"] = now["step"]
		st["face"] = now["face"]
		if now.has("shot"):
			st["shot"] = now["shot"]
		else:
			st.erase("shot")
		st["action"] = "die" if st.has("_died") and time >= step_time * float(st["die_step"]) else "attack"


## Instante en que empieza el golpe del evento `ev`.
func blow_start(ev: Dictionary) -> float:
	var n: int = int(ev.get("n", -1))
	return step_time * float(_blow_step[n]) if _blow_step.has(n) else _strike_start(event_unit(ev))


## Instante del golpe de `uid` sin golpe a golpe: el de quien muere después cuenta aunque ya esté cayendo.
func _strike_start(uid: int) -> float:
	var st: Dictionary = _by_unit.get(uid, {})
	return step_time * float(st["blows"][0]["step"]) if st.has("blows") else action_start(uid)


## ¿Ha llegado ya el golpe `hit` (`IsoMapView._hit_of`)? A distancia, cuando acaba el vuelo.
func landed(hit: Dictionary) -> bool:
	var at: float = 0.95 if hit["ranged"] else 0.5
	if _blow_step.has(hit["n"]):
		return time >= step_time * float(_blow_step[hit["n"]]) + action_time * at
	return hit["attacker"] < 0 or time >= duration or time >= _strike_start(hit["attacker"]) + action_time * at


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


## Paso del golpe de `st` (sin `step` en el evento, al acabar de andar) y casilla en la que está su víctima
## en ese paso, para mirar y disparar hacia donde está entonces y no hacia donde acaba el turno.
func _place_strike(st: Dictionary, cell_to_world: Callable) -> void:
	if not st.has("strike_from"):
		return
	var own: Array = st["cells"]
	var k: int = int(st["strike_step"])
	if k < 0:
		k = maxi(own.size() - 1, 0)
	st["strike_step"] = k
	var from: Vector2i = st["strike_from"]
	var to: Vector2i = st["strike_to"]
	var victim: Dictionary = _by_unit.get(int(st["victim"]), {})
	var vcells: Array = victim.get("cells", [])
	if not vcells.is_empty():
		to = vcells[mini(k, vcells.size() - 1)]
	st["face"] = to - from
	if st.has("shot"):
		st["shot"]["to"] = cell_to_world.call(to)


## Reparte el tiempo por pasos: todos los pasos duran `step_time` (como mucho STEP_TIME) de modo que
## pasos + acción ≤ `total`. Todas las unidades arrancan en t=0; la del paso `k` está en `cells[k]` en
## `k · step_time`. El golpe del paso `k` empieza en `k · step_time` y dura `action_time`.
func _schedule(total: float) -> void:
	duration = 0.0
	step_time = 0.0
	action_time = 0.0
	if total <= 0.0 or steps.is_empty():
		for st in steps:
			st["move_time"] = 0.0
		return
	var work: float = minf(total * WORK_FRACTION, WORK_MAX)
	var most: int = 0
	var any_work: bool = false
	for st in steps:
		most = maxi(most, maxi((st["cells"] as Array).size() - 1, maxi(int(st.get("strike_step", 0)), int(st.get("die_step", 0)))))
		if st.has("blows"):
			most = maxi(most, int(st["blows"][-1]["step"]))
		any_work = any_work or not (st["effects"] as Array).is_empty() \
			or bool(st["_work"])
	if most > 0:
		step_time = minf(STEP_TIME, (total - work) / float(most))
	move_phase = step_time * float(most)
	for st in steps:
		st["move_time"] = step_time * float(maxi((st["cells"] as Array).size() - 1, 0))
	action_time = work if any_work else 0.0
	duration = minf(move_phase + action_time, total)
	move_phase = minf(move_phase, duration)


## Segundos desde que arranca el trabajo y los textos (los textos se desvanecen en `work_time()`).
func work_time() -> float:
	return maxf(duration - move_phase, 0.0)


func advance(delta: float) -> void:
	time = minf(time + delta, duration)
	sync_blows()


func skip() -> void:
	time = duration
	sync_blows()


func is_finished() -> bool:
	return time >= duration


func has_unit(uid: int) -> bool:
	return _by_unit.has(uid)


func step_of(uid: int) -> Dictionary:
	return _by_unit.get(uid, {})


## Paso (0..N) en el que va la animación ahora, con decimales: 2,5 = a medio camino del paso 2 al 3.
func step_now() -> float:
	if step_time <= 0.0:
		return 0.0
	return minf(time, move_phase) / step_time


## Casilla de la unidad en el paso `k` (la última si ya ha acabado de andar); (-1,-1) si no tiene ruta.
func cell_at_step(uid: int, k: int) -> Vector2i:
	var cells: Array = _by_unit.get(uid, {}).get("cells", [])
	if cells.is_empty():
		return Vector2i(-1, -1)
	return cells[clampi(k, 0, cells.size() - 1)]


## Posición en el mundo de la unidad en el instante actual: cada paso (una casilla) dura lo mismo y se
## queda en la última casilla al llegar. `Vector2.INF` si no tiene ruta.
func position_of(uid: int) -> Vector2:
	var st: Dictionary = _by_unit.get(uid, {})
	if st.is_empty() or (st["path_points"] as Array).is_empty():
		return Vector2.INF
	var pts: Array = st["path_points"]
	var mt: float = float(st["move_time"])
	if mt <= 0.0 or time >= mt:
		return pts[pts.size() - 1]
	var s: float = step_now()
	var i: int = mini(int(s), pts.size() - 2)
	return (pts[i] as Vector2).lerp(pts[i + 1], clampf(s - float(i), 0.0, 1.0))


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
		seg = mini(int(step_now()), pts.size() - 2)
	elif mt <= 0.0:
		return Vector2i.ZERO
	while seg > 0 and cells[seg + 1] == cells[seg]: # parada: mira hacia donde iba
		seg -= 1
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


## Instante en que empieza la acción de la unidad: el golpe, en su paso; el resto, al acabar de andar todos.
func action_start(uid: int) -> float:
	var st: Dictionary = _by_unit.get(uid, {})
	if st.has("strike_step") and String(st["action"]) == "attack":
		return step_time * float(st["strike_step"])
	if st.has("die_step"):
		return step_time * float(st["die_step"])
	return move_phase


## ¿Está golpeando ya la unidad (su paso de golpe ha llegado)?
func is_striking(uid: int) -> bool:
	var st: Dictionary = _by_unit.get(uid, {})
	return String(st.get("action", "")) == "attack" and st.has("strike_step") and time >= action_start(uid)


## Progreso 0..1 de la acción de la unidad (golpe en su paso; muerte y trabajo al acabar de andar), para las
## animaciones que no se repiten.
func action_progress(uid: int) -> float:
	var start: float = action_start(uid)
	if time < start:
		return 0.0
	var length: float = action_time if action_time > 0.0 else work_time()
	return clampf((time - start) / maxf(length, 0.0001), 0.0, 1.0)


## Animación a mostrar ahora: caminar (con carga si la hay) durante la marcha y la acción después.
func anim_of(uid: int) -> String:
	var st: Dictionary = _by_unit.get(uid, {})
	if st.is_empty():
		return "idle"
	var on_the_way: bool = float(st["move_time"]) > 0.0 and time < float(st["move_time"])
	var k: int = int(step_now())
	if on_the_way and k + 1 < (st["cells"] as Array).size() and st["cells"][k] != st["cells"][k + 1]:
		return "walk_" + String(st["carry"]) if String(st["carry"]) != "" else "walk"
	if String(st["action"]) == "attack":
		return "attack" if is_striking(uid) and (_blow_step.is_empty() or action_progress(uid) < 1.0) else "idle" # el golpe sale en su paso
	if String(st["action"]) == "die" and time < action_start(uid): # espera en pie a que le toque caer
		return "idle"
	if bool(st["_work"]) and String(st["action"]) != "deposit" and (not on_the_way or String(st["action"]) == "die"):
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


## Parte de la fase de acción en que la flecha está en el aire: sale al soltar la cuerda (fotograma 3 de 4 del
## disparo) y llega justo antes de acabar la animación.
const SHOT_START := 0.40
const SHOT_END := 1.0
const SHOT_ARC := 0.18


## Disparos en el aire ahora: `{unit_id, from, to, t}` (0..1 del vuelo), con `from`/`to` en el mundo y la posición actual
## (`pos`, con arco bajo) y su dirección (`dir`, unitaria).
func active_shots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for st in steps:
		if not st.has("shot") or not is_striking(int(st["unit_id"])):
			continue
		var p: float = action_progress(int(st["unit_id"]))
		if p < SHOT_START or p >= SHOT_END:
			continue
		var t: float = (p - SHOT_START) / (SHOT_END - SHOT_START)
		var a: Vector2 = (st["shot"]["from"] as Vector2) + Vector2(0, -22)
		var b: Vector2 = (st["shot"]["to"] as Vector2) + Vector2(0, -14)
		var lift: float = minf(a.distance_to(b) * SHOT_ARC, 40.0)
		out.append({"unit_id": int(st["unit_id"]), "from": st["shot"]["from"], "to": st["shot"]["to"], "t": t,
			"pos": a.lerp(b, t) + Vector2(0, -lift * sin(PI * t)),
			"dir": (b - a + Vector2(0, -lift * PI * cos(PI * t))).normalized()})
	return out
