class_name AmigoPanel
extends MenuLayer
## «Jugar con amigos» (#230): crear una partida (con la lista de jugadores de `NewGamePanel`, en línea), esperar en la sala
## a que entren todos con el código o el enlace y elegir ahí los equipos, unirse con un código y volver a las partidas en red guardadas en este navegador. La conexión la lleva `PartidaRed` (de `main.gd`);
## este panel solo la pide y enseña lo que pasa.

var partida: PartidaRed
var name_edit: LineEdit
var civ_select: OptionButton
var _civ_ids: Array[String] = []
var _colors: HBoxContainer
var code_edit: LineEdit
var status_label: Label
var _inicio: VBoxContainer
var _espera: VBoxContainer
var _codigo_label: Label
var _enlace_label: Label
var _base: String = ""
var _data: GameData
var _copiar_btn: Button
var _mesa: VBoxContainer
var _espera_label: Label
## Opciones de la partida que no son las de siempre, para que las vean todos antes de empezar.
var _opciones_label: Label
var _ya_btn: Button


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
	super._init("Jugar con amigos", 0.7, 400.0)
	partida = red
	_base = base_url
	_data = GameData.new()
	_data.load_all()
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
	var crear := add_button("Crear partida…", _preparar, _inicio)
	crear.name = "CreateButton"
	crear.tooltip_text = "Eliges cuántas personas y máquinas juegan, y el mapa"
	var cod := Label.new()
	cod.text = "O entra en la de un amigo, con su código"
	cod.add_theme_color_override("font_color", ACCENT)
	_inicio.add_child(cod)
	_add_civs()
	_add_colors()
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
	l1.text = "Entrad con este código:"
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
	_mesa = VBoxContainer.new()
	_mesa.name = "Seats"
	_mesa.add_theme_constant_override("separation", 4)
	_espera.add_child(_mesa)
	_opciones_label = Label.new()
	_opciones_label.name = "MatchOptions"
	_opciones_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opciones_label.add_theme_font_size_override("font_size", 12)
	_opciones_label.add_theme_color_override("font_color", ACCENT)
	_espera.add_child(_opciones_label)
	_espera_label = Label.new()
	_espera.add_child(_espera_label)
	_ya_btn = add_button("Empezar", func() -> void: partida.empezar_ya(), _espera)
	_ya_btn.name = "StartNowButton"
	status_label = add_label("", 12, Color(1.0, 0.6, 0.5))
	status_label.name = "StatusLabel"
	add_button("Atrás", _atras)
	if partida != null:
		partida.sala_recibida.connect(_on_sala)
		partida.amigo_entra.connect(func(_n: String) -> void: _on_sala(partida.sala))
		partida.mesa_cambiada.connect(func() -> void: _on_sala(partida.sala))
		partida.fallo.connect(func(t: String) -> void: status_label.text = t)
		if not partida.disponible():
			status_label.text = PartidaRed.MOTIVOS["sin_servidor"]
			crear.disabled = true
			unir.disabled = true
	(unir if codigo_inicial != "" else crear).grab_focus.call_deferred()


## Civilización con la que juega este jugador; se recuerda de una partida a otra.
func _add_civs() -> void:
	var data: GameData = _data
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


## Color que se pide al unirse; si ya lo tiene otro, toca el de ese sitio.
func _add_colors() -> void:
	_colors = HBoxContainer.new()
	_colors.name = "Colors"
	_colors.tooltip_text = "Tu color. Si ya lo tiene otro, te toca uno libre."
	_inicio.add_child(_colors)
	var group := ButtonGroup.new()
	var palette: Array[String] = _data.player_palette()
	var antes: String = String(_opcion("color", palette[1]))
	for c in palette:
		var b := Button.new()
		b.icon = NewGamePanel._swatch(c)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = c == antes
		b.tooltip_text = _colors.tooltip_text
		b.pressed.connect(func() -> void: _guardar_opcion("color", c))
		_colors.add_child(b)
	_guardar_opcion("color", antes)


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


## Quién juega y en qué mapa; al aceptar se crea la sala.
func _preparar() -> void:
	var nombre: String = _nombre()
	var p := NewGamePanel.new(true)
	p.layer = layer + 1
	add_child(p)
	p.closed.connect(p.queue_free)
	p.start_requested.connect(func(semilla: int, players: Array, map_type: String, map_size: int, options: Dictionary) -> void:
		p.queue_free()
		status_label.text = "Creando la partida…"
		partida.crear(nombre, semilla % 1000000007, players, map_type, map_size, options))


func _unirse() -> void:
	var c: String = code_edit.text.strip_edges().to_upper()
	if c.length() != 5:
		status_label.text = "El código tiene 5 letras."
		return
	status_label.text = "Entrando…"
	partida.unirse(c, _nombre(), _civ(), String(_opcion("color", "")))


func _volver(s: Dictionary) -> void:
	status_label.text = "Volviendo a la partida…"
	partida.volver(String(s.get("codigo", "")), String(s.get("ficha", "")))


## La sala de espera: el código y la mesa, con quién ha entrado ya.
func _on_sala(d: Dictionary) -> void:
	if partida.completa():
		return # empieza la partida (main.gd)
	_inicio.visible = false
	_espera.visible = true
	status_label.text = ""
	_codigo_label.text = String(d.get("codigo", ""))
	_enlace_label.text = enlace_amigo(_base, String(d.get("codigo", "")), partida.config.prefijo)
	_copiar_btn.text = "Copiar enlace" if _enlace_label.text != "" else "Copiar código"
	for c in _mesa.get_children():
		_mesa.remove_child(c)
		c.queue_free()
	for f: Dictionary in filas_mesa(d, partida.plaza, _data):
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		_mesa.add_child(fila)
		var color := TextureRect.new()
		color.texture = NewGamePanel._swatch(f["color"])
		color.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		fila.add_child(color)
		var l := Label.new()
		l.text = f["texto"]
		fila.add_child(l)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.modulate.a = 0.5 if f["libre"] else 1.0
		if int(f["team"]) > 0:
			var tag := Label.new()
			tag.text = "Equipo"
			fila.add_child(tag)
			var sitio: int = f["sitio"]
			var team := NewGamePanel.team_select(int(f["team"]), func(t: int) -> void: partida.cambiar_equipo(sitio, t))
			team.name = "Team%d" % (sitio + 1)
			team.disabled = partida.plaza != 0 and not f["mio"]
			fila.add_child(team)
	var mesa: Variant = d.get("mesa")
	var opciones: Variant = (mesa as Dictionary).get("opciones") if mesa is Dictionary else null
	_opciones_label.text = _data.options_text(opciones) if opciones is Dictionary else ""
	_opciones_label.visible = _opciones_label.text != ""
	var dentro: int = partida.nombres.filter(func(n: Variant) -> bool: return n != null).size()
	var espera: bool = bool(d.get("espera", false))
	var todos: bool = dentro == partida.nombres.size()
	var solos: bool = NewGamePanel.one_team(JuegoRed.jugadores(d, _data.player_palette())) # sin contar los sitios libres
	_espera_label.text = "Han entrado %d de %d." % [dentro, partida.nombres.size()]
	if dentro >= 2 and solos:
		_espera_label.text += " Hacen falta al menos dos equipos."
	elif not espera:
		_espera_label.text += " Empieza sola cuando entren todos."
	elif partida.plaza != 0:
		_espera_label.text += " Empieza cuando lo diga %s." % String(partida.nombres[0])
	_ya_btn.visible = partida.plaza == 0 and (espera or partida.nombres.size() > 2)
	_ya_btn.text = "Empezar" if todos else "Empezar con los que estamos"
	_ya_btn.tooltip_text = "" if todos else "Los sitios libres se quitan"
	_ya_btn.disabled = dentro < 2 or solos


## Filas de la mesa: `{texto, color, libre, team, sitio, mio}`, con los colores con los que se jugará; `team` 0 = sala sin equipos.
static func filas_mesa(sala: Dictionary, plaza: int, data: GameData) -> Array:
	var palette: Array[String] = data.player_palette()
	var nombres: Array = sala.get("nombres", [])
	var mesa: Variant = sala.get("mesa")
	var out: Array = []
	for j: Dictionary in JuegoRed.jugadores(sala, palette):
		var civ: String = data.civ_name(j["civ"]) if data.has_civ(j["civ"]) else "civilización al azar"
		var quien: String = String(NewGamePanel.NAMES.get(j["ai"], j["ai"]))
		if j.has("plaza"):
			quien = String(j["name"]) + (" (tú)" if int(j["plaza"]) == plaza else "")
		out.append({"texto": "%s · %s" % [quien, civ], "color": j["color"], "libre": false,
			"team": int(j["team"]), "sitio": int(j["sitio"]), "mio": int(j.get("plaza", -1)) == plaza})
	var usados: Array = out.map(func(f: Dictionary) -> String: return f["color"])
	var sitios: Array = (mesa as Dictionary).get("jugadores", []) if mesa is Dictionary else []
	var de_personas: Array = range(sitios.size()).filter(func(k: int) -> bool: return String(sitios[k].get("ai", "")) == "")
	for i in nombres.size():
		if nombres[i] == null:
			var libres: Array = palette.filter(func(c: String) -> bool: return not usados.has(c))
			out.append({"texto": "Sitio libre", "color": libres[0] if mesa is Dictionary and not libres.is_empty() else palette[i], "libre": true,
				"team": int(sitios[de_personas[i]].get("team", 0)) if i < de_personas.size() else 0,
				"sitio": int(de_personas[i]) if i < de_personas.size() else -1, "mio": false})
			usados.append(out[-1]["color"])
	return out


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
