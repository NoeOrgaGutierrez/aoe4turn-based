class_name Enganches
extends RefCounted
## Traduce «evento del juego» a «sonido» (#229). Cada método es un enganche: la interfaz lo llama con una línea
## (`Enganches.al_dar_orden(kind, data)`) y aquí se decide qué suena, con qué volumen y si hace falta posición.
## Las funciones `sonido_de_*` son puras (devuelven un nombre de `Sonidos`, `&""` si no suena nada) y se pueden probar sin
## audio; las `al_*` las reproducen con `AudioHub.reproducir` y devuelven si empezó a sonar. Nunca fallan, ni sin AudioHub.
## La simulación no los conoce (constitución II). Lista de puntos de enganche y su estado en `docs/diseño/sonido.md`.

## Pasos de las unidades al andar: muy bajos y desactivados (con decenas de unidades solo son ruido).
const PASOS_ACTIVOS := false

## Respuesta a una orden por id de unidad; el resto se decide por lo que hace la unidad (`GameData`) o por su clase.
const ORDEN_POR_TIPO := {
	"villager": Sonidos.ORDEN_ALDEANO,
	"scout": Sonidos.ORDEN_EXPLORADOR,
}
const ORDEN_POR_CLASE := {
	"infantry": Sonidos.ORDEN_INFANTERIA,
	"spear": Sonidos.ORDEN_INFANTERIA,
	"cavalry": Sonidos.ORDEN_CABALLERIA,
	"archer": Sonidos.ORDEN_ARQUERO,
	"siege": Sonidos.ORDEN_MAQUINA,
	"armor": Sonidos.ORDEN_BLINDADO,
}
## Sonido del golpe o disparo por id de unidad (los ids de las épocas que aún no existen ya están previstos).
const ATAQUE_POR_TIPO := {
	"villager": Sonidos.COMBATE_GARROTE,
	"spearman": Sonidos.COMBATE_LANZA,
	"horseman": Sonidos.COMBATE_ESPADA,
	"archer": Sonidos.COMBATE_FLECHA,
	"slinger": Sonidos.COMBATE_HONDA,
	"musketeer": Sonidos.COMBATE_MOSQUETE,
	"rifleman": Sonidos.COMBATE_FUSIL,
	"soldier": Sonidos.COMBATE_FUSIL,
	"machine_gunner": Sonidos.COMBATE_FUSIL,
	"anti_tank": Sonidos.COMBATE_CANON,
	"dragoon": Sonidos.COMBATE_FUSIL,
	"catapult": Sonidos.COMBATE_HONDA,
	"cannon": Sonidos.COMBATE_CANON,
	"tank": Sonidos.COMBATE_TANQUE_DISPARO,
	"fighter": Sonidos.COMBATE_CAZA_RAFAGA,
}
const ATAQUE_POR_CLASE := {
	"infantry": Sonidos.COMBATE_ESPADA,
	"spear": Sonidos.COMBATE_LANZA,
	"cavalry": Sonidos.COMBATE_ESPADA,
	"archer": Sonidos.COMBATE_FLECHA,
	"gun": Sonidos.COMBATE_MOSQUETE,
	"siege": Sonidos.COMBATE_CANON,
	"armor": Sonidos.COMBATE_TANQUE_DISPARO,
}

## Sonido de lo que dispara un edificio (`GameData.defense_shot_kind`).
const DISPARO_DE_EDIFICIO := {
	"flecha": Sonidos.COMBATE_FLECHA,
	"bala": Sonidos.COMBATE_MOSQUETE,
	"rafaga": Sonidos.COMBATE_FUSIL,
	"obus": Sonidos.COMBATE_CANON,
}


# --- Funciones puras: evento -> nombre de sonido ---

## Respuesta corta al dar una orden a una unidad de tipo `kind`. Con `data` (GameData) manda lo que la unidad hace
## (trabajar -> aldeano, explorar -> explorador) y luego su clase; sin él, solo el id.
static func sonido_de_orden(kind: String, data: GameData = null) -> StringName:
	if data != null and data.units.has(kind):
		if data.can_work(kind):
			return Sonidos.ORDEN_ALDEANO
		if data.can_explore(kind):
			return Sonidos.ORDEN_EXPLORADOR
		var clase: String = data.unit_class(kind)
		if ORDEN_POR_CLASE.has(clase):
			return ORDEN_POR_CLASE[clase]
	return ORDEN_POR_TIPO.get(kind, &"")


## Sonido de una acción de trabajo del animador (`TurnAnimator.gather_action` más "build" y "deposit").
static func sonido_de_trabajo(accion: String, tipo_recurso: String = "") -> StringName:
	match accion:
		"chop":
			return Sonidos.TRABAJO_TALAR
		"mine":
			return Sonidos.TRABAJO_PICAR_ORO if tipo_recurso == "gold" else Sonidos.TRABAJO_PICAR_PIEDRA
		"berries":
			return Sonidos.TRABAJO_BAYAS
		"farm":
			return Sonidos.TRABAJO_CULTIVAR
		"build":
			return Sonidos.TRABAJO_CONSTRUIR
		"deposit":
			return Sonidos.TRABAJO_DEPOSITAR
	return &""


## Sonido del golpe o del disparo de una unidad de tipo `kind` (`a_distancia`: su ataque tiene alcance mayor que 1).
static func sonido_de_ataque(kind: String, a_distancia: bool = false, data: GameData = null) -> StringName:
	if ATAQUE_POR_TIPO.has(kind):
		return ATAQUE_POR_TIPO[kind]
	if data != null and data.units.has(kind):
		var clase: String = data.unit_class(kind)
		if ATAQUE_POR_CLASE.has(clase):
			return ATAQUE_POR_CLASE[clase]
	return Sonidos.COMBATE_FLECHA if a_distancia else Sonidos.COMBATE_ESPADA


## Sonido del disparo de una torre o un centro urbano.
static func sonido_de_disparo(disparo: String) -> StringName:
	return DISPARO_DE_EDIFICIO.get(disparo, Sonidos.COMBATE_FLECHA)


## Sonido con el que la munición llega al blanco; solo las flechas lo tienen (el resto lo lleva el propio disparo).
static func sonido_de_impacto(sonido_ataque: StringName) -> StringName:
	return Sonidos.COMBATE_FLECHA_IMPACTO if sonido_ataque == Sonidos.COMBATE_FLECHA else &""


# --- Enganches: evento del juego -> suena ---

## Una orden dada a una unidad de tipo `kind` (selection_controller / hud).
static func al_dar_orden(kind: String, data: GameData = null) -> bool:
	return _sonar(sonido_de_orden(kind, data))


## Sonido de respuesta de un grupo: usa la primera unidad viva de la selección.
static func sonido_de_orden_para_seleccion(unit_ids: Array[int], state: GameState,
		data: GameData = null) -> StringName:
	for id in unit_ids:
		var unit: Unit = state.units.get(id)
		if unit != null and not unit.dead:
			return sonido_de_orden(unit.kind, data)
	return &""


static func al_dar_orden_de_seleccion(unit_ids: Array[int], state: GameState, data: GameData = null) -> bool:
	return _sonar(sonido_de_orden_para_seleccion(unit_ids, state, data))


## Una orden rechazada o una acción imposible.
static func al_error() -> bool:
	return _sonar(Sonidos.UI_ERROR)


## Un golpe de trabajo (talar, picar, recoger, cultivar, construir, depositar) en `posicion` del mundo.
static func al_animar_trabajo(accion: String, posicion: Variant = null, tipo_recurso: String = "") -> bool:
	return _sonar(sonido_de_trabajo(accion, tipo_recurso), posicion)


## Cae un árbol agotado (se agota el recurso de madera).
static func al_caer_arbol(posicion: Variant = null) -> bool:
	return _sonar(Sonidos.TRABAJO_ARBOL_CAE, posicion)


## Un golpe o disparo: sale en `desde` y, si es flecha, llega a `hacia`.
static func al_atacar(kind: String, a_distancia: bool, desde: Variant = null, hacia: Variant = null,
		data: GameData = null) -> bool:
	var sonido: StringName = sonido_de_ataque(kind, a_distancia, data)
	var ok: bool = _sonar(sonido, desde)
	var impacto: StringName = sonido_de_impacto(sonido)
	if impacto != &"":
		_sonar(impacto, hacia)
	return ok


static func al_morir(posicion: Variant = null) -> bool:
	return _sonar(Sonidos.COMBATE_MUERTE, posicion)


static func al_caer_edificio(posicion: Variant = null) -> bool:
	return _sonar(Sonidos.COMBATE_EDIFICIO_CAE, posicion)


## Sale una unidad de un edificio mío (aviso: suena aunque esté fuera de pantalla).
static func al_producirse() -> bool:
	return _sonar(Sonidos.AVISO_UNIDAD_LISTA)


## Termina un edificio mío (aviso).
static func al_terminar_edificio() -> bool:
	return _sonar(Sonidos.AVISO_EDIFICIO_LISTO)


## Atacan algo mío (aviso). El propio sonido no se repite antes de 3 s.
static func al_ser_atacado() -> bool:
	return _sonar(Sonidos.AVISO_ATAQUE)


## Un jugador queda fuera de la partida (aviso: suena aunque su base esté fuera de pantalla).
static func al_caer_jugador() -> bool:
	return _sonar(Sonidos.COMBATE_EDIFICIO_CAE)


## Mi civilización avanza de época (aviso).
static func al_avanzar_epoca() -> bool:
	return _sonar(Sonidos.AVISO_EPOCA)


## Fin de partida: fanfarria si gané, tema triste si no.
static func al_terminar_partida(gane: bool) -> bool:
	return _sonar(Sonidos.AVISO_VICTORIA if gane else Sonidos.AVISO_DERROTA)


## Un paso (solo si `PASOS_ACTIVOS`).
static func al_andar(a_caballo: bool, posicion: Variant = null) -> bool:
	if not PASOS_ACTIVOS:
		return false
	return _sonar(Sonidos.PASO_CABALLO if a_caballo else Sonidos.PASO_SUELO, posicion)


static func _sonar(nombre: StringName, posicion: Variant = null) -> bool:
	if nombre == &"":
		return false
	return AudioHub.reproducir(nombre, posicion)
