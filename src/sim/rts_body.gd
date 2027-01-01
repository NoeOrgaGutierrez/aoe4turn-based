class_name RtsBody
extends RefCounted
## Lo que el modo en tiempo real (`Rts`) apunta de cada unidad, además de lo que ya lleva `Unit`: el paso que está dando, la casilla que
## tiene guardada y a quién persigue. `Unit.pos` es siempre la casilla a la que llega con el paso de ahora.

const NONE := Pathfinder.NO_CELL
const FIELDS := 20

## Casilla de la que sale el paso, cuándo lo empezó y cuándo llega (en pulsos).
var from: Vector2i = NONE
var start: int = 0
var until: int = 0
## Casilla en la que se va a quedar: es suya y no la coge nadie más. NONE = de paso.
var claim: Vector2i = NONE
## Pulsos en los que puede volver a pegar, a trabajar y a pensar.
var strike: int = 0
var work: int = 0
var think: int = 0
## Enemigo que ha elegido ella sola (unidad o edificio; -1 = ninguno).
var foe: int = -1
var foe_building: int = -1
## De dónde salió a por él: vuelve cuando acaba.
var home: Vector2i = NONE
## Casillas andadas desde el último golpe (la carga de la caballería).
var moved: int = 0
## Para qué se calculó la ruta que lleva: si cambia, no sirve.
var key: Vector2i = NONE
## Último golpe recibido (pulso): a quien pelea no se le puede curar.
var struck: int = -1000
## Último golpe dado (pulso; en un curandero, última cura) y hacia dónde: solo para dibujarlo.
var hit: int = -1000
var aim: Vector2i = NONE
## Acaba de tirar un edificio: busca otro al lado antes de quedarse quieta.
var razing: bool = false

## Orden que está haciendo: si no es la de la unidad, es que le han dado otra.
var seen: Order = null
## Dónde estaba la última vez: si no coincide, la han movido (una obra, un traslado).
var at: Vector2i = NONE


func save(u: Unit) -> Array:
	return [u.id, from.x, from.y, start, until, claim.x, claim.y, strike, work, think, foe, foe_building, home.x, home.y, moved,
		key.x, key.y, hit, 1 if razing else 0, 1 if seen == u.order else 0, struck]


static func load_from(d: Array, u: Unit) -> RtsBody:
	var b := RtsBody.new()
	if d.size() < FIELDS:
		return b
	var n: Array = d.map(func(v: Variant) -> int: return int(v))
	b.from = Vector2i(n[1], n[2])
	b.start = n[3]
	b.until = n[4]
	b.claim = Vector2i(n[5], n[6])
	b.strike = n[7]
	b.work = n[8]
	b.think = n[9]
	b.foe = n[10]
	b.foe_building = n[11]
	b.home = Vector2i(n[12], n[13])
	b.moved = n[14]
	b.key = Vector2i(n[15], n[16])
	b.hit = n[17]
	b.razing = n[18] == 1
	b.seen = u.order if n[19] == 1 else null
	b.struck = n[20] if n.size() > FIELDS else -1000 # los guardados de antes no lo llevan
	b.at = u.pos
	return b
