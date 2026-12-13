[English](README.md)

# l4d_tank_pass (parchado)

**Tank Pass** de Harry Potter (fbef0102), de L4D1_2-Plugins (`l4d_tank_pass/scripting/l4d_tank_pass.sp`,
versión 2.6.2-2026/1/28, commit original `688dcd41`).

Cuando un infectado se vuelve tank, un menú le deja dárselo a un compañero (`!pass`). Los admins pueden
forzar un pase (`sm_forcepass`) o tomar un tank de la IA (`sm_taketank`), también desde `!admin`.

## Nuestros cambios (2.6.2-2026/1/28-lef1)

1. **`sm_forcepass` funciona desde la consola del servidor.** El original solo lo ejecuta cuando lo escribe
   un admin; desde la consola solo mostraba cómo se usa. La votación "elegir el tank" de `lef_votes` lo
   ejecuta desde la consola, así que **esa votación nunca pasaba un tank que ya estaba en juego** (se ve en
   los registros del servidor: el mismo jugador votando cuatro veces en una noche, sin que pasara nada).
   Ahora los mensajes le llegan al jugador que tiene el tank.
2. **Pasar el tank no gasta una barra.** Un tank humano tiene dos barras de control (`l4d_tank_control_eq`
   le rellena la barra una vez antes de que el tank pase a la IA). El original contaba cada pase rápido
   como una barra gastada, así que el que recibía el tank tenía una sola barra. Ahora el conteo del juego
   queda como estaba y el nuevo tank recibe la barra llena: tiene las mismas barras que le quedaban al anterior.

No se cambió nada más. Nuestra configuración (`cfg/lefordianos/common.cfg`): un pase por tank, y sin el
menú "¿quieres el tank?" para el que lo recibe (`l4d_tank_pass_confirm 0`); en su lugar,
`lef_tank_help` le avisa en grande al nuevo tank.

Cuando el original se actualice, vuelvan a copiar su archivo y traducciones, y vuelvan a poner los bloques
marcados `lef:` (`python3 tools/upstream_diff.py --ours l4d_tank_pass` los muestra).
