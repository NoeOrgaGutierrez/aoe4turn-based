class_name UiAnim
extends RefCounted
## Animaciones breves de la interfaz (FR-032): aparición de paneles, botón pulsado y destacado
## de un valor que cambia. Son solo cosmética: nunca retrasan ni bloquean la acción.

const POP_TIME := 0.15
const PRESS_TIME := 0.1
const FLASH_TIME := 0.35
const FLASH_COLOR := Color(1.0, 0.92, 0.45)


## Aparición: el panel crece desde 0.9 y gana opacidad.
static func pop_in(c: Control) -> Tween:
	if not c.is_inside_tree():
		return null
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.9, 0.9)
	c.modulate.a = 0.0
	var tw: Tween = c.create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, POP_TIME)
	tw.tween_property(c, "modulate:a", 1.0, POP_TIME)
	return tw


## Pulsación: el botón se encoge un instante y vuelve (la señal `pressed` ya se emitió).
static func press(b: Control) -> Tween:
	if not b.is_inside_tree():
		return null
	b.pivot_offset = b.size * 0.5
	var tw: Tween = b.create_tween()
	tw.tween_property(b, "scale", Vector2(0.94, 0.94), PRESS_TIME * 0.5)
	tw.tween_property(b, "scale", Vector2.ONE, PRESS_TIME * 0.5)
	return tw


## Destacado breve: el control se tiñe de `FLASH_COLOR` y vuelve a su color.
static func flash(c: CanvasItem) -> Tween:
	if not c.is_inside_tree():
		return null
	c.modulate = FLASH_COLOR
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "modulate", Color.WHITE, FLASH_TIME)
	return tw


## Conecta `press` a un botón sin alterar su señal `pressed`.
static func hook_press(b: BaseButton) -> void:
	b.button_down.connect(func() -> void: press(b))
