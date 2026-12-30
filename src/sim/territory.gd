class_name Territory
extends RefCounted
## Lo que da estar en cada frontera al acabar el turno (`frontier` de `data/game_config.json`): desgaste a las tropas en la de un enemigo,
## curación a las tropas en la propia y oro por el terreno que se tiene (`gold`, lo cobra `CivIncome`). Cuenta la frontera que conoce el
## dueño de la tropa, la misma que ve en el mapa.


## Desgasta y cura. Un evento `attrition` por jugador desgastado: `owner`, cuántas tropas (`units`) y la vida que pierden (`damage`).
static func apply(state: GameState, data: GameData) -> Array[Dictionary]:
	var hurt: Dictionary = {} # bando -> [tropas, vida]
	for u: Unit in state.units.values():
		var n: int = change(state, data, u)
		u.hp += n
		if n < 0:
			var sum: Array = hurt.get_or_add(u.owner, [0, 0])
			sum[0] += 1
			sum[1] -= n
	var out: Array[Dictionary] = []
	for who in state.players:
		if hurt.has(who):
			out.append({"type": "attrition", "owner": who, "units": hurt[who][0], "damage": hurt[who][1]})
	return out


## Vida que gana (o pierde, si es negativa) `u` si acaba el turno donde está. El desgaste no mata ni toca a los aviones. Un carro de suministros
## cerca lo evita. Nada de esto va con exploradores, aldeanos, ni comerciantes.
static func change(state: GameState, data: GameData, u: Unit) -> int:
	if u.dead or u.hp <= 0 or not data.is_military(u.kind) or not state.players.has(u.owner):
		return 0
	var frontier: Frontier = Frontier.of(state, data, u.owner)
	if frontier.owner_at(u.pos) == u.owner:
		return mini(_part(u, data.home_heal_pct()), u.max_hp - u.hp)
	if u.flying or not frontier.hostile(state, u.owner, u.pos) or supplied(state, data, u):
		return 0
	return -mini(_part(u, data.attrition_pct()), u.hp - 1)


## true si `u` tiene a su alcance un carro de suministros suyo o de un aliado (`supply` de `data/units.json`). El carro también se sirve.
static func supplied(state: GameState, data: GameData, u: Unit) -> bool:
	for s: Unit in state.units.values():
		var rule: Dictionary = data.units.get(s.kind, {}).get("supply", {})
		if not rule.is_empty() and not s.dead and s.hp > 0 and state.allied(s.owner, u.owner) \
				and maxi(absi(s.pos.x - u.pos.x), absi(s.pos.y - u.pos.y)) <= int(rule["radius"]):
			return true
	return false


## `pct` por ciento de la vida máxima de `u`, y al menos 1 (0 = apagado).
static func _part(u: Unit, pct: int) -> int:
	return 0 if pct <= 0 else maxi(roundi(u.max_hp * pct / 100.0), 1)


## Oro por turno del territorio de `who`: 1 por cada `gold_cells` casillas, hasta `gold_max`: ayuda, pero no da para vivir de él.
static func gold(state: GameState, data: GameData, who: String) -> int:
	var each: int = data.territory_gold_cells()
	return 0 if each <= 0 else mini(Frontier.of(state, data, who).size_of(who) / each, data.territory_gold_max())
