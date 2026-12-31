class_name RivalAIApuros
extends RefCounted
## Lo que hace la IA del rival cuando va a perder algo: cancela obras y mejoras para recuperar lo pagado. Es una parte de `RivalAI` (mismas reglas).


static func run(ai: RivalAI) -> void:
	var threats: Array[Unit] = RivalAIGuerra._threats(ai)
	if threats.is_empty():
		return
	_cancel_sites(ai, threats)
	_cancel_tech(ai, threats)


## Se rinde cuando ya no puede ganar: si lleva `surrender_turns` turnos (la mitad sin ningún centro urbano en pie) con el enemigo en casa, con menos del
## `surrender_pct` por ciento de su fuerza y sin centro urbano o con menos del `surrender_workers_pct` de los aldeanos que llegó a tener; o,
## aunque conserve la base, si lleva `surrender_crushed_turns` sin rehacer sus tropas. Los turnos mejores descuentan. Nunca antes de `surrender_from` ni con un aliado en pie. Lo aplica
## `TurnResolver` al acabar el turno.
static func surrender(ai: RivalAI) -> void:
	var mem: Dictionary = ai._mem()
	if ai._p("surrender_turns") <= 0 or ai._state.turn < ai._paced("surrender_from") \
			or ai._state.active_players().any(func(o: String) -> bool: return o != ai.who and ai._state.allied(o, ai.who)):
		return
	var lost: bool = not ai._own_buildings("town_center").any(func(b: Building) -> bool: return b.complete and not b.is_ruined())
	var people: int = RivalAITrabajo.count(ai)
	mem["most_workers"] = maxi(int(mem.get("most_workers", 0)), people)
	var ruined: bool = lost or people * 100 < int(mem["most_workers"]) * ai._p("surrender_workers_pct")
	var foes: Array[Unit] = RivalAIGuerra._remembered_army(ai)
	var weak: bool = not foes.is_empty() and RivalAIGuerra.ratio(ai, ai._soldiers(), foes) < ai._p("surrender_pct")
	var beaten: bool = ruined and weak and (lost or not RivalAIGuerra._home_foes(ai).is_empty())
	if _count(mem, "beaten", beaten) >= ai._paced("surrender_turns") / (2 if lost else 1) \
			or _count(mem, "crushed", weak) >= ai._paced("surrender_crushed_turns"):
		mem["resigns"] = true


## Suma un turno a la cuenta `key` si `yes`, o lo resta. Devuelve por cuánto va.
static func _count(mem: Dictionary, key: String, yes: bool) -> int:
	var n: int = maxi(int(mem.get(key, 0)) + (1 if yes else -1), 0)
	if n == 0:
		mem.erase(key)
	else:
		mem[key] = n
	return n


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
