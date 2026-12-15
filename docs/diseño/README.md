# Diseño vivo del juego

Aquí está **cómo funciona el juego hoy**, un archivo por sistema. Es la referencia para que cada pedido
encaje con lo que ya hay: Claude lo lee antes de planear o programar y lo actualiza en el mismo PR cuando
cambia una regla o un comportamiento. Si el diseño y el código no coinciden, es un bug de uno de los dos.

| Archivo | Sistema | Etiqueta |
|---|---|---|
| `mapa.md` | Mapa, terreno, cámara, niebla de guerra y exploración | `area:mapa` |
| `unidades.md` | Unidades, selección, movimiento y órdenes | `area:unidades` |
| `economia.md` | Recursos, recolección, campamentos, granjas y población | `area:economia` |
| `edificios.md` | Construcción, fases de obra, producción y colas | `area:edificios` |
| `combate.md` | Ataque, daño y muerte | `area:combate` |
| `ia.md` | Rival controlado por la máquina | `area:ia` |
| `interfaz.md` | HUD, paneles, atajos y respuesta visual | `area:ui` |
| `turnos.md` | Resolución de turnos, guardado y determinismo | `area:turnos` |
| `arte.md` | Estilo y catálogo visual (detalle técnico en `docs/ART.md`) | `area:arte` |

Los archivos se crean la primera vez que un pedido toca su sistema, resumiendo lo que ya dicen las specs
antiguas (`specs/NNN-*`, archivo histórico del flujo SDD) y el código.

## Qué lleva cada archivo

- **Qué es y para qué** (desde el jugador), en dos o tres frases.
- **Reglas** con sus números (costes, tiempos, alcances...) y de qué archivo de `data/` salen.
- **Cómo se usa**: controles, qué se ve y qué responde el juego.
- **Criterios de aceptación** (`Dado ..., cuando ..., entonces ...`): los que comprueban los tests.
- **Decisiones**: lo que se eligió y por qué (con el issue o PR), para no volver a discutirlo.
- **Pendiente**: ideas aceptadas que aún no están hechas (con su issue).

Sin detalles de implementación (clases, escenas): eso está en el código. Corto y al día vale más que completo.
