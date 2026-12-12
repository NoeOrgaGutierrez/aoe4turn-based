# Quickstart: Campamentos de recursos

## Prerrequisitos

Godot 4.7 instalado como `godot`.

## Automático

```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

Esperado: todo pasa, incluido `test_depots.gd`.

## Manual (abrir `src/ui/main.tscn`)

1. Selecciona un aldeano: aparecen las acciones de construir casa y los tres campamentos con su coste; sin madera suficiente quedan desactivadas.
2. Coloca un campamento maderero 2×2 junto a árboles lejanos al centro urbano: la madera baja 100 y aparece la obra con barra.
3. Pasa turnos hasta completar el esfuerzo (4 aldeano-turno): el campamento queda terminado.
4. Ordena talar ahí: los aldeanos depositan en el campamento y el ciclo dura menos turnos.
5. Un aldeano con oro no deposita en el campamento maderero.
6. Cancela una obra sin progreso: se reembolsa la madera.

Ver [data-model.md](data-model.md) y [contracts/game-session.md](contracts/game-session.md).
