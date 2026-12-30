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
## Este turno puede ir a marcha rápida (`FastMarch`).
var fast: bool = false
var carry_capacity: int = 0
var gather_rate: Dictionary = {}
## Bando: "player", "rival" (IA) o "neutral" (puestos comerciales, sin tropas). Los jugadores que no son aliados son enemigos.
var owner: String = OWNER_PLAYER
## Vida actual y máxima, armadura y ataque (de `data/`). `dead`: vida 0, desaparece al empezar el turno siguiente.
var hp: int = 1
var max_hp: int = 1
var armor: int = 0
var attack: int = 0
## Alcance extra sobre el de `data/units.json` por mejoras o civilización (`Modifiers`); 0 casi siempre.
var range_bonus: int = 0
## Visión adicional de civilización (`vision_add`).
var vision_bonus: int = 0
## Casillas recorridas en la fase de movimiento actual; se reinicia antes de resolver cada turno.
var steps_moved_this_turn: int = 0
## true = vuela (`flying` de `data/units.json`): se mueve en línea recta sin que lo frenen terreno, edificios ni recursos.
var flying: bool = false
var dead: bool = false
## Figuras de la escuadra completa (`Squads`); 0 = no es una tropa (aldeano, explorador...). `hp` y `max_hp` son los de todas juntas;
## `attack` y `armor`, los de cada una.
var squad: int = 0
## Objetivo golpeado este turno (id de unidad o de edificio; -1 = ninguno). Lo fija el movimiento y lo usa el combate.
var attack_unit_id: int = -1
var attack_building_id: int = -1
## Postura de una unidad militar (#243, parte 5): qué hace cuando está inactiva. `post` es el puesto de una defensiva
## (donde quedó inactiva; NO_POST = aún sin fijar): persigue como mucho `defensive_leash` casillas de él y vuelve.
var stance: String = STANCE_AGGRESSIVE
var post: Vector2i = NO_POST
## Quieta a propósito: "" = no; GUARD = de guardia hasta que reciba una orden; REST = descansa solo este turno.
var guard: String = ""

## Se retira sola cuando le pegan y le queda menos de este tanto por ciento de su vida (0 = nunca; `Retreat`).
var retreat: int = 0

## Ha saltado de su emboscada este turno: su golpe hace más daño. Solo vale mientras se resuelve el turno; no se guarda.
var sprung: bool = false
## Ejército del que forma parte (0 = ninguno): se selecciona entero y avanza al paso del más lento.
var army: int = 0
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
const GUARD := "guard"
const REST := "rest"
const GUARDS := [GUARD, REST]
const STANCE_AGGRESSIVE := "aggressive"
const STANCE_DEFENSIVE := "defensive"
const STANCE_HOLD := "hold"
## Emboscada: quieta y sin pegar hasta que alguien se acerca; entonces salta sobre él.
const STANCE_AMBUSH := "ambush"
const STANCES := [STANCE_AGGRESSIVE, STANCE_DEFENSIVE, STANCE_HOLD, STANCE_AMBUSH]


static func create(unit_id: int, unit_kind: String, at: Vector2i, data: GameData) -> Unit:
	var u := Unit.new()
	u.id = unit_id
	u.kind = unit_kind
	u.pos = at
	u.move_per_turn = data.move_per_turn(unit_kind)
	u.carry_capacity = data.carry_capacity(unit_kind)
	u.squad = data.squad(unit_kind)
	u.max_hp = data.max_hp(unit_kind) * u.men()
	u.hp = u.max_hp
	u.armor = data.armor(unit_kind)
	u.attack = data.attack(unit_kind)
	u.flying = data.is_flying(unit_kind)
	u.stance = data.first_stance(unit_kind)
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
		"armor": armor,
		"attack": attack,
		"dead": dead,
		"attack_unit_id": attack_unit_id,
		"attack_building_id": attack_building_id,
		"stance": stance,
		"post": [post.x, post.y],
	}
	if squad != 0:
		out["squad"] = squad
	if not queue.is_empty():
		out["queue"] = queue.map(func(o: Order) -> Dictionary: return o.to_dict())
	if fast:
		out["fast"] = true
	if range_bonus != 0:
		out["range_bonus"] = range_bonus
	if vision_bonus != 0:
		out["vision_bonus"] = vision_bonus
	if flying:
		out["flying"] = true
	if guard != "":
		out["guard"] = guard
	if retreat != 0:
		out["retreat"] = retreat
	if army != 0:
		out["army"] = army
	if market >= 0:
		out["market"] = market
	if route >= 0:
		out["route"] = route
	if cargo_to != "":
		out["cargo_to"] = cargo_to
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
	u.armor = int(d["armor"])
	u.attack = int(d["attack"])
	u.fast = bool(d.get("fast", false))
	u.squad = int(d.get("squad", 0))
	u.range_bonus = int(d.get("range_bonus", 0))
	u.vision_bonus = int(d.get("vision_bonus", 0))
	u.flying = bool(d.get("flying", false))
	u.dead = bool(d["dead"])
	u.attack_unit_id = int(d["attack_unit_id"])
	u.attack_building_id = int(d["attack_building_id"])
	u.stance = String(d.get("stance", STANCE_AGGRESSIVE))
	var ps: Array = d.get("post", [-1, -1])
	u.post = Vector2i(int(ps[0]), int(ps[1]))
	u.guard = String(d.get("guard", ""))
	u.retreat = int(d.get("retreat", 0))
	u.army = int(d.get("army", 0))
	u.market = int(d.get("market", -1))
	u.route = int(d.get("route", -1))
	u.cargo_to = String(d.get("cargo_to", ""))
	return u


## Casillas por turno con la orden que tiene: las suyas, o las del más lento si avanza con su ejército. El doble a marcha rápida.
func pace() -> int:
	if order == null or not order.is_active() or not (order.type == Order.TYPE_MOVE or order.type == Order.TYPE_ATTACK_MOVE):
		return move_per_turn
	return hurried(mini(order.pace, move_per_turn) if order.pace > 0 else move_per_turn)


## `steps` casillas por turno, con la marcha rápida de este turno si la tiene.
func hurried(steps: int) -> int:
	return steps * 2 if fast else steps


## Figuras con la escuadra completa: lo que ocupa de población. Un civil, 1.
func men() -> int:
	return maxi(squad, 1)


## Figuras en pie: las que caben en la vida que le queda (`life`, por defecto la suya). Cada una da su golpe.
func figures(life: int = -1) -> int:
	return clampi(ceili(float((hp if life < 0 else life) * men()) / maxi(max_hp, 1)), 0, men())


## Lo que suma al recuento de su casilla y el hueco que pide en otra, con `capacity` civiles por casilla (`Squads`).
func load() -> int:
	return Squads.LOAD if squad > 0 else 1


func room(capacity: int) -> int:
	return Squads.LOAD if squad > 0 else capacity


func is_idle() -> bool:
	return order == null or not order.is_active()


## Unidad del jugador humano (selección y órdenes de la interfaz).
func is_player() -> bool:
	return owner == OWNER_PLAYER


func is_alive() -> bool:
	return not dead
