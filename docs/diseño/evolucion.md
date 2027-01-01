# Evolución de tropas

Cada tropa pertenece a una **línea** que cambia de edad en edad. Se paga en el edificio que la entrena y, al terminar,
cambian todas las que ya tienes. Pedido de Noe (27 dic 2026): una mezcla de Rise of Nations y de Age of Empires.

## Líneas (`replaced_by` en `data/units.json`)

| Edad | Tiradores | Cuerpo a cuerpo | Caballería | Asedio |
|---|---|---|---|---|
| Edificio | Campo de tiro | Cuartel | Establo | Taller de asedio |
| 1 Piedra | Hondero | Garrotero | | |
| 2 Bronce | Arquero | Lancero | Jinete | |
| 3 Hierro | Ballestero | Espadachín | Caballero | Catapulta |
| 4 Pólvora | Mosquetero | Alabardero | Coracero | Cañón |
| 5 Industrial | Fusilero | Ametrallador | Dragón | Artillería |
| 6 Moderna | Soldado | Anticarro | Tanque | Lanzacohetes |

Aparte de las cuatro va la línea de los que curan, en el **templo**: curandero (2), monje (3) y médico de campaña (5).

El caza va aparte. El kan no evoluciona, y el prelado pasa a ingeniero solo con la edad, como antes.

## Reglas

- La primera tropa de cada línea se tiene sin investigar. Cada paso siguiente es una mejora (`evolve_<tropa>` en
  `data/techs.json`, con `unit`) que pide **la edad de esa tropa y el paso anterior**: no se salta ninguno.
- Se investiga en el edificio que entrena la línea y **ocupa su cola**. La herrería solo mejora ataque y vida.
- Al terminar, todas las tropas de esa línea del jugador pasan a ser la nueva, estén donde estén, con la misma parte de
  vida y su orden. También lo que está en cola, en «Crear sin parar» o elegido en la escuela militar.
- El edificio solo entrena la tropa a la que ha llegado la línea. **Avanzar de edad no evoluciona nada**: quien no
  paga sigue con la de antes, y puede pagar los pasos atrasados cuando quiera.
- El cuartel entrena honderos (en la Edad de Piedra aún no hay campo de tiro) hasta que pasan a arqueros.
- Los tanques salen del establo. La fábrica ya no se construye (Noe, 28 dic 2026): solo repetía los tanques, y más cara. Las de
  partidas guardadas siguen entrenándolos.
- Las tropas propias de una civilización ocupan un paso: en lugar de la común (`replaces`) o a su lado (`alongside`).
  Salen al pagar ese paso y evolucionan a la común siguiente. Las que van al lado: zhuge nu (ballestero), monje guerrero
  y mangudai (caballero), ozutsu y lansquenete (alabardero), nido de abejas y gran bombarda (cañón).

| Paso a la edad | Tiradores y cuerpo a cuerpo | Caballería | Asedio |
|---|---|---|---|
| 2 | 50 comida + 25 madera, 2 turnos | — | — |
| 3 | 100 comida + 100 oro, 3 | 125 comida + 125 oro, 3 | — |
| 4 | 175 comida + 225 oro, 4 | 225 comida + 275 oro, 4 | 175 madera + 225 oro, 4 |
| 5 | 250 comida + 350 oro, 4 | 325 comida + 400 oro, 4 | 250 madera + 350 oro, 4 |
| 6 | 400 comida + 500 oro, 5 | 500 comida + 700 oro, 6 | 350 madera + 550 oro, 5 |

Los del templo: monje, 75 comida + 75 oro y 3 turnos (edad 3); médico de campaña, 200 comida + 250 oro y 4 turnos (edad 5).

## Ventajas entre líneas

El triángulo es el mismo en todas las edades: cuerpo a cuerpo gana a caballería (y a tanques), caballería a tiradores y
tiradores a cuerpo a cuerpo, ×1,5 (el anticarro, ×2). Desde el lancero, el cuerpo a cuerpo es de clase `spear`; las armas
de fuego ya no tienen ventaja contra la caballería. El garrotero sigue fuera del triángulo.

## Cómo se usa

- El panel del edificio enseña la tropa que entrena y el paso siguiente («Evolución a mosquetero»), con el retrato de la
  tropa nueva, qué tropas cambian, lo que cuesta y la edad que pide. El panel «Mejoras» (F2) las enseña todas.
- El turno en que termina se ve entero con las tropas que eran, y la cámara avisa: «Ya tienes mosqueteros».
- El rival paga sus evoluciones, empezando por la línea en la que tiene más tropas (`ia.md`).

## Criterios de aceptación

- Dada una línea sin mejorar, cuando se avanza de edad, entonces ni las tropas ni lo que entrena el edificio cambian.
- Dada una mejora terminada, entonces todas las tropas de esa línea del jugador cambian con la misma parte de vida, y
  las de otras líneas y otros jugadores no.
- Dado un paso sin pagar, entonces los siguientes no se pueden investigar.
- Dada una tropa propia, entonces sale con su paso y evoluciona a la común siguiente.
- Dado un guardado anterior a esta regla, entonces se dan por pagados los pasos de la edad de cada jugador.

## Decisiones

- Noe (27 dic 2026): se paga donde se entrena y cambia todo a la vez, como en Age of Empires. Descartó que lo atrasado
  suba solo al avanzar de edad: «si no mejoras es tu problema».
- Noe (27 dic 2026): menos tropas que en la primera propuesta (27), pero con una evolución en cada edad: 21.
- De Claude, sin confirmar: costes y estadísticas; las tropas de pólvora salen del campo de tiro y no del cuartel; la escuela
  militar otomana no regala tanques.

## Aspecto

Cada tropa tiene su dibujo por civilización (`art/codigo/3d/unidades/`). Las seis que llegaron con la evolución: alabardero
(peto y alabarda de hoja ancha), coracero (coraza, capa y espada o sable), ametrallador (cintas de cartuchos y ametralladora
de tambor), dragón (jinete con carabina), anticarro (lanzagranadas al hombro y cohetes a la espalda) y lanzacohetes (camión
con dos filas de contenedores o un haz de tubos, según el país).
