class_name PropAtlas
extends RefCounted
## Todos los dibujos de recursos y montañas (`resource/*`) juntos en una sola textura y sin el aire de alrededor. Con la misma
## textura, la tarjeta gráfica pinta un bosque entero de una vez en lugar de árbol a árbol, y no gasta en píxeles vacíos.

const PREFIX := "resource/"
const WIDTH := 1024
## Píxeles vacíos alrededor de cada dibujo: uno se dibuja (el borde se funde igual que en su hoja) y otro separa del vecino.
const MARGIN := 2

var texture: ImageTexture = null
var _sprites: Dictionary = {} # clave -> por fotograma, [dónde se dibuja respecto a su sitio, de dónde sale]


static func build(art: ArtCatalog) -> PropAtlas:
	var out := PropAtlas.new()
	var pieces: Array[Array] = [] # [clave, fotograma, hoja, zona de la hoja]
	for key: String in art.entries:
		if not key.begins_with(PREFIX):
			continue
		var tex: Texture2D = art.get_texture(key)
		if tex == null:
			continue
		var sheet: Image = tex.get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_RGBA8)
		var e: Dictionary = art.get_entry(key)
		var cell := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
		var frames: Array = []
		for f in int(e["frames"]):
			var frame := Rect2i(Vector2i(f * cell.x, 0), cell)
			var used: Rect2i = sheet.get_region(frame).get_used_rect()
			frames.append([Rect2(), Rect2()])
			if used.has_area():
				pieces.append([key, f, sheet, Rect2i(used.position + frame.position, used.size).grow(MARGIN).intersection(frame)])
		out._sprites[key] = frames
	pieces.sort_custom(func(a: Array, b: Array) -> bool:
		return (a[3] as Rect2i).size.y > (b[3] as Rect2i).size.y)
	# En estantes: de los más altos a los más bajos, de izquierda a derecha.
	var at := Vector2i.ZERO
	var shelf: int = 0
	for p in pieces:
		var size: Vector2i = (p[3] as Rect2i).size
		if at.x + size.x > WIDTH:
			at = Vector2i(0, at.y + shelf)
			shelf = 0
		p.append(at)
		at.x += size.x
		shelf = maxi(shelf, size.y)
	var img := Image.create_empty(WIDTH, maxi(at.y + shelf, 1), false, Image.FORMAT_RGBA8)
	for p in pieces:
		var zone: Rect2i = p[3]
		img.blit_rect(p[2], zone, p[4])
		var e: Dictionary = art.get_entry(p[0])
		var corner := Vector2i(zone.position.x - int(p[1]) * int(e["frame_size"][0]), zone.position.y)
		var anchor := Vector2i(int(e["anchor"][0]), int(e["anchor"][1]))
		out._sprites[p[0]][p[1]] = [Rect2(Rect2i(corner - anchor, zone.size).grow(-1)), Rect2(Rect2i(p[4], zone.size).grow(-1))]
	out.texture = ImageTexture.create_from_image(img)
	return out


## `[dónde se dibuja respecto a su sitio, de dónde sale]` del fotograma `frame`; vacío si no existe el dibujo.
func sprite(key: String, frame: int) -> Array:
	var frames: Array = _sprites.get(key, [])
	return frames[clampi(frame, 0, frames.size() - 1)] if not frames.is_empty() else []
