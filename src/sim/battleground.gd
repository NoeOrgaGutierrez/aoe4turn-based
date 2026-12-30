class_name Battleground
extends RefCounted
## Dónde está quien recibe un golpe (`docs/diseño/combate.md`, «Rodear y terreno»): el daño sube si está rodeado o en un vado y baja si le
## disparan entre los árboles del bosque. Los números, en `flank` de `data/game_config.json` y en `hurt_pct` y `shot_pct` de cada terreno
## de `data/biomes.json`. Los porcentajes se suman. Los cazas ni rodean, ni se les rodea, ni les importa el suelo.


## Tanto por ciento del daño que recibe `t` donde está (100 = el normal). `shot`: es un disparo.
static func pct(state: GameState, data: GameData, t: Unit, shot: bool) -> int:
	if t.flying:
		return 100
	return 100 + (data.flank_pct() if surrounded(state, data, t) else 0) + ground_pct(state.map, data, t.pos, shot)


static func scale(state: GameState, data: GameData, t: Unit, shot: bool, damage: int) -> int:
	return maxi(damage * pct(state, data, t, shot) / 100, data.min_damage())


## Lo que cambia el daño por el suelo de `cell`, en puntos.
static func ground_pct(map: GameMap, data: GameData, cell: Vector2i, shot: bool) -> int:
	return data.terrain_pct(map.get_terrain(cell), "hurt_pct") + (data.terrain_pct(map.get_terrain(cell), "shot_pct") if shot else 0)


## ¿Tiene `t` pegados a dos soldados enemigos del mismo equipo en lados opuestos?
static func surrounded(state: GameState, data: GameData, t: Unit) -> bool:
	if t.flying:
		return false
	var side: String = state.side_of(t.owner)
	var around: Array = [] # [equipo, lado]
	for u: Unit in state.units.values():
		if absi(u.pos.x - t.pos.x) > 1 or absi(u.pos.y - t.pos.y) > 1 or u.hp <= 0 or not holds(data, u):
			continue
		var s: String = state.side_of(u.owner)
		if s == side:
			continue
		for a: Array in around:
			if a[0] == s and opposite(a[1], u.pos - t.pos):
				return true
		around.append([s, u.pos - t.pos])
	return false


## ¿Cierra `u` el paso a quien tiene al lado? Los soldados de tierra vivos.
static func holds(data: GameData, u: Unit) -> bool:
	return not u.dead and not u.flying and u.attack > 0 and data.is_military(u.kind)


## ¿Están enfrentadas estas dos casillas vecinas? La de enfrente o una de las dos de su lado.
static func opposite(a: Vector2i, b: Vector2i) -> bool:
	var i: int = Pathfinder.NEIGHBORS.find(a)
	var j: int = Pathfinder.NEIGHBORS.find(b)
	return i >= 0 and j >= 0 and mini(absi(i - j), 8 - absi(i - j)) >= 3


## De las casillas `goals` pegadas a `at`, las que rodean a quien está allí junto con uno de los nuestros, que están o van a `posts`.
static func closing(goals: Array[Vector2i], at: Vector2i, posts: Array[Vector2i]) -> Array[Vector2i]:
	return goals.filter(func(g: Vector2i) -> bool:
		return posts.any(func(p: Vector2i) -> bool: return opposite(g - at, p - at)))


## Lo que le pasa a `t` donde está, con icono y número. `flanked`: lo estará con las órdenes de este turno.
static func notes(state: GameState, data: GameData, t: Unit, flanked: bool = false) -> String:
	if t.flying:
		return ""
	var parts: Array[String] = []
	if flanked or surrounded(state, data, t):
		parts.append("{flank} +%d %%" % data.flank_pct())
	var terrain: int = state.map.get_terrain(t.pos)
	if data.terrain_pct(terrain, "hurt_pct") != 0:
		parts.append("{ford} +%d %%" % data.terrain_pct(terrain, "hurt_pct"))
	if data.terrain_pct(terrain, "shot_pct") != 0:
		parts.append("{cover} −%d %%" % -data.terrain_pct(terrain, "shot_pct"))
	return "  ".join(parts)
