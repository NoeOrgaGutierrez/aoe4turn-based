extends SceneTree
## Genera la hoja de prueba `terrain/grass_0.png` SIN Blender (determinista).
## Sirve cuando no hay Blender; `art/build_art.sh grass` la sustituye por el render real.
## Uso: godot --headless --script art/fallback_png.gd

const W := 64
const H := 32


func _init() -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in H:
		for x in W:
			var d: float = absf(x + 0.5 - W / 2.0) / (W / 2.0) + absf(y + 0.5 - H / 2.0) / (H / 2.0)
			if d <= 1.0:
				img.set_pixel(x, y, Color8(92, 140, 61, 255))
	DirAccess.make_dir_recursive_absolute("res://assets/art/terrain")
	quit(0 if img.save_png("res://assets/art/terrain/grass_0.png") == OK else 1)
