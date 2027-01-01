extends "res://tests/base_test.gd"
## Modo en tiempo real en línea (`JuegoRts`): con un servidor de mentira, retraso y cortes, todas las pantallas juegan lo mismo.

const LISTA := [{"ai": "", "team": 1}, {"ai": "", "team": 2}, {"ai": "normal", "team": 2}]


class Cliente extends ClienteSala:
	var srv: Servidor
	var plaza: int
	var abierta_ya: bool = true
	func enviar(d: Dictionary) -> void:
		if abierta_ya:
			srv.llega(plaza, JSON.parse_string(JSON.stringify(d)))
	func esta_abierta() -> bool:
		return abierta_ya


## Numera las jugadas y las reparte `retraso` segundos después.
class Servidor:
	var hora: float = 0.0
	var retraso: Array = [0.08, 0.2]
	var lista: Array = []
	var clientes: Dictionary = {}
	var buzon: Array = []
	func llega(plaza: int, d: Dictionary) -> void:
		match String(d["t"]):
			"jugada":
				lista.append([plaza, d["id"], d["j"]])
				for p: int in clientes:
					mandar(p, {"t": "jugadas", "desde": lista.size() - 1, "lista": [lista[-1]], "total": lista.size()})
			"volver":
				mandar(plaza, {"t": "jugadas", "desde": int(d["desde"]), "lista": lista.slice(int(d["desde"])), "total": lista.size()})
	func mandar(plaza: int, d: Dictionary) -> void:
		buzon.append([hora + retraso[plaza], plaza, d])
	func pasa(delta: float) -> void:
		hora += delta
		var quedan: Array = []
		var ahora: Array = []
		for m: Array in buzon:
			(ahora if m[0] <= hora else quedan).append(m)
		buzon = quedan
		for m: Array in ahora:
			if not clientes.has(m[1]):
				continue # se ha ido
			var c: Dictionary = clientes[m[1]]
			if (c["p"].cliente as Cliente).abierta_ya:
				(c["p"] as PartidaRed).procesar(JSON.parse_string(JSON.stringify(m[2])))


var _srv: Servidor
var _avisos: Array = []


func _sala(plaza: int) -> Dictionary:
	return {"t": "sala", "codigo": "RTSRT", "prefijo": "", "plaza": plaza, "semilla": 11, "version": "v1", "nombres": ["Ana", "Luis"],
		"civs": ["", ""], "colores": ["", ""], "conectados": [true, true], "bandos": true, "ultima": 0,
		"mesa": {"jugadores": LISTA, "mapa": "", "tam": 0, "opciones": {"mode": "rts"}}}


func _entra(plaza: int, vuelve: bool = false) -> Dictionary:
	var p := PartidaRed.new(RedConfig.new())
	var c := Cliente.new()
	c.srv = _srv
	c.plaza = plaza
	p.cliente = c
	var s := RtsSession.new()
	var j := JuegoRts.new(s, p)
	j._ready()
	j.aviso.connect(func(tipo: String, _t: int) -> void: _avisos.append(tipo))
	var d: Dictionary = {"p": p, "s": s, "j": j}
	if vuelve:
		p._primero = {"t": "volver"}
		p.codigo = "RTSRT"
		p.recibidas = int(RedGuardado.leer_estado("", "RTSRT").get("jugadas", 0))
	p.procesar(_sala(plaza))
	j.empezar(p.sala)
	_srv.clientes[plaza] = d
	if vuelve:
		c.enviar(p._mensaje_volver())
	return d


func _pasan(segundos: float) -> void:
	for i in int(segundos * 20.0):
		_srv.pasa(0.05)
		for p: int in _srv.clientes:
			(_srv.clientes[p]["j"] as JuegoRts)._process(0.05)


func _presencia(a: bool, b: bool) -> void:
	for p: int in _srv.clientes:
		_srv.mandar(p, {"t": "presencia", "conectados": [a, b]})


func _start() -> Array:
	RedGuardado.archivo = "user://test_rts_red.cfg"
	RedGuardado.carpeta = "user://test_rts_red"
	RedGuardado.borrar_estado("", "RTSRT")
	_srv = Servidor.new()
	_avisos = []
	return [_entra(0), _entra(1)]


func _end() -> void:
	for p: int in _srv.clientes:
		(_srv.clientes[p]["p"] as PartidaRed).cliente.free()
		_srv.clientes[p]["p"].free()
		_srv.clientes[p]["j"].free()
	RedGuardado.archivo = "user://red.cfg"
	RedGuardado.carpeta = "user://red"


## Da órdenes de las dos pantallas.
func _ordena(d: Dictionary, hacia: Vector2i) -> void:
	var s: RtsSession = d["s"]
	var men: Array[int] = []
	for u: Unit in s.state.units.values():
		if u.owner == s.me:
			men.append(u.id)
	var town: Building = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == s.me)[0]
	s.order_move(men, town.origin + hacia)
	s.queue_unit(town.id, "villager")


## Las dos han jugado lo mismo en el mismo pulso (la que va por detrás, hasta donde ha llegado).
func _iguales(a: Dictionary, b: Dictionary, msg: String) -> void:
	assert_eq(_avisos, [], msg)
	var comunes: int = 0
	for t: int in (a["j"] as JuegoRts)._sumas:
		if (b["j"] as JuegoRts)._sumas.has(t):
			comunes += 1
			assert_eq(a["j"]._sumas[t], b["j"]._sumas[t], "%s, pulso %d" % [msg, t])
	assert_true(comunes > 0, "%s: hay pulsos que comparar" % msg)


func test_las_dos_pantallas_juegan_lo_mismo_y_se_vuelve() -> void:
	var par: Array = _start()
	var ana: Dictionary = par[0]
	var luis: Dictionary = par[1]
	_pasan(3.0)
	var antes: int = ana["s"].state.stocks_of(ana["s"].me)["food"]
	_ordena(ana, Vector2i(-6, 4))
	assert_eq(ana["s"].state.stocks_of(ana["s"].me)["food"], antes, "la orden no se hace hasta que vuelve")
	_ordena(luis, Vector2i(5, -4))
	_pasan(12.0)
	assert_true(ana["s"].state.stocks_of(ana["s"].me)["food"] < antes, "y al volver se hace")
	_ordena(luis, Vector2i(2, 6))
	_pasan(40.0)
	var t: int = ana["s"].state.rts.tick
	assert_true(t > 480 and t < 560, "el reloj va a su hora: %d" % t)
	assert_true(absi(t - luis["s"].state.rts.tick) < 12, "las dos a la vez")
	_iguales(ana, luis, "seguido")

	# Luis se va: se para solo, Ana puede seguir sin esperar, y Luis vuelve desde su copia y se pone al día.
	luis["p"].cliente.abierta_ya = false
	_srv.clientes.erase(1)
	_presencia(true, false)
	_pasan(2.0)
	assert_true(ana["s"].paused, "en pausa si falta alguien")
	ana["j"].pausar(false)
	_pasan(6.0)
	assert_true(not ana["s"].paused, "se puede seguir sin él")
	var otra: Dictionary = _entra(1, true)
	assert_true(otra["s"].state.rts.tick > 0, "vuelve desde la copia guardada")
	_presencia(true, true)
	_pasan(8.0)
	assert_true(not otra["j"]._reconstruyendo, "ya está al día")
	_ordena(otra, Vector2i(-5, -5))
	_pasan(12.0)
	_iguales(ana, otra, "tras volver")
	luis["p"].cliente.free()
	luis["p"].free()
	luis["j"].free()
	_end()


func test_pausa_relevo_y_rendirse() -> void:
	var par: Array = _start()
	var ana: Dictionary = par[0]
	var luis: Dictionary = par[1]
	_pasan(5.0)
	luis["j"].pausar(true)
	_pasan(1.0)
	var t: int = ana["s"].state.rts.tick
	_pasan(3.0)
	assert_true(ana["s"].paused and luis["s"].paused, "se para para todos")
	assert_true(ana["s"].state.rts.tick - t < 4, "y no corre el tiempo")
	ana["j"].pausar(false)
	_pasan(3.0)
	assert_true(ana["s"].state.rts.tick > t + 15, "sigue")
	# Quien lleva el reloj se calla (pestaña escondida): lo lleva la otra, que espera un poco a la primera.
	_srv.clientes.erase(0)
	_pasan(10.0)
	t = luis["s"].state.rts.tick
	assert_true(t > 120, "lo lleva la otra: %d" % t)
	_srv.clientes[0] = ana
	for e: Array in _srv.lista.slice(ana["p"].recibidas):
		ana["p"].procesar({"t": "jugadas", "desde": ana["p"].recibidas, "lista": [e], "total": _srv.lista.size()})
	_pasan(12.0)
	_iguales(ana, luis, "tras el relevo")
	luis["j"].rendirse()
	_pasan(2.0)
	assert_true(ana["s"].state.eliminated.has(luis["s"].me) and luis["s"].state.eliminated.has(luis["s"].me))
	_end()


func test_las_ordenes_en_red_se_mandan_todas() -> void:
	var s := RtsSession.new()
	s.new_match(11, [{"ai": ""}, {"ai": ""}])
	s.net = true
	var sent: Array = []
	s.ordered.connect(func(f: String, _a: Array) -> void: sent.append(f))
	var before: String = s.checksum()
	for f: String in OrderLog.FUNCS:
		var args: Array = []
		for kind: String in OrderLog.FUNCS[f]:
			match kind:
				"ids": args.append([1] as Array[int])
				"cell", "look?": args.append(Vector2i(5, 5))
				"int", "id": args.append(1)
				"bool": args.append(true)
				_: args.append("wood")
		if f in ["order_build", "build_next"]:
			continue # mira antes si cabe
		if f == "undo_move":
			continue # solo por turnos: en tiempo real no hay marcha atrás
		OrderLog._call(s, f, args, "")
		assert_true(sent.has(f), "se manda %s" % f)
	assert_eq(s.checksum(), before, "y no se hace nada aquí")
