class_name OrderLog
extends RefCounted
## Órdenes de un jugador en un turno, para enviarlas por la red (#230, parte 3; ver docs/diseño/multijugador.md).
##
## Cada llamada de orden a `GameSession` (`order_move`, `queue_unit`...) se apunta como `{"f": nombre, "a": [args]}`
## en el orden en que se dio; las casillas van como `[x, y]`. Para resolver un turno en red, cada navegador vuelve al
## estado del inicio del turno y aplica con `apply` el registro de `player` y después el de `rival`: los dos aplican lo
## mismo en el mismo orden y llegan al mismo estado. Lo que llega de la red solo puede llamar a las órdenes de la lista
## (`FUNCS`) y con argumentos del tipo esperado; lo demás se ignora.

## Órdenes que se apuntan, con el tipo de cada argumento: ids (lista de enteros), cell ([x, y]), int, str.
const FUNCS := {
	"order_move": ["ids", "cell"],
	"cancel_orders": ["ids"],
	"order_attack_move": ["ids", "cell"],
	"order_next": ["ids", "str", "cell", "int"],
	"order_explore": ["ids"],
	"set_stance": ["ids", "str"],
	"set_guard": ["ids", "str"],
	"set_retreat": ["ids", "int"],
	"set_army": ["ids", "int"],
	"shift_work": ["str", "int"],
	"set_work_split": ["int"],
	"stop_villagers": ["int"],
	"order_site": ["str", "cell", "int"],
	"order_wall": ["cell", "cell", "int"],
	"shift_crew": ["int", "int"],
	"order_gather": ["ids", "int"],
	"order_attack": ["ids", "int"],
	"order_spare": ["int", "int"],
	"order_attack_building": ["ids", "int"],
	"queue_unit": ["int", "str"],
	"cancel_queued": ["int", "int"],
	"research_tech": ["int", "str"],
	"set_rally_point": ["int", "cell", "int"],
	"clear_rally_point": ["int"],
	"set_rally_army": ["int", "int"],
	"toggle_repeat": ["int"],
	"set_shelter": ["int"],
	"order_build": ["ids", "str", "cell"],
	"build_wall_line": ["ids", "cell", "cell"],
	"order_help_build": ["ids", "int"],
	"order_farm": ["ids", "int"],
	"cancel_construction": ["int"],
	"repair_building": ["int"],
	"clear_ruins": ["int"],
	"demolish_building": ["int"],
	"relocate_building": ["int", "cell"],
	"toggle_double": ["int"],
	"set_school": ["int", "str"],
	"name_vizier": ["str"],
	"choose_dynasty": ["str"],
	"set_trade_route": ["int", "int"],
	"set_trader_route": ["ids", "int"],
	"set_trade_paused": ["int", "int"],
	"exchange": ["str", "int"],
	"order_trade": ["ids"],
	"send_resources": ["int", "str", "str", "int"],
	"cancel_shipment": ["int", "str", "str"],
}

## Como mucho estas órdenes por turno y estos ids por orden (lo que llega de la red no puede atascar el juego).
const MAX_ENTRIES := 2000
const MAX_IDS := 500

var entries: Array = []


func add(f: String, args: Array) -> void:
	if not FUNCS.has(f) or entries.size() >= MAX_ENTRIES:
		return
	var a: Array = []
	for v in args:
		a.append(_to_json(v))
	entries.append({"f": f, "a": a})


func is_empty() -> bool:
	return entries.is_empty()


func to_text() -> String:
	return JSON.stringify(entries)


## Registro desde el texto de `to_text` (o la lista ya leída del JSON de la red). Lo mal formado se descarta.
static func from_variant(v: Variant) -> OrderLog:
	var log := OrderLog.new()
	if v is String:
		var json := JSON.new()
		v = json.data if json.parse(v) == OK else null
	if not v is Array:
		return log
	for e in v:
		if log.entries.size() >= MAX_ENTRIES:
			break
		if e is Dictionary and FUNCS.has(String(e.get("f", ""))) and e.get("a") is Array:
			log.entries.append({"f": String(e["f"]), "a": e["a"]})
	return log


static func _to_json(v: Variant) -> Variant:
	if v is Vector2i:
		return [v.x, v.y]
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_to_json(x))
		return out
	return v


## Aplica las órdenes de `who` sobre la sesión, en orden, con las mismas funciones (y validaciones) que la pantalla.
## Devuelve cuántas tenían argumentos válidos y se llamaron (que la orden se acepte lo decide el juego).
func apply(session: GameSession, who: String) -> int:
	var called: int = 0
	for e in entries:
		var f: String = e["f"]
		var args: Array = _parse(FUNCS[f], e["a"])
		if args.is_empty() and not (FUNCS[f] as Array).is_empty():
			continue
		_call(session, f, args, who)
		called += 1
	return called


## Convierte los argumentos de JSON a los tipos de la orden; [] si alguno no vale.
static func _parse(kinds: Array, raw: Array) -> Array:
	if raw.size() != kinds.size():
		return []
	var out: Array = []
	for i in kinds.size():
		var v: Variant = raw[i]
		match String(kinds[i]):
			"ids":
				if not v is Array or (v as Array).size() > MAX_IDS:
					return []
				var ids: Array[int] = []
				for x in v:
					if not _is_int(x):
						return []
					ids.append(int(x))
				out.append(ids)
			"cell":
				if not v is Array or (v as Array).size() != 2 or not _is_int(v[0]) or not _is_int(v[1]):
					return []
				out.append(Vector2i(int(v[0]), int(v[1])))
			"int":
				if not _is_int(v):
					return []
				out.append(int(v))
			"str":
				if not v is String or (v as String).length() > 64:
					return []
				out.append(v)
	return out


static func _is_int(v: Variant) -> bool:
	if v is int:
		return true
	return v is float and is_finite(v) and v == floorf(v) and absf(v) < 1e9


## Llamada tipada a la orden (sin `callv` sobre nombres que llegan de la red).
static func _call(s: GameSession, f: String, a: Array, who: String) -> void:
	match f:
		"order_move": s.order_move(a[0], a[1], who)
		"cancel_orders": s.cancel_orders(a[0], who)
		"order_attack_move": s.order_attack_move(a[0], a[1], who)
		"order_next": s.order_next(a[0], a[1], a[2], a[3], who)
		"order_explore": s.order_explore(a[0], who)
		"set_stance": s.set_stance(a[0], a[1], who)
		"set_guard": s.set_guard(a[0], a[1], who)
		"set_retreat": s.set_retreat(a[0], a[1], who)
		"set_army": s.set_army(a[0], a[1], who)
		"shift_work": s.shift_work(a[0], a[1], who)
		"set_work_split": s.set_work_split(a[0], who)
		"stop_villagers": s.stop_villagers(a[0], who)
		"order_site": s.order_site(a[0], a[1], a[2], who)
		"order_wall": s.order_wall(a[0], a[1], a[2], who)
		"shift_crew": s.shift_crew(a[0], a[1], who)
		"order_gather": s.order_gather(a[0], a[1], who)
		"order_attack": s.order_attack(a[0], a[1], who)
		"order_spare": s.order_spare(a[0], a[1], who)
		"order_attack_building": s.order_attack_building(a[0], a[1], who)
		"queue_unit": s.queue_unit(a[0], a[1], who)
		"cancel_queued": s.cancel_queued(a[0], a[1], who)
		"research_tech": s.research_tech(a[0], a[1], who)
		"set_rally_point": s.set_rally_point(a[0], a[1], a[2], who)
		"clear_rally_point": s.clear_rally_point(a[0], who)
		"set_rally_army": s.set_rally_army(a[0], a[1], who)
		"toggle_repeat": s.toggle_repeat(a[0], who)
		"set_shelter": s.set_shelter(a[0], who)
		"order_build": s.order_build(a[0], a[1], a[2], who)
		"build_wall_line": s.build_wall_line(a[0], a[1], a[2], who)
		"order_help_build": s.order_help_build(a[0], a[1], who)
		"order_farm": s.order_farm(a[0], a[1], who)
		"cancel_construction": s.cancel_construction(a[0], who)
		"repair_building": s.repair_building(a[0], who)
		"clear_ruins": s.clear_ruins(a[0], who)
		"demolish_building": s.demolish_building(a[0], who)
		"set_school": s.set_school(a[0], a[1], who)
		"name_vizier": s.name_vizier(a[0], who)
		"toggle_double": s.toggle_double(a[0], who)
		"relocate_building": s.relocate_building(a[0], a[1], who)
		"choose_dynasty": s.choose_dynasty(a[0], who)
		"set_trade_route": s.set_trade_route(a[0], a[1], who)
		"set_trader_route": s.set_trader_route(a[0], a[1], who)
		"set_trade_paused": s.set_trade_paused(a[0], a[1], who)
		"exchange": s.exchange(a[0], a[1], who)
		"order_trade": s.order_trade(a[0], who)
		"send_resources": s.send_resources(a[0], a[1], a[2], a[3], who)
		"cancel_shipment": s.cancel_shipment(a[0], a[1], a[2], who)


## Suma de control del estado (SHA-256 del JSON con las claves ordenadas): igual en los dos navegadores si la partida
## va sincronizada.
static func checksum(state: GameState) -> String:
	if state == null:
		return ""
	return JSON.stringify(state.to_dict(), "", true).sha256_text()
