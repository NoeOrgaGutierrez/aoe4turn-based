extends "res://tests/base_test.gd"
## Textos con iconos (`IconText`): qué se cambia por un icono y que todos existen en el catálogo.


func test_every_name_has_its_icon() -> void:
	for key: String in IconText.NAMES:
		assert_true(IconText.texture(key) != null, "icono ui/%s" % key)
	assert_true(IconText.texture("no_existe") == null)


func test_iconize_swaps_amounts_and_keeps_names() -> void:
	assert_eq(IconText.iconize("Los leñadores recogen un 20 % más de madera."), "Los leñadores recogen un 20 % más {wood}")
	assert_eq(IconText.iconize("Otro 20 % más de oro y piedra."), "Otro 20 % más {gold} {stone}")
	assert_eq(IconText.iconize("Arqueros: +1 de ataque. Alcance 5."), "Arqueros: +1 {attack}. {range} 5.")
	assert_eq(IconText.iconize("tienen +1 de ataque y de armadura"), "tienen +1 {attack} {armor}")
	assert_eq(IconText.iconize("Tarda 1 turno y luego 12 turnos"), "Tarda 1 {turn} y luego 12 {turn}")
	assert_eq(IconText.iconize("Hachas de piedra, mina de oro"), "Hachas de piedra, mina de oro", "los nombres se quedan")


func test_cost_length_and_roman() -> void:
	assert_eq(IconText.cost({"wood": 20, "food": 50, "gold": 0}), "{food} 50  {wood} 20")
	assert_eq(IconText.length("{attack} 4"), 4)
	assert_eq(IconText.roman(4), "IV")


## Lo que se pinta es el icono y el resto del texto, sin la clave.
func test_show_text_draws_icons() -> void:
	var l := IconText.new()
	l.show_text("{attack} 4 {no_existe}")
	assert_true(l.get_parsed_text().contains("4 {no_existe}"), l.get_parsed_text())
	assert_true(not l.get_parsed_text().contains("{attack}"))
	l.free()


func test_combat_tip_lines() -> void:
	var f := {"damage": 4, "received": 3, "arrive": 2, "turns": 3, "lost_turn": -1, "losses": 1, "others": 0}
	assert_eq(CombatTip.lines(f).map(func(l: Array) -> String: return l[0]),
		["Tú {attack} 4   Enemigo {attack} 3", "Llegas: 2 {turn}", "Cae: 3 {turn}   Pierdes: 1 {death}"])
