class_name BancoSonidos
extends RefCounted
## Banco de efectos de sonido: los sintetiza al pedirlos (nunca al arrancar), los cachea y los entrega como
## `AudioStreamWAV`. Ningún sonido es un archivo: cada receta está en `src/audio/banco_*.gd` y usa `Sinte`.
## Todos salen al mismo nivel de pico y se mezclan con `Sonidos.DATOS[nombre].db`. El ruido usa una semilla fija por
## nombre, así que un sonido suena siempre igual (y los tests pueden medirlo).

static var _wav: Dictionary = {}
static var _crudo: Dictionary = {}


## Buffer crudo (-1..1) de `nombre`; vacío si no existe. Cacheado.
static func buffer(nombre: StringName) -> PackedFloat32Array:
	if _crudo.has(nombre):
		return _crudo[nombre]
	if not Sonidos.existe(nombre):
		return PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(nombre))
	var b: PackedFloat32Array
	for banco: GDScript in [BancoInterfaz, BancoOrdenes, BancoTrabajo, BancoCombate, BancoAvisos]:
		if nombre in banco.NOMBRES:
			b = Sinte.recortar_final(banco.generar(nombre, rng))
			break
	_crudo[nombre] = b
	return b


## `AudioStreamWAV` de `nombre` (cacheado); `null` si no existe.
static func obtener(nombre: StringName) -> AudioStreamWAV:
	if _wav.has(nombre):
		return _wav[nombre]
	var b: PackedFloat32Array = buffer(nombre)
	if b.is_empty():
		return null
	var w: AudioStreamWAV = Sinte.a_wav(b)
	_wav[nombre] = w
	return w


## Duración en segundos de `nombre` (0 si no existe).
static func duracion(nombre: StringName) -> float:
	return float(buffer(nombre).size()) / float(Sinte.RATE)


static func esta_listo(nombre: StringName) -> bool:
	return _wav.has(nombre)


static func vaciar() -> void:
	_wav.clear()
	_crudo.clear()
