class_name Exchange
extends RefCounted
## Intercambio de oro por comida, madera o piedra en un mercado propio (`docs/diseño/comercio.md`). Cada jugador tiene sus precios
## (`GameState.market_prices`, oro por lote): comprar los sube, vender los baja y cada turno vuelven poco a poco a lo normal.
## Son de cada uno para que en red nadie pague un precio distinto del que ve. Números en `trade.exchange` de `data/game_config.json`.

const TYPES: Array[String] = ["food", "wood", "stone"]


static func rules(data: GameData) -> Dictionary:
	return Trade.rules(data).get("exchange", {})


## Recursos de un lote.
static func lot(data: GameData) -> int:
	return int(rules(data)["lot"])


## Precio normal de un lote, en oro.
static func base(data: GameData, type: String) -> int:
	return int(rules(data)["price"][type])


## Precio de un lote ahora para `who`, sin la parte que se queda el mercado.
static func price(state: GameState, data: GameData, who: String, type: String) -> int:
	return int(state.market_prices.get(who, {}).get(type, base(data, type)))


## Oro que cuestan `lots` lotes de `type` (positivo) o que dan al venderlos (negativo: se devuelve en positivo), con el precio
## moviéndose lote a lote.
static func gold_for(state: GameState, data: GameData, who: String, type: String, lots: int) -> int:
	var p: int = price(state, data, who, type)
	var fee: int = int(rules(data)["fee_pct"])
	var total: int = 0
	for _i in absi(lots):
		total += ceili(p * (100 + fee) / 100.0) if lots > 0 else p * (100 - fee) / 100
		p = _moved(data, p, signi(lots))
	return total


static func _moved(data: GameData, p: int, by: int) -> int:
	return clampi(p + by * int(rules(data)["step"]), int(rules(data)["min"]), int(rules(data)["max"]))


## Motivo por el que `who` no puede comprar (`lots` > 0) o vender (< 0) esos lotes ("" si puede).
static func can_exchange(state: GameState, data: GameData, who: String, type: String, lots: int) -> String:
	if not TYPES.has(type) or lots == 0 or absi(lots) > int(rules(data)["max_lots"]):
		return "nothing"
	if Trade.markets(state, data, who).is_empty():
		return "no_market"
	var stocks: Dictionary = state.stocks_of(who)
	var short: bool = int(stocks["gold"]) < gold_for(state, data, who, type, lots) if lots > 0 \
		else int(stocks[type]) < -lots * lot(data)
	return "no_resources" if short else ""


static func apply(state: GameState, data: GameData, who: String, type: String, lots: int) -> void:
	var stocks: Dictionary = state.stocks_of(who)
	stocks["gold"] = int(stocks["gold"]) - signi(lots) * gold_for(state, data, who, type, lots)
	stocks[type] = int(stocks[type]) + lots * lot(data)
	var p: int = price(state, data, who, type)
	for _i in absi(lots):
		p = _moved(data, p, signi(lots))
	_set_price(state, data, who, type, p)


## Fin de turno: cada precio se acerca al normal.
static func recover(state: GameState, data: GameData) -> void:
	for who: String in state.market_prices.keys():
		for type: String in state.market_prices[who].keys():
			_set_price(state, data, who, type, int(move_toward(price(state, data, who, type), base(data, type), int(rules(data)["recover"]))))


## Solo se guardan los precios que no son los normales.
static func _set_price(state: GameState, data: GameData, who: String, type: String, p: int) -> void:
	var own: Dictionary = state.market_prices.get(who, {})
	own.erase(type)
	if p != base(data, type):
		own[type] = p
	if own.is_empty():
		state.market_prices.erase(who)
	else:
		state.market_prices[who] = own
