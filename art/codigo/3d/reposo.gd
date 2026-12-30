extends RefCounted
## Las 8 poses de la hoja de reposo (`idle`). Las 4 primeras son una respiración, de vacío a lleno; las otras, dos gestos con su paso
## intermedio: 4-5 a un lado y 6-7 al otro. El juego las encadena con `rest_sequence` (data/visual_states.json).
const POSES := 8


## Aire en el pecho, de 0 a 1.
static func respira(i: int) -> float:
	return [0.0, 0.35, 0.75, 1.0, 0.5, 0.6, 0.5, 0.6][i % POSES]


## Hacia dónde va el gesto: -1 (poses 4-5) o 1 (6-7).
static func gesto(i: int) -> float:
	return [0.0, 0.0, 0.0, 0.0, -0.5, -1.0, 0.5, 1.0][i % POSES]
