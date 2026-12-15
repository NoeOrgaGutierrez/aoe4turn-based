extends "res://tests/base_test.gd"
## Tests de 006 US5: iconos de interfaz en el catálogo, tema coherente y lógica de HUD y panel (FR-030/031/032).

const ICON_KEYS: Array[String] = [
	"food", "wood", "gold", "stone", "population", "villager", "house", "lumber_camp", "mill",
	"farm", "mining_camp", "town_center", "rally", "cancel",
	"portrait_villager", "portrait_house", "portrait_lumber_camp", "portrait_mill",
	"portrait_farm", "portrait_mining_camp", "portrait_town_center", "panel_wood", "panel_stone",
]


func test_ui_icons_in_catalog_with_textures() -> void:
	var c := ArtCatalog.load_default()
	assert_true(c.errors.is_empty(), "catálogo válido: %s" % str(c.errors))
	for k in ICON_KEYS:
		var key := "ui/" + k
		assert_true(c.has_entry(key), "entrada %s" % key)
		if c.has_entry(key):
			var tex: Texture2D = c.get_texture(key)
			assert_true(tex != null, "textura %s" % key)
			if tex != null:
				var fs: Array = c.get_entry(key)["frame_size"]
				assert_eq(tex.get_width(), int(fs[0]), "ancho %s" % key)


func test_every_building_kind_has_icon_and_portrait() -> void:
	var data := GameData.new()
	assert_true(data.load_all(), "datos cargados")
	var c := ArtCatalog.load_default()
	for kind in data.buildings:
		assert_true(c.has_entry("ui/" + String(kind)), "icono de %s" % kind)
		assert_true(c.has_entry("ui/portrait_" + String(kind)), "retrato de %s" % kind)


func test_theme_has_wood_panel_and_stone_buttons() -> void:
	var t: Theme = load("res://assets/ui/theme.tres")
	assert_true(t != null, "tema cargable")
	assert_true(t.has_stylebox("panel", "PanelContainer"), "panel")
	for s in ["normal", "hover", "pressed", "disabled"]:
		assert_true(t.has_stylebox(s, "Button"), "botón " + s)


func test_scenes_use_theme() -> void:
	for path in ["res://src/ui/hud.tscn"]:
		var node: Node = (load(path) as PackedScene).instantiate()
		var themed: bool = false
		var stack: Array[Node] = [node]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is Control and (n as Control).theme != null:
				themed = true
			stack.append_array(n.get_children())
		assert_true(themed, "%s aplica el tema" % path)
		node.free()


func test_population_full_warning() -> void:
	assert_true(Hud.is_population_full(5, 5), "al máximo")
	assert_true(Hud.is_population_full(6, 5), "por encima")
	assert_true(not Hud.is_population_full(4, 5), "por debajo")
	assert_true(not Hud.is_population_full(0, 0), "sin máximo no avisa")


func test_changed_stocks_detects_only_changes() -> void:
	var a := {"food": 10, "wood": 5, "gold": 0, "stone": 0}
	var b := {"food": 10, "wood": 8, "gold": 0, "stone": 1}
	assert_eq(Hud.changed_stocks(a, b), ["wood", "stone"] as Array[String])
	assert_eq(Hud.changed_stocks({}, b).size(), 0, "sin reserva previa no destaca")
	assert_eq(Hud.changed_stocks(b, b).size(), 0, "sin cambios")


func test_panel_texts() -> void:
	assert_eq(OrderList.cost_text({"food": 50}), "50 comida")
	var b := Building.new()
	assert_eq(SelectionSummary.status_text(b, 5), "Inactivo")
	b.queue.append({"unit_kind": "villager", "cost": {}, "remaining": 2})
	assert_eq(SelectionSummary.status_text(b, 5), "Produciendo (cola 1/5)")
	b.complete = false
	b.effort = 10
	b.progress = 4
	assert_eq(SelectionSummary.status_text(b, 0), "En obras 4/10")


func test_build_reasons_cover_unexplored() -> void:
	assert_true(SelectionController.BUILD_REASONS.has("unexplored"), "motivo unexplored con texto")
	assert_true(String(SelectionController.BUILD_REASONS["unexplored"]) != "unexplored", "texto legible")


func test_top_bar_shows_only_numbers_and_end_turn_at_bottom() -> void:
	assert_eq(Hud.population_text(3, 5), "3/5")
	var hud: Hud = (load("res://src/ui/hud.tscn") as PackedScene).instantiate()
	var btn: Button = hud.get_node("EndTurnButton")
	assert_eq(btn.anchor_top, 1.0)
	assert_eq(btn.anchor_left, 1.0)
	assert_true(not ("speed_buttons" in hud), "sin selector de velocidad")
	hud.free()


func test_gatherer_counts_per_resource() -> void:
	var st := GameState.new()
	var mk := func(id: int, type: String, res: String, status: String) -> void:
		var u := Unit.new()
		u.id = id
		var o := Order.new()
		o.type = type
		o.resource_type = res
		o.status = status
		u.order = o
		st.units[id] = u
	mk.call(1, Order.TYPE_GATHER, "wood", Order.STATUS_IN_PROGRESS)
	mk.call(2, Order.TYPE_GATHER, "wood", Order.STATUS_PENDING)
	mk.call(3, Order.TYPE_FARM, "", Order.STATUS_IN_PROGRESS)
	mk.call(4, Order.TYPE_GATHER, "gold", Order.STATUS_COMPLETED)
	mk.call(5, Order.TYPE_MOVE, "", Order.STATUS_PENDING)
	var idle := Unit.new()
	idle.id = 6
	st.units[6] = idle
	var c: Dictionary = Hud.gatherer_counts(st)
	assert_eq(c["wood"], 2)
	assert_eq(c["food"], 1)
	assert_eq(c["gold"], 0, "orden terminada no cuenta")
	assert_eq(c["stone"], 0)


func test_idle_villager_count() -> void:
	var st := GameState.new()
	for i in 4:
		var u := Unit.new()
		u.id = i
		st.units[i] = u
	var o := Order.new()
	o.type = Order.TYPE_GATHER
	o.status = Order.STATUS_IN_PROGRESS
	st.units[0].order = o
	var done := Order.new()
	done.status = Order.STATUS_COMPLETED
	st.units[1].order = done
	assert_eq(Hud.idle_villager_count(st), 3, "sin orden o con orden terminada = inactivo")


func test_next_idle_villager_cicla() -> void:
	var st := GameState.new()
	for i in [2, 5, 7]:
		var u := Unit.new()
		u.id = i
		u.kind = "villager"
		st.units[i] = u
	assert_eq(Hud.next_idle_villager(st, -1), 2)
	assert_eq(Hud.next_idle_villager(st, 2), 5)
	assert_eq(Hud.next_idle_villager(st, 7), 2, "vuelve al primero")
	assert_eq(Hud.next_idle_villager(GameState.new(), -1), -1)


func test_no_top_bar_and_resources_at_bottom_left() -> void:
	var hud: Hud = (load("res://src/ui/hud.tscn") as PackedScene).instantiate()
	assert_true(hud.get_node_or_null("Panel") == null, "sin barra superior")
	var box: VBoxContainer = hud.get_node("Resources")
	assert_eq(box.anchor_top, 1.0)
	assert_eq(box.anchor_left, 0.0)
	hud.free()


func test_bottom_bar_is_not_full_width() -> void:
	var hud: Hud = (load("res://src/ui/hud.tscn") as PackedScene).instantiate()
	var left: PanelContainer = hud.get_node("BottomBar")
	assert_eq(left.anchor_right, 0.0, "la barra de recursos no ocupa todo el ancho")
	assert_true(hud.get_node_or_null("RightBar") != null, "panel derecho con minimapa")
	hud.free()
