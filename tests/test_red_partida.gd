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


func _sala(plaza: int, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"t": "sala", "codigo": "KMTRQ", "prefijo": "pr-9", "plaza": plaza, "semilla": 77, "version": "v1",
		"nombres": ["Ana", "Luis"], "conectados": [true, true], "bandos": true, "ultima": 0}
	d.merge(extra, true)
	return d


func test_crear_recuerda_la_ficha_y_la_sala() -> void:
	_setup()
	var p := _partida()
	p.procesar({"t": "creada", "codigo": "KMTRQ", "ficha": "abc", "plaza": 0})
	p.procesar(_sala(0, {"nombres": ["Ana", null]}))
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


func test_jugadas_sin_confirmar_se_repiten_al_volver() -> void:
	_setup()
	var p := _partida()
	p.procesar({"t": "unido", "ficha": "f", "plaza": 1})
	p.codigo = "KMTRQ"
	p.procesar(_sala(1))
	var c: ClienteFalso = p.cliente
	assert_eq(p.enviar_jugada({"f": "fin"}), 1)
	assert_eq(c.enviados[-1], {"t": "jugada", "id": 1, "j": {"f": "fin"}})
	var llegan: Array = []
	p.jugadas_recibidas.connect(func(l: Array) -> void: llegan.append_array(l))
	p.procesar({"t": "jugadas", "desde": 0, "total": 2, "lista": [[0, 1, {"f": "a"}], [1, 1, {"f": "fin"}]]})
	assert_eq(llegan.size(), 2)
	# Se corta con dos sin volver: al reconectar pide desde la tercera y repite solo la que el servidor no tiene.
	p.enviar_jugada({"f": "b"})
	p._on_cerrada()
	assert_eq(p._primero["desde"], 2)
	p.enviar_jugada({"f": "c"})
	assert_eq(c.enviados[-1]["id"], 2, "sin ponerse al día no se manda nada")
	p.procesar(_sala(1, {"ultima": 2}))
	p.procesar({"t": "jugadas", "desde": 2, "total": 3, "lista": [[1.0, 2.0, {"f": "b"}]]})
	assert_eq(c.enviados[-1], {"t": "jugada", "id": 3, "j": {"f": "c"}})
	assert_eq(c.enviados.size(), 3)
	# Un hueco: se piden otra vez. Y lo repetido no entra dos veces.
	p.procesar({"t": "jugadas", "desde": 5, "total": 6, "lista": [[0, 2, {"f": "d"}]]})
	assert_eq(c.enviados[-1]["t"], "volver")
	assert_eq(c.enviados[-1]["desde"], 3)
	p.procesar({"t": "jugadas", "desde": 2, "total": 4, "lista": [[1, 2, {"f": "b"}], [1, 3, {"f": "c"}]]})
	assert_eq(llegan.size(), 4)
	_end()


func test_una_sala_de_antes_no_se_puede_seguir() -> void:
	_setup()
	var p := _partida()
	var motivos: Array[String] = []
	p.fallo.connect(func(t: String) -> void: motivos.append(t))
	p.procesar(_sala(0, {"bandos": false}))
	assert_eq(motivos, [PartidaRed.MOTIVOS["otra_version"]] as Array[String])
	assert_true(not p.completa())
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


## Un servidor de mentira: numera las jugadas y las reparte cuando se le dice (`repartir`), como `sala.js`.
class Servidor:
	var juegos: Array = [] # [sesión, PartidaRed, JuegoRed, carpeta]
	var jugadas: Array = []

	## Recoge lo que han mandado, plaza a plaza en el orden de `orden`, y se lo da a todos pasado por JSON.
	func repartir(orden: Array = []) -> void:
		var desde: int = jugadas.size()
		for i: int in (orden if not orden.is_empty() else range(juegos.size())):
			var c: ClienteFalso = juegos[i][1].cliente
			for m: Dictionary in c.enviados:
				if m["t"] == "jugada":
					jugadas.append([i, m["id"], m["j"]])
			c.enviados.clear()
		var msg: String = JSON.stringify({"t": "jugadas", "desde": desde, "lista": jugadas.slice(desde), "total": jugadas.size()})
		for j: Array in juegos:
			RedGuardado.carpeta = j[3]
			j[1].procesar(JSON.parse_string(msg))
		RedGuardado.carpeta = TMP_DIR

	func iguales() -> bool:
		return juegos.all(func(j: Array) -> bool: return j[0].checksum() == juegos[0][0].checksum())


func _juego(plaza: int, sala: Dictionary, carpeta: String = TMP_DIR) -> Array:
	RedGuardado.carpeta = carpeta
	var s := GameSession.new()
	var p := _partida()
	p.procesar({"t": "unido" if plaza > 0 else "creada", "codigo": "KMTRQ", "ficha": "f%d" % plaza, "plaza": plaza})
	p.codigo = "KMTRQ"
	var j := JuegoRed.new(s, p)
	j._ready()
	p.procesar(sala)
	j.empezar(sala)
	s.hold_resolution = false # sin vista que anime
	RedGuardado.carpeta = TMP_DIR
	return [s, p, j, carpeta]


## Vuelve a la sala con otra página: con la copia que haya en `carpeta` y las jugadas que falten.
func _volver(plaza: int, sala: Dictionary, jugadas: Array, carpeta: String) -> Array:
	RedGuardado.carpeta = carpeta
	var s := GameSession.new()
	var p := _partida()
	p.volver("KMTRQ", "f%d" % plaza)
	p.cliente = ClienteFalso.new()
	var j := JuegoRed.new(s, p)
	j._ready()
	var desde: int = p.recibidas
	p.procesar(sala)
	j.empezar(sala)
	if (p.cliente as ClienteFalso).enviados.size() > 0: # la copia no valía
		desde = 0
	p.procesar(JSON.parse_string(JSON.stringify({"t": "jugadas", "desde": desde, "lista": jugadas.slice(desde), "total": jugadas.size()})))
	s.hold_resolution = false
	RedGuardado.carpeta = TMP_DIR
	return [s, p, j, carpeta, desde]


func _dos() -> Servidor:
	var srv := Servidor.new()
	for i in 2:
		srv.juegos.append(_juego(i, _sala(i), TMP_DIR + ["", "_b"][i]))
	return srv


func _tropa(s: GameSession, who: String = "") -> Unit:
	return s.state.units.values().filter(func(u: Unit) -> bool:
		return u.owner == (who if who != "" else s.me) and s.data.is_military(u.kind))[0]


func _explorador(s: GameSession) -> Unit:
	return s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == s.me and u.kind == "scout")[0]


func _aldeano(s: GameSession) -> Unit:
	return s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == s.me and u.kind == "villager")[0]


## Una casilla libre a `d` casillas de `u`.
func _libre(s: GameSession, u: Unit, d: int = 1) -> Vector2i:
	for x in range(-d, d + 1):
		for y in range(-d, d + 1):
			var c: Vector2i = u.pos + Vector2i(x, y)
			if maxi(absi(x), absi(y)) == d and s.state.map.is_walkable(c) \
					and not s.state.units.values().any(func(o: Unit) -> bool: return o.pos == c):
				return c
	return u.pos


func test_se_juega_por_bandos_y_cada_uno_ve_ya_lo_del_otro() -> void:
	_setup()
	var srv := _dos()
	var a: GameSession = srv.juegos[0][0]
	var b: GameSession = srv.juegos[1][0]
	var ja: JuegoRed = srv.juegos[0][2]
	var jb: JuegoRed = srv.juegos[1][2]
	assert_eq([a.me, b.me], ["player", "rival"])
	assert_true(srv.iguales())
	assert_true(a.my_turn() and not b.my_turn(), "empieza el equipo de quien crea la partida")
	var u: Unit = _tropa(a)
	var to: Vector2i = _libre(a, u)
	a.order_move([u.id] as Array[int], to)
	assert_eq(_tropa(a).pos, to, "en su pantalla anda al momento")
	srv.repartir()
	assert_eq((b.state.units[u.id] as Unit).pos, to, "y el otro lo ve ya, sin esperar al final del turno")
	# Fuera de su turno, una tropa guarda la orden y un aldeano también la recibe, pero no andan todavía.
	var t: Unit = _tropa(b)
	var from: Vector2i = t.pos
	b.order_move([t.id] as Array[int], _libre(b, t))
	jb.terminar_turno()
	assert_eq(t.pos, from, "no es su turno")
	assert_true(not t.is_idle(), "se guarda para cuando le toque")
	ja.terminar_turno()
	assert_true(ja.terminado())
	srv.repartir([1, 0])
	assert_true(srv.iguales())
	assert_true(b.my_turn() and not a.my_turn(), "le toca al otro")
	assert_eq(a.state.turn, 1)
	jb.terminar_turno()
	srv.repartir()
	assert_eq([a.state.turn, b.state.turn], [2, 2])
	assert_true((b.state.units[t.id] as Unit).pos != from, "al terminar hace lo que tenía guardado")
	assert_true(a.my_turn() and srv.iguales())
	_end()


func test_si_dos_ordenes_se_cruzan_vale_el_orden_del_servidor() -> void:
	_setup()
	var srv := _dos()
	var a: GameSession = srv.juegos[0][0]
	var b: GameSession = srv.juegos[1][0]
	for turn in 4:
		# Los dos mandan cosas a la vez: ninguno ha visto lo del otro. Una vez le llega primero al servidor lo de cada uno.
		for s: GameSession in [a, b]:
			s.order_explore([_explorador(s).id] as Array[int])
			var v: Unit = _aldeano(s)
			s.order_move([v.id] as Array[int], _libre(s, v, 2))
			var tc: Building = s.state.buildings.values().filter(func(x: Building) -> bool: return x.owner == s.me)[0]
			s.queue_unit(tc.id, "villager")
		srv.repartir([1, 0] if turn % 2 == 0 else [0, 1])
		assert_true(srv.iguales(), "ronda %d" % turn)
		assert_eq((srv.juegos[0][2] as JuegoRed)._adelantadas.size(), 0)
		for i in 2:
			var tarde: Unit = _tropa(srv.juegos[i][0])
			srv.juegos[i][2].terminar_turno()
			srv.juegos[1 - i][0].order_move([_aldeano(srv.juegos[1 - i][0]).id] as Array[int], tarde.pos)
			srv.repartir([i, 1 - i])
			assert_true(srv.iguales(), "ronda %d, tras terminar %d" % [turn, i])
	assert_eq(a.state.turn, 5)
	_end()


func test_deshacer_un_movimiento_llega_a_los_dos() -> void:
	_setup()
	var srv := _dos()
	var a: GameSession = srv.juegos[0][0]
	var b: GameSession = srv.juegos[1][0]
	var u: Unit = _tropa(a)
	var from: Vector2i = u.pos
	a.order_move([u.id] as Array[int], _libre(a, u))
	srv.repartir()
	assert_true((b.state.units[u.id] as Unit).pos != from)
	# Se deshace a la vez que el otro manda algo, que llega antes: aquí se deshace todo, se hace lo suyo y se repite.
	assert_eq(a.undo_last(), [u.id] as Array[int])
	b.order_move([_aldeano(b).id] as Array[int], _libre(b, _aldeano(b)))
	srv.repartir([1, 0])
	assert_true(srv.iguales())
	for s: GameSession in [a, b]:
		assert_eq((s.state.units[u.id] as Unit).pos, from)
	_end()


func test_volver_desde_el_principio_y_desde_la_copia() -> void:
	_setup()
	var srv := _dos()
	for turn in 4:
		for i in 2:
			var s: GameSession = srv.juegos[i][0]
			s.order_explore([_explorador(s).id] as Array[int])
			srv.juegos[i][2].terminar_turno()
			srv.repartir()
	var a: GameSession = srv.juegos[0][0]
	a.order_move([_tropa(a).id] as Array[int], _libre(a, _tropa(a)))
	srv.repartir()
	assert_eq(a.state.turn, 5)
	var nada: Array = _volver(1, _sala(1), srv.jugadas, TMP_DIR + "_x")
	assert_eq(nada[4], 0)
	assert_eq((nada[0] as GameSession).checksum(), a.checksum(), "sin copia: con la semilla y todas las jugadas")
	var copia: Array = _volver(0, _sala(0), srv.jugadas, TMP_DIR)
	assert_eq(copia[4], srv.jugadas.size() - 1, "con la copia solo pide las de esta ronda")
	assert_eq((copia[0] as GameSession).checksum(), a.checksum())
	assert_true((copia[0] as GameSession).my_turn())
	var otra: Array = _volver(0, _sala(0, {"semilla": 78}), srv.jugadas, TMP_DIR)
	assert_eq((otra[1] as PartidaRed).recibidas, srv.jugadas.size(), "la copia de otra partida no vale: las pide todas")
	# Y los que vuelven siguen jugando con los demás.
	srv.juegos = [copia, nada]
	for i in 2:
		srv.juegos[i][2].terminar_turno()
		srv.repartir()
	assert_eq((nada[0] as GameSession).state.turn, 6)
	assert_true(srv.iguales())
	_end()


func test_rendirse_en_red_y_volver_a_una_partida_terminada() -> void:
	_setup()
	var srv := _dos()
	srv.juegos[0][2].rendirse()
	srv.repartir()
	for j: Array in srv.juegos:
		assert_eq((j[0] as GameSession).state.winner, "rival", "se rindió el anfitrión: gana el invitado")
	var b: Array = _volver(0, _sala(0), srv.jugadas, TMP_DIR + "_x")
	assert_eq((b[0] as GameSession).state.winner, "rival", "al volver, la partida sigue terminada")
	_end()


func test_avisa_si_la_partida_se_desincroniza() -> void:
	_setup()
	var srv := _dos()
	var avisos: Array = []
	srv.juegos[1][2].aviso.connect(func(tipo: String, _t: int) -> void: avisos.append(tipo))
	srv.juegos[0][2].terminar_turno()
	srv.repartir()
	assert_eq(avisos, [])
	(srv.juegos[1][0] as GameSession).state.stocks_of("player")["wood"] += 1
	srv.juegos[1][2].terminar_turno()
	srv.repartir()
	srv.juegos[0][2].terminar_turno()
	srv.repartir()
	assert_eq(avisos, ["desincronizada"])
	_end()


func test_textos_de_estado() -> void:
	assert_eq(JuegoRed.texto_estado(false, true, true, ["Luis"], []), "Sin conexión, reintentando…")
	assert_eq(JuegoRed.texto_estado(true, true, false, ["Luis"], []), "", "me toca: nada que esperar")
	assert_true(JuegoRed.texto_estado(true, true, true, ["Luis", "Eva"], []).begins_with("Esperando a Luis y Eva"))
	assert_true(JuegoRed.texto_estado(true, false, false, ["Luis"], []).begins_with("Juega Luis"))
	assert_true(JuegoRed.texto_estado(true, false, false, ["Luis"], ["Luis"]).contains("no está conectado"))
	assert_true(JuegoRed.texto_estado(true, false, false, ["Luis", "Eva"], ["Eva"]).contains("Juegan Luis y Eva (Eva sin conexión)"))


const MESA := {"jugadores": [{"ai": "", "civ": "rus", "color": "#3359cc"}, {"ai": "easy", "civ": "", "color": ""},
	{"ai": "", "civ": "", "color": ""}, {"ai": "", "civ": "", "color": ""}], "mapa": "llanura", "tam": 48}


func _sala_tres(plaza: int, extra: Dictionary = {}) -> Dictionary:
	var palette: Array[String] = _palette()
	var mesa: Dictionary = MESA.duplicate(true)
	for i in 4:
		mesa["jugadores"][i]["color"] = palette[i]
	var d: Dictionary = {"mesa": mesa, "nombres": ["Ana", "Luis", "Eva"], "civs": ["rus", "japon", ""],
		"colores": [palette[0], palette[1], palette[5]], "conectados": [true, true, true]}
	d.merge(extra, true)
	return _sala(plaza, d)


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
	var sin_eva: Array = JuegoRed.jugadores(_sala_tres(0, {"nombres": ["Ana", "Luis"]}), palette)
	assert_eq(sin_eva.size(), 3, "un sitio que sobra no juega")


func test_equipos_en_la_sala_de_espera() -> void:
	_setup()
	var p := _partida()
	p.procesar({"t": "unido", "codigo": "KMTRQ", "ficha": "f", "plaza": 1})
	var sala: Dictionary = _sala_tres(1, {"espera": true, "nombres": ["Ana", "Luis", null]})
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


## Ana y Luis juegan juntos contra la máquina y Eva.
func _tres(equipos: Array = [1, 2, 1, 2]) -> Servidor:
	var srv := Servidor.new()
	for plaza in 3:
		var sala: Dictionary = _sala_tres(plaza)
		for i in 4:
			sala["mesa"]["jugadores"][i]["team"] = equipos[i]
		srv.juegos.append(_juego(plaza, sala, TMP_DIR + ["", "_x", "_y"][plaza]))
	return srv


func test_dos_aliados_mueven_en_el_mismo_turno() -> void:
	_setup()
	var srv := _tres()
	var ana: GameSession = srv.juegos[0][0]
	var luis: GameSession = srv.juegos[1][0]
	var eva: GameSession = srv.juegos[2][0]
	assert_eq([ana.me, luis.me, eva.me], ["player", "p3", "p4"])
	assert_true(ana.my_turn() and luis.my_turn() and not eva.my_turn())
	srv.juegos[0][2].terminar_turno()
	srv.repartir()
	assert_true(ana.my_turn(), "falta Luis: Ana puede seguir")
	var u: Unit = _tropa(ana)
	var to: Vector2i = _libre(ana, u)
	ana.order_move([u.id] as Array[int], to)
	srv.repartir()
	assert_eq((luis.state.units[u.id] as Unit).pos, to, "Luis lo ve ya")
	srv.juegos[1][2].terminar_turno()
	srv.repartir()
	assert_true(eva.my_turn() and not ana.my_turn(), "después, el equipo de Eva y la máquina")
	srv.juegos[2][2].terminar_turno()
	srv.repartir()
	assert_eq(ana.state.turn, 2)
	assert_true(srv.iguales())
	_end()


func test_quien_mueve_antes_se_queda_la_casilla() -> void:
	_setup()
	var srv := _tres()
	var ana: GameSession = srv.juegos[0][0]
	var luis: GameSession = srv.juegos[1][0]
	# Las dos tropas, cerca: la de Luis, a unos pasos de la casilla que quieren las dos.
	var ua: Unit = _tropa(ana)
	var ul: int = _tropa(luis).id
	var to: Vector2i = _libre(ana, ua)
	for j: Array in srv.juegos:
		var s: GameSession = j[0]
		(s.state.units[ul] as Unit).pos = _libre(s, s.state.units[ua.id], 4)
		s._point = s.state.to_dict() # como si hubieran empezado así la fase
		j[2]._suma = ""
	var desde: Vector2i = (luis.state.units[ul] as Unit).pos
	var textos: Array = []
	srv.juegos[1][2].mensaje.connect(func(t: String) -> void: textos.append(t))
	srv.juegos[0][2].mensaje.connect(func(_t: String) -> void: textos.append("a Ana no"))
	ana.order_move([ua.id] as Array[int], to)
	luis.order_move([ul] as Array[int], to)
	srv.repartir([0, 1]) # la de Ana llega antes
	assert_true(srv.iguales())
	for j: Array in srv.juegos:
		var s: GameSession = j[0]
		assert_eq((s.state.units[ua.id] as Unit).pos, to, "la casilla es de quien llega antes")
		assert_eq((s.state.units[ul] as Unit).pos, desde, "la otra ni se mueve")
		assert_eq((s.state.units[ul] as Unit).spent, 0, "ni gasta movimiento")
	assert_eq(textos.size(), 1)
	assert_true(String(textos[0]).begins_with("Ana ha llegado antes"))
	# Sabiendo ya que está ocupada, ir allí es ir al lado, como siempre.
	luis.order_move([ul] as Array[int], to)
	srv.repartir()
	assert_true((ana.state.units[ul] as Unit).pos != desde)
	assert_true(srv.iguales())
	_end()


func test_tres_personas_y_una_maquina_llegan_a_lo_mismo() -> void:
	_setup()
	var srv := _tres([1, 2, 3, 4])
	for turn in range(1, 5):
		for i in 3:
			if turn == 4 and i == 2:
				srv.juegos[2][2].rendirse() # Eva se rinde en su turno
				srv.repartir()
				continue
			var s: GameSession = srv.juegos[i][0]
			assert_true(s.my_turn(), "turno %d, plaza %d" % [turn, i])
			var scouts: Array = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == s.me and u.kind == "scout")
			if not scouts.is_empty(): # en cuatro turnos se lo pueden haber matado
				s.order_explore([scouts[0].id] as Array[int])
			srv.juegos[i][2].terminar_turno()
			srv.repartir()
		assert_true(srv.iguales(), "turno %d" % turn)
	var st: GameState = (srv.juegos[0][0] as GameSession).state
	assert_eq(st.turn, 5)
	assert_eq(st.eliminated, ["p4"] as Array[String], "Eva ya no juega y los demás siguen")
	assert_eq(st.winner, "")
	var sala: Dictionary = _sala_tres(1)
	for i in 4:
		sala["mesa"]["jugadores"][i]["team"] = i + 1
	var otra: Array = _volver(1, sala, srv.jugadas, TMP_DIR + "_b")
	assert_eq((otra[0] as GameSession).checksum(), (srv.juegos[0][0] as GameSession).checksum(), "rehecha con las jugadas del servidor")
	# Luis también se va: solo queda Ana con la máquina, así que sigue.
	srv.juegos[1][2].rendirse()
	srv.repartir()
	assert_eq((srv.juegos[0][0] as GameSession).state.winner, "")
	srv.juegos[0][2].rendirse()
	srv.repartir()
	assert_true((srv.juegos[0][0] as GameSession).state.winner != "", "sin personas se acaba")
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
