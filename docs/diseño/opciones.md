# Opciones de la partida

## Qué es y para qué

Al crear una partida, contra la IA o con amigos, se elige cómo va a ser: cuántos recursos hay, a qué ritmo va y entre qué eras se
juega (Noe, 28 dic 2026: «un panel de opciones en el lobby igual que lo tiene el Rise of Nations»). Valen igual para todos los
jugadores, máquinas incluidas. Sin tocar nada, la partida es la de siempre.

## Reglas (`data/match_options.json`)

| Recursos | Reservas al empezar | En cada árbol, mina, arbusto o animal |
|---|---|---|
| Escasos | 60 % | 70 % |
| Normales | 100 % | 100 % |
| Abundantes | 200 % | 150 % |
| Muy abundantes | 400 % | 200 % |

No cambia cuántos recursos hay en el mapa ni dónde están, solo lo que trae cada uno (también lo que aparece al avanzar de era). Los
tesoros no cambian.

| Ritmo | Se recoge | Obras, entrenamiento, mejoras y monumentos |
|---|---|---|
| Lento | 75 % | tardan un 150 % |
| Normal | 100 % | 100 % |
| Rápido | 150 % | 67 % |
| Muy rápido | 200 % | 50 % |

Los tiempos se redondean y nunca bajan de 1 turno. Los costes, el movimiento, el combate y el oro del comercio no
cambian.

- **Era inicial** (1 a 6): todos empiezan en ella, con las mejoras y evoluciones de las eras anteriores ya hechas (las de esa era se
  investigan), sus tropas iniciales evolucionadas y un 50 % más de reservas por cada era saltada (`stocks_pct_per_age`). Nadie
  tiene las ventajas de los monumentos ni las dinastías de las eras que se saltan.
- **Era final** (1 a 6): nadie avanza más allá; «Avanzar de era» desaparece al llegar y el panel «Mejoras» no enseña las de después.
  Nunca va antes que la inicial: al mover una en el panel, la otra la acompaña.

- **Turnos** (de prueba, solo contra la IA): «Todos a la vez», lo de siempre, o «Tropas por orden» (`turnos_por_orden.md`). No sale en
  «Crear partida…» porque en línea todavía no se puede.

**La IA** juega con las mismas reglas. Los turnos de su plan (`age<N>_turn`, `first_attack_turn`, `farm_after_turn`,
`farm_wait_turns`, `age_patience`, `wave_patience`) se miden con el ritmo, los de avanzar de edad cuentan desde la era inicial, y el `max_age`
de su dificultad también: la fácil avanza una era como mucho, empiece donde empiece.

## Cómo se usa

- En «Nueva partida» y en «Crear partida…» (con amigos), la columna de la derecha: un desplegable por opción y, debajo, qué
  hace si no está como siempre. Se recuerdan las últimas mientras el juego está abierto.
- En la sala de espera, todos ven las que no son las de siempre: «Ritmo: Rápido · Era final: Edad del Hierro». Solo las elige quien crea.
- Se guardan con la partida (`options`). En red viajan dentro de `mesa` (`opciones`), que el servidor reparte sin mirarla.

## Criterios de aceptación (`tests/test_match_options.gd`)

- Dada una partida sin opciones, entonces es idéntica a la de siempre (misma suma de control).
- Dados recursos abundantes, entonces todos empiezan con el doble y cada recurso trae la mitad más.
- Dado el ritmo muy rápido, entonces se recoge el doble y todo tarda la mitad.
- Dada la era inicial 3, entonces todos están en ella, con las mejoras de la 1 y la 2, y sin garroteros.
- Dada una era final, cuando se llega a ella, entonces no se puede avanzar más.
- Dada una partida guardada con opciones, cuando se carga, entonces sigue con ellas; la siguiente partida nueva no las hereda.

## Decisiones

- Noe (28 dic 2026): las formas de ganar se quedan como están y no hay opción de comienzo (nómada o ciudad montada).
