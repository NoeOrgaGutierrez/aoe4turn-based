extends "res://tests/base_test.gd"
## Partida en red sin red (#230, partes 5 a 7): mensajes del servidor, turnos, reconstrucción y lo que se recuerda.

const TMP_CFG := "user://test_red.cfg"
const TMP_DIR := "user://test_red"


func _setup() -> void:
	RedGuardado.archivo = TMP_CFG
	RedGuardado.carpeta = TMP_DIR
	_clean()


func _clean() -> void:
	if FileAccess.file_exists(TMP_CFG):
		DirAccess.remove_absolute(TMP_CFG)
	for path in [TMP_DIR, TMP_DIR + "_b", TMP_DIR + "_x", TMP_DIR + "_y"]:
		var d := DirAccess.open(path)
		if d != null:
			for f in d.get_files():
				d.remove(f)


func _end() -> void:
	_clean()
	RedGuardado.archivo = "user://red.cfg"
	RedGuardado.carpeta = "user://red"


func _cfg() -> RedConfig:
	var c := RedConfig.new()
	c.apply({"servidor": "ws://127.0.0.1:1", "prefijo": "pr-9", "version": "v1"})
	return c


## Una PartidaRed sin conexión real: lo que "envía" se apunta en `enviados`.
class ClienteFalso extends ClienteSala:
	var enviados: Array = []
	func enviar(d: Dictionary) -> void:
		enviados.append(d)
	func esta_abierta() -> bool:
		return true


func _partida() -> PartidaRed:
	var p := PartidaRed.new(_cfg())
	p.cliente = ClienteFalso.new()
	return p


func _sala(plaza: int, turnos: Array = [], extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"t": "sala", "codigo": "KMTRQ", "prefijo": "pr-9", "plaza": plaza, "semilla": 77, "version": "v1",
		"nombres": ["Ana", "Luis"], "conectados": [true, true], "turno": turnos.size() + 1, "turnos": turnos,
		"enviadas": false, "mias": null, "rendido": -1}
	d.merge(extra, true)
	return d


func test_crear_recuerda_la_ficha_y_la_sala() -> void:
	_setup()
	var p := _partida()
	p.procesar({"t": "creada", "codigo": "KMTRQ", "ficha": "abc", "plaza": 0})
	p.procesar(_sala(0, [], {"nombres": ["Ana", null]}))
	assert_eq(p.plaza, 0)
	assert_eq(p.nombre_amigo(), "")
	p.procesar({"t": "entra", "nombre": "Luis", "civ": "rus"})
	assert_eq(p.nombre_amigo(), "Luis")
	assert_eq(p.civs[1], "rus", "la civilización que ha elegido el amigo")
	var s: Dictionary = RedGuardado.sala("pr-9", "KMTRQ")
	assert_eq(String(s["ficha"]), "abc")
	assert_eq(String(s["amigo"]), "Luis")
	assert_eq(RedGuardado.salas("pr-9").size(), 1)
	assert_eq(RedGuardado.salas("").size(), 0, "las salas de otra preview no salen")
	assert_eq(p.enlace_para_volver("https://x.io/aoe/pr-9/"), "https://x.io/aoe/pr-9/?sala=KMTRQ&ficha=abc&prefijo=pr-9")
	_end()


func test_ordenes_sin_confirmar_se_repiten_al_volver() -> void:
	_setup()
	var p := _partida()
	p.procesar({"t": "unido", "ficha": "f", "plaza": 1})
	p.codigo = "KMTRQ"
	p.enviar_ordenes(1, [{"f": "order_explore", "a": [[3]]}], "suma")
	var c: ClienteFalso = p.cliente
	assert_eq(c.enviados.size(), 1)
	# Se corta antes de que llegue: al volver, el servidor dice que no las tiene.
	p._on_cerrada()
	p.procesar(_sala(1, [], {"enviadas": false}))
	assert_eq(c.enviados.size(), 2, "se vuelven a mandar")
	assert_eq(c.enviados[1]["turno"], 1)
	p.procesar({"t": "recibidas", "turno": 1})
	p.procesar(_sala(1, [], {"enviadas": true}))
	assert_eq(c.enviados.size(), 2, "ya confirmadas: no se repiten")
	# Dos envíos seguidos y solo se confirma el primero: el último se repite aunque el servidor ya tenga órdenes.
	p.enviar_ordenes(1, ["a"], "suma")
	p.enviar_ordenes(1, ["a", "b"], "suma")
	p.procesar({"t": "recibidas", "turno": 1})
	p._on_cerrada()
	p.procesar(_sala(1, [], {"enviadas": true}))
	assert_eq(c.enviados.size(), 5)
	assert_eq(c.enviados[-1]["ordenes"], ["a", "b"])
	_end()


func test_errores_de_entrada_dejan_de_reintentar() -> void:
	_setup()
	var p := _partida()
	var motivos: Array[String] = []
	p.fallo.connect(func(t: String) -> void: motivos.append(t))
	p.procesar({"t": "error", "motivo": "llena"})
	assert_eq(motivos, [PartidaRed.MOTIVOS["llena"]] as Array[String])
	p.procesar({"t": "error", "motivo": "otra_cosa"})
	assert_true(motivos[1].contains("otra_cosa"))
	_end()


func _juego(plaza: int) -> Array:
	var s := GameSession.new()
	var p := _partida()
	p.procesar({"t": "unido" if plaza == 1 else "creada", "codigo": "KMTRQ", "ficha": "f%d" % plaza, "plaza": plaza})
	p.codigo = "KMTRQ"
	var j := JuegoRed.new(s, p)
	j._ready()
	return [s, p, j]


func test_dos_navegadores_juegan_turnos_por_la_red_falsa() -> void:
	_setup()
	var a: Array = _juego(0)
	RedGuardado.carpeta = TMP_DIR + "_b" # cada navegador su copia
	var b: Array = _juego(1)
	RedGuardado.carpeta = TMP_DIR
	var sa: GameSession = a[0]
	var sb: GameSession = b[0]
	(a[2] as JuegoRed).empezar(_sala(0))
	(a[0] as GameSession).hold_resolution = false # sin vista que anime
	RedGuardado.carpeta = TMP_DIR + "_b"
	(b[2] as JuegoRed).empezar(_sala(1))
	(b[0] as GameSession).hold_resolution = false # sin vista que anime
	RedGuardado.carpeta = TMP_DIR
	assert_eq(sa.me, "player")
	assert_eq(sb.me, "rival")
	assert_true(not sa.rival_ai_enabled and not sb.rival_ai_enabled, "sin IA")
	assert_eq(sa.checksum(), sb.checksum())
	for turn in range(1, 4):
		# Cada uno manda su explorador a explorar y termina el turno.
		for pair in [[sa, "player"], [sb, "rival"]]:
			var s: GameSession = pair[0]
			for u: Unit in s.state.units.values():
				if u.owner == pair[1] and u.kind == "scout":
					s.order_explore([u.id] as Array[int])
		(a[2] as JuegoRed).terminar_turno()
		(b[2] as JuegoRed).terminar_turno()
		assert_true(not sa.is_resolving and (a[2] as JuegoRed).esperando, "esperando al otro, sin bloquear")
		var ea: Dictionary = (a[1].cliente as ClienteFalso).enviados[-1]
		var eb: Dictionary = (b[1].cliente as ClienteFalso).enviados[-1]
		assert_eq(ea["suma"], eb["suma"], "turno %d: misma suma al empezar" % turn)
		assert_eq(int(ea["turno"]), turn)
		# El servidor reparte las dos.
		var msg: Dictionary = {"t": "turno", "turno": turn, "ordenes": [ea["ordenes"], eb["ordenes"]]}
		a[1].procesar(msg)
		RedGuardado.carpeta = TMP_DIR + "_b"
		b[1].procesar(msg)
		RedGuardado.carpeta = TMP_DIR
		assert_eq(sa.state.turn, turn + 1)
		assert_eq(sa.checksum(), sb.checksum(), "turno %d: mismo estado" % turn)
		assert_true(not sa.is_resolving, "se puede volver a ordenar")
	_end()


func _explorador(s: GameSession) -> Unit:
	for u: Unit in s.state.units.values():
		if u.owner == s.me and u.kind == "scout":
			return u
	return null


func test_seguir_dando_ordenes_tras_terminar_el_turno() -> void:
	_setup()
	var a: Array = _juego(0)
	var s: GameSession = a[0]
	var j: JuegoRed = a[2]
	var c: ClienteFalso = a[1].cliente
	j.empezar(_sala(0))
	s.hold_resolution = false # sin vista que anime
	j.terminar_turno()
	assert_eq(c.enviados.size(), 1)
	var scout: Unit = _explorador(s)
	s.order_explore([scout.id] as Array[int])
	j._mandar_cambios() # en el juego, al acabar el fotograma
	assert_eq(c.enviados.size(), 2, "la orden de después también se manda")
	assert_eq(c.enviados[1]["ordenes"], [{"f": "order_explore", "a": [[scout.id]]}])
	assert_eq(c.enviados[0]["ordenes"], [], "el primer envío no se toca")
	j._mandar_cambios()
	j.terminar_turno()
	assert_eq(c.enviados.size(), 2, "sin nada nuevo no se manda nada")
	# Al recargar la página mientras espera, sigue desde lo que había mandado.
	RedGuardado.carpeta = TMP_DIR + "_b"
	var b: Array = _juego(0)
	(b[2] as JuegoRed).empezar(_sala(0, [], {"enviadas": true, "mias": c.enviados[1]["ordenes"]}))
	assert_true((b[2] as JuegoRed).esperando and not (b[0] as GameSession).is_resolving)
	assert_eq(_explorador(b[0]).order.type, Order.TYPE_EXPLORE, "ve sus órdenes")
	assert_eq((b[0] as GameSession).order_log.entries.size(), 1, "y no las pierde al añadir otra")
	assert_eq((b[2] as JuegoRed).suma, j.suma, "la suma es la del inicio del turno")
	RedGuardado.carpeta = TMP_DIR
	# Una orden que no llega a tiempo no entra: vale lo que reparte el servidor.
	s.cancel_orders([scout.id] as Array[int])
	a[1].procesar({"t": "turno", "turno": 1, "ordenes": [c.enviados[1]["ordenes"], []]})
	j._mandar_cambios()
	assert_eq(c.enviados.size(), 2, "cerrado el turno ya no se manda")
	assert_eq(s.state.turn, 2)
	assert_true(not j.esperando)
	assert_eq(_explorador(s).order.type, Order.TYPE_EXPLORE)
	_end()


func test_reconstruir_desde_el_servidor_y_desde_la_copia_local() -> void:
	_setup()
	# Partida de referencia: 4 turnos con órdenes de los dos.
	var ref: Array = _juego(0)
	var rs: GameSession = ref[0]
	(ref[2] as JuegoRed).empezar(_sala(0))
	(ref[0] as GameSession).hold_resolution = false # sin vista que anime
	var turnos: Array = []
	for turn in range(1, 5):
		var op: Array = []
		var orv: Array = []
		for u: Unit in rs.state.units.values():
			if u.kind == "scout":
				var e: Dictionary = {"f": "order_explore", "a": [[u.id]]}
				(op if u.owner == "player" else orv).append(e)
		turnos.append({"turno": turn, "ordenes": [op, orv]})
		ref[1].procesar({"t": "turno", "turno": turn, "ordenes": [op, orv]})
	assert_eq(rs.state.turn, 5)
	# Sin copia local: desde el turno 1.
	RedGuardado.carpeta = TMP_DIR + "_x"
	var x: Array = _juego(1)
	(x[2] as JuegoRed).empezar(_sala(1, turnos))
	(x[0] as GameSession).hold_resolution = false # sin vista que anime
	assert_eq((x[0] as GameSession).state.turn, 5)
	assert_eq((x[0] as GameSession).checksum(), rs.checksum(), "reconstruida desde la semilla y las órdenes")
	# Con la copia del turno 3 (la de un navegador que se quedó ahí): solo resuelve los que faltan.
	var y: Array = _juego(0)
	var y_s: GameSession = y[0]
	RedGuardado.carpeta = TMP_DIR + "_y"
	(y[2] as JuegoRed).empezar(_sala(0, turnos.slice(0, 2)))
	(y[0] as GameSession).hold_resolution = false # sin vista que anime
	assert_eq(y_s.state.turn, 3)
	var z: Array = _juego(0)
	(z[2] as JuegoRed).empezar(_sala(0, turnos))
	(z[0] as GameSession).hold_resolution = false # sin vista que anime
	assert_eq((z[0] as GameSession).checksum(), rs.checksum(), "desde la copia del turno 3")
	RedGuardado.carpeta = TMP_DIR
	_end()


func test_rendirse_en_red_y_volver_a_una_partida_terminada() -> void:
	_setup()
	var a: Array = _juego(1)
	(a[2] as JuegoRed).empezar(_sala(1))
	(a[0] as GameSession).hold_resolution = false # sin vista que anime
	(a[2] as JuegoRed).terminar_turno()
	a[1].procesar({"t": "rendido", "plaza": 0})
	assert_eq((a[0] as GameSession).state.winner, "rival", "se rindió el anfitrión: gana el invitado")
	var b: Array = _juego(0)
	(b[2] as JuegoRed).empezar(_sala(0, [], {"rendido": 0}))
	(b[0] as GameSession).hold_resolution = false # sin vista que anime
	assert_eq((b[0] as GameSession).state.winner, "rival", "al volver, la partida sigue terminada")
	_end()


func test_volver_con_ordenes_ya_enviadas_queda_esperando() -> void:
	_setup()
	var a: Array = _juego(0)
	(a[2] as JuegoRed).empezar(_sala(0, [], {"enviadas": true, "mias": []}))
	(a[0] as GameSession).hold_resolution = false # sin vista que anime
	assert_true((a[2] as JuegoRed).esperando)
	assert_true(not (a[0] as GameSession).is_resolving, "puede seguir dando órdenes")
	_end()


func test_textos_de_estado() -> void:
	assert_eq(JuegoRed.texto_estado(false, true, ["Luis"], [], []), "Sin conexión, reintentando…")
	assert_eq(JuegoRed.texto_estado(true, true, ["Luis"], [], []), "Esperando a Luis…")
	assert_eq(JuegoRed.texto_estado(true, true, ["Luis", "Eva"], [], ["Ana"]), "Esperando a Luis y Eva…")
	assert_true(JuegoRed.texto_estado(true, true, ["Luis"], ["Luis"], []).contains("no está conectado"))
	assert_eq(JuegoRed.texto_estado(true, false, [], [], ["Luis"]), "Luis ya ha terminado su turno")
	assert_eq(JuegoRed.texto_estado(true, false, [], [], ["Ana", "Luis", "Eva"]), "Ana, Luis y Eva ya han terminado su turno")
	assert_true(JuegoRed.texto_estado(true, false, ["Luis"], ["Luis"], []).contains("seguir otro día"))
	assert_eq(JuegoRed.texto_estado(true, false, ["Luis"], [], []), "")


const MESA := {"jugadores": [{"ai": "", "civ": "rus", "color": "#3359cc"}, {"ai": "easy", "civ": "", "color": ""},
	{"ai": "", "civ": "", "color": ""}, {"ai": "", "civ": "", "color": ""}], "mapa": "llanura", "tam": 48}


func _sala_tres(plaza: int, turnos: Array = [], extra: Dictionary = {}) -> Dictionary:
	var palette: Array[String] = _palette()
	var mesa: Dictionary = MESA.duplicate(true)
	for i in 4:
		mesa["jugadores"][i]["color"] = palette[i]
	var d: Dictionary = {"mesa": mesa, "nombres": ["Ana", "Luis", "Eva"], "civs": ["rus", "japon", ""],
		"colores": [palette[0], palette[1], palette[5]], "conectados": [true, true, true], "fuera": [], "listos": [false, false, false]}
	d.merge(extra, true)
	return _sala(plaza, turnos, d)


func _palette() -> Array[String]:
	var data := GameData.new()
	data.load_all()
	return data.player_palette()


func test_la_mesa_junta_personas_y_maquinas() -> void:
	var palette: Array[String] = _palette()
	var lista: Array = JuegoRed.jugadores(_sala_tres(0), palette)
	assert_eq(lista.map(func(p: Dictionary) -> Array: return [p.get("name", ""), p["ai"], p["color"]]),
		[["Ana", "", palette[0]], ["", "easy", palette[1]], ["Luis", "", palette[2]], ["Eva", "", palette[5]]],
		"el color de Luis lo tiene la máquina: le toca el de su sitio")
	var sin_eva: Array = JuegoRed.jugadores(_sala_tres(0, [], {"nombres": ["Ana", "Luis"]}), palette)
	assert_eq(sin_eva.size(), 3, "un sitio que sobra no juega")


func test_equipos_en_la_sala_de_espera() -> void:
	_setup()
	var p := _partida()
	p.procesar({"t": "unido", "codigo": "KMTRQ", "ficha": "f", "plaza": 1})
	var sala: Dictionary = _sala_tres(1, [], {"espera": true, "nombres": ["Ana", "Luis", null]})
	for i in 4:
		sala["mesa"]["jugadores"][i]["team"] = i + 1
	p.procesar(sala)
	var data := GameData.new()
	data.load_all()
	var filas: Array = AmigoPanel.filas_mesa(p.sala, 1, data)
	assert_eq(filas.map(func(f: Dictionary) -> Array: return [f["team"], f["sitio"], f["mio"], f["libre"]]),
		[[1, 0, false, false], [2, 1, false, false], [3, 2, true, false], [4, 3, false, true]], "Luis es el tercero de la mesa; el cuarto está libre")
	p.cambiar_equipo(2, 1)
	assert_eq((p.cliente as ClienteFalso).enviados[-1], {"t": "equipo", "sitio": 2, "equipo": 1})
	var avisos: Array = []
	p.mesa_cambiada.connect(func() -> void: avisos.append(1))
	var mesa: Dictionary = sala["mesa"].duplicate(true)
	mesa["jugadores"][2]["team"] = 1.0 # como llega por JSON
	p.procesar({"t": "mesa", "mesa": mesa})
	assert_eq(avisos.size(), 1)
	p.procesar({"t": "entra", "plaza": 2, "nombre": "Eva"})
	assert_true(not p.completa(), "están todos, pero espera la salida del anfitrión")
	p.procesar({"t": "empieza", "plazas": 3})
	assert_true(p.completa())
	var s := GameSession.new()
	JuegoRed.new(s, p).empezar(p.sala)
	assert_true(s.state.allied("player", "p3"), "Ana y Luis van juntos")
	assert_true(not s.state.allied("player", "rival") and not s.state.allied("p3", "p4"))
	_end()


func test_tres_personas_y_una_maquina_llegan_a_lo_mismo() -> void:
	_setup()
	var juegos: Array = []
	for plaza in 3:
		RedGuardado.carpeta = TMP_DIR + ["", "_x", "_y"][plaza]
		var j: Array = _juego(plaza)
		j[1].procesar(_sala_tres(plaza))
		(j[2] as JuegoRed).empezar(_sala_tres(plaza))
		(j[0] as GameSession).hold_resolution = false
		juegos.append(j)
	assert_eq(juegos.map(func(j: Array) -> String: return j[0].me), ["player", "p3", "p4"], "la máquina ocupa el segundo bando")
	var turnos: Array = []
	for turn in range(1, 5):
		var ordenes: Array = []
		for i in 3:
			if turn == 4 and i == 2:
				ordenes.append([]) # Eva se rinde en el turno 4
				continue
			var s: GameSession = juegos[i][0]
			for u: Unit in s.state.units.values():
				if u.owner == s.me and u.kind == "scout":
					s.order_explore([u.id] as Array[int])
			(juegos[i][2] as JuegoRed).terminar_turno()
			ordenes.append((juegos[i][1].cliente as ClienteFalso).enviados[-1]["ordenes"])
		var msg: Dictionary = {"t": "turno", "turno": turn, "ordenes": ordenes, "fuera": [2] if turn == 4 else []}
		turnos.append(msg)
		for i in 3:
			RedGuardado.carpeta = TMP_DIR + ["", "_x", "_y"][i]
			if turn == 4:
				juegos[i][1].procesar({"t": "rendido", "plaza": 2})
			juegos[i][1].procesar(msg)
			assert_eq((juegos[i][0] as GameSession).checksum(), (juegos[0][0] as GameSession).checksum(), "turno %d, plaza %d" % [turn, i])
	var st: GameState = (juegos[0][0] as GameSession).state
	assert_eq(st.turn, 5)
	assert_eq(st.eliminated, ["p4"] as Array[String], "Eva ya no juega y los demás siguen")
	assert_eq(st.winner, "")
	assert_true((juegos[2][2] as JuegoRed).esperando, "Eva solo mira")
	RedGuardado.carpeta = TMP_DIR + "_b"
	var otra: Array = _juego(1)
	otra[1].procesar(_sala_tres(1, turnos, {"fuera": [2]}))
	(otra[2] as JuegoRed).empezar(_sala_tres(1, turnos, {"fuera": [2]}))
	assert_eq((otra[0] as GameSession).checksum(), (juegos[0][0] as GameSession).checksum(), "reconstruida desde el servidor")
	# Luis también se va: solo queda Ana con la máquina, así que sigue.
	juegos[0][1].procesar({"t": "rendido", "plaza": 1})
	assert_eq(st.winner, "")
	juegos[0][1].procesar({"t": "rendido", "plaza": 0})
	assert_true((juegos[0][0] as GameSession).state.winner != "", "sin personas se acaba")
	RedGuardado.carpeta = TMP_DIR
	_end()


func test_enlaces_y_parametros() -> void:
	assert_eq(AmigoPanel.enlace_amigo("https://x.io/g/", "KMTRQ", ""), "https://x.io/g/?sala=KMTRQ")
	assert_eq(AmigoPanel.enlace_amigo("https://x.io/g/pr-3/", "KMTRQ", "pr-3"), "https://x.io/g/pr-3/?sala=KMTRQ&prefijo=pr-3")
	assert_eq(AmigoPanel.enlace_amigo("", "KMTRQ", ""), "", "fuera de la web solo el código")
	var main_script: GDScript = load("res://src/ui/main.gd")
	assert_eq(main_script.params_from_query("?sala=kmtrq"), {"codigo": "KMTRQ"})
	assert_eq(main_script.params_from_query("?sala=KMTRQ&ficha=ab12&prefijo=pr-3"), {"codigo": "KMTRQ", "ficha": "ab12"})
	assert_eq(main_script.params_from_query(""), {})
	assert_eq(main_script.params_from_query("?ficha=x"), {}, "sin sala no hay nada")
	assert_eq(AmigoPanel.texto_sala({"codigo": "KMTRQ", "amigo": "Luis", "turno": 12}), "Partida KMTRQ con Luis · turno 12")


func test_pausa_en_red() -> void:
	var ids: Array = []
	for e: Dictionary in PauseMenu.entries(false, true):
		ids.append(e["id"])
		if e["id"] == "save" or e["id"] == "load":
			assert_true(not e["enabled"], "%s desactivado en red" % e["id"])
	assert_true(ids.has("link"), "enlace para volver")
	assert_true(not PauseMenu.entries(false).any(func(e: Dictionary) -> bool: return e["id"] == "link"), "contra la IA no")
