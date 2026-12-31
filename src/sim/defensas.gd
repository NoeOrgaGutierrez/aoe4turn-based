class_name Defensas
extends RefCounted
## Torres, murallas y puertas (#227). Lógica del resolutor de turnos que no es del movimiento general:
## disparos de las torres, retirada de los tramos de muralla destruidos, qué muro cierra el paso a una unidad,
## continuación de las obras de una línea de muralla y la máscara de uniones para dibujar cada tramo.
## Todo es determinista (ids ascendentes, sin azar). Los números salen de `data/buildings.json` (`defense`, `barrier`).

## Máscara de uniones (`wall_neighbours`): un bit por dirección, en el orden de `Pathfinder.NEIGHBORS`.
const BIT_N := 1
const BIT_NE := 2
const BIT_E := 4
const BIT_SE := 8
const BIT_S := 16
const BIT_SW := 32
const BIT_W := 64
const BIT_NW := 128

## Radio (Chebyshev) en el que un constructor que acaba un tramo busca otro tramo por hacer de su línea.
const CHAIN_RADIUS := 4
## Hasta dónde llegan (casillas) las manos que sobran al acabar un tramo.
const SPILL_RADIUS := 3


## Distancia de Chebyshev de una casilla a la huella de un edificio (0 = dentro).
static func footprint_distance(p: Vector2i, b: Building) -> int:
	var dx: int = maxi(maxi(b.origin.x - p.x, p.x - (b.origin.x + b.size.x - 1)), 0)
	var dy: int = maxi(maxi(b.origin.y - p.y, p.y - (b.origin.y + b.size.y - 1)), 0)
	return maxi(dx, dy)


## Casilla de la huella más cercana a `p` (desde donde se dibuja el disparo).
static func footprint_cell_toward(p: Vector2i, b: Building) -> Vector2i:
	return Vector2i(clampi(p.x, b.origin.x, b.origin.x + b.size.x - 1), clampi(p.y, b.origin.y, b.origin.y + b.size.y - 1))


## Lo que dispara ahora un edificio por turno, {"range", "attack", "extra"} (`attack` ya incluye `extra`, lo que suman sus reliquias); {} si no dispara (no tiene
## defensa, está en obra o en ruinas, se está mudando, o no es de nadie).
static func shot_of(state: GameState, data: GameData, b: Building) -> Dictionary:
	if not b.complete or b.is_ruined() or b.owner == Unit.OWNER_NEUTRAL or b.relocate_remaining > 0 \
			or not data.is_defensive(b.kind):
		return {}
	var d: Dictionary = data.defense(b.kind)
	var extra: int = 0
	var relics: Dictionary = state.mods_of(b.owner, data).relics()
	if not relics.is_empty() and b.kind == relics["building"]:
		extra = int(relics["attack"]) * int(state.relics_held.get(b.owner, 0))
	return {"range": int(d["range"]), "attack": int(d["attack"]) + extra, "extra": extra}


## Casillas a las que llega un edificio que alcanza a `reach`: su huella agrandada (la misma medida que
## `footprint_distance`), sin salirse del mapa.
static func reach_rect(b: Building, reach: int, map: GameMap) -> Rect2i:
	return Rect2i(b.origin, b.size).grow(reach).intersection(Rect2i(0, 0, map.width, map.height))


## Disparos de las torres y los centros urbanos de este turno (`defense`): cada uno completo y en pie (de un jugador) apunta a la unidad viva enemiga
## más cercana dentro de su `defense.range` (empate: id menor), aunque su bando no la vea. Una torre dispara
## una vez por turno; un centro urbano que se está mudando, no. Se calculan antes de aplicar ningún golpe (la torre que cae este turno también dispara).
## Cada disparo: {"b": torre, "unit": objetivo, "damage": daño}.
static func plan_shots(state: GameState, data: GameData, who: String = "") -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var bids: Array = state.buildings.keys()
	bids.sort()
	var uids: Array = state.units.keys()
	uids.sort()
	for bid in bids:
		var b: Building = state.buildings[bid]
		var shot: Dictionary = shot_of(state, data, b)
		if shot.is_empty() or (who != "" and b.owner != who):
			continue
		var reach: int = shot["range"]
		var best: Unit = null
		var best_d: int = 0
		for uid in uids:
			var u: Unit = state.units[uid]
			if u.dead or state.allied(u.owner, b.owner):
				continue
			var d: int = footprint_distance(u.pos, b)
			if d <= reach and (best == null or d < best_d):
				best = u
				best_d = d
		if best != null:
			shots.append({"b": b, "unit": best, "damage": UnitTraits.braced(state, data, data.defense_damage(b.kind, best.kind) + int(shot["extra"]), best)})
	return shots


## Aplica los disparos de `plan_shots` y devuelve sus eventos `defense_shot` (ver docs/diseño/combate.md):
## {"type", "building_id", "victim_id", "damage", "from", "to", "hp", "owner", "shot"} (`shot`: qué dispara en la edad de su dueño). La muerte la marca el resolutor.
static func apply_shots(state: GameState, data: GameData, shots: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in shots:
		var b: Building = s["b"]
		var t: Unit = s["unit"]
		out.append({"type": "defense_shot", "building_id": b.id, "victim_id": t.id, "damage": s["damage"], "was": t.hp,
			"fell": TurnResolver.hurt(t, s["damage"]),
			"from": footprint_cell_toward(t.pos, b), "to": t.pos, "hp": t.hp, "owner": b.owner,
			"shot": data.defense_shot_kind(b.kind, state.age_of(b.owner))})
	return out


## Muros y puertas destruidos (hp 0) este turno: desaparecen del estado (una muralla caída deja el paso libre y la
## casilla se puede volver a construir). Devuelve los ids retirados, ordenados.
static func take_down_barriers(state: GameState) -> Array[int]:
	var gone: Array[int] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.barrier != "" and b.is_ruined():
			gone.append(int(id))
	for id in gone:
		state.buildings.erase(id)
	if not gone.is_empty():
		state.rebuild_occupancy()
		reset_paths(state)
	return gone


## Las unidades con una orden de andar vuelven a calcular su ruta en su próximo turno (se abrió un paso).
static func reset_paths(state: GameState) -> void:
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o != null and o.is_active() and o.type in [Order.TYPE_MOVE, Order.TYPE_EXPLORE]:
			u.path.clear()


## ¿Hay alguna muralla o puerta de otro bando (en pie o en obra)?
static func has_enemy_barrier(state: GameState, who: String) -> bool:
	for b: Building in state.buildings.values():
		if b.barrier != "" and not state.allied(b.owner, who) and not b.is_ruined():
			return true
	return false


## Muro o puerta enemigos que cierran el paso a `u` hacia `target`: el primero de la ruta más corta que atraviesa las
## barreras de otros bandos. Null si no hay ninguno (no hay barreras enemigas o ni abriéndolas se llega). Solo se
## llama cuando no hay ruta normal: el soldado ataca ese tramo (`attack_move` y la IA) en vez de quedarse quieto.
static func blocking_barrier(state: GameState, u: Unit, target: Vector2i) -> Building:
	return blocking_barrier_to(state, u, [target] as Array[Vector2i])


## Como `blocking_barrier`, hacia la más cercana de varias casillas de destino (las que rodean a un objetivo).
static func blocking_barrier_to(state: GameState, u: Unit, goals: Array[Vector2i]) -> Building:
	var enemy: Dictionary = {} # casilla -> barrera enemiga
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.barrier != "" and not state.allied(b.owner, u.owner) and not b.is_ruined():
			for c in b.cells():
				enemy[c] = b
	if enemy.is_empty() or goals.is_empty():
		return null
	var open := GameMap.new()
	open.width = state.map.width
	open.height = state.map.height
	open.terrain = state.map.terrain
	open.blocked = state.map.blocked.duplicate()
	open.gates = state.map.gates
	open.sides = state.sides
	for c in enemy:
		open.blocked.erase(c)
	var best: Array[Vector2i] = []
	for g in goals:
		var p: Array[Vector2i] = Pathfinder.find_path(open, u.pos, g, {}, u.owner)
		if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
			best = p
	for c in best:
		if enemy.has(c):
			return enemy[c]
	return null


## Un tramo da trabajo a una sola persona y los aldeanos van de cuatro en cuatro: las `spare` manos que sobran al acabar `done`
## siguen este mismo turno con los tramos por hacer a `SPILL_RADIUS` o menos de él (los más cercanos; empate: id menor).
## Devuelve los que quedan con todo su trabajo hecho, para que el turno los termine.
static func spill_work(state: GameState, done: Building, spare: int) -> Array[int]:
	var full: Array[int] = []
	if done.barrier == "" or spare <= 0:
		return full
	var sites: Array[Building] = []
	for s: Building in state.buildings.values():
		if not s.complete and not s.is_ruined() and s.owner == done.owner and s.barrier != "" and s.progress < s.effort \
				and footprint_distance(done.origin, s) <= SPILL_RADIUS:
			sites.append(s)
	sites.sort_custom(func(a: Building, b: Building) -> bool:
		var da: int = footprint_distance(done.origin, a)
		var db: int = footprint_distance(done.origin, b)
		return da < db if da != db else a.id < b.id)
	for s in sites:
		var given: int = mini(spare, s.effort - s.progress)
		s.progress += given
		spare -= given
		if s.progress >= s.effort:
			full.append(s.id)
		if spare <= 0:
			break
	return full


## Al acabar un tramo de muralla o puerta, los constructores que lo levantaban pasan al tramo por hacer más cercano
## (mismo dueño, a `CHAIN_RADIUS` o menos de ellos más lo que alcanzan las manos que sobran, con hueco de constructores; empate: id menor). Así una línea
## pedida con un arrastre se levanta sola con pocos aldeanos. Las obras ya las pagó la orden de la línea.
static func chain_builders(state: GameState, data: GameData, done: Building, builders: Array[Unit]) -> void:
	if done.barrier == "":
		return
	var sids: Array = state.buildings.keys()
	sids.sort()
	for u in builders:
		var best: Building = null
		var best_d: int = 0
		for sid in sids:
			var s: Building = state.buildings[sid]
			if s.complete or s.is_ruined() or s.owner != done.owner or s.barrier == "" or s.progress >= s.effort:
				continue
			var d: int = footprint_distance(u.pos, s)
			if d > CHAIN_RADIUS + SPILL_RADIUS or _active_builders(state, s) >= data.max_builders(s.kind):
				continue
			if best == null or d < best_d:
				best = s
				best_d = d
		if best == null:
			continue
		var o := Order.new()
		o.type = Order.TYPE_BUILD
		o.target_building_id = best.id
		o.target_pos = best.origin
		u.order = o
		u.path.clear()
		u.state = Unit.State.MOVING_TO_TARGET


static func _active_builders(state: GameState, site: Building) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		var o: Order = u.order
		if not u.dead and o != null and o.is_active() and o.type == Order.TYPE_BUILD and o.target_building_id == site.id:
			n += 1
	return n


## Máscara de uniones de un edificio con las piezas defensivas (muralla, puerta, torre) de su dueño que le rodean,
## para que la UI dibuje el tramo correcto: un bit por dirección (`BIT_N`... en el orden de `Pathfinder.NEIGHBORS`:
## N, NE, E, SE, S, SO, O, NO) con la casilla vecina ocupada por una pieza defensiva del mismo dueño (obras incluidas,
## ruinas no). Para edificios de más de una casilla (la torre) se miran las casillas vecinas a su huella.
## Pura: solo lee los edificios.
static func wall_neighbours(buildings: Dictionary, data: GameData, b: Building) -> int:
	var joined: Dictionary = {}
	for other: Building in buildings.values():
		if other.id != b.id and other.owner == b.owner and not other.is_ruined() \
				and (other.barrier != "" or data.joins_walls(other.kind)):
			for c in other.cells():
				joined[c] = true
	return mask_from_cells(b.cells(), joined)


## Máscara de 8 bits de las casillas de `joined` (casilla -> cualquier valor) vecinas de la huella `footprint`.
static func mask_from_cells(footprint: Array[Vector2i], joined: Dictionary) -> int:
	var mask: int = 0
	for c in footprint:
		for i in Pathfinder.NEIGHBORS.size():
			var n: Vector2i = c + Pathfinder.NEIGHBORS[i]
			if not footprint.has(n) and joined.has(n):
				mask |= 1 << i
	return mask
