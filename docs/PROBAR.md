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
   terminar_turno            # pulsa el botón y espera a que acaben las animaciones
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

   Imprime lo que hace (y `info`), avisa de cada orden que no se ha podido hacer y deja las capturas en
   `.jugar/*.png`. Sale con código 1 si alguna orden ha fallado.

3. Abre **todas** las capturas con Read y compáralas con lo que pide el issue: ¿se ve lo que tiene que verse?,
   ¿las unidades hacen lo que se les manda?, ¿hay algo raro en la interfaz? Usa `info` para comprobar el estado.
   Si algo no cuadra, corrige y vuelve a jugar. Ve ampliando el guion (otro turno, otro caso, un borde del mapa)
   hasta estar seguro.

4. En el PR, sección `## Prueba jugando`: qué has hecho, qué has visto y qué no se ha podido probar (p. ej. algo
   que solo pasa tras muchos turnos). En los workflows las capturas se suben como artefacto del run
   (`prueba-jugando-issue-N`).

Si `tools/jugar` no sabe hacer algo que necesitas (una tecla rara, arrastrar con el botón derecho...), amplíalo en
el mismo PR.
