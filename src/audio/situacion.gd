class_name Situacion
extends RefCounted
## ¿Está luchando el jugador? Decide si la música de fondo es de calma o de lucha. Solo mira el estado, no lo cambia.

## Turnos que dura la música de lucha después de la resolución con el último golpe, para que no vaya y venga en una batalla con pausas.
const TURNOS := 2
## Distancia (casillas) a la que una tropa del rival que se ve cerca de algo propio ya cuenta como lucha.
const CERCA := 6

var _ultimo_golpe: int = -100


## Apunta los golpes de un turno resuelto: cuenta cualquiera que dé o reciba `quien`, también con saqueadores y lobos.
func apuntar(events: Array[Dictionary], state: GameState, quien: String) -> void:
	var caidos: Dictionary = {}
	for ev in events:
		if String(ev["type"]) == "died":
			caidos[int(ev["victim_id"])] = String(ev["owner"])
	for ev in events:
		if not String(ev["type"]) in ["attacked", "defense_shot"]:
			continue
		for clave: String in ["attacker_id", "victim_id"]:
			if ev.has(clave):
				var id: int = int(ev[clave])
				var u: Unit = state.units.get(id)
				if (u.owner if u != null else String(caidos.get(id, ""))) == quien:
					_ultimo_golpe = state.turn
		var b: Building = state.buildings.get(int(ev.get("building_id", -1)))
		if b != null and b.owner == quien:
			_ultimo_golpe = state.turn


func en_lucha(state: GameState, data: GameData, quien: String) -> bool:
	return state.turn - _ultimo_golpe < TURNOS or _amenaza(state, data, quien)


## ¿Se ve una tropa del rival junto a una unidad o un edificio de `quien`?
func _amenaza(state: GameState, data: GameData, quien: String) -> bool:
	var vision: Vision = state.vision_of(quien)
	for e: Unit in state.units.values():
		if e.owner == quien or e.owner == Unit.OWNER_NEUTRAL or e.dead or e.attack <= 0 or not data.is_military(e.kind):
			continue
		var p: Vector2i = e.pos_for_others()
		if vision != null and not vision.is_visible(p):
			continue
		for u: Unit in state.units.values():
			if u.owner == quien and not u.dead and maxi(absi(u.pos.x - p.x), absi(u.pos.y - p.y)) <= CERCA:
				return true
		for b: Building in state.buildings.values():
			if b.owner == quien and Rect2i(b.origin, b.size).grow(CERCA).has_point(p):
				return true
	return false
