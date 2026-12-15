[English](INSTALL.md)

# Config lite: armar e instalar

La config lite es nuestra configuración del servidor **sin confogl**: correcciones de bugs, comodidad,
nuestros plugins, antitrampas y los arreglos de mapas de Stripper, manteniendo el versus vanilla. Qué
incluye se elige en [PLUGINS.md](PLUGINS.md); cómo se arma el paquete está en [manifest.txt](manifest.txt).

Funciona en servidores **Windows y Linux**: el paquete trae las dos versiones de cada extensión.

## Qué hace falta

- Un servidor dedicado de L4D2 con **Metamod:Source** y **SourceMod 1.12** instalados.
- En la computadora donde se arma el paquete (puede ser el servidor, tu PC o WSL): **Python 3.8+** y
  **git**. En Windows, instala ambos desde python.org y git-scm.com; después usa `py` en vez de
  `python3` en los comandos de abajo.

## 1. Armar el paquete

**Atajo: descargarlo ya armado.** Cada versión tiene un zip con el paquete ya armado en
[Releases](https://github.com/rats4final/lefordianos_plugins/releases/latest) (`lefordianos-lite-<versión>.zip`). Descomprímelo y ve al paso 2; donde esta guía dice
`build/lite/left4dead2/`, usa la carpeta `left4dead2/` del zip. Python y git solo hacen falta para
armarlo tú mismo, que es lo que hace el resto de este paso.

Desde la carpeta de este repo:

```bash
python3 tools/fetch_refs.py      # la primera vez: clona los repos de referencia al lado de este
python3 tools/get_sourcemod.py   # la primera vez: descarga nuestro compilador fijo de SourceMod
python3 tools/get_extensions.py  # la primera vez: descarga las extensiones que incluimos (REST in Pawn, Actions, l4dtoolz)
python3 tools/build_lite.py      # arma el paquete
```

El resultado queda en `build/lite/left4dead2/` (unos 22 MB, 186 plugins), más `build/lite/CONTENTS.txt`
con la lista de plugins. Si falta algo, o algo existe solo para una plataforma, el armado termina con
avisos.

## 2. Antes de copiar

1. **Haz una copia de seguridad** de `left4dead2/addons/` y `left4dead2/cfg/` del servidor.
2. **Borra las copias viejas** de los mismos plugins. Los nuestros van todos en
   `addons/sourcemod/plugins/lefordianos/` (salvo `left4dhooks.smx`, que reemplaza al de `plugins/`). Si el
   servidor ya tiene, por ejemplo, `plugins/l4d_afk_commands.smx`, bórralo, o el plugin se carga dos veces.
   Compara con `build/lite/CONTENTS.txt`.
3. Apaga el servidor.

## 3. Copiar

Copia el **contenido** de `build/lite/left4dead2/` sobre la carpeta `left4dead2/` del servidor, juntando
carpetas y reemplazando archivos.

Al **final** del `cfg/server.cfg` del servidor, agrega:

```
exec lefordianos/server_base.cfg
```

¿Todavía no tienes `server.cfg`, o quieres uno limpio? Copia `cfg/server.example.cfg` a `cfg/server.cfg` y
completa las líneas marcadas `CHANGE ME` (nombre, contraseña de RCON, región, grupo de Steam). Explica cada
línea y ya termina con el `exec` de arriba. Está hecho a partir del server.cfg del repo competitivo y del
de Harry Potter; las actualizaciones solo traen el ejemplo, así tu `server.cfg` nunca se sobrescribe.

## Probar solo con bots

En la consola del servidor o por RCON: `exec lefordianos/test_bots.cfg` prende `sv_cheats` y deja correr
una partida de versus con equipos de solo bots, para probar plugins solo (jugar de infectado contra bots,
darte el tank, hacer aparecer cosas). El archivo lista comandos útiles. Se deshace con
`exec lefordianos/test_off.cfg`, y nunca lo dejes prendido con randoms. Necesita
`sv_allow_lobby_connect_only 0` (el valor del server.cfg de ejemplo).

## 4. Arrancar y revisar

Arranca el servidor (las extensiones y Stripper necesitan un arranque completo, no solo un cambio de mapa)
y en la consola del servidor:

- `meta list`: aparece **Stripper**.
- `plugin_print`: aparece **L4DToolZ** (hace falta para `sv_steam_bypass`).
- `sm exts list`: aparecen **Actions**, **BuiltinVotes**, **CollisionHook**, **REST in Pawn** y **Source Scramble**, todas
  funcionando.
- `sm plugins list`: busca plugins marcados como fallidos.
- Los errores quedan en `addons/sourcemod/logs/errors_<fecha>.log`.

Si tienes este repo al lado del servidor, dos herramientas hacen esa revisión por ti:
`python3 tools/smoke_test.py <carpeta del servidor>` arranca el servidor medio minuto en un puerto libre
y lista cada plugin o extensión que no cargó (apaga el servidor antes); y después de una noche de juego,
`python3 tools/log_report.py <carpeta del servidor>` resume el log de errores: una línea por problema,
cuáles son nuevos, y qué se registró justo antes de un crash.

- Si los jugadores no pueden entrar ("No Steam logon", "bogus payload data", "la sesión ya no está
  disponible"): ver [docs/CONNECTION.es.md](../../docs/CONNECTION.es.md).

## 5. Ajustes que quizás quieras cambiar

| Qué | Dónde |
|---|---|
| Probabilidad de tank/witch por mapa, modo T1, tank horde monitor, baneos del antitrampas, cada cuánto salen los mensajes | `cfg/lefordianos/common.cfg` |
| Ajustes para un solo modo de juego | `cfg/sourcemod/gamemode_cvars/<modo>.cfg` (cada uno empieza con `exec lefordianos/common.cfg`) |
| Mensajes del servidor | `addons/sourcemod/translations/smd_advertisements.phrases.txt` |
| Sonidos del karma kill | `addons/sourcemod/configs/lef_karma_sounds.txt` + [docs/FASTDL.es.md](../../docs/FASTDL.es.md) |
| Armas reemplazadas en el modo T1 | `addons/sourcemod/configs/lef_t1_mode.cfg` |
| Qué pueden votar los jugadores (`!votes`) y qué muestra `!menu` | `addons/sourcemod/configs/lef_votes.cfg`, `addons/sourcemod/configs/lef_menu.cfg` |
| Duración del baneo al expulsar por votación, pausa solo por votación, quién puede iniciar votaciones | `cfg/sourcemod/lef_votes.cfg` (se crea al cargar la primera vez) |
| Revisión de baneos de Steam: la clave de la API web de Steam (mantenla privada) | `cfg/sourcemod/lef_steam_bans.cfg`: `lef_bans_apikey "..."` |
| Mantener puntajes cuando un admin cambia el mapa dentro de la campaña (`lef_match_keep_scores`), segundos de aviso | `cfg/sourcemod/lef_match.cfg` |
| Modo Taaannnk!! (mutation19): tiempos de aparición y reaparición, bots tank, panel, modo escopetas | `cfg/sourcemod/lef_tanktime.cfg` (datos por mapa: `addons/sourcemod/configs/lef_tanktime.cfg`) |
| Plugins que se apagan en un modo de juego (mutation19: los de tank/jefes de versus) | `addons/sourcemod/configs/lef_mode_plugins.cfg` |
| `!pedirtank`, cuánto tiempo tiene el del tank para responder, el aviso de barra de control baja | `cfg/sourcemod/lef_tank_help.cfg` |
| Atajos de comandos en español/inglés | `addons/sourcemod/configs/lef_aliases.cfg` (`sm_aliases_reload`) |
| `!bug` / `!idea` a Discord: el webhook del foro (es una contraseña: en `cfg/secrets_server.cfg`), espera, etiquetas | `cfg/sourcemod/lef_reports.cfg` |
| Novedades en el juego: prendido/apagado, demora (el texto sale de `docs/NEWS.es.md`) | `cfg/sourcemod/lef_news.cfg` |
| Lugares guardados: minutos que se guarda el lugar del habitual que crasheó, solo habituales, lugares del servidor (`0` = preguntarle al juego) | `cfg/sourcemod/lef_crash_slots.cfg` |
| Avisos de conexión: límites de datos perdidos, choke y ping, espera, link a la guía | `cfg/sourcemod/lef_net_warn.cfg` |
| Armas: mismas armas en las dos mitades, probabilidades dentro de cada tipo (volver a vanilla: `lef_weapons_weights 0`, `lef_weapons_t1_pools 0`) | `cfg/sourcemod/lef_weapon_spawns.cfg` (ver [su README](../../plugins/lef_weapon_spawns/README.es.md)) |
| Página del top 10 para el MOTD | `lef_ranks_web_file` en `cfg/sourcemod/lef_ranks.cfg` |
| Mensaje de estado en Discord (webhook, dirección para entrar) | `sm_discordstatus_webhook`, `sm_discordstatus_address` con `sm_cvar` en `cfg/secrets_server.cfg` (ver [su README](../../plugins/discord_server_status/README.es.md)) |
| Gorros de Navidad (apagar después de las fiestas) | `sm_cvar l4d2_santahat_enable 0` en `cfg/lefordianos/custom.cfg` (ver [su README](../../plugins/l4d2_santa_hats/README.es.md)) |
| Cuándo los bots no reviven (distancia a tank / especial / común / witch) | `l4d2_sbnorevive_*_range` en `cfg/lefordianos/common.cfg` |
| Bots supervivientes: vida para botiquín / pastillas (`l4d_bot_healing_first` 30, `_pills` 50), cuerpo a cuerpo (`l4d2_bot_melee_fix_*`), botiquín con infectados cerca (`l4d2_bot_medkit_block_*`), esquivar peligros (`l4d2_sbavoid_*`), M60, y el lanzagranadas con `lef_bot_t3_weapons 3` | el `cfg/sourcemod/<plugin>.cfg` de cada plugin, o `sm_cvar` en `cfg/lefordianos/custom.cfg` |
| Tomar un bot al morir: solo Usar (E) en vez de E + la barra del juego | `sm_cvar bot_takeover_skip 1` en `cfg/lefordianos/custom.cfg` |
| Ajustes para mapas sueltos (The Park: las pastillas no se convierten en botiquines) | `addons/sourcemod/configs/lef_map_cvars.cfg` (`sm_mapcvars_reload`) |
| Orden del menú `!admin` | `addons/sourcemod/configs/adminmenu_sorting.txt` |
| Reducción de daño a bots (15%), avisos de ritmo/infectado guardado, panel de inicio y `!wait` | `cfg/sourcemod/lef_bot_protect.cfg`, `lef_game_hints.cfg`, `lef_round_start.cfg` |
| Nombre del servidor, RCON, región, lobby/matchmaking, addons | `cfg/server.cfg` (empieza desde `cfg/server.example.cfg`) |
| Verificación de Steam apagada (`sv_steam_bypass 1`, contra "No Steam logon"; lee el compromiso en `server.example.cfg`). Un `server.cfg` copiado antes del 2026-10-04 no la tiene: agrega la línea ahí o en `custom.cfg` | `cfg/server.cfg` |
| Idioma de la pantalla de votación (un texto para todos) y de los mensajes del servidor | `addons/sourcemod/configs/core.cfg`: `"ServerLang" "es"` (por defecto `"en"`). Los menús y el chat ya siguen el idioma de cada jugador |
| **Tus propios ajustes** (cualquier cvar, transiciones de mapas...), nunca sobrescritos por actualizaciones | `cfg/lefordianos/custom.cfg` (cópialo de `custom.example.cfg` una vez; se ejecuta al final, así gana) |
| Cambios de Stripper | edita `configs/lite/stripper_rules.txt` acá, corre `python3 tools/make_stripper.py` y vuelve a armar |

Cada plugin además crea su propio `cfg/sourcemod/<plugin>.cfg` la primera vez que carga; los valores de
`lefordianos/common.cfg` ganan sobre esos, porque se aplican después.

## Actualizar

```bash
git pull
python3 tools/fetch_refs.py --update
python3 tools/build_lite.py
```

Después copia de nuevo (paso 3). Los archivos de ajustes que editaste en el servidor se reemplazan, así
que guarda tus cambios en este repo (o vuelve a aplicarlos).

## Nuestro servidor: el repo l4d2-server

El servidor del dueño vive en su propio repo privado, [l4d2-server](https://github.com/rats4final/l4d2-server):
MetaMod, SourceMod y este paquete ya instalados para Windows, más los archivos propios del servidor
(`server.cfg`, `custom.cfg`, admins, roster). Su README explica cómo correrlo en una PC nueva.
Para actualizarlo, con ese repo clonado al lado de este:

```bash
python3 tools/build_lite.py
python3 tools/sync_server.py      # o: python3 tools/sync_server.py <ruta a l4d2-server>
```

`sync_server.py` copia el paquete y borra los archivos que salieron del paquete desde la última vez
(guarda la lista en `lefordianos-package.txt` allá). Nunca toca archivos que el paquete no trae, y se
salta los plugins que el dueño movió a `addons/sourcemod/plugins/disabled/`. Después haz commit y push
en l4d2-server, y en la PC del servidor: apaga el servidor, `git pull`, arráncalo.

## No incluido (a propósito)

- `lef_comeback_bonus` y `l4d2_penalty_bonus`: desmarcados en la lista.
- Más de 8 jugadores y tickrate de l4dtoolz: en espera. l4dtoolz en sí viene incluido, solo para `sv_steam_bypass`.
- El `plugin_updates_checker` de Silvers (necesita una extensión HTTP que no tenemos) y `l4d_glare`
  (necesita otros dos plugins).
- El tank horde monitor **sí** está incluido, pero apagado (`l4d2_tank_horde_monitor_enable 0`).
- Se agregó el `l4d2_karma_kill` de Harry Potter (no está en la lista) porque `lef_karma_sounds` lo necesita.
