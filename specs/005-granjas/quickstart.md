# Quickstart: Granjas

## Prerrequisitos

Godot 4.7 instalado como `godot`.

## Automático

```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

Esperado: todo pasa, incluido `test_farms.gd`.

## Manual (abrir `src/ui/main.tscn`)

1. Asegúrate de tener madera suficiente (60). Para depositar la comida sirve el centro urbano o un molino (004).
2. Selecciona un aldeano: aparece «Construir granja — 60 madera»; sin madera suficiente queda desactivada.
3. Coloca la granja 3×3 donde quieras (zona libre): la madera baja 60 y aparece la obra con barra de progreso.
4. Intenta colocarla solapada con otro edificio: se rechaza indicando el motivo y la madera no cambia. Comprueba que las unidades pueden pasar por encima de la granja.
5. Pasa turnos hasta completar el esfuerzo (3 aldeano-turno): la granja queda terminada.
6. Clic derecho con un aldeano sobre la granja: se asigna, la granja se pinta como ocupada y la comida sube al depositar.
7. Clic derecho con un segundo aldeano sobre la misma granja: se rechaza («granja ocupada») y nada cambia.
8. Deja pasar más de 100 turnos: la granja sigue produciendo.
9. Cancela una obra de granja sin progreso: se reembolsa la madera.

Ver [data-model.md](data-model.md) y [contracts/game-session.md](contracts/game-session.md).
