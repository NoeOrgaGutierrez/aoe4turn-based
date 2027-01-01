class_name Unit
extends RefCounted
## Unidad (aldeano). Los parámetros se leen de data/units.json vía GameData.

enum State { IDLE, MOVING_TO_TARGET, GATHERING, RETURNING, DEPOSITING }

var id: int = 0
var kind: String = "villager"
var pos: Vector2i = Vector2i.ZERO
var order: Order = null
var path: Array[Vector2i] = []
## Órdenes que hará, por orden, cuando acabe `order` (Mayús al ordenar). Una orden dada sin encolar las borra.
var queue: Array[Order] = []
## Versión de `GameMap` con la que se validó `path` (derivado, no se serializa): si el mapa cambió, la ruta se
## comprueba entera y se recalcula si ya no vale (obra de muralla nueva, puerta cerrada...).
var path_version: int = -1
var carry_type: String = "" # "" = sin carga; un solo tipo a la vez
var carry_amount: int = 0
var state: State = State.IDLE
# Parámetros copiados de los datos al crear la unidad.
var move_per_turn: int = 0
var carry_capacity: int = 0
var gather_rate: Dictionary = {}
## Bando: "player", "rival" (IA) o "neutral" (puestos comerciales, sin tropas). Los jugadores que no son aliados son enemigos.
var owner: String = OWNER_PLAYER
## Vida actual y máxima y ataque (de `data/`). `dead`: vida 0, desaparece al empezar el turno siguiente.
var hp: int = 1
var max_hp: int = 1
var attack: int = 0
## Alcance extra sobre el de `data/units.json` por mejoras o civilización (`Modifiers`); 0 casi siempre.
var range_bonus: int = 0
## Visión adicional de civilización (`vision_add`).
var vision_bonus: int = 0
## Casillas recorridas en la fase de movimiento actual; se reinicia antes de resolver cada turno.
var steps_moved_this_turn: int = 0
## Con las tropas por orden (`TroopTurns`): casillas ya andadas en este turno y si aún puede hacer algo. Si no, siempre 0.
var spent: int = 0
var acted: int = ACT_FREE
## true = vuela (`flying` de `data/units.json`): se mueve en línea recta sin que lo frenen terreno, edificios ni recursos.
var flying: bool = false
var dead: bool = false
## Figuras del grupo completo (`Squads`); 1 = va sola (explorador, comerciante, tanque...). `hp` y `max_hp` son los de todas juntas;
## `attack`, el de cada una.
var squad: int = 1
## Objetivo golpeado este turno (id de unidad o de edificio; -1 = ninguno). Lo fija el movimiento y lo usa el combate.
var attack_unit_id: int = -1
var attack_building_id: int = -1
## Puesto de una tropa de la máquina que guarda su casa (NO_POST = ninguno): sin órdenes persigue como mucho `defensive_leash` casillas
## de él y vuelve.
var post: Vector2i = NO_POST
## Quieta a propósito («Defenderse»): no se señala como pendiente hasta que reciba una orden.
var guard: bool = false
## Se defiende: no hizo nada en su último turno. Hasta que vuelva a hacer algo recibe menos daño y responde más fuerte (`GameData.defend_rules`).
var defending: bool = false
## Ya ha desviado su golpe de este turno (`deflect`, samurái).
var parried: bool = false
## Ha dado o recibido un golpe desde que acabó el último turno de su dueño: no se la puede curar (`Healing`). En tiempo real no se usa.
var fought: bool = false
## Comerciante (`Trade`): mercado del que sale (-1 = ninguno) y aliado al que lleva lo que carga ("" = la carga es de su dueño).
var market: int = -1
## Destino propio de un comerciante (`Trade.route_for`); -1 = el de su mercado.
var route: int = -1
var cargo_to: String = ""

## Como mucho estas órdenes esperando.
const QUEUE_MAX := 12
const OWNER_PLAYER := "player"
const OWNER_RIVAL := "rival"
const OWNER_NEUTRAL := "neutral"
const NO_POST := Vector2i(-1, -1)
## `acted`: libre; frenada por un enemigo (ya no anda, pero puede pegar); y ya ha pegado.
const ACT_FREE := 0
const ACT_HALTED := 1
const ACT_STRUCK := 2


static func create(unit_id: int, unit_kind: String, at: Vector2i, data: GameData) -> Unit:
	var u := Unit.new()
	u.id = unit_id
	u.kind = unit_kind
	u.pos = at
	u.move_per_turn = data.move_per_turn(unit_kind)
	u.squad = data.squad(unit_kind)
	u.carry_capacity = data.carry_capacity(unit_kind) * u.men()
	u.max_hp = data.max_hp(unit_kind) * u.men()
	u.hp = u.max_hp
	u.attack = data.attack(unit_kind)
	u.flying = data.is_flying(unit_kind)
	for t in GameData.RESOURCE_TYPES:
		u.gather_rate[t] = data.gather_rate(unit_kind, t)
	return u


## Pasa a ser de tipo `new_kind` (evolución) sin moverse ni perder la orden, con la misma parte de vida que tenía.
func become(new_kind: String, data: GameData, mods: Modifiers) -> void:
	var before: Vector2i = Vector2i(hp, maxi(max_hp, 1))
	kind = new_kind
	flying = data.is_flying(new_kind)
	squad = data.squad(new_kind)
	mods.apply_to_unit(self)
	hp = clampi(ceili(float(before.x * max_hp) / before.y), 1, max_hp)


func to_dict() -> Dictionary:
	var path_arr: Array = []
	for p in path:
		path_arr.append([p.x, p.y])
	var out: Dictionary = {
		"id": id,
		"kind": kind,
		"pos": [pos.x, pos.y],
		"order": order.to_dict() if order != null else null,
		"path": path_arr,
		"carry_type": carry_type,
		"carry_amount": carry_amount,
		"state": int(state),
		"move_per_turn": move_per_turn,
		"carry_capacity": carry_capacity,
		"gather_rate": gather_rate.duplicate(),
		"owner": owner,
		"hp": hp,
		"max_hp": max_hp,
		"attack": attack,
		"dead": dead,
		"attack_unit_id": attack_unit_id,
		"attack_building_id": attack_building_id,
		"post": [post.x, post.y],
	}
	if squad != 1:
		out["squad"] = squad
	if not queue.is_empty():
		out["queue"] = queue.map(func(o: Order) -> Dictionary: return o.to_dict())
	if range_bonus != 0:
		out["range_bonus"] = range_bonus
	if vision_bonus != 0:
		out["vision_bonus"] = vision_bonus
	if flying:
		out["flying"] = true
	if guard:
		out["guard"] = true
	if market >= 0:
		out["market"] = market
	if route >= 0:
		out["route"] = route
	if cargo_to != "":
		out["cargo_to"] = cargo_to
	if spent > 0:
		out["spent"] = spent
	if acted != ACT_FREE:
		out["acted"] = acted
	if defending:
		out["defending"] = true
	if parried:
		out["parried"] = true
	if fought:
		out["fought"] = true
	return out


static func from_dict(d: Dictionary) -> Unit:
	var u := Unit.new()
	u.id = int(d["id"])
	u.kind = String(d["kind"])
	u.pos = Vector2i(int(d["pos"][0]), int(d["pos"][1]))
	if d["order"] != null:
		u.order = Order.from_dict(d["order"])
	for p in d["path"]:
		u.path.append(Vector2i(int(p[0]), int(p[1])))
	for o in d.get("queue", []):
		u.queue.append(Order.from_dict(o))
	u.carry_type = String(d["carry_type"])
	u.carry_amount = int(d["carry_amount"])
	u.state = int(d["state"]) as State
	u.move_per_turn = int(d["move_per_turn"])
	u.carry_capacity = int(d["carry_capacity"])
	for t in d["gather_rate"]:
		u.gather_rate[t] = int(d["gather_rate"][t])
	u.owner = String(d["owner"])
	u.hp = int(d["hp"])
	u.max_hp = int(d["max_hp"])
	u.attack = int(d["attack"])
	u.squad = int(d.get("squad", 1))
	u.range_bonus = int(d.get("range_bonus", 0))
	u.vision_bonus = int(d.get("vision_bonus", 0))
	u.flying = bool(d.get("flying", false))
	u.dead = bool(d["dead"])
	u.attack_unit_id = int(d["attack_unit_id"])
	u.attack_building_id = int(d["attack_building_id"])
	var ps: Array = d.get("post", [-1, -1])
	u.post = Vector2i(int(ps[0]), int(ps[1]))
	u.guard = str(d.get("guard", "")) in ["true", "guard"] # "guard": partidas anteriores
	u.market = int(d.get("market", -1))
	u.route = int(d.get("route", -1))
	u.cargo_to = String(d.get("cargo_to", ""))
	u.spent = int(d.get("spent", 0))
	u.acted = int(d.get("acted", ACT_FREE))
	u.defending = bool(d.get("defending", false))
	u.parried = bool(d.get("parried", false))
	u.fought = bool(d.get("fought", false))
	return u


## Copia suelta, igual que pasar por `to_dict` y `from_dict` (lo que no se guarda empieza de cero) pero mucho más rápida: los planes y los
## ensayos de la máquina copian miles por turno.
func copy() -> Unit:
	var u := Unit.new()
	u.id = id
	u.kind = kind
	u.pos = pos
	if order != null:
		u.order = order.copy()
	u.path.assign(path)
	for o in queue:
		u.queue.append(o.copy())
	u.carry_type = carry_type
	u.carry_amount = carry_amount
	u.state = state
	u.move_per_turn = move_per_turn
	u.carry_capacity = carry_capacity
	u.gather_rate = gather_rate.duplicate()
	u.owner = owner
	u.hp = hp
	u.max_hp = max_hp
	u.attack = attack
	u.squad = squad
	u.range_bonus = range_bonus
	u.vision_bonus = vision_bonus
	u.flying = flying
	u.dead = dead
	u.attack_unit_id = attack_unit_id
	u.attack_building_id = attack_building_id
	u.post = post
	u.guard = guard
	u.market = market
	u.route = route
	u.cargo_to = cargo_to
	u.spent = spent
	u.acted = acted
	u.defending = defending
	u.parried = parried
	u.fought = fought
	return u


## Casillas que aún puede andar este turno.
func steps_left() -> int:
	return maxi(move_per_turn - spent, 0) if acted == ACT_FREE else 0


## Figuras con el grupo completo.
func men() -> int:
	return maxi(squad, 1)


## Figuras en pie: las que caben en la vida que le queda (`life`, por defecto la suya). Cada una da su golpe.
func figures(life: int = -1) -> int:
	return clampi(ceili(float((hp if life < 0 else life) * men()) / maxi(max_hp, 1)), 0, men())



func is_idle() -> bool:
	return order == null or not order.is_active()


## Unidad del jugador humano (selección y órdenes de la interfaz).
func is_player() -> bool:
	return owner == OWNER_PLAYER


func is_alive() -> bool:
	return not dead
