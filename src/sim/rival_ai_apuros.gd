class_name RivalAIApuros
extends RefCounted
## Lo que hace la IA del rival cuando va a perder algo: cancela obras y mejoras para recuperar lo pagado y elimina sus edificios militares
## antes de que los conquisten con su centro urbano. Es una parte de `RivalAI` (mismas reglas).


static func run(ai: RivalAI) -> void:
	var threats: Array[Unit] = RivalAIGuerra._threats(ai)
	if threats.is_empty():
		return
	_cancel_sites(ai, threats)
	_cancel_tech(ai, threats)
	_raze(ai, threats)


## ¿Pierde contra `foes` con las tropas que tiene a mano en `p`?
static func _losing(ai: RivalAI, foes: Array[Unit], p: Vector2i, below: int) -> bool:
	return not foes.is_empty() and RivalAIGuerra.ratio(ai, RivalAIGuerra._near(ai._soldiers(), p, RivalAIGuerra.LOCAL), foes) < below


## Cancela las obras sin empezar que tienen encima a un enemigo al que no puede echar: se devuelve todo lo pagado.
static func _cancel_sites(ai: RivalAI, threats: Array[Unit]) -> void:
	for site in ai._own_buildings():
		if site.complete or site.repairing or site.progress > 0:
			continue
		var foes: Array[Unit] = threats.filter(func(t: Unit) -> bool: return RivalAI._dist_to(site, t.pos) <= ai._p("site_danger"))
		if _losing(ai, foes, site.origin, ai._p("cancel_pct")):
			ai._s.cancel_construction(site.id, ai.who)


## Si va perdiendo y no puede pagar ni una tropa, recupera lo que puso en una mejora aún en cola (una por turno).
static func _cancel_tech(ai: RivalAI, threats: Array[Unit]) -> void:
	if RivalAIGuerra.ratio(ai, ai._soldiers(), threats) >= ai._p("cancel_pct"):
		return
	var weights: Dictionary = ai._data.ai_unit_weights(ai._age())
	var idle: bool = false
	for b in ai._military_buildings():
		if not b.complete or not b.queue.is_empty():
			continue
		for kind in ai._candidates(b, weights):
			if ai._afford(ai._unit_cost(kind)):
				return
			idle = true
	if not idle:
		return
	for b in ai._own_buildings():
		for i in b.queue.size():
			if b.queue[i].has("tech"):
				ai._s.cancel_queued(b.id, i, ai.who)
				return


## Con un centro urbano por debajo del `raze_hp_pct` de su vida, enemigos encima y sin tropas para salvarlo, elimina los edificios militares y las
## torres que pasarían al enemigo con él. Las casas, las granjas y los depósitos se quedan: aún puede recuperarlos.
static func _raze(ai: RivalAI, threats: Array[Unit]) -> void:
	for center in ai._own_buildings("town_center"):
		if not center.complete or center.hp * 100 >= center.max_hp * ai._p("raze_hp_pct"):
			continue
		var foes: Array[Unit] = threats.filter(func(t: Unit) -> bool:
			return ai._data.is_military(t.kind) and RivalAI._dist_to(center, t.pos) <= ai._p("site_danger"))
		if not _losing(ai, foes, center.origin, ai._p("outmatched_pct")):
			continue
		ai._doomed = true
		for b in Conquest.city_of(ai._state, ai._data, center):
			if ai._data.is_military_building(b.kind) or ai._data.is_defensive(b.kind):
				ai._s.demolish_building(b.id, ai.who)
