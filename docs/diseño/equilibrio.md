# Equilibrio entre civilizaciones

## Qué es y para qué

Ninguna civilización tiene que ser más poderosa que otra (Noe, 29 dic 2026). Se mide poniendo a dos IA iguales a jugar entre ellas, sin
pantalla: todas contra todas, cada pareja en los dos lados del mapa y con muchas semillas. **Objetivo: cada una gana entre el 45 % y el
55 %** de sus partidas; hasta 40-60 % se acepta en una medida corta.

## Cómo se mide (`tools/equilibrio/`)

```
python3 tools/equilibrio/equilibrio.py lista 8 1 > lista.txt     # 8 vueltas = 448 partidas
godot --headless --script tools/equilibrio/torneo.gd -- partidas=lista.txt salida=res.jsonl turnos=200
python3 tools/equilibrio/equilibrio.py resumen res.jsonl
```

- Una partida de 200 turnos tarda 2 o 3 minutos: la lista se reparte entre varios procesos (y máquinas) y el resumen acepta varios archivos.
- Mapa de 72, como el de serie. En la lista se puede poner también el tipo de mapa y el nivel de la IA: `semilla civ1 civ2 mapa nivel`.
- Pocas partidas acaban en 200 turnos (alrededor del 8 %). En las demás gana quien lleva al menos un 10 % más, sumando tropas, reservas,
  aldeanos, edificios y edad; si no, empate.
- Con 56 partidas por civilización el margen es de ±7 puntos; con 112, ±5. Una diferencia menor que eso es azar: no se ajusta por ella.
- Mide cómo le va a la **IA** con cada una. Lo que una persona aproveche mejor (mover edificios, cargas de caballería) no sale aquí.

## Resultado con partidas de 100 a 200 turnos (30 dic 2026)

Tras quitar la armadura, los turnos por orden y la IA que remata (`turnos.md`) se volvió a medir. «Antes»: 168 partidas (±8). «Ahora»: 448
partidas (±5), hasta 240 turnos, varios mapas, normal y difícil; cuentan solo las acabadas (433). El 89 % acaba entre los turnos 100 y 200.

| Civilización | Antes | Ahora | Qué cambió |
|---|---|---|---|
| Rus | 69 % | 61 % | Sin el +10 % de comida; un bisonte da 30 de oro (antes 60) y un ciervo 10 (antes 15); cada nivel de caza, +3 % de comida (antes 5 %); la cabaña da 3 de oro como mucho (antes 4) |
| Alemanes | 70 % | 55 % | +4 % de comida (antes 10 %) y +5 % de oro (antes 10 %); infantería y lanceros +8 % de vida (antes 15 %) |
| Japoneses | 52 % | 51 % | +11 % de comida (antes 4 %) |
| Otomanos | 52 % | 50 % | Nada |
| Chinos | 39 % | 45 % | +18 % de comida (antes 8 %); infantería y lanceros +8 % de vida |
| Franceses | 43 % | 45 % | +16 % de comida (antes 12 %) |
| Ingleses | 38 % | 44 % | +15 % de comida (antes 10 %) |
| Mongoles | 34 % | 44 % | +26 % de comida (antes 20 %) |

## Resultado con escuadras (29 dic 2026)

Con las tropas en escuadras (`unidades.md`) se volvió a medir: tres rondas de 504 partidas (±4), con la misma mezcla.

| Civilización | Sin ajustar | Ahora | Qué cambió |
|---|---|---|---|
| Japoneses | 43 % | 57 % | +4 % de comida |
| Otomanos | 52 % | 53 % | Nada (la escuela militar da una figura cada 8 turnos, en escuadras completas) |
| Mongoles | 37 % | 52 % | +20 % de comida (antes 15 %); caballería un 20 % más barata (antes 15 %) y con +15 % de vida |
| Alemanes | 54 % | 50 % | Nada |
| Chinos | 63 % | 48 % | +8 % de comida (antes 10 %); el funcionario cobra a 3 edificios como mucho (antes 4) |
| Rus | 52 % | 48 % | Nada |
| Ingleses | 52 % | 46 % | Nada |
| Franceses | 47 % | 46 % | +12 % de comida (antes 10 %) |

- La caballería va de dos en dos y cada casilla suya pega menos: por eso los mongoles eran los que más perdían.
- La comida mueve mucho: con +10 % los japoneses ganaban el 68 %. Cambiarla de 2 en 2 puntos.
- Por tercios (±8): Continental normal, de 43 % a 58 %; los otros mapas, de 40 % (franceses) a 64 % (otomanos); difícil, de 39 % (mongoles) a
  69 % (japoneses).

## Resultado antes de las escuadras (29 dic 2026)

| Civilización | Antes | Ahora | Qué cambió |
|---|---|---|---|
| Alemanes | 24 % | 42 % | +10 % de comida y de oro; infantería y lanceros +15 % de vida (antes +10 %), arqueros y armas de fuego +10 %; cada reliquia da 3 de oro (antes 1); el prelado cuesta 50 de comida y 30 de oro (antes 60 y 60), tarda 2 turnos (antes 3) y anima a 3 casillas (antes 2), igual el ingeniero; lansquenete con 16 de ataque (antes 14) y 50 de oro (antes 60) |
| Mongoles | 29 % | 49 % | +15 % de comida; caballería un 15 % más barata (antes 10 %); el ovoo saca 6 de piedra (antes 4); mangudai con 32 de vida (antes 28) |
| Rus | 45 % | 48 % | +5 % de madera; las casas ya no cuestan un 10 % menos |
| Japoneses | 47 % | 48 % | Nada |
| Franceses | 56 % | 50 % | Nada |
| Chinos | 62 % | 53 % | El funcionario cobra a 4 edificios como mucho (antes 5) |
| Ingleses | 65 % | 54 % | Granjas un 20 % más baratas (antes 25 %); el arquero largo cuesta 20 de oro (antes 10) |
| Otomanos | 71 % | 56 % | La escuela militar entrega una tropa cada 8 turnos (antes 4); el jenízaro cuesta 50 de comida y 45 de oro (antes 45 y 40); a cambio, +10 % de comida |

- «Antes»: 224 partidas en el Continental, nivel normal (±7 puntos). «Ahora»: 504 (±4), a tercios entre Continental normal, los otros cinco
  mapas en normal y Continental en difícil. No son la misma mezcla: el «antes» no se midió en difícil ni en los otros mapas.
- Por tercios (±8) hay más diferencia: de 39 % (alemanes) a 63 % (otomanos) en el Continental normal, de 43 % a 58 % en los otros mapas y de
  42 % a 63 % (chinos) en difícil.
- Medir solo un mapa y un nivel engaña: una versión anterior daba 45-54 % en el Continental normal y dejaba a los otomanos en el 70 % en los
  otros mapas y a los alemanes en el 30 % en difícil. Mezclar siempre los tres casos.
- El mapa no se ha tocado: en 224 partidas del reparto inicial el primer lado ganaba el 51 %, y en las 504 finales, el 55 %.

## Decisiones

- Los porcentajes de arriba y los cambios de cada civilización los eligió Claude; Noe pidió ajustar «lo que te parezca».
- Se sube a las flojas más que se baja a las fuertes, y siempre en lo que ya hacía distinta a cada una.
- Quien cambie tropas, edificios, mejoras o la IA debería volver a medir si el cambio no afecta a todas por igual.

## Pendiente

- Los rus siguen algo por encima (61 %).
- Medido el 29 dic, sin repetir por niveles: en difícil, los japoneses siguen por encima (69 %) y los mongoles por debajo (39 %).
