class_name FastMarch
extends RefCounted
## Marcha rápida: la tropa que empieza el turno en frontera propia o aliada, sin tropas enemigas a la vista cerca, anda el doble cuando se
## mueve (no al perseguir ni al atacar). Se apunta en `Unit.fast` al acabar cada turno. Números en `fast_march` de `data/game_config.json`.


## Pone al día `Unit.fast`. Un ejército va junto: o todos o ninguno.
static func update(state: GameState, data: GameData) -> void:
	var radius: int = data.fast_march_radius()
	var slow: Dictionary = {} # [bando, ejército] con alguno que no puede
	var foes: Dictionary = {} # equipo -> casillas de las tropas que podrían molestar
	for u: Unit in state.units.values():
		if not u.dead and u.attack > 0 and data.is_military(u.kind):
			(foes.get_or_add(state.side_of(u.owner), []) as Array).append(u.pos)
	for u: Unit in state.units.values():
		u.fast = radius > 0 and _can(state, data, u, foes, radius)
		if u.army > 0 and not u.fast and not u.dead:
			slow[[u.owner, u.army]] = true
	for u: Unit in state.units.values():
		if u.fast and u.army > 0 and slow.has([u.owner, u.army]):
			u.fast = false


static func _can(state: GameState, data: GameData, u: Unit, foes: Dictionary, radius: int) -> bool:
	if u.dead or u.flying or not data.is_military(u.kind) or not state.players.has(u.owner):
		return false
	var land: String = Frontier.of(state, data, u.owner).owner_at(u.pos)
	if land == "" or not state.allied(land, u.owner):
		return false
	var fog: Vision = state.vision_of(u.owner)
	for side in foes:
		if side == state.side_of(u.owner):
			continue
		for p: Vector2i in foes[side]:
			if TurnResolver._cheb(p, u.pos) <= radius and (fog == null or fog.is_visible(p)):
				return false
	return true
