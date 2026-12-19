class_name Limitador
extends RefCounted
## Anti-saturación de los efectos de sonido (#229). Decide si un sonido puede empezar y en qué ranura del reproductor
## va, sin conocer nodos ni tiempos reales (el tiempo y el fotograma se los pasan, así se prueba con tiempo simulado):
##  - como mucho `max_inicios_fotograma` sonidos nuevos por fotograma (30 talas a la vez no revientan la mezcla);
##  - un mismo sonido no empieza antes de `intervalo_ms` desde su último inicio;
##  - un mismo sonido no suena a la vez más de `voces_max` veces;
##  - con todas las ranuras ocupadas, un sonido de más prioridad desplaza al de menos; si no, se descarta.
## Los de prioridad `PRIO_AVISO` o más (avisos) no cuentan para el tope por fotograma.

const PRIO_AVISO := 9

var capacidad: int
var max_inicios_fotograma: int
var _ranuras: Array[Dictionary] = []
var _ultimo_inicio: Dictionary = {}
var _fotograma: int = -1
var _inicios: int = 0


func _init(capacidad_: int = 24, max_inicios_fotograma_: int = 6) -> void:
	capacidad = capacidad_
	max_inicios_fotograma = max_inicios_fotograma_
	_ranuras.resize(capacidad)
	for i in capacidad:
		_ranuras[i] = {}


## Pide empezar `nombre` (dura `dur_ms`). Devuelve la ranura que debe usar (si estaba ocupada, hay que cortar lo que
## sonaba en ella) o -1 si hay que descartarlo.
func pedir(nombre: StringName, ahora_ms: int, fotograma: int, dur_ms: int, prio: int, voces_max: int,
		intervalo_ms: int) -> int:
	if fotograma != _fotograma:
		_fotograma = fotograma
		_inicios = 0
	if prio < PRIO_AVISO and _inicios >= max_inicios_fotograma:
		return -1
	if ahora_ms - int(_ultimo_inicio.get(nombre, -1000000)) < intervalo_ms:
		return -1
	var libre: int = -1
	var barata: int = -1
	var propias: int = 0
	for i in capacidad:
		var r: Dictionary = _ranuras[i]
		if not r.is_empty() and r.fin <= ahora_ms:
			_ranuras[i] = {}
			r = {}
		if r.is_empty():
			if libre < 0:
				libre = i
			continue
		if r.nombre == nombre:
			propias += 1
		if barata < 0 or r.prio < _ranuras[barata].prio:
			barata = i
	if propias >= voces_max:
		return -1
	var ranura: int = libre
	if ranura < 0:
		if barata < 0 or int(_ranuras[barata].prio) >= prio:
			return -1
		ranura = barata
	_ranuras[ranura] = {"nombre": nombre, "fin": ahora_ms + dur_ms, "prio": prio}
	_ultimo_inicio[nombre] = ahora_ms
	_inicios += 1
	return ranura


## Cuántas veces suena `nombre` ahora (todos si `nombre` va vacío).
func activas(ahora_ms: int, nombre: StringName = &"") -> int:
	var n: int = 0
	for r: Dictionary in _ranuras:
		if not r.is_empty() and r.fin > ahora_ms and (nombre == &"" or r.nombre == nombre):
			n += 1
	return n


func vaciar() -> void:
	for i in capacidad:
		_ranuras[i] = {}
	_ultimo_inicio.clear()
	_fotograma = -1
	_inicios = 0
