class_name RedConfig
extends RefCounted
## Dónde está el servidor de salas del multijugador (#230, parte 2). Lo lee de `data/red.json`, que en la build web
## rellena el workflow de la preview (dirección del servidor, prefijo `pr-N` y versión del juego). Sin servidor
## (en local, salvo con la variable de entorno `AOE_SERVIDOR`), el multijugador sale desactivado.

const PATH := "res://data/red.json"

## `wss://…workers.dev` (sin barra final) o "" si no hay servidor.
var servidor: String = ""
## Separa las salas de las previews (`pr-12`); "" en `dev` y en la versión publicada.
var prefijo: String = ""
## Versión del juego (commit de la build); "local" fuera de la web.
var version: String = "local"


static func load_default() -> RedConfig:
	var c := RedConfig.new()
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f != null:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			c.apply(d)
	var env: String = OS.get_environment("AOE_SERVIDOR")
	if env != "":
		c.servidor = env
	c.servidor = c.servidor.strip_edges().trim_suffix("/")
	return c


## Aplica un diccionario como el de `data/red.json` (los campos que falten no cambian).
func apply(d: Dictionary) -> void:
	servidor = String(d.get("servidor", servidor)).strip_edges().trim_suffix("/")
	prefijo = String(d.get("prefijo", prefijo)).strip_edges()
	version = String(d.get("version", version)).strip_edges()


func disponible() -> bool:
	return servidor.begins_with("ws://") or servidor.begins_with("wss://")


## Dirección del WebSocket para una sala nueva (`codigo` vacío) o para unirse/volver a `codigo`.
func ws_url(codigo: String = "") -> String:
	var ruta: String = "nueva" if codigo == "" else codigo.strip_edges().to_upper()
	return "%s/ws/%s?prefijo=%s" % [servidor, ruta, prefijo.uri_encode()]
