class_name VisualState
extends RefCounted
## Etapas visuales (presentación pura, sin estado). Lee `data/visual_states.json`.
## Regla de borde: un valor exactamente en un umbral pertenece a la etapa de menor
## progreso / mayor vaciado (determinista).

const PATH := "res://data/visual_states.json"
const FARM_STAGES: Array[String] = ["planted", "growing", "ready"]

var rules: Dictionary = {}
var error: String = ""


static func load_default() -> VisualState:
	var v := VisualState.new()
	v.load_file(PATH)
	return v


func load_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		error = "no se pudo abrir %s" % path
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		error = "%s no es un objeto JSON" % path
		return false
	return load_rules(parsed)


func load_rules(d: Dictionary) -> bool:
	error = _validate(d)
	if error != "":
		return false
	rules = d
	return true


func _validate(d: Dictionary) -> String:
	for key in ["resource_stages", "build_stages", "farm_stages", "turn_animation"]:
		if typeof(d.get(key)) != TYPE_DICTIONARY:
			return "falta la sección '%s'" % key
	for kind in d["resource_stages"]:
		var r: Dictionary = d["resource_stages"][kind]
		if not (r.has("half") and r.has("low")) or float(r["half"]) <= float(r["low"]) \
				or float(r["low"]) <= 0.0 or float(r["half"]) >= 1.0:
			return "resource_stages.%s: se requiere 0 < low < half < 1" % kind
	for kind in d["build_stages"]:
		var e := _check_thresholds(d["build_stages"][kind])
		if e != "":
			return "build_stages.%s: %s" % [kind, e]
	if not d["build_stages"].has("default"):
		return "build_stages necesita 'default'"
	var de := _check_thresholds(d.get("damage_stages"))
	if de != "":
		return "damage_stages: " + de
	var fe := _check_thresholds(d["farm_stages"].get("thresholds"))
	if fe != "":
		return "farm_stages.thresholds: %s" % fe
	if d["farm_stages"]["thresholds"].size() != FARM_STAGES.size() - 1:
		return "farm_stages.thresholds necesita %d umbrales" % (FARM_STAGES.size() - 1)
	if typeof(d.get("rest_sequence")) != TYPE_ARRAY or (d["rest_sequence"] as Array).is_empty():
		return "falta 'rest_sequence', el orden de las poses de reposo"
	for speed in ["normal", "fast", "skip"]:
		if not d["turn_animation"].has(speed) or float(d["turn_animation"][speed]) < 0.0:
			return "turn_animation.%s inválido" % speed
	return ""


static func _check_thresholds(t: Variant) -> String:
	if typeof(t) != TYPE_ARRAY or t.size() < 1 or t.size() > 2:
		return "se requieren 1 o 2 umbrales"
	var prev: float = 0.0
	for x in t:
		var v: float = float(x)
		if v <= prev or v >= 1.0:
			return "umbrales deben ser crecientes dentro de (0, 1)"
		prev = v
	return ""


## Animaciones que tiene el explorador (no trabaja ni carga: solo quieto y andando).
const SCOUT_ANIMS: Array[String] = ["idle", "walk"]
## Unidades con hojas propias (quieto y andando): clave de hoja = `unit/<tipo>_<animación>`.
const OWN_SHEETS: Array[String] = ["scout", "spearman", "archer", "horseman"]
## Golpe y muerte (#220): solo las tropas con hojas propias las tienen; el resto (aldeano) se queda quieto
## en su pose de reposo durante el golpe y se desvanece al morir.
const FIGHT_ANIMS: Array[String] = ["attack", "die"]


## Clave de hoja de una unidad y animación: el explorador usa `unit/scout_*` (idle/walk) cuando el
## catálogo la tiene; en otro caso, el aldeano (así el juego arranca sin la hoja del explorador).
## `own` es el tipo exacto (caballero, casaca roja...): si su civilización lo tiene dibujado, manda sobre el dibujo que
## comparte con otras tropas (`kind`). Sin hoja de esa animación, se queda en su pose de reposo.
static func unit_sheet(kind: String, anim: String, art: ArtCatalog, civ: String = "", age: int = 1, own: String = "") -> String:
	if civ != "":
		for candidate: String in ([own, kind] if own != "" and own != kind else [kind]):
			for pose: String in [anim, "idle"]:
				var base: String = "unit/%s_%s" % [candidate, pose]
				var drawn: String = art_key(base, civ, age, "", art)
				if drawn.begins_with(base + "_" + civ):
					return drawn
	var chosen_anim: String = anim if anim in SCOUT_ANIMS or anim in FIGHT_ANIMS else "idle"
	if kind in OWN_SHEETS:
		var key: String = art_key("unit/%s_%s" % [kind, chosen_anim], civ, age, "", art)
		if not art.has_entry(key):
			key = art_key("unit/%s_idle" % kind, civ, age, "", art)
		if art.has_entry(key):
			return key
	else:
		var base: String = "unit/%s_%s" % [kind, chosen_anim]
		var variant: String = art_key(base, civ, age, "", art)
		if variant != base and art.has_entry(variant):
			return variant
	if anim in FIGHT_ANIMS:
		return art_key("unit/villager_idle", civ, age, "", art)
	return art_key("unit/villager_" + anim, civ, age, "", art)


## Clave con cascada civilización+edad → civilización → edad → común.
static func art_key(base: String, civ: String, age: int, suffix: String, art: ArtCatalog) -> String:
	var candidates: Array[String] = []
	if civ != "":
		for candidate_age in range(maxi(age, 1), 1, -1):
			candidates.append("%s_%s_age%d%s" % [base, civ, candidate_age, suffix])
		candidates.append(base + "_" + civ + suffix)
	for candidate_age in range(maxi(age, 1), 1, -1):
		candidates.append("%s_age%d%s" % [base, candidate_age, suffix])
	candidates.append(base + suffix)
	for candidate in candidates:
		if art.has_entry(candidate):
			return candidate
	return base + suffix


## Dibujo que representa a una tropa o edificio en paneles y botones: su retrato 3D o, si es un edificio, su propio modelo, con la
## civilización y la edad de su dueño. Si la tropa aún no tiene el suyo, el de `sprite`. "" si solo tiene el icono común.
static func portrait_key(kind: String, civ: String, age: int, art: ArtCatalog, sprite: String = "") -> String:
	for key: String in [art_key("ui/portrait_" + kind, civ, age, "", art), building_sheet(kind, age, false, art, civ)]:
		if art.has_entry(key) and art.get_entry(key).get("render", "") == "3d":
			return key
	return portrait_key(sprite, civ, age, art) if sprite != "" and sprite != kind else ""


## Hoja de edificio por civilización y edad, conservando el fallback común.
static func building_sheet(kind: String, age: int, animated: bool, art: ArtCatalog, civ: String = "") -> String:
	var base: String = "building/" + kind
	if animated:
		# Un dibujo propio de la civilización solo se anima con su propia hoja: la común sería otro edificio.
		var still: String = art_key(base, civ, age, "", art)
		if civ != "" and still.begins_with(base + "_" + civ):
			return still + "_anim" if art.has_entry(still + "_anim") else still
		var animation: String = art_key(base, civ, age, "_anim", art)
		if art.has_entry(animation):
			return animation
	return art_key(base, civ, age, "", art)


## Piezas de una muralla con la máscara de uniones `mask`, de atrás adelante: 0-7 un brazo por dirección (orden de
## `Pathfinder.NEIGHBORS`), 8 el centro de un lienzo a lo largo de x y 9 a lo largo de y. Suelta, corre a lo largo de x.
static func barrier_pieces(mask: int) -> Array[int]:
	if mask == 0:
		mask = (1 << 2) | (1 << 6)
	var along_y: bool = (mask & 0b00010001) != 0 and (mask & 0b01000100) == 0
	var out: Array[int] = []
	for piece: int in [7, 0, 6, 1, 5, 8, 2, 4, 3]:
		if piece == 8:
			out.append(9 if along_y else 8)
		elif mask & (1 << piece):
			out.append(piece)
	return out


## Etapa de un recurso: "full", "half", "low" o "depleted" ("stump" para árboles).
func resource_stage(kind: String, remaining: int, amount: int) -> String:
	var depleted: String = "stump" if kind == "tree" else "depleted"
	if amount <= 0 or remaining <= 0:
		return depleted
	var r: Dictionary = rules["resource_stages"].get(kind, rules["resource_stages"]["default"])
	var ratio: float = float(remaining) / float(amount)
	if ratio <= float(r["low"]):
		return "low"
	if ratio <= float(r["half"]):
		return "half"
	return "full"


## Etapa de obra: índice 0..n (n = nº de umbrales); `complete` => última (terminado) = n + 1.
func build_stage(kind: String, progress: int, effort: int, complete: bool) -> int:
	var t: Array = rules["build_stages"].get(kind, rules["build_stages"]["default"])
	if complete:
		return t.size() + 1
	var ratio: float = 0.0 if effort <= 0 else clampf(float(progress) / float(effort), 0.0, 1.0)
	return _bucket(ratio, t)


## Daño visible de un edificio: 0 entero, 1 tocado, 2 ardiendo, 3 en ruinas (`damage_stages`: vida que le queda).
func damage_level(hp: int, max_hp: int) -> int:
	if max_hp <= 0:
		return 0
	if hp <= 0:
		return 3
	return 2 - _bucket(float(hp) / float(max_hp), rules["damage_stages"])


## Etapa de granja: "planted", "growing", "ready" (por `growth` 0..1) o "depleted".
func farm_stage(growth: float, depleted: bool = false) -> String:
	if depleted:
		return "depleted"
	return FARM_STAGES[_bucket(clampf(growth, 0.0, 1.0), rules["farm_stages"]["thresholds"])]


## Segundos que dura la animación de turno para `normal|fast|skip`.
func turn_duration(speed: String) -> float:
	return float(rules["turn_animation"].get(speed, 0.0))


## Nº de umbrales estrictamente superados: un valor justo en el umbral cae en la etapa baja.
static func _bucket(ratio: float, thresholds: Array) -> int:
	var i: int = 0
	for t in thresholds:
		if ratio > float(t):
			i += 1
	return i
