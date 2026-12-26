class_name Unit
extends RefCounted
## Unidad (aldeano). Los parámetros se leen de data/units.json vía GameData.

enum State { IDLE, MOVING_TO_TARGET, GATHERING, RETURNING, DEPOSITING }

var id: int = 0
var kind: String = "villager"
var pos: Vector2i = Vector2i.ZERO
var order: Order = null
var path: Array[Vector2i] = []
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
## Bando: "player", "rival" (IA) o "neutral" (saqueadores). Son enemigos entre sí.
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
## Casillas que ya ha andado este turno al darle la orden (`TurnResolver.walk_now`), que se descuentan al resolver, y
## dónde estaba al empezar el turno: para el otro jugador sigue ahí hasta que el turno se resuelve.
var steps_used: int = 0
var turn_pos: Vector2i = NO_HOME
## Golpes al dar la orden (`TurnResolver.strike_now`). `struck`: ya ha dado su golpe de este turno; `answered`: ya ha
## contestado a uno. El daño queda apuntado y se aplica al resolver: `wounds`, el de las órdenes de otros (su dueño aún no lo
## sabe), y `backfire`, el que ha recibido al atacar ella.
var struck: bool = false
var answered: bool = false
var wounds: int = 0
var backfire: int = 0
## true = vuela (`flying` de `data/units.json`): se mueve en línea recta sin que lo frenen terreno, edificios ni recursos.
var flying: bool = false
var dead: bool = false
## Objetivo golpeado este turno (id de unidad o de edificio; -1 = ninguno). Lo fija el movimiento y lo usa el combate.
var attack_unit_id: int = -1
var attack_building_id: int = -1
## Campamento de origen de un saqueador (#220, parte 5): no persigue más allá de `leash` casillas de él y vuelve si
## no ve enemigos. (-1, -1) = sin campamento (el resto de unidades).
var home: Vector2i = NO_HOME
## Postura de una unidad militar (#243, parte 5): qué hace cuando está inactiva. `post` es el puesto de una defensiva
## (donde quedó inactiva; NO_HOME = aún sin fijar): persigue como mucho `defensive_leash` casillas de él y vuelve.
var stance: String = STANCE_AGGRESSIVE
var post: Vector2i = NO_HOME
## Quieta a propósito: "" = no; GUARD = de guardia hasta que reciba una orden; REST = descansa solo este turno.
var guard: String = ""
## Ejército del que forma parte (0 = ninguno): se selecciona entero y avanza al paso del más lento.
var army: int = 0

const OWNER_PLAYER := "player"
const OWNER_RIVAL := "rival"
const OWNER_NEUTRAL := "neutral"
const NO_HOME := Vector2i(-1, -1)
const GUARD := "guard"
const REST := "rest"
const GUARDS := [GUARD, REST]
const STANCE_AGGRESSIVE := "aggressive"
const STANCE_DEFENSIVE := "defensive"
const STANCE_HOLD := "hold"
const STANCES := [STANCE_AGGRESSIVE, STANCE_DEFENSIVE, STANCE_HOLD]


static func create(unit_id: int, unit_kind: String, at: Vector2i, data: GameData) -> Unit:
	var u := Unit.new()
	u.id = unit_id
	u.kind = unit_kind
	u.pos = at
	u.move_per_turn = data.move_per_turn(unit_kind)
	u.carry_capacity = data.carry_capacity(unit_kind)
	u.max_hp = data.max_hp(unit_kind)
	u.hp = u.max_hp
	u.armor = data.armor(unit_kind)
	u.attack = data.attack(unit_kind)
	u.flying = data.is_flying(unit_kind)
	for t in GameData.RESOURCE_TYPES:
		u.gather_rate[t] = data.gather_rate(unit_kind, t)
	return u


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
		"home": [home.x, home.y],
		"stance": stance,
		"post": [post.x, post.y],
	}
	if range_bonus != 0:
		out["range_bonus"] = range_bonus
	if vision_bonus != 0:
		out["vision_bonus"] = vision_bonus
	if flying:
		out["flying"] = true
	if guard != "":
		out["guard"] = guard
	if army != 0:
		out["army"] = army
	if steps_used > 0:
		out["steps_used"] = steps_used
		out["turn_pos"] = [turn_pos.x, turn_pos.y]
	for key in ["struck", "answered"]:
		if get(key):
			out[key] = true
	for key in ["wounds", "backfire"]:
		if get(key) != 0:
			out[key] = get(key)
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
	u.range_bonus = int(d.get("range_bonus", 0))
	u.vision_bonus = int(d.get("vision_bonus", 0))
	u.flying = bool(d.get("flying", false))
	u.dead = bool(d["dead"])
	u.attack_unit_id = int(d["attack_unit_id"])
	u.attack_building_id = int(d["attack_building_id"])
	var h: Array = d.get("home", [-1, -1])
	u.home = Vector2i(int(h[0]), int(h[1]))
	u.stance = String(d.get("stance", STANCE_AGGRESSIVE))
	var ps: Array = d.get("post", [-1, -1])
	u.post = Vector2i(int(ps[0]), int(ps[1]))
	u.guard = String(d.get("guard", ""))
	u.army = int(d.get("army", 0))
	u.steps_used = int(d.get("steps_used", 0))
	var tp: Array = d.get("turn_pos", [-1, -1])
	u.turn_pos = Vector2i(int(tp[0]), int(tp[1]))
	u.struck = bool(d.get("struck", false))
	u.answered = bool(d.get("answered", false))
	u.wounds = int(d.get("wounds", 0))
	u.backfire = int(d.get("backfire", 0))
	return u


## Casillas que aún puede andar este turno: ninguna si ya ha atacado.
func steps_left() -> int:
	return 0 if struck else maxi(pace() - steps_used, 0)


## Casillas por turno con la orden que tiene: las suyas, o las del más lento si avanza con su ejército.
func pace() -> int:
	if order != null and order.pace > 0 and order.is_active() \
			and (order.type == Order.TYPE_MOVE or order.type == Order.TYPE_ATTACK_MOVE):
		return mini(order.pace, move_per_turn)
	return move_per_turn


## Dónde la ven los demás bandos: donde empezó el turno.
func pos_for_others() -> Vector2i:
	return turn_pos if steps_used > 0 else pos


## Vida que le queda según lo que sabe `who`: con los golpes de este turno que ya ha visto.
func hp_for(who: String) -> int:
	return maxi(hp - (backfire if who == owner else wounds), 0)


## ¿Ha caído ya para `who`? Los demás no lo saben hasta que se resuelve el turno.
func fallen_for(who: String) -> bool:
	return dead or hp_for(who) <= 0


## ¿Ha dado ya este turno su golpe o su respuesta? Al resolver no pega otra vez.
func has_hit() -> bool:
	return struck or answered


func is_idle() -> bool:
	return order == null or not order.is_active()


## Unidad del jugador humano (selección y órdenes de la interfaz).
func is_player() -> bool:
	return owner == OWNER_PLAYER


func is_alive() -> bool:
	return not dead
