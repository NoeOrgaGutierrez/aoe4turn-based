class_name IconText
extends RichTextLabel
## Texto con iconos dentro: cada `{clave}` se pinta como el icono `ui/<clave>` del catálogo, con su nombre al pasar el ratón.
## Así los datos salen como icono y número («{attack} 4») y quien calcula el texto sigue devolviendo una cadena.

const NAMES := {
	"food": "Comida", "wood": "Madera", "gold": "Oro", "stone": "Piedra", "population": "Población", "villager": "Aldeanos",
	"life": "Vida", "cure": "Vida que devuelve en cada cura", "attack": "Ataque", "range": "Alcance, en casillas", "speed": "Casillas por turno",
	"turn": "Turnos", "alert": "Sin órdenes", "death": "Baja", "age": "Edad", "repair": "Construyendo", "move": "En marcha",
	"attack_move": "Atacando", "shelter": "A salvo", "army_form": "Ejército", "trader": "Comerciantes", "trade": "Ruta comercial",
	"farm": "Granjas", "rally": "Equipo", "explore": "Explorando", "stance_defensive": "Se defiende", "town_center": "Centro urbano", "house": "Casas",
}
const TYPE_ICONS := {"comida": "{food}", "madera": "{wood}", "oro": "{gold}", "piedra": "{stone}"}
const DEFAULT_COLOR := Color(0.9, 0.87, 0.78)

static var _token: RegEx = RegEx.create_from_string("\\{([a-z_]+)\\}")
## Cambios de `iconize`, por orden: [lo que se busca, por qué se cambia].
static var _swaps: Array[Array] = [
	[RegEx.create_from_string("(\\d|%|más|menos) de (comida|madera|oro|piedra) y (comida|madera|oro|piedra)\\b"), "$1 <$2> <$3>"],
	[RegEx.create_from_string("(\\d|%|más|menos) de (comida|madera|oro|piedra)\\b"), "$1 <$2>"],
	[RegEx.create_from_string("(\\d) de ataque\\b"), "$1 {attack}"],
	[RegEx.create_from_string("(\\d|%) de vida\\b"), "$1 {life}"],
	[RegEx.create_from_string("\\b[Aa]lcance (\\d+)"), "{range} $1"],
	[RegEx.create_from_string("(\\d) turnos?\\b"), "$1 {turn}"],
]
static var _art: ArtCatalog = null

## Segundos que dura el «turno» de los datos en la partida que se ve; 0 si es por turnos. En tiempo real los turnos se enseñan como tiempo.
static var turn_seconds: float = 0.0
static var _of_turns: Array[RegEx] = [RegEx.create_from_string("\\{turn\\} (\\d+)"), RegEx.create_from_string("(\\d+) (\\{turn\\}|turnos?\\b(\\(s\\))?)")]

var _shown: Array = []


## `wrap`: ancho a partir del que el texto se parte en líneas (0 = una sola línea tan ancha como haga falta).
func _init(font_size: int = 16, wrap: float = 0.0) -> void:
	fit_content = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap > 0.0 else TextServer.AUTOWRAP_OFF
	custom_minimum_size.x = wrap
	mouse_filter = Control.MOUSE_FILTER_PASS # los iconos dicen su nombre, pero el clic sigue su camino
	add_theme_font_size_override("normal_font_size", font_size)


## Pinta `source` con sus iconos. Si es lo mismo que ya había, no lo rehace.
func show_text(source: String, color: Color = DEFAULT_COLOR, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	source = in_time(source)
	if _shown == [source, color, align]:
		return
	_shown = [source, color, align]
	clear()
	push_paragraph(align)
	push_color(color)
	var side: int = icon_side(get_theme_font_size("normal_font_size"))
	var at: int = 0
	for m in _token.search_all(source):
		var picture: Texture2D = texture(m.get_string(1))
		if picture == null:
			continue
		add_text(source.substr(at, m.get_start() - at))
		add_image(picture, side, side, Color.WHITE, INLINE_ALIGNMENT_CENTER, Rect2(), null, false, String(NAMES.get(m.get_string(1), "")))
		at = m.get_end()
	add_text(source.substr(at))
	pop_all()


## En tiempo real, `source` con los turnos en segundos: «{turn} 3» -> «{turn} 24 s». Por turnos, tal cual.
static func in_time(source: String) -> String:
	if turn_seconds <= 0.0 or not (source.contains("turn")):
		return source
	source = _swap(_swap(source, _of_turns[0], "{TURN} "), _of_turns[1], "").replace("{TURN}", "{turn}")
	var every: String = "cada %d s" % roundi(turn_seconds)
	return source.replace("cada turno", every).replace("por turno", every).replace("/{turn}", "/%d s" % roundi(turn_seconds))


static func _swap(source: String, found: RegEx, before: String) -> String:
	var all: Array[RegExMatch] = found.search_all(source)
	all.reverse()
	for m in all:
		source = source.substr(0, m.get_start()) + before + span(float(m.get_string(1)) * turn_seconds) + source.substr(m.get_end())
	return source


## Un rato en segundos o en minutos: «24 s», «2:40 min».
static func span(seconds: float) -> String:
	var n: int = maxi(ceili(seconds), 0)
	return "%d s" % n if n < 100 else "%d:%02d min" % [n / 60, n % 60]


## «3 turnos» o, en tiempo real, lo que son en segundos. `gone`: parte del primero que ya ha pasado.
static func wait_text(turns: int, gone: float = 0.0) -> String:
	if turn_seconds > 0.0:
		return span((turns - gone) * turn_seconds)
	return "1 turno" if turns == 1 else "%d turnos" % turns


## Lado del icono que acompaña a una letra de ese tamaño.
static func icon_side(font_size: int) -> int:
	return clampi(roundi(font_size * 1.4), 16, 24)


static func texture(key: String) -> Texture2D:
	if _art == null:
		_art = ArtCatalog.load_default()
	return _art.get_texture("ui/" + key) if _art.has_entry("ui/" + key) else null


## Cambia por su icono los recursos, los turnos y los valores de combate que van detrás de una cifra en un texto de `data/`:
## «un 20 % más de madera» -> «un 20 % más {wood}». «Hachas de piedra» se queda igual.
static func iconize(source: String) -> String:
	var out: String = source
	for swap in _swaps:
		out = (swap[0] as RegEx).sub(out, swap[1], true)
	for type: String in TYPE_ICONS:
		out = out.replace("<%s>" % type, TYPE_ICONS[type])
	return out.replace("}.", "}") if out.ends_with("}.") else out


## Letras que ocupa, contando cada icono como dos.
static func length(source: String) -> int:
	return _token.sub(source, "00", true).length()


## Coste en una línea: «{food} 50  {wood} 20».
static func cost(amounts: Dictionary) -> String:
	var parts: PackedStringArray = []
	for t: String in GameData.RESOURCE_TYPES:
		if int(amounts.get(t, 0)) > 0:
			parts.append("{%s} %d" % [t, int(amounts[t])])
	return "  ".join(parts)


## Edad en números romanos, como se ve en las listas.
static func roman(age: int) -> String:
	return ["", "I", "II", "III", "IV", "V", "VI"][clampi(age, 0, 6)]


## Botón solo con icono; `help` dice qué hace al pasar el ratón.
static func icon_button(b: Button, key: String, help: String) -> void:
	b.text = ""
	b.icon = texture(key)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = help
