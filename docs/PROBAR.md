# Probar jugando

Antes de dar por bueno un cambio del juego, Claude lo prueba **jugando**: arranca la partida de verdad (con
ventana, animaciones e interfaz), hace lo que pide el issue con clics y teclas como un jugador y mira las capturas.
Los tests comprueban las reglas; esto comprueba que se ve y se juega bien.

## Cómo

1. Escribe un guion en `.jugar/guion.txt` (no se sube: está en `.gitignore`). Una orden por línea:

   ```
   info                      # turno, recursos, unidades (id, casilla, orden, posición en pantalla) y edificios
   botones                   # botones visibles del HUD y dónde están
   clic_unidad explorador    # selecciona (centra la cámara y hace clic en la unidad)
   captura 1_seleccion
   clic_der_casilla 30 30    # orden con clic derecho en una casilla
   captura 2_orden
   terminar_turno            # Mayús+Intro (aunque haya inactivos) y espera a que acaben las animaciones
   info
   captura 3_turno2
   ```

   Todas las órdenes están explicadas al principio de `tools/jugar/jugar.gd` (`clic X Y`, `arrastrar`,
   `boton TEXTO`, `tecla ESCAPE`, `centrar_casilla`, `esperar N`...). Las unidades se nombran por id o por tipo y
   orden (`explorador`, `aldeano2`), porque los ids cambian en cada partida.

2. Juega:

   ```
   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
       --script tools/jugar/jugar.gd -- .jugar/guion.txt
   ```

   Para otra pantalla (4K, 1440p) cambia el tamaño en los dos sitios: `-screen 0 3840x2160x24` y `--resolution 3840x2160`.

   Imprime lo que hace (y `info`), avisa de cada orden que no se ha podido hacer y deja las capturas en
   `.jugar/*.png`. Sale con código 1 si alguna orden ha fallado.

3. Abre **todas** las capturas con Read y compáralas con lo que pide el issue: ¿se ve lo que tiene que verse?,
   ¿las unidades hacen lo que se les manda?, ¿hay algo raro en la interfaz? Usa `info` para comprobar el estado.
   Si algo no cuadra, corrige y vuelve a jugar. Ve ampliando el guion (otro turno, otro caso, un borde del mapa)
   hasta estar seguro.

4. En el PR, sección `## Prueba jugando`: qué has hecho, qué has visto y qué no se ha podido probar (p. ej. algo
   que solo pasa tras muchos turnos). En los workflows, al terminar, todas las `.jugar/*.png` se ponen como
   imágenes en la sección `## Capturas de la prueba jugando` del PR y en el panel del issue
   (`scripts/capturas_jugando.sh`, guardadas en la rama `fotos-arte`). Dales nombres que se entiendan
   (`2_garrotero_ataca`): es lo que verá Noe. No borres `.jugar/` al acabar.

Para ver algo **a mitad de la animación** de un turno (un golpe, una caída) usa `iniciar_turno` (pulsa el botón sin
esperar), `esperar N` (fotogramas), `captura` y al final `esperar_turno`. Cada fotograma avanza ~0,02 s de animación.

Para probar los menús y el guardado (#225): `JUGAR_MENU=1` arranca en el menú principal en vez de empezar la partida.
Entonces `boton Nueva partida`, `escribir 4242` (semilla), `boton Empezar`, `tecla ESCAPE` (pausa; antes de la tecla
conviene un `clic` en el mapa si el ratón estaba sobre un botón con ayuda emergente, que se come el primer Esc),
`boton Guardar`, `boton Guardar en ranura 2`, `boton Continuar`, `boton Cargar ranura 2`... `borrar_guardados` empieza limpio.
Los guardados van a `user://saves/` (el de la máquina que juega).

Si `tools/jugar` no sabe hacer algo que necesitas (una tecla rara, arrastrar con el botón derecho...), amplíalo en
el mismo PR.

Para probar el **multijugador** (#230) hace falta un servidor de salas: `cd server && npx wrangler dev --port 8787` lo
arranca en local sin cuenta de Cloudflare, y `AOE_SERVIDOR=ws://127.0.0.1:8787` hace que el juego lo use. Con
`godot --headless --script tools/red/amigo_bot.gd` un amigo de mentira crea una sala (su código queda en
`user://amigo_bot.txt`) o, con el código como argumento, se une a la tuya (`-- CODIGO NOMBRE`; varios a la vez para llenar una sala); juega solo como la IA (`BOT_ESPERA=N` tarda N segundos más en terminar; `BOT_ALIADO=normal` crea una sala de los dos juntos contra una máquina).
En el guion: `boton Jugar con amigos`, `escribir_en NameEdit Noe`, `escribir_en CodeEdit ABCDE`, `boton Unirse` (o
`boton Crear partida` y `boton StartButton`). `tools/red/prueba_red.gd` prueba de punta a punta sin pantalla (dos navegadores y una máquina).
`JUGAR_COMO=rival` juega como el segundo jugador sin red.
