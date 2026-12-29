extends "res://tests/base_test.gd"
## Tamaño de la interfaz según la ventana (UiScale).


func test_grande_en_pantallas_grandes() -> void:
	assert_eq(UiScale.factor(Vector2(3840, 2160)), 2.0, "4K: el doble")
	assert_eq(UiScale.factor(Vector2(3840, 1950)), 1.75, "4K en el navegador, sin la altura de sus barras")
	assert_eq(UiScale.factor(Vector2(2560, 1440)), 1.25, "1440p")


func test_igual_hasta_1080p() -> void:
	assert_eq(UiScale.factor(Vector2(1920, 1080)), 1.0, "1080p, como siempre")
	assert_eq(UiScale.factor(Vector2(1152, 648)), 1.0, "ventana pequeña: no encoge")


func test_manda_el_lado_mas_justo() -> void:
	assert_eq(UiScale.factor(Vector2(3440, 1080)), 1.0, "ultrapanorámica: manda la altura")
	assert_eq(UiScale.factor(Vector2(1920, 2160)), 1.0, "media pantalla 4K: manda el ancho")
