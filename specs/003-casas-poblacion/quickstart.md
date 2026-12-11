# Quickstart: Casas y límite de población

## Prerrequisitos

Godot 4.7 instalado como `godot`.

## Automático

```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

Esperado: todos los tests pasan, incluidos `test_population.gd` y `test_construction.gd`.

## Manual (abrir `src/ui/main.tscn`)

1. Al iniciar, el HUD muestra `3/5`. Encarga aldeanos hasta `5/5`: el botón queda desactivado con "Población al máximo – construye casas".
2. Selecciona un aldeano → "Construir casa" (50 madera) → pulsa una zona libre 2×2: baja la madera y aparece la obra con barra de progreso.
3. Pulsa "Fin de turno" 6 veces con 1 aldeano (3 con 2, 2 con 3): la casa se completa y el máximo sube en 5.
4. Con la obra en curso, clic derecho de otro aldeano sobre ella: ayuda y el progreso por turno sube.
5. Cancela una obra sin progreso: la madera se reembolsa y las casillas quedan libres.

Detalles en [data-model.md](data-model.md) y [contracts/game-session.md](contracts/game-session.md).
