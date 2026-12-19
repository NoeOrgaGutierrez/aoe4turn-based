class_name Sonidos
extends RefCounted
## Lista estable de sonidos del juego (#229): un nombre por sonido y sus datos de mezcla. El resto del juego usa solo
## estas constantes (`AudioHub.reproducir(Sonidos.COMBATE_ESPADA, posicion)`); cómo suenan lo generan las recetas de
## `src/audio/banco_*.gd`. Detalle y volúmenes en `docs/diseño/sonido.md`.

# --- Interfaz ---
const UI_CLIC := &"ui_clic"
const UI_HOVER := &"ui_hover"
const UI_ERROR := &"ui_error"
const UI_ABRIR := &"ui_abrir"
const UI_CERRAR := &"ui_cerrar"

# --- Respuesta a una orden (sin voz: tonos y golpes cortos, distintos por tipo de unidad) ---
const ORDEN_ALDEANO := &"orden_aldeano"
const ORDEN_EXPLORADOR := &"orden_explorador"
const ORDEN_INFANTERIA := &"orden_infanteria"
const ORDEN_CABALLERIA := &"orden_caballeria"
const ORDEN_ARQUERO := &"orden_arquero"
const ORDEN_MAQUINA := &"orden_maquina"
const ORDEN_BLINDADO := &"orden_blindado"

# --- Trabajo ---
const TRABAJO_TALAR := &"trabajo_talar"
const TRABAJO_ARBOL_CAE := &"trabajo_arbol_cae"
const TRABAJO_PICAR_PIEDRA := &"trabajo_picar_piedra"
const TRABAJO_PICAR_ORO := &"trabajo_picar_oro"
const TRABAJO_BAYAS := &"trabajo_bayas"
const TRABAJO_CULTIVAR := &"trabajo_cultivar"
const TRABAJO_CONSTRUIR := &"trabajo_construir"
const TRABAJO_DEPOSITAR := &"trabajo_depositar"

# --- Combate ---
const COMBATE_ESPADA := &"combate_espada"
const COMBATE_GARROTE := &"combate_garrote"
const COMBATE_LANZA := &"combate_lanza"
const COMBATE_FLECHA := &"combate_flecha"
const COMBATE_FLECHA_IMPACTO := &"combate_flecha_impacto"
const COMBATE_HONDA := &"combate_honda"
const COMBATE_MOSQUETE := &"combate_mosquete"
const COMBATE_FUSIL := &"combate_fusil"
const COMBATE_CANON := &"combate_canon"
const COMBATE_TANQUE_MOTOR := &"combate_tanque_motor"
const COMBATE_TANQUE_DISPARO := &"combate_tanque_disparo"
const COMBATE_CAZA_MOTOR := &"combate_caza_motor"
const COMBATE_CAZA_RAFAGA := &"combate_caza_rafaga"
const COMBATE_MUERTE := &"combate_muerte"
const COMBATE_EDIFICIO_CAE := &"combate_edificio_cae"

# --- Avisos (suenan siempre, estén o no en pantalla) ---
const AVISO_UNIDAD_LISTA := &"aviso_unidad_lista"
const AVISO_EDIFICIO_LISTO := &"aviso_edificio_listo"
const AVISO_ATAQUE := &"aviso_ataque"
const AVISO_EPOCA := &"aviso_epoca"
const AVISO_VICTORIA := &"aviso_victoria"
const AVISO_DERROTA := &"aviso_derrota"

# --- Pasos (opcionales: muy bajos y desactivados en `Enganches.PASOS_ACTIVOS`) ---
const PASO_SUELO := &"paso_suelo"
const PASO_CABALLO := &"paso_caballo"

## Datos de mezcla de cada sonido:
## - `db`: ganancia base (todos los sonidos se generan al mismo nivel de pico; esto los equilibra entre sí).
## - `voces`: cuántas copias pueden sonar a la vez (si hay más, las nuevas se descartan: anti-saturación).
## - `intervalo`: milisegundos mínimos entre dos inicios del mismo sonido.
## - `prio`: 0-10; con todas las voces ocupadas, un sonido de más prioridad desplaza al de menos.
## - `tono`: variación aleatoria del tono (±fracción) para que las repeticiones no suenen a máquina.
const DATOS := {
	UI_CLIC: {"db": -10.0, "voces": 3, "intervalo": 30, "prio": 5, "tono": 0.02},
	UI_HOVER: {"db": -20.0, "voces": 2, "intervalo": 70, "prio": 1, "tono": 0.03},
	UI_ERROR: {"db": -8.0, "voces": 1, "intervalo": 250, "prio": 6, "tono": 0.0},
	UI_ABRIR: {"db": -12.0, "voces": 1, "intervalo": 120, "prio": 5, "tono": 0.0},
	UI_CERRAR: {"db": -12.0, "voces": 1, "intervalo": 120, "prio": 5, "tono": 0.0},

	ORDEN_ALDEANO: {"db": -8.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.03},
	ORDEN_EXPLORADOR: {"db": -8.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.02},
	ORDEN_INFANTERIA: {"db": -7.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.03},
	ORDEN_CABALLERIA: {"db": -8.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.03},
	ORDEN_ARQUERO: {"db": -8.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.03},
	ORDEN_MAQUINA: {"db": -7.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.03},
	ORDEN_BLINDADO: {"db": -6.0, "voces": 2, "intervalo": 120, "prio": 6, "tono": 0.03},

	TRABAJO_TALAR: {"db": -9.0, "voces": 4, "intervalo": 35, "prio": 3, "tono": 0.07},
	TRABAJO_ARBOL_CAE: {"db": -6.0, "voces": 2, "intervalo": 150, "prio": 4, "tono": 0.05},
	TRABAJO_PICAR_PIEDRA: {"db": -9.0, "voces": 4, "intervalo": 35, "prio": 3, "tono": 0.07},
	TRABAJO_PICAR_ORO: {"db": -9.0, "voces": 3, "intervalo": 40, "prio": 3, "tono": 0.05},
	TRABAJO_BAYAS: {"db": -13.0, "voces": 3, "intervalo": 60, "prio": 2, "tono": 0.06},
	TRABAJO_CULTIVAR: {"db": -11.0, "voces": 3, "intervalo": 60, "prio": 2, "tono": 0.06},
	TRABAJO_CONSTRUIR: {"db": -9.0, "voces": 4, "intervalo": 40, "prio": 3, "tono": 0.05},
	TRABAJO_DEPOSITAR: {"db": -13.0, "voces": 3, "intervalo": 60, "prio": 2, "tono": 0.05},

	COMBATE_ESPADA: {"db": -6.0, "voces": 4, "intervalo": 30, "prio": 5, "tono": 0.06},
	COMBATE_GARROTE: {"db": -6.0, "voces": 4, "intervalo": 30, "prio": 5, "tono": 0.06},
	COMBATE_LANZA: {"db": -8.0, "voces": 4, "intervalo": 30, "prio": 5, "tono": 0.06},
	COMBATE_FLECHA: {"db": -9.0, "voces": 5, "intervalo": 30, "prio": 4, "tono": 0.06},
	COMBATE_FLECHA_IMPACTO: {"db": -9.0, "voces": 5, "intervalo": 30, "prio": 4, "tono": 0.06},
	COMBATE_HONDA: {"db": -10.0, "voces": 4, "intervalo": 40, "prio": 4, "tono": 0.06},
	COMBATE_MOSQUETE: {"db": -3.0, "voces": 3, "intervalo": 50, "prio": 6, "tono": 0.05},
	COMBATE_FUSIL: {"db": -5.0, "voces": 3, "intervalo": 50, "prio": 6, "tono": 0.05},
	COMBATE_CANON: {"db": 0.0, "voces": 2, "intervalo": 120, "prio": 7, "tono": 0.04},
	COMBATE_TANQUE_MOTOR: {"db": -10.0, "voces": 2, "intervalo": 300, "prio": 3, "tono": 0.05},
	COMBATE_TANQUE_DISPARO: {"db": -2.0, "voces": 2, "intervalo": 120, "prio": 7, "tono": 0.04},
	COMBATE_CAZA_MOTOR: {"db": -8.0, "voces": 2, "intervalo": 300, "prio": 4, "tono": 0.04},
	COMBATE_CAZA_RAFAGA: {"db": -8.0, "voces": 2, "intervalo": 150, "prio": 5, "tono": 0.04},
	COMBATE_MUERTE: {"db": -9.0, "voces": 3, "intervalo": 80, "prio": 5, "tono": 0.08},
	COMBATE_EDIFICIO_CAE: {"db": -3.0, "voces": 2, "intervalo": 200, "prio": 7, "tono": 0.03},

	AVISO_UNIDAD_LISTA: {"db": -6.0, "voces": 1, "intervalo": 250, "prio": 9, "tono": 0.0},
	AVISO_EDIFICIO_LISTO: {"db": -6.0, "voces": 1, "intervalo": 250, "prio": 9, "tono": 0.0},
	AVISO_ATAQUE: {"db": -2.0, "voces": 1, "intervalo": 3000, "prio": 10, "tono": 0.0},
	AVISO_EPOCA: {"db": -3.0, "voces": 1, "intervalo": 1000, "prio": 10, "tono": 0.0},
	AVISO_VICTORIA: {"db": -2.0, "voces": 1, "intervalo": 1000, "prio": 10, "tono": 0.0},
	AVISO_DERROTA: {"db": -3.0, "voces": 1, "intervalo": 1000, "prio": 10, "tono": 0.0},

	PASO_SUELO: {"db": -22.0, "voces": 2, "intervalo": 90, "prio": 0, "tono": 0.12},
	PASO_CABALLO: {"db": -20.0, "voces": 2, "intervalo": 90, "prio": 0, "tono": 0.1},
}


## Todos los nombres, en el orden de `DATOS`.
static func todos() -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in DATOS:
		out.append(k)
	return out


static func existe(nombre: StringName) -> bool:
	return DATOS.has(nombre)


## Datos de mezcla de `nombre`; vacío si no existe.
static func datos(nombre: StringName) -> Dictionary:
	return DATOS.get(nombre, {})
