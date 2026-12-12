# Modelo de datos: Campamentos de recursos

## Datos (`data/buildings.json`)

| Clave | Tipo | Notas |
|-------|------|-------|
| `accepts` | Array de String | Recursos que admite como depósito (`food`, `wood`, `gold`, `stone`), sin repetidos. Ausente = no es depósito (p. ej. la casa) |

Entradas nuevas (provisionales): `lumber_camp` (accepts `wood`), `mill` (`food`), `mining_camp` (`gold`, `stone`); todos `size [2,2]`, `cost {wood:100}`, `effort 4`, `max_builders = effort`, `population 0`, `buildable true`. `town_center.accepts` = los cuatro recursos.

## Estado

Sin campos nuevos en `Building` (`kind`, `origin`, `size`, `progress`, `effort`, `complete` vienen de 003 y ya se serializan). `accepts` se consulta en `GameData` por `kind`.

## Reglas

- `GameData.validate`: `accepts` es un array de recursos conocidos sin repetidos.
- Depósito válido(b, tipo) = `b.complete` ∧ `tipo ∈ accepts(b.kind)`.
- Elección: menor distancia Chebyshev aldeano→huella; empate → menor id.
- Se deposita desde una casilla adyacente a la huella; `stocks[tipo] += carga` solo en ese momento.

## Transiciones

Obra (003): `progress` 0→`effort`, `complete` false→true. Solo entonces es candidato de depósito.
