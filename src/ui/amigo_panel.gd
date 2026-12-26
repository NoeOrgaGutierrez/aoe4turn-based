class_name AmigoPanel
extends MenuLayer
## «Jugar con un amigo» (#230): crear una partida (código y enlace para el amigo, y esperar a que entre), unirse con un
## código y volver a las partidas en red guardadas en este navegador. La conexión la lleva `PartidaRed` (de `main.gd`);
## este panel solo la pide y enseña lo que pasa.

var partida: PartidaRed
var name_edit: LineEdit
var civ_select: OptionButton
var _civ_ids: Array[String] = []
var seed_edit: LineEdit
var code_edit: LineEdit
var status_label: Label
var _inicio: VBoxContainer
var _espera: VBoxContainer
var _codigo_label: Label
var _enlace_label: Label
var _base: String = ""
var _sala: Dictionary = {}
var _copiar_btn: Button


## Enlace para el amigo: la página del juego con `?sala=CODIGO` (y el prefijo de la preview, si hay).
static func enlace_amigo(base: String, codigo: String, prefijo: String) -> String:
	if base == "":
		return ""
	var url: String = "%s?sala=%s" % [base, codigo]
	return url + ("&prefijo=" + prefijo if prefijo != "" else "")


## Texto de una partida guardada en la lista «Tus partidas».
static func texto_sala(s: Dictionary) -> String:
	var amigo: String = String(s.get("amigo", ""))
	var t: String = "Partida %s" % String(s.get("codigo", ""))
	if amigo != "":
		t += " con %s" % amigo
	if bool(s.get("terminada", false)):
		return t + " · terminada"
	return t + " · turno %d" % int(s.get("turno", 1))


func _init(red: PartidaRed = null, base_url: String = "", codigo_inicial: String = "") -> void:
	super._init("Jugar con un amigo", 0.7, 380.0)
	partida = red
	_base = base_url
	_inicio = VBoxContainer.new()
	_inicio.add_theme_constant_override("separation", 8)
	box.add_child(_inicio)
	var tu := Label.new()
	tu.text = "Tu nombre"
	_inicio.add_child(tu)
	name_edit = LineEdit.new()
	name_edit.name = "NameEdit"
	name_edit.max_length = 20
	name_edit.placeholder_text = "Jugador"
	name_edit.text = String(_opcion("nombre", ""))
	_inicio.add_child(name_edit)
	_add_civs()
	var sem := Label.new()
	sem.text = "Semilla del mapa al crear (vacía = aleatoria)"
	_inicio.add_child(sem)
	seed_edit = LineEdit.new()
	seed_edit.name = "SeedEdit"
	seed_edit.placeholder_text = "Aleatoria"
	_inicio.add_child(seed_edit)
	var crear := add_button("Crear partida", _crear, _inicio)
	crear.name = "CreateButton"
	var cod := Label.new()
	cod.text = "Código de tu amigo"
	_inicio.add_child(cod)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_inicio.add_child(row)
	code_edit = LineEdit.new()
	code_edit.name = "CodeEdit"
	code_edit.max_length = 5
	code_edit.placeholder_text = "ABCDE"
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.text = codigo_inicial
	code_edit.text_submitted.connect(func(_t: String) -> void: _unirse())
	row.add_child(code_edit)
	var unir := add_button("Unirse", _unirse, row)
	unir.name = "JoinButton"
	var guardadas: Array[Dictionary] = RedGuardado.salas(partida.config.prefijo if partida != null else "")
	if not guardadas.is_empty():
		var tus := Label.new()
		tus.text = "Tus partidas"
		tus.add_theme_color_override("font_color", ACCENT)
		_inicio.add_child(tus)
		for s: Dictionary in guardadas.slice(0, 5):
			var b := add_button(texto_sala(s), func() -> void: _volver(s), _inicio)
			b.name = "Sala" + String(s.get("codigo", ""))
	_espera = VBoxContainer.new()
	_espera.add_theme_constant_override("separation", 8)
	_espera.visible = false
	box.add_child(_espera)
	var l1 := Label.new()
	l1.text = "Pásale a tu amigo este código:"
	_espera.add_child(l1)
	_codigo_label = Label.new()
	_codigo_label.name = "CodeLabel"
	_codigo_label.add_theme_font_size_override("font_size", 40)
	_codigo_label.add_theme_color_override("font_color", ACCENT)
	_codigo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_espera.add_child(_codigo_label)
	_enlace_label = Label.new()
	_enlace_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_enlace_label.add_theme_font_size_override("font_size", 11)
	_espera.add_child(_enlace_label)
	_copiar_btn = add_button("Copiar enlace", _copiar, _espera)
	_copiar_btn.name = "CopyButton"
	var w := Label.new()
	w.text = "Esperando a que entre tu amigo…"
	_espera.add_child(w)
	status_label = add_label("", 12, Color(1.0, 0.6, 0.5))
	status_label.name = "StatusLabel"
	add_button("Atrás", _atras)
	if partida != null:
		partida.sala_recibida.connect(_on_sala)
		partida.fallo.connect(func(t: String) -> void: status_label.text = t)
		if not partida.disponible():
			status_label.text = PartidaRed.MOTIVOS["sin_servidor"]
			crear.disabled = true
			unir.disabled = true
	(unir if codigo_inicial != "" else crear).grab_focus.call_deferred()


## Civilización con la que juega este jugador; se recuerda de una partida a otra.
func _add_civs() -> void:
	var data := GameData.new()
	if not data.load_all():
		return
	var titulo := Label.new()
	titulo.text = "Tu civilización"
	_inicio.add_child(titulo)
	civ_select = OptionButton.new()
	civ_select.name = "CivSelect"
	_civ_ids = data.civ_ids()
	for id in _civ_ids:
		civ_select.add_item(data.civ_name(id))
	_inicio.add_child(civ_select)
	var pista := Label.new()
	pista.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pista.add_theme_font_size_override("font_size", 11)
	_inicio.add_child(pista)
	var elegir := func(i: int) -> void: pista.text = data.civ_description(_civ_ids[i])
	civ_select.item_selected.connect(elegir)
	var antes: int = _civ_ids.find(String(_opcion("civ", data.default_player_civ())))
	civ_select.select(maxi(antes, 0))
	elegir.call(maxi(antes, 0))


func _civ() -> String:
	if civ_select == null:
		return ""
	var id: String = _civ_ids[civ_select.selected]
	_guardar_opcion("civ", id)
	return id


func _nombre() -> String:
	var n: String = name_edit.text.strip_edges()
	_guardar_opcion("nombre", n)
	return n


func _crear() -> void:
	status_label.text = "Creando la partida…"
	partida.crear(_nombre(), NewGamePanel.seed_from(seed_edit.text, int(Time.get_unix_time_from_system()) % 1000000007), _civ())


func _unirse() -> void:
	var c: String = code_edit.text.strip_edges().to_upper()
	if c.length() != 5:
		status_label.text = "El código tiene 5 letras."
		return
	status_label.text = "Entrando…"
	partida.unirse(c, _nombre(), _civ())


func _volver(s: Dictionary) -> void:
	status_label.text = "Volviendo a la partida…"
	partida.volver(String(s.get("codigo", "")), String(s.get("ficha", "")))


func _on_sala(d: Dictionary) -> void:
	_sala = d
	var nombres: Array = d.get("nombres", [])
	if nombres.size() == 2 and nombres[1] != null:
		return # empieza la partida (main.gd)
	_inicio.visible = false
	_espera.visible = true
	status_label.text = ""
	_codigo_label.text = String(d.get("codigo", ""))
	_enlace_label.text = enlace_amigo(_base, String(d.get("codigo", "")), partida.config.prefijo)
	_copiar_btn.text = "Copiar enlace" if _enlace_label.text != "" else "Copiar código"


func _copiar() -> void:
	var t: String = _enlace_label.text if _enlace_label.text != "" else _codigo_label.text
	DisplayServer.clipboard_set(t)
	status_label.text = "Copiado."


func _atras() -> void:
	if _espera.visible:
		partida.salir() # la sala queda creada; se puede volver desde «Tus partidas»
	closed.emit()


static func _opcion(clave: String, defecto: Variant) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(RedGuardado.archivo)
	return cfg.get_value("_yo", clave, defecto)


static func _guardar_opcion(clave: String, valor: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(RedGuardado.archivo)
	cfg.set_value("_yo", clave, valor)
	cfg.save(RedGuardado.archivo)
