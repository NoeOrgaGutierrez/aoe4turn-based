class_name CombatTip
extends PanelContainer
## Cuadro junto al ratón: con tropas seleccionadas, sobre un enemigo, qué pasaría al atacarlo (`CombatForecast.fight`); al dejar
## el ratón (o hacer clic) sobre un enemigo, un animal o un recurso, qué es y para qué sirve.

## Segundos con el ratón quieto sobre algo hasta que sale su información; con un clic sale ya.
const DELAY := 0.35
## Los textos más largos que esto se parten en líneas de `WRAP` píxeles.
const LONG_TEXT := 44
const WRAP := 300.0

const PLAIN_NAMES := {"wood": "Árbol", "food": "Bayas", "gold": "Mina de oro", "stone": "Mina de piedra"}
const GOOD := Color(0.55, 0.9, 0.5)
const BAD := Color(1.0, 0.45, 0.4)
const WARN := Color(1.0, 0.75, 0.35)
const PLAIN := Color(0.9, 0.87, 0.78)
const INFO := Color(0.68, 0.66, 0.6)
const TITLE := Color(0.85, 0.72, 0.42)

var session: GameSession = null
var view: IsoMapView = null
var selection: SelectionController = null

var _box := VBoxContainer.new()
var _shown: Array = [] # lo que se está enseñando: objetivo y seleccionadas
var _stale: bool = true
var _over: Array = [] # sobre qué está el ratón y desde hace cuánto
var _rested: float = 0.0


func _init() -> void:
	theme = load("res://assets/ui/theme.tres")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	visible = false


func bind(game_session: GameSession, map_view: IsoMapView, controller: SelectionController) -> void:
	session = game_session
	view = map_view
	selection = controller
	session.state_changed.connect(func() -> void: _stale = true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and selection != null:
		_rested = DELAY
		selection.set_deferred("over_map", true) # el clic en el mapa cambia la selección, pero el ratón sigue sobre él


func _process(delta: float) -> void:
	if session == null or session.state == null:
		return
	var world: Vector2 = view.get_global_mouse_position()
	var unit_id: int = -1
	var building_id: int = -1
	var find_id: int = -1
	var mate_id: int = -1 # aldeano propio
	var patient_id: int = -1 # a quién curarían los curanderos elegidos
	if not session.is_resolving and not view._animating \
			and selection.build_kind == "" and selection.over_map and get_viewport().gui_get_hovered_control() == null:
		unit_id = selection._enemy_at(world, true)
		building_id = selection._enemy_building_at(world, true) if unit_id < 0 else -1
		if unit_id < 0 or session.state.allied((session.state.units[unit_id] as Unit).owner, session.me):
			patient_id = selection.patient_at(world)
		if unit_id < 0 and building_id < 0 and patient_id < 0 and selection._building_at(world) < 0:
			mate_id = selection.villager_at(world)
			find_id = selection._resource_at(world) if mate_id < 0 else -1
	var over: Array = [unit_id, building_id, find_id, mate_id, patient_id]
	_rested = _rested + delta if over == _over else 0.0
	_over = over
	if over.max() < 0:
		visible = false
		_shown = []
		return
	var key: Array = [over, selection.selected.duplicate(), _rested >= DELAY]
	if _stale or key != _shown:
		_stale = false
		_shown = key
		_fill(unit_id, building_id, find_id, mate_id, _rested >= DELAY, patient_id)
	var at: Vector2 = get_viewport().get_mouse_position() + Vector2(22, 18)
	var room: Vector2 = get_viewport_rect().size - size
	position = Vector2(minf(at.x, room.x), at.y if at.y <= room.y else maxf(at.y - size.y - 36, 0.0))


## `rested`: el ratón lleva ahí un rato, así que se enseña también qué es.
func _fill(unit_id: int, building_id: int, find_id: int, mate_id: int, rested: bool, patient_id: int = -1) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var state: GameState = session.state
	if patient_id >= 0:
		visible = true
		var healers: Array[Unit] = []
		for id in selection.selected:
			healers.append(state.units[id])
		var told: Array[Array] = cure_lines(state, session.data, healers, state.units[patient_id])
		for l in told:
			_line(l[0], l[1])
		size = Vector2.ZERO
		return
	var info: Array[String] = []
	var f: Dictionary = {}
	if mate_id >= 0:
		info = mate_lines(state, session.data, state.units[mate_id])
	elif find_id >= 0:
		var r: ResourceNode = state.resources[find_id]
		var fog: Vision = session.screen_vision()
		info = find_lines(state, session.data, r.kind, r.type,
			r.remaining if fog == null else int(fog.seen_resources[find_id]["remaining"]), session.me)
		var workers: int = HandWork.workers_at(state, session.me, find_id)
		if workers > 0:
			info[1] += "   {villager} %d" % workers
		if session.watching:
			info = info.slice(0, 2) # lo demás es para quien juega
	else:
		f = CombatForecast.fight(state, session.data, selection.selected, unit_id, building_id, session.me)
		info = enemy_lines(state, session.data, unit_id, building_id, session.me)
	var spare: Dictionary = view.spare_blows()
	var spared: int = int((spare.get("targets", {}) as Dictionary).get(maxi(unit_id, building_id), 0))
	if spared > 0: # el siguiente clic solo le manda los golpes que sobran
		f = {}
	visible = rested or not f.is_empty() or spared > 0
	if not visible:
		return
	_line(info[0], TITLE)
	if spared > 0:
		_line("%s {attack} %d" % ["El golpe que sobra:" if int(spare["men"]) == 1 else "Los %d golpes que sobran:" % int(spare["men"]), spared], GOOD)
	if not f.is_empty():
		for l in lines(f):
			_line(l[0], l[1])
	if rested:
		for l in info.slice(1):
			_line(l, PLAIN if f.is_empty() else INFO)
	size = Vector2.ZERO # encoge a lo que ocupa el texto nuevo


func _line(text: String, color: Color) -> void:
	var l := IconText.new(16, WRAP if IconText.length(text) > LONG_TEXT else 0.0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.show_text(text, color)
	_box.add_child(l)


## Qué es un enemigo: nombre y dueño, vida, lo que hace y contra qué va bien o mal.
static func enemy_lines(state: GameState, data: GameData, unit_id: int, building_id: int, who: String) -> Array[String]:
	var u: Unit = state.units.get(unit_id)
	var b: Building = state.buildings.get(building_id)
	var kind: String = u.kind if u != null else b.kind
	var title: String = data.display_name(kind) if b == null else state.building_name(b, data)
	if b != null and b.monument_age > 0:
		title = data.monument_name(state.civ_of(b.owner), b.monument_age)
	var owner: String = u.owner if u != null else b.owner
	var out: Array[String] = [title + state.of_whom(owner, data) + (" (aliado)" if state.allied(owner, who) else "")]
	if u != null:
		out.append(SelectionSummary.stats_text(u, data) if u.attack > 0 else SelectionSummary.life_text(u, data))
		if u.defending:
			out.append("{stance_defensive} Se defiende: −%d %% de daño, responde +%d %%" % [100 - int(data.defend_rules()["taken_pct"]),
				int(data.defend_rules()["answer_pct"]) - 100])
	elif Trade.is_post(data, b):
		out.append("Neutral")
	else:
		out.append("{life} %d/%d" % [CombatForecast._known_hp(state, building_id, who), b.max_hp])
		if data.is_defensive(kind):
			out[-1] += "  {range} %d" % int(data.defense(kind)["range"])
	if data.kind_civ(kind) != "" or not data.is_military(kind): # de las tropas comunes ya lo dicen sus números
		out.append(IconText.iconize(data.description(kind)))
	if u != null and data.is_military(kind):
		out.append(OrderList.matchup_text(data, kind))
	return out.filter(func(l: String) -> bool: return l != "")


## Qué hace un grupo de aldeanos propio.
static func mate_lines(state: GameState, data: GameData, u: Unit) -> Array[String]:
	var doing: String = "Sin trabajo"
	var type: String = WorkSplit.work_of(u)
	if u.is_idle() and not u.queue.is_empty():
		doing = "Espera a que se vaya el enemigo"
	elif type != "":
		doing = "{%s} Recogiendo" % type
	elif not u.is_idle() and state.buildings.has(u.order.target_building_id):
		doing = "{repair} %s" % state.building_name(state.buildings[u.order.target_building_id], data).to_lower()
	return [data.display_name(u.kind), doing, "{life} %d/%d" % [u.hp, u.max_hp]]


## Lo que le harían `healers` a la tropa `t`: la vida que tendrá tras una cura de cada uno, y los soldados que se levantan.
static func cure_lines(state: GameState, data: GameData, healers: Array[Unit], t: Unit) -> Array[Array]:
	var out: Array[Array] = [[data.display_name(t.kind), TITLE]]
	if Healing.MACHINES.has(data.unit_class(t.kind)):
		out.append(["Las máquinas no se pueden curar", WARN])
		return out
	var life: int = 0
	for h in healers:
		if Healing.refusal(state, data, h, t) == "":
			life += Healing.amount(data, h, t)
	var after: int = mini(t.hp + life, t.max_hp)
	out.append(["{life} %d/%d → %d" % [t.hp, t.max_hp, after], GOOD])
	var back: int = t.figures(after) - t.figures()
	if back > 0:
		out.append(["Se levanta 1 soldado" if back == 1 else "Se levantan %d soldados" % back, GOOD])
	if Healing.in_fight(state, t):
		out.append(["Está peleando: %s" % ("lo curará cuando pare" if state.rts != null else "lo curará cuando lleve un turno sin pelear"), WARN])
	return out


## Para qué sirve un animal u otro hallazgo del mapa: nombre, lo que le queda y cómo se aprovecha.
static func find_lines(state: GameState, data: GameData, kind: String, type: String, left: int, who: String) -> Array[String]:
	var animal: Dictionary = data.fauna_data.get("animals", {}).get(kind, {})
	var info: Dictionary = data.world_resources().get(kind, animal)
	var out: Array[String] = [String(info.get("name", PLAIN_NAMES[type])), "{%s} %d" % [type, left]]
	if animal.is_empty():
		return out
	var rate: int = data.fauna_rate_pct(kind)
	out.append("+%d %% de rapidez frente a las bayas" % (rate - 100))
	var bounty: int = state.mods_of(who, data).hunt_bounty(kind)
	if bounty > 0:
		out.append("Al agotarlo: +%d {gold}" % bounty)
	return out


## Pronóstico `f` en líneas con icono y número, cada una con su color. El ataque es lo que quita cada bando por turno.
static func lines(f: Dictionary) -> Array[Array]:
	var out: Array[Array] = [["Tú {attack} %d   Enemigo {attack} %d" % [int(f["damage"]), int(f["received"])], PLAIN]]
	if int(f["arrive"]) > 1:
		out.append(["Llegas: %d {turn}" % int(f["arrive"]), PLAIN])
	if int(f["turns"]) > 0:
		var end: String = "Cae: %d {turn}" % int(f["turns"])
		if int(f["lost_turn"]) > 0:
			out.append([end + "  pero tú también", WARN])
		elif int(f["losses"]) > 0:
			out.append([end + "   Pierdes: %d {death}" % int(f["losses"]), WARN])
		else:
			out.append([end, GOOD])
	elif int(f["lost_turn"]) > 0:
		out.append(["Pierdes: aguantas %d {turn}" % int(f["lost_turn"]), BAD])
	else:
		out.append(["Cae: más de %d {turn}" % CombatForecast.MAX_TURNS, BAD])
	if int(f["others"]) > 0:
		out.append(["Cerca: +%d {attack_move}" % int(f["others"]), WARN])
	return out


static func _turns(n: int) -> String:
	return IconText.wait_text(n)
