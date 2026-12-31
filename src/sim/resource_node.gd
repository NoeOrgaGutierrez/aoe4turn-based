class_name ResourceNode
extends RefCounted
## Fuente de recursos (árbol, arbusto, mina). Se elimina al llegar a 0 (FR-013).

var id: int = 0
var type: String = "wood" # food|wood|gold|stone
var pos: Vector2i = Vector2i.ZERO
var remaining: int = 0
## Variante dentro del tipo: "" = la normal (árbol, arbusto, mina); "bison" o "deer" = caza (`data/fauna.json`).
var kind: String = ""


func is_valid() -> bool:
	return GameData.RESOURCE_TYPES.has(type) and remaining >= 0


func to_dict() -> Dictionary:
	var d: Dictionary = {"id": id, "type": type, "pos": [pos.x, pos.y], "remaining": remaining}
	if kind != "":
		d["kind"] = kind
	return d


static func from_dict(d: Dictionary) -> ResourceNode:
	var n := ResourceNode.new()
	n.id = int(d["id"])
	n.type = String(d["type"])
	n.pos = Vector2i(int(d["pos"][0]), int(d["pos"][1]))
	n.remaining = int(d["remaining"])
	n.kind = kind_from(d)
	return n


## Copia suelta. Hay miles y se copian todos varias veces por turno: pasar por `to_dict` paraba la pantalla.
func copy() -> ResourceNode:
	var n := ResourceNode.new()
	n.id = id
	n.type = type
	n.pos = pos
	n.remaining = remaining
	n.kind = kind
	return n


## De partidas guardadas antes: los mamuts ahora son bisontes y las vetas de hierro, minas de oro normales.
static func kind_from(d: Dictionary) -> String:
	var k: String = String(d.get("kind", ""))
	match k:
		"mammoth":
			return "bison"
		"iron_vein":
			return ""
	return k
