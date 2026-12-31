# Diseño vivo del juego

Aquí está **cómo funciona el juego hoy**, un archivo por sistema. Es la referencia para que cada pedido
encaje con lo que ya hay: Claude lo lee antes de planear o programar y lo actualiza en el mismo PR cuando
cambia una regla o un comportamiento. Si el diseño y el código no coinciden, es un bug de uno de los dos.

| Archivo | Sistema | Etiqueta |
|---|---|---|
| `mapa.md` | Mapa, terreno, cámara, niebla de guerra y exploración | `area:mapa` |
| `unidades.md` | Unidades, selección, movimiento y órdenes | `area:unidades` |
| `evolucion.md` | Líneas de tropas y su evolución por edades | `area:unidades` |
| `economia.md` | Recursos, recolección, campamentos, granjas y población | `area:economia` |
| `comercio.md` | Mercado, comerciantes, rutas comerciales y envíos de recursos a aliados | `area:economia` |
| `edificios.md` | Construcción, fases de obra, producción y colas | `area:edificios` |
| `combate.md` | Vida, ataque, daño y muerte (diseño de #220, en construcción) | `area:combate` |
| `ia.md` | Rival controlado por la máquina (diseño de #222; parte 1, segundo jugador, hecha) | `area:ia` |
| `interfaz.md` | HUD, paneles, atajos y respuesta visual | `area:ui` |
| `turnos.md` | Resolución de turnos, guardado y determinismo | `area:turnos` |
| `turnos_por_orden.md` | Cómo se juega: las tropas mueven y pegan por bandos y la base va a la vez | `area:turnos`, `area:combate` |
| `tiempo_real.md` | Modo en tiempo real (RTS): ritmo, combate, máquinas, pantalla y juego en línea | `area:turnos`, `area:red` |
| `opciones.md` | Opciones al crear la partida: recursos, ritmo, era inicial y era final | `area:ui`, `area:economia` |
| `multijugador.md` | Partidas entre amigos por internet: salas, jugadas en red, sumas de control (diseño de #230) | `area:red` |
| `epocas.md` | Épocas, civilizaciones, mejoras, mundo por edades, tipos de mapa y ritmo (#224, #226, #227 y pedido de Noe) | `area:economia`, `area:edificios` |
| `civilizaciones.md` | Ocho civilizaciones históricas: bucles, roster único, cronología y arte por era (diseño de #273, en construcción) | `area:economia`, `area:unidades`, `area:edificios`, `area:arte` |
| `equilibrio.md` | Equilibrio entre civilizaciones: cómo se mide, objetivo y resultados | `area:unidades`, `area:economia` |
| `sonido.md` | Respuesta de audio a órdenes, animaciones, avisos y música (#229) | `area:ui` |
| `arte.md` | Estilo y catálogo visual (detalle técnico en `docs/ART.md`) | `area:arte` |

Los sistemas que aún no existen tendrán su archivo cuando un pedido los cree. Estos archivos salen de las specs
del flujo anterior (ya borradas; siguen en el historial de git) y del código; si algo no coincide con el código,
manda el código y se corrige aquí.

## Qué lleva cada archivo

- **Qué es y para qué** (desde el jugador), en dos o tres frases.
- **Reglas** con sus números (costes, tiempos, alcances...) y de qué archivo de `data/` salen.
- **Cómo se usa**: controles, qué se ve y qué responde el juego.
- **Criterios de aceptación** (`Dado ..., cuando ..., entonces ...`): los que comprueban los tests.
- **Decisiones**: lo que se eligió y por qué (con el issue o PR), para no volver a discutirlo.
- **Pendiente**: ideas aceptadas que aún no están hechas (con su issue).

Sin detalles de implementación (clases, escenas): eso está en el código. Corto y al día vale más que completo.
