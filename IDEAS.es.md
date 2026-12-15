[English](IDEAS.md)

# Ideas

Una lista que va creciendo. Agreguen lo que quieran y pasen las cosas a "Hecho" cuando estén listas.

**La regla general:** mantener la sensación vanilla. Las correcciones de bugs y las mejoras de
comodidad son bienvenidas; cualquier cosa que cambie el balance del juego debe ser opcional y estar
desactivada por defecto.

## En progreso

- **Config lite (sin confogl)**: **paquete armado** (`python3 tools/build_lite.py`, ver
  [configs/lite/INSTALL.es.md](configs/lite/INSTALL.es.md)); en uso en el servidor del dueño desde 2026-10-03. Un servidor con SourceMod simple: las correcciones de bugs del repo
  competitivo (`generalfixes.cfg`), el panel de equipos y los plugins de comodidad que nos gustan.
  La configuración por modo de juego viene del `gamemode-based_configs` de Harry Potter
  (`cfg/sourcemod/gamemode_cvars/<modo>.cfg`, se ejecuta al cargar el mapa y al cambiar de modo);
  cada archivo de modo debería configurar los mismos cvars, porque nunca deshace lo que puso el modo
  anterior. Con el `Vote_Mode` de Silvers, los jugadores pueden cambiar de modo y tener la
  configuración correcta.
- **Lefordianos Vanilla+ (modo de partida con confogl)**: un modo `cfgogl/lefordianos/` para
  `!match`: las correcciones más la comodidad, sin ninguno de los cambios de balance competitivo.
  Prioridad más baja.
- Lista de plugins para la config lite: [`configs/lite/PLUGINS.md`](configs/lite/PLUGINS.md).
- **Usar la pantalla de votación del propio juego (builtinvotes) en nuestros plugins.** La extensión
  `builtinvotes` (viene con el repo competitivo) muestra el mismo panel F1/F2 que las votaciones de
  L4D2. Lo que puede y no puede hacer en L4D2:
  - **Solo Sí/No.** Las votaciones de opción múltiple son solo de TF2, así que "elige una de 3"
    sigue necesitando un menú.
  - Se puede mostrar a todos o **a un solo equipo** (`SetBuiltinVoteTeam`), por ejemplo una votación
    solo para infectados.
  - Solo **una votación a la vez** en todo el servidor, con la espera del juego entre votaciones.
  - Ya la usan `match_vote`, `l4d2_setscores`, `slots_vote`, `l4d_boss_vote`, `caster_system`.

  Primeros usos:
  - Panel de equipos: `!voteshuffle`, `!voteflip`, `!voterestore`, para que los jugadores arreglen
    los equipos sin un admin (los admins mantienen los botones instantáneos del menú).
  - Un include compartido pequeño (`lef_votes.inc`) para que cualquiera de nuestros plugins pueda
    iniciar una votación Sí/No con una sola llamada y recibir "aprobada/rechazada", sin repetir la
    preparación cada vez.
  - No para los pedidos de cambio: una votación de 1 persona bloquearía todas las demás votaciones del
    servidor mientras está abierta, así que `!swapwith` mantiene su menú privado.
- **Aviso de "viene el tank"**: ya está en `lef_boss_spawns` (`lef_boss_warn_distance`, 5%); desde el
  2026-12-13 `lef_tank_help` además le avisa al próximo tank que se prepare.
- **Puntaje de remontada para versus vanilla**: elegimos las opciones A y C (ver abajo), hechas como
  `lef_score_info` y `lef_comeback_bonus`. Falta probarlas en el servidor.

## Decisiones y planes (2026-10-02)

### Stripper para la config lite
- Usar los archivos de stripper de ZoneMod (`cfg/stripper/zonemod/maps/`) **sin los retrabajos
  especiales** de 13 mapas oficiales: c1m1 aguante del ascensor, c1m3 ruta del evento / ruta del
  refugio, c2m2 y c2m3 y c2m4 refugios rehechos / zona de scavenge / cuarto del carrusel / ruta de los
  autitos chocones, c3m1 bajada de un solo sentido en el pueblo, c4m4 ruta del parque, c5m5 barandas
  del puente, c6m1 departamentos vacíos, c7m2 bajada de un solo sentido en el refugio, c8m1 calle
  bloqueada, c10m1 árboles, c12m4 toldo del galpón. Todo lo demás de esos mapas se queda (arreglos de
  exploits, fuera del mapa, lugares donde uno se traba...).
- **Mantener las witches y los tanks programados** como en vanilla:
  - no usar la parte de `global_filters.cfg` de ZoneMod que quita witches (sí su parte que quita
    ragdolls y la que corrige tipos de entidad);
  - también quitar estos bloques de eventos: c1m4 "tank a los 29 segundos" (ZoneMod agrega un tank
    cuando el ascensor llega abajo en el centro comercial; vanilla no tiene tank antes del final) y
    c4m2 / c4m3 "arreglar varias witches no deseadas". Los arreglos como el del generador de c9m2 y el
    filtro del tank de c10m3 se quedan.
  - **c7m1 se queda** (decidido el 2026-10-02): la puerta del vagón se abre sola 20 s después de que
    aparece el tank, y se quitan los sonidos falsos de tank. Buena comodidad; si no, los supervivientes
    queman al tank dentro del vagón.
  - Los tanks programados de los mapas (por ejemplo el del vagón de c7m1, o los finales) nunca los
    quitan nuestros plugins; la lista `static_tank_map` solo evita que `witch_and_tankifier` agregue un
    *segundo* tank por % ahí.
- **Hecho:** `tools/make_stripper.py` + `configs/lite/stripper_rules.txt` generan
  `configs/lite/left4dead2/cfg/stripper/lefordianos/`. Volver a correrlo cuando ZoneMod actualice.
- **Filtros globales** (`global_filters.cfg`, se aplica a todos los mapas) tiene 17 secciones. Quitadas:
  WITCH REMOVAL, T2 WEAPON SPAWN FIX (convierte todas las T2 en T1 en todos lados), COMPETITIVE ITEM
  SPAWNS (quita ametralladoras fijas, bidones, propano, oxígeno). Se quedan: quitar ragdolls, arreglos de
  entidades/densidad de objetos/objetos golpeables/puertas/colisiones, limpieza de basura física, mesas
  fijas, limpieza de sonidos y efectos visuales. **Falta decidir:** PILL CABINET MAX (los botiquines de
  pared dan como mucho 2 pastillas), ITEM PICKUP FIX (los puntos de cuerpo a cuerpo/objetos dan una sola
  recogida), INFECTED CLIP / TRIGGER FIX (quita las paredes invisibles que impiden a los infectados
  llegar a algunos lugares).

### Tickrate (en pausa, no por ahora)
Todo lo que averiguamos, para no tener que investigarlo de nuevo:
- **Es de todo el servidor.** Se pone con la opción de arranque `-tickrate 60` / `100` (con el l4dtoolz
  de lakwsh; con el de Accelerator74 hace falta además `tickrate_enabler`). La versión de lakwsh también
  tiene `sv_tickrate N`, que se aplica después del próximo cambio de mapa. No puede ser distinto entre la
  config lite y un modo de confogl sin cambiar de mapa.
- **Rates a configurar** (`server.cfg`, varios necesitan `sm_cvar`): `sv_minrate`/`sv_maxrate`/`net_splitpacket_maxrate`
  = tickrate × 1000; `sv_minupdaterate`/`sv_maxupdaterate`/`sv_mincmdrate`/`sv_maxcmdrate` = tickrate;
  `sv_client_min_interp_ratio 0`/`sv_client_max_interp_ratio 0`; `fps_max 0`; `nb_update_frequency`
  (cada cuánto "piensan" los comunes y las witches: más bajo = más suave pero más CPU). El `server.cfg`
  del repo competitivo trae un bloque listo para 100 tick. El l4dtoolz de lakwsh sube `sv_minrate` y
  `sv_minupdaterate` solo cuando cambia el tickrate.
- **Cosas que se rompen arriba de 30 tick, y sus arreglos:**
  - el alcance del vómito del boomer se acorta en versus → [`lakwsh/l4d2_vomit_fix`](https://github.com/lakwsh/l4d2_vomit_fix)
    (todavía no está en nuestra carpeta);
  - las pistolas dobles disparan mucho más rápido → `l4d2_pistol_delay`;
  - velocidad de las puertas, daño por caída y otros tiempos que dependen del tick → `TickrateFixes`
    (más `tick_door_speed 1.3`).
- **Rarezas:** el `net_graph` del jugador muestra como mucho 100 aunque el servidor vaya a 128 (es solo
  visual); el cmdrate real de un jugador no puede pasar sus FPS; si los FPS del servidor (`sv` en el
  net_graph) caen por debajo del tickrate durante tank + horda, todos reciben menos actualizaciones. La
  guía del repo competitivo sugiere una CPU de ~3 GHz para 100 tick. La CPU y la subida de internet
  crecen más o menos con el tickrate (100 tick ≈ 3× 30 tick).

### l4dtoolz: Accelerator74 vs lakwsh
Los dos son forks del original de ivailosp. El repo competitivo trae el de Accelerator74.

| | Accelerator74 (repo competitivo) | lakwsh (el que recomienda Harry para L4D2) |
|---|---|---|
| Máximo de clientes (jugadores + bots) | Opción de arranque `-maxplayers N`, si no **31**. Fijo mientras corre el servidor. | `sv_setmax N` (18–32, por defecto 18). Usar `+sv_setmax 31` al arrancar; se puede cambiar en marcha (con el servidor vacío). |
| Límite de jugadores humanos | `sv_maxplayers` (-1 = lo del juego, 0–32) | `sv_maxplayers` (-1 = lo del juego, hasta 31) |
| Reserva de lobby | `sv_force_unreserved` | `sv_force_unreserved`, más `sv_cookie` para ver/poner la cookie del lobby (0 quita el lobby) |
| Tickrate | No (necesita `tickrate_enabler`) | Sí: `-tickrate N` / `sv_tickrate N` |
| Arreglo de "No Steam logon" | No | `sv_steam_bypass 1`, pero entonces los SteamID **no se verifican**: los admins por SteamID y nuestro roster no son confiables, los baneos de cuentas familiares dejan de funcionar, SteamWorks se rompe, y la info del buscador de servidores necesita `l4d2_a2s_fix`. Prenderlo solo mientras dure el error. |
| Bloquear cuentas de Family Sharing | No | `sv_anti_sharing 1` |
| Cómo encuentra el código del juego | Símbolos/firmas | Offsets con verificación de punteros: es menos probable que se rompa con las actualizaciones |
| Juegos | L4D1 y L4D2 | L4D2 (Harry manda a los de L4D1 al de Accelerator74) |
| Windows / Linux | Ambos | Ambos |

Ojo: `sv_setmax` ≠ `sv_maxplayers` (todos los clientes con bots vs. solo jugadores reales); más de 31
crashea desde The Last Stand. Las configs competitivas ponen el límite de humanos con `mv_maxplayers`
(de `match_vote`) porque `sv_maxplayers` se reinicia al cambiar de mapa; con lakwsh pondríamos
`sv_maxplayers` + `sv_visiblemaxplayers` en `server.cfg`. Para `sv_allow_lobby_connect_only` las dos
fuentes difieren: el `server.cfg` competitivo usa `0`; el tutorial de Harry sugiere `1` junto con su
`l4d_unreservelobby` para servidores de 5+ lugares. A probar en nuestro servidor.
**Decisión (2026-10-02):** por ahora ningún l4dtoolz. El de lakwsh es el probable, una vez que lo
probemos en nuestro servidor y no cause problemas.
**Actualización (2026-10-04):** a los amigos los seguía echando "No Steam logon" / "STEAM validation
rejected", así que el l4dtoolz 2.5.1 de lakwsh ahora viene con `sv_steam_bypass 1` **siempre prendido**
(lo eligió el dueño, sabiendo que un cliente trucho podría hacerse pasar por un admin root). Lugares y
tickrate siguen apagados. No agregado: `l4d2_a2s_fix` de lakwsh (parcha memoria del motor); agregarlo
solo si el buscador de servidores muestra info rara.

**9 o más jugadores y matchmaking (investigado 2026-10-02, del README de `l4d_unreservelobby` de Harry y
su tutorial de servidores):**
- Un lobby **reserva** el servidor. Mientras está reservado y **no está lleno**, el matchmaking de Steam
  manda jugadores al azar para llenarlo. Un lobby de versus tiene **8**: con 8 adentro, el matchmaking ya
  no manda a nadie, y un servidor reservado también rechaza al noveno por consola o lista de servidores,
  aunque haya lugares libres.
- O sea, el matchmaking no puede mandar a un noveno jugador. Para dejar entrar a más como espectadores:
  l4dtoolz (lakwsh) para más lugares (`sv_setmax`, `sv_maxplayers`, `sv_visiblemaxplayers`) más el
  `l4d_unreservelobby` de Harry, que quita la reserva cuando el servidor se llena, así el noveno en
  adelante entra por la lista de servidores, `connect` o "Unirse a la partida" de un amigo. Cuando se van
  todos, la reserva puede volver.
- Costo a probar: una vez sin reserva, el matchmaking deja de rellenar los lugares vacíos con randoms
  hasta que el servidor se vacía, y los randoms son como llenamos las partidas entre semana.

### Sonidos del karma kill
Solo para karma kills. El karma kill de eyal282 dispara `KarmaKillSystem_OnKarmaEventPost`, así que un
plugin chico nuestro puede tocar un sonido al azar de nuestra propia lista. Los jugadores tienen que
descargar los sonidos propios:
- **FastDL** es la buena forma (guía completa: [docs/FASTDL.es.md](docs/FASTDL.es.md)): un servidor web con los archivos, y `sv_downloadurl "http://.../"` en el
  servidor del juego. Una IP pública en casa sirve: correr un servidor web chico (nginx, Caddy, o hasta
  `python3 -m http.server`), abrir su puerto en el router, usar `http://` (la descarga del juego no es
  confiable con `https://`), y comprimir los archivos como `.bz2` para que bajen más rápido. Si la IP de
  casa cambia, usar un nombre de DNS dinámico. La velocidad de subida de casa limita qué tan rápido
  descargan los jugadores.
- Sin FastDL, los jugadores descargan del servidor del juego (lento). El `l4d_fastdl_delay_downloader`
  de Harry hace que descarguen solo al cambiar de mapa, no al entrar.

### Antitrampas
Usar **el SMAC de srcdslab y el Little Anti-Cheat de srcdslab**. Empezar LAC con `lilac_ban 0` (solo
registra) un par de semanas.

### Una sola puerta de entrada: `!menu` para jugadores, `!admin` para admins (propuesto 2026-10-02)

**Panel de equipos vs. votaciones, la diferencia:** el menú de admin del panel de equipos es
**instantáneo y solo para admins** (un admin decide y pasa). `!votes` es para que **los jugadores
decidan juntos** en la pantalla de votación del juego, sin admin, para cosas que afectan a todos.
Algunas acciones están en los dos (mezclar, invertir, restaurar equipos): los admins las hacen al
instante, los jugadores las votan.

Para que sea simple para todos:
- **Jugadores:** un solo `!menu` (alias `!lef`) con: *Equipos* (el panel `!teams`, `!swapwith`),
  *Votar* (la lista de `!votes`), *Info* (`!bosses`, `!score`), *Ayuda* (todos nuestros comandos,
  una línea cada uno).
- **Admins:** todo en el menú `!admin` de SourceMod (el que ya usan los admins): la categoría
  *Gestión de equipos* que ya existe, más una categoría nueva *Lefordianos* para ejecutar al
  instante cualquier ítem de votación, y forzar/cancelar la votación en curso. Curar/restaurar
  siguen en *Comandos de jugador*.

**Diseño de `lef_votes`** (inspirado en el `l4d_votes_5` archivado de Harry Potter y en su
`l4d2_vote_change` privado, cuyo README/capturas muestran un menú → Sí/No en la pantalla de
votación del juego, y votaciones personalizadas definidas en un archivo de config): cada ítem de
votación se define en un archivo de config con un título (EN/ES), el comando del servidor que se
ejecuta si pasa, quién puede iniciarla y su mensaje. Agregar una votación = agregar una entrada, sin
programar. Solo hace falta código para los ítems que necesitan un menú antes (elegir mapa, elegir
jugador).

**Votaciones sugeridas:**

| Grupo | Votación | Cómo |
|---|---|---|
| Mapas | Cambiar campaña / mapa (oficiales + custom, nombres del mission manager) | menú, después Sí/No |
| Mapas | Próxima campaña en el final (reemplaza la votación de ACS) | automática en el final |
| Mapas | Reiniciar el mapa actual | Sí/No |
| Mapas | Cambiar el modo de juego (versus, coop, realismo...) | menú, después Sí/No (hoy lo hace Vote_Mode) |
| Equipos | Mezclar / mezcla balanceada (con el roster) / invertir / restaurar los equipos de la última ronda | Sí/No |
| Jugadores | Mover un jugador a espectador (AFK) | elegir jugador, después Sí/No |
| Jugadores | Expulsar a un jugador, o **expulsión troll** (kick + no puede volver por 5 minutos, sin ban real) | elegir jugador, después Sí/No |
| Reglas | Modo solo T1 prendido/apagado | Sí/No (`sm_forcet1`) |
| Reglas | Tank horde monitor prendido/apagado | Sí/No |
| Reglas | Probabilidad de tank / witch por mapa: 0%, 50%, 100% | menú, después Sí/No (desde el próximo mapa) |
| Reglas | Alltalk prendido/apagado | Sí/No |
| Solo admins | Forzar / cancelar la votación en curso | `!admin` |

No sugeridas: "dar vida" (cambia el balance del versus; `!heal` cubre el griefing) y votar baneos (la
expulsión troll lo cubre sin baneos permanentes).


**Decidido el 2026-10-02:** la lista de arriba está aprobada, `!menu` es el nombre. Agregados:
- **La votación de expulsión funciona como la del vanilla:** expulsa y además banea un rato (por defecto
  5 minutos, configurable; 0 = solo expulsar), así un troll expulsado no vuelve enseguida. La expulsión
  propia de SourceMod solo expulsa.
- **Pausa solo por votación:** los jugadores ya no pueden usar `!pause` directo; inician una votación
  Sí/No de pausa (los randoms no pueden abusar). Reanudar sigue igual que en `pause.smx` (ambos equipos se
  ponen listos). Los admins mantienen **forzar pausa / forzar reanudar** al instante en la categoría
  *Lefordianos* de `!admin`.
- **Votación para silenciar** (sugerida): callar la voz y el chat de un jugador por el resto del mapa.
- La revisión de cvars de cliente la cubre el nuevo `lef_client_cvars` (la lista de ZoneMod, sin confogl).

**Más adelante:** mostrar quién votó Sí/No en cada votación (el usuario va a buscar plugins que ya
existan), tiempo de espera entre votaciones, mínimo de jugadores, si los espectadores pueden iniciar o
participar en votaciones (el plugin de Harry tiene esto como cvars).

### Votaciones, y reemplazar Automatic Campaign Switcher
El `l4d_votes_5` archivado de Harry (L4D1_2-Plugins) sirve para aprender: un menú `!votes` (cambiar mapa
oficial/custom, reiniciar, expulsar, dar vida, alltalk) en la pantalla de votación del juego. Su sucesor
`l4d2_vote_change` es privado (de pago, sin código). El `match_vote` de Harry en Sourcemod-Plugins es otro
ejemplo. Idea: nuestro propio menú `!votes` que además reemplace a ACS: en el final, elegir la próxima
campaña en un menú (lista del mission manager) y después una votación Sí/No en la pantalla del juego (en
L4D2 no existen las votaciones de opción múltiple). Otras opciones: modo T1, tank horde monitor
prendido/apagado, mezcla balanceada.

### Tank horde monitor (sin decidir)
Ya se puede prender y apagar: nuestra copia parchada en `plugins/l4d2_tank_horde_monitor` agrega
`l4d2_tank_horde_monitor_enable` (0 = vanilla) y un recordatorio de la regla una vez por ronda. Falta
decidir si se activa; su votación va a ir en el menú `!votes`.

### Equipos balanceados (hecho 2026-10-02)
Archivo de roster con nuestros SteamID, un nombre y un nivel manual del 1 al 5 (los randoms reciben un
nivel por defecto). `!balance` / menú de admin "Mezcla balanceada" prueba todas las formas de repartir a
los jugadores conectados (8 jugadores = 70 formas) y elige la más pareja. Hecho dentro de
`lef_teams_panel` como `sm_balanceteams` (menú de admin y `!votes`). El roster va en
`configs/lef_roster.cfg` en el servidor (el paquete solo trae `lef_roster.example.cfg`, así las
actualizaciones nunca lo sobrescriben). Desde 2026-10-04 `lef_ranks` (Elo de equipo según los mapas
ganados) alimenta la mezcla cuando un jugador tiene 5 mapas con ranking, así que los niveles manuales
son opcionales.

### Ideas nuevas (2026-10-02): decididas y hechas el mismo día
Decisiones: nuestro propio "esperar al inicio" liviano (no Ready-Up); para los bots: balance estricto al
unirse, avisos a espectadores y a los que entran, y una reducción de daño suave del 15%; solo baneos (sin
horas: "mucho doxxeo, no estamos tan tryhards"); `+1` en el chat no debe iniciar una votación por sí solo
(asusta a los randoms): da un consejo privado, y `!wait` abre un menú. Hecho: `lef_round_start`,
`lef_game_hints`, `lef_bot_protect`, `lef_steam_bans`, lista de votantes y votación de final de ACS en
`lef_votes`, avisos de balance en `lef_teams_panel`.
Pendiente: plugins de mejores bots (el usuario los busca), la ruta del centro comercial de Dead Center
(hace falta un `stripper_dump` del servidor), y el segundo hilo de VAC que mandó el usuario (p=1335581; el
foro bloquea la lectura automática, hace falta su nombre).

**Repos de AoC-Gamers (revisados 2026-10-02)**, clonados al lado de este repo y fijados en `tools/refs.txt`:
- `CallVote-Manager`: controla las votaciones propias del juego (límites de expulsión por jugador, baneos
  de votación, progreso "X votó Sí"). Necesita una base de datos más `language_manager`/`campaign_manager`;
  más pesado de lo que necesitamos ahora. Nuestra lista de votantes cubre "quién votó"; vale la pena después
  si el abuso de votekick se vuelve un problema.
- `L4D2-Family-Share`: detecta copias prestadas (Steam Family Sharing), la forma usual en que vuelven los
  baneados. Necesita el fork de SteamWorks de AoC y su servicio web SteamIDTools. Buen siguiente paso para
  los baneos.
- `L4D2-Player-Skills` / `L4D2-Player-Stats`: skeets, levels, crowns, MVP y estadísticas de ronda con una
  API. Podrían dar los niveles de la mezcla balanceada a partir de estadísticas reales en vez de manuales.
- `L4D2-CommSuite`: relay de chat/voz para espectadores y logs de chat.
- `T1-ZM` y `SuperVanilla`: variantes casuales de ZoneMod con el puntaje oficial; buenas referencias para el
  modo Vanilla+.
- `L4D2-Competitive-Rework-Fix`: correcciones mantenidas de plugins competitivos (readyup, tank_control_eq,
  spechud, boss_percent...). Comparar con nuestro `l4d_tank_control_eq` parchado.
- `AFK-On-Readyup`, `Lilac-SourceTV` (graba una demo cuando LAC detecta un tramposo: encaja con la idea de
  demos), `L4D2-Mission-Manager` (su fork del mission manager).

### Ideas nuevas (2026-10-02): lo que queda de la primera propuesta
Las once ideas como se propusieron primero están en el historial de git de este archivo (antes del
2026-12-05). La mayoría se hizo el mismo día (sección anterior): votación de campaña al final (ahora
`lef_campaigns`), quién votó, balance estricto y avisos para los bots, el panel de inicio y `!wait`,
consejos para el tank, revisión de baneos de Steam con REST in Pawn. Descartadas: las horas de Steam al
entrar (privacidad) y la ruta del centro comercial de Dead Center. Siguen abiertas:

1. **Votar el tamaño de equipo** (2v2 / 3v3 / 4v4, `survivor_limit` + `z_max_player_zombies`, desde el
   mapa siguiente), para que una noche con poca gente no signifique bots de un solo lado. Ver también
   los modos chicos en "Ideas de gameplay".
2. **Mejores bots sobrevivientes**: el dueño busca plugins.
3. **Guardar un infectado mucho tiempo**: aviso al jugador (y opcionalmente al equipo) después de N
   segundos vivo o en modo fantasma sin atacar. Solo avisos.
4. **Rusheros y jugadores que se quedan atrás**: avisos según la distancia (flow) al equipo, con
   excepciones (último vivo, compañeros derribados o agarrados, eventos crescendo/gauntlet, finales). El
   `no-rushing` de Harry teletransporta y mata, demasiado duro para nosotros; solo tomar su lógica de
   distancia.
5. **Más usos para REST in Pawn** (ya viene para `lef_steam_bans`): mensajes a Discord (resumen de
   partida, llamar a un admin) y revisar actualizaciones.

### Windows y Linux
Todo tiene que funcionar en los dos:
- Nuestros plugins: el mismo `.smx` corre en ambos. Bien.
- Plugins con gamedata (firmas/offsets): revisar que cada archivo tenga entradas de Windows **y** Linux.
- Las extensiones y plugins de Metamod necesitan `.so` y `.dll`: el repo competitivo trae ambos para sus
  extensiones; el l4dtoolz de lakwsh y Stripper:Source tienen las dos versiones.
- Nuestras herramientas son Python (`tools/*.py`), así que corren igual en los dos; la revisión de
  GitHub las corre en Linux y Windows en cada push.

## Deshacer el griefing: restaurar por admin (hecho como `lef_admin_restore`, 2026-10-01)

Mejora el `admin_hp` de Harry Potter (`!hp` cura a *todos* los supervivientes al máximo, solo root,
sin menú).

- **Curar**: `!heal <jugador|@survivors>`, con una opción en el menú de admin. Reemplaza `!hp`.
- **Registro de daño de equipo**: para cada superviviente, el plugin anota en silencio lo que le
  hicieron sus *compañeros*: vida perdida, derribos causados (que lo acercan al blanco y negro), una
  muerte por un compañero, y una foto de sus objetos tomada justo antes del primer golpe de un compañero.
- **Deshacer**: `!restore <jugador>` (o el menú, que lista quién tiene algo para deshacer, por ejemplo
  "Nick: 45 de vida, 1 derribo, perdió pastillas + molotov, por Troll") devuelve exactamente eso: la
  vida que le quitaron los compañeros, el conteo de derribos, levantarlo si lo derribó un compañero,
  revivirlo junto al equipo si lo mató un compañero, y los objetos que tenía antes.
- **Los admins reciben un aviso** cuando alguien recibe mucho daño de equipo: "Troll le hizo 60 de
  daño de equipo a Nick. !restore Nick para deshacer."
- **Quizás más adelante**: una votación Sí/No (builtinvotes) para que los jugadores puedan restaurar a
  una víctima cuando no hay admins conectados.

**Ya está en la lista**: el `despawn_health` de ZoneMod les devuelve a los SI parte de la vida que les
falta cuando vuelven a ser fantasmas (`si_restore_ratio`, por defecto 0.5 = la mitad, 1.0 = toda).
Está en la sección 7 de la lista de plugins. No hay nada que hacer; solo marcarlo.

## Puntaje de remontada (discusión, 2026-10-01)

**El problema:** el versus vanilla puntúa casi todo por distancia (más 25 puntos de desempate para el
equipo que hizo más daño). Un equipo que muere temprano en un mapa no gana casi nada, así que un mal
mapa puede significar una diferencia de 400+ puntos. Eso desanima al equipo que pierde y a quien se
une a él.

**Cómo podría funcionar técnicamente:** los plugins de puntaje competitivos no reemplazan el marcador;
ajustan la configuración de puntaje del propio juego justo antes de que se cuenten los puntos de la
ronda (`L4D2_OnEndVersusModeRound`). `l4d2_penalty_bonus` usa un truco ingenioso: pone una penalidad
*negativa* por usar el desfibrilador, que se convierte en un bono que aparece en el marcador normal y
**cuenta aunque el equipo muera**. El `holdout_bonus` de ZoneMod está hecho sobre él. Nuestro plugin
también lo usaría.

**Opciones**, de "mantiene el puntaje vanilla" a "lo cambia más":

| | Idea | ¿Cambia los puntos? | ¿Ayuda específicamente al que pierde? |
|---|---|---|---|
| A | **Mostrarlo mejor**: después de cada mapa, la diferencia de puntaje y "necesitas X% del próximo mapa para remontar" (el `l4d2_score_difference` de MoYu ya lo hace), más un conteo de **mapas ganados** ("Mapas: 3–2"), así una paliza es un mapa perdido, no el juego entero. | No | Solo el ánimo |
| B | **Puntos por esfuerzo**: un equipo que muere igual gana puntos por lo que hizo: SI matados, daño/muerte del tank, witch matada/crown. Mismas reglas para ambos equipos. | Sí, un poco | Achica las palizas de quien muera |
| C | **Bono de remontada**: el equipo que va perdiendo recibe un bono pequeño en los mapas siguientes (por ejemplo un % de la diferencia, con límite). Ajustable, podría venir desactivado. | Sí | Sí, directamente |
| D | **Limitar cuánto cambia un mapa**: un mapa no puede agrandar la diferencia en más de N puntos. | Sí | Sí, limita las palizas |
| E | **Puntaje por vida de ZoneMod** (`l4d2_hybrid_scoremod_zone`): puntos por mantenerse sanos. | Mucho | No; es otro juego |

## De las fuentes nuevas (2026-10-01)

- **Información en pantalla (`lef_hud`)**: el `l4d2_scripted_hud` de Mart muestra que los espacios de
  texto del HUD propio de L4D2 (los que usan las mutaciones) se pueden escribir directamente desde
  SourceMod, sin VScript. Podríamos dejar una línea pequeña en pantalla, por ejemplo "Tank 63% · Witch
  no hay · Diferencia 300", alimentada por `lef_boss_spawns` y `lef_score_info`, en vez de solo
  anunciarlo en el chat. Solo hay 4 espacios y las mutaciones los usan, así que debería apartarse en
  esos modos.
- **Vote_Mode en la pantalla de votación del juego**: el `Vote_Mode` de Silvers cambia el modo de
  juego por votación pero usa una votación por menú. Una versión (o envoltorio) con builtinvotes
  encajaría con la idea de la pantalla de votación de arriba. La pantalla de votación es solo Sí/No,
  así que sería "¿Cambiar a Realismo?" después de elegir en un menú.
- **Menú de ayuda `!lef`**: un menú que liste nuestros comandos (`!teams`, `!swapwith`, `!bosses`,
  `!score`, `!comeback`...) en vez del `!menu` genérico de pan0s.
- **Estadísticas para equipos balanceados**: el SRS de pan0s muestra qué estadísticas vale la pena
  guardar; nuestra versión usaría consultas a la base de datos que no traban el servidor y ninguna
  extensión extra.

## Ideas de gameplay (2026-11-11)

Modos de juego nuevos y partidas más grandes. Nada está decidido; cada una sería **su propio modo** (se
elige con el voto de modo, ajustes en su propio archivo de `gamemode_cvars`, plugins extra prendidos solo
ahí con `lef_mode_plugins`), así el versus normal queda como está.

1. **Coop grande: 5-8 supervivientes, con dificultad que sube con el grupo.** Casi todo ya existe en el
   repo de Harry Potter (L4D1_2-Plugins), hecho para usarse junto:
   - el **l4dtoolz** de lakwsh (ya lo usamos) para más lugares: `sv_setmax`, `sv_maxplayers`;
   - **`l4dmultislots`**: cuando entra un 5.º jugador o más, le da un bot superviviente nuevo para tomar
     (o `!join`);
   - **`l4dinfectedbots`**: su config tiene una sección por cantidad de **supervivientes vivos** (de 1 a 31)
     con cuántos infectados especiales salen, cada cuánto, su vida, y cuántos tanks y witches y su vida.
     Esa es la parte de "más difícil cuantos más somos", ya hecha; solo elegimos los números;
   - **`l4d2_rescue_vehicle_multi`**: arregla que los supervivientes 5+ se queden atrás (o no cuenten) en el
     rescate;
   - lo que falta nuestro: más comunes por superviviente (`z_common_limit`, `z_mob_spawn_*`; los números de
     SuperVanilla sirven de guía) y quizá más botiquines. Un plugin `lef_` chico o solo el cfg del modo.

   Por revisar: los lobbies de coop reservan 4 lugares (`sv_force_unreserved` / `l4d_unreservelobby` de
   Harry), qué finales o eventos asumen 4 supervivientes, y cómo aguanta el servidor 8 supervivientes y
   muchos infectados (CPU, edicts).
2. **Versus chico para días de semana (1v1, 2v2, 3v3).** Los `zm1v1`..`zm3v3` de ZoneMod muestran qué
   cambiar: tamaño de equipo (`survivor_limit`, `z_max_player_zombies`), qué infectados se permiten (1v1:
   solo hunter y jockey), menos comunes. SuperVanilla de AoC hace lo mismo con el puntaje oficial y da
   comunes según el tamaño (1v1: 7, 2v2: 14, 3v3: 21, 4v4: 34). Se junta con la idea vieja del "voto de
   tamaño de equipo"; no hace falta confogl.
3. **Modos de fiesta** para reírse, todos votables:
   - **Solo hunters** (`zonehunters` de ZoneMod): todos los infectados son hunters;
   - **Práctica** (Practiceogl de AoC): supervivientes con 10.000 de vida, munición infinita, infectados que
     reaparecen al instante, elegir el infectado con clic derecho, `!give`. Para practicar skeets, levels y
     charges con amigos;
   - **Mutaciones oficiales** que ya funcionan con versus (Realismo Versus, Healthpackalypse, Bleed Out...):
     solo necesitan una línea en el voto de modo y un archivo de `gamemode_cvars`. Quizá una **"mutación de
     la semana"** elegida por fecha.
4. **Versus más grande (5v5).** `l4dinfectedbots` permite hasta 10v10 y `l4d2_rescue_vehicle_multi` arregla
   el puntaje de los supervivientes 5+. Más difícil de balancear que el coop (finales, vida del tank,
   puntaje), así que después de 1-3.
5. **Ayuda para equipos desparejos** (opcional, apagado por defecto): cuando a los supervivientes les faltan
   humanos (p. ej. 3 + un bot), los infectados reaparecen un poco más lento. Cambia el balance, así que solo
   como interruptor.

No para nosotros (solo referencia): Deadman, Apex, Equilibrium, NextMod, ProMod Elite y NeoMod son configs
competitivas más pesadas.

### Ideas para el servidor (2026-11-11)

- **Rotar `console.log` solo** y **reiniciar el servidor solo si se cae**: hecho el 2026-12-05
  (`start-server.bat` + `rotate-log.ps1` en el repo del servidor). Todavía sin cubrir: un servidor que
  se congela sin cerrarse (un vigilante tendría que preguntarle algo cada minuto y matarlo cuando deje
  de responder).
- **Un nombre fijo en vez de la IP** (DNS dinámico gratis, p. ej. DuckDNS): si la IP pública cambia, el MOTD
  y el `connect` de los amigos siguen funcionando. **Armado 2026-12-13, sin usar**: `dns-update.ps1` está en
  l4d2-server, pero el dueño dejó para después crear la cuenta de DuckDNS (2026-12-13).
- **Top 10 de `!rank` en el MOTD**: `lef_ranks` escribe una página HTML en `web/public/` al terminar cada
  mapa. **Hecho 2026-12-13** (`lef_ranks` 1.1.0, `lef_ranks_web_file`).
- **FastDL desde el servidor web del MOTD**: los sonidos de karma (y cualquier archivo propio) se bajan del
  puerto 27080; ya no hace falta hosting.

- **Novedades de actualización en nuestro Discord** (idea del dueño, 2026-12-05, para más adelante): cuando
  el servidor recibe una versión nueva, publicar qué cambió en un canal de Discord, en palabras simples
  (la entrada del registro de cambios de esa fecha). El lugar más fácil desde donde mandarlo: el
  workflow de releases en GitHub, o `update_server.py` después de una actualización que salió bien;
  necesita la dirección de un webhook de Discord guardada como secreto, nunca en el repo. Más adelante
  puede crecer hacia las otras ideas de Discord (un mensaje "hay partida, 3/8 jugando", el resumen de
  la partida). El dueño la volvió a pedir el 2026-12-13, con una segunda parte: un **pequeño sistema de
  tickets** en Discord para que los jugadores reporten errores y propongan ideas. **Hecho 2026-12-13**
  (ver Hecho): novedades por un webhook desde `update_server.py`, tickets como canal foro de Discord,
  sin bot.
- **Otras ideas del mismo día, sin empezar:** una revisión semanal en GitHub que prueba compilar contra
  lo último de los repos de referencia y dice qué cambió; un comando `!bug <texto>` que guarda la nota
  de un jugador con el mapa, la hora y el puntaje junto al log de errores (**hecho 2026-12-13** como
  `lef_reports`, al foro de Discord); un vigilante para un servidor que se congela sin cerrarse.
- **Ideas del dueño, 2026-12-13:**
  - **Bots supervivientes más listos**: p. ej. un bot no va a levantar a alguien si hay un tank cerca.
    **Hecho 2026-12-13** con el `l4d2_sb_norevive` de BatoSaiX (tank o especial cerca; ver abajo). Lo más
    amplio de "plugins de IA para bots" sigue esperando que el dueño elija.
  - **Descargar las demos grabadas desde una página**: **hecho 2026-12-13**. El servidor ya grababa cada
    mapa (ver "Grabación de demos" en "Más adelante"); `web/serve.ps1` en l4d2-server ahora las muestra en `/demos`.
  - **Más fluido para los amigos con laptops viejas (de los 2010)**: **hecho 2026-12-13**. Del lado del
    servidor ya estaba bien (30 tick, rates por defecto). Lo que hicimos: una guía en `/rendimiento` en la
    página del servidor (primero net_graph, opciones de video, consejos de laptop) con un `autoexec.cfg`
    para bajar, y se fueron las luces dinámicas extra de los plugins (`l4d_fire_glow`,
    `l4d_explosive_flash`, `Enhanced_Throwables`). Falta: preguntar quién tiene lag y qué dice net_graph. Si
    es pérdida para todos a la vez, mirar la subida del dueño (8 jugadores a 30 tick son unos 2 Mbit/s).
  - **Plugins que mandó el dueño (revisados el 2026-12-13)**, con lo que encontramos:
    - Agregados: `l4d2_sb_norevive` (BatoSaiX), `l4d2_who_vomit_me` (JustMadMan), los de Mart
      `l4d_c1m3_alarm_announce`, `l4d2_adrenaline_countdown`, `l4d_nomercy_sewers_whdoor`, y una copia
      parchada de `discord_server_status` (Haze_of_dream). El plugin de bots por defecto frena a un bot por
      un solo común a 350 unidades, y en versus eso haría que casi nunca revivan; usamos solo tank 1000 y
      especial 600. Los fantasmas no cuentan (lo revisa).
    - `crash_slots` (steeg): funciona en Windows (sin gamedata) y guarda el lugar del que crashea 7 minutos,
      también tras "No Steam logon". Pero calcula los lugares libres como `sv_maxplayers` menos los
      guardados, y nuestro servidor pone el límite con `-maxplayers 8`, dejando `sv_maxplayers` en -1:
      mientras haya un lugar guardado, echaría a **todos** los que entren. Primero hace falta
      `sv_maxplayers 8`. Sus mensajes son solo en inglés y muestran el SteamID a todos. Solo sirve con el
      servidor lleno (8/8) y un extraño entrando en esos minutos. **No se agregó**; después el dueño
      pidió la versión nuestra: `lef_crash_slots` (cuenta los lugares con `lef_crashslots_slots` o el límite
      del juego, mensajes en español, sin SteamID, solo habituales).
    - El `server_optimizer` de CyberZoio: borra entidades del mapa antes de que aparezcan: toda puerta que no
      sea de refugio, cerrada con llave, de rescate o de un evento, los vidrios rompibles, los objetos sueltos con física y
      los cuerpos decorativos. Puertas y ventanas son juego vanilla (cerrarle la puerta a un hunter). Su lista
      de objetos protegidos busca pedazos de nombres de modelos y no cubre lo que ZoneMod agrega a propósito
      (barriles en Hard Rain 1 y 4 y The Passing 2, tambores en Swamp Fever 3 y The Parish 3, ...), que
      borraría si corre después de Stripper (también con puertas y vidrios apagados). La ganancia es chica: los mapas oficiales están lejos del límite
      de entidades, y unas decenas de objetos cuestan pocos FPS al lado de las luces, la horda y los shaders.
      **No se agregó.**
    - Agregados más tarde esa misma noche (elegidos por el dueño): `l4d_survivordamagerestore` (Mart; es el
      "daño a supervivientes" de un infectado en el resumen de la ronda, `m_missionSurvivorDamage`, el mismo
      número al que `l4d2_karma_kill` le suma su premio; se conserva al reconectar dentro de la ronda),
      `L4D2_WorldWideRankTracker` (pone el `m_iServerRank` / `m_iServerPlayerCount` del propio juego: el
      ranking de Valve ya no existe, así que el puesto es 25000 menos jugadores/6. Cuenta a cada jugador una
      vez por arranque del servidor, así que los mismos amigos vuelven a contar tras cada reinicio),
      `l4d_lift_music` (la 1.6.1 de CyberZoio del de Silvers; su lista de canciones viene vacía, usamos las
      seis canciones de la rocola del juego en `sound/music/flu/jukebox/`, que todos tienen), y todas las
      armas cuerpo a cuerpo con el escudo en todos los mapas. Para eso, el `l4d2_unlock_melees_riotshield` de
      CyberZoio necesita el `l4d_info_editor` de Silvers (no está en nuestros repos de referencia); el
      `l4d2_melee_spawn_control` del repo competitivo hace el mismo cambio en la lista de la campaña y tiene
      firmas de Windows, así que usamos ese.
    - No agregados: `l4d2_antibhop` (el `l4d2_nobhaps` de ZoneMod ya frena el bunnyhop), `survivorid` (una librería), el anti-rush de
      CyberZoio (castiga al que se adelanta: cambio de reglas), tienda / regalos (no vanilla), y copias del
      temporizador de rescate y lockdown de Harry. Navidad: `l4d2_santa_hats` agregado (nuestra copia en
      español; el servidor manda el modelo solo), `l4d2_xmas` queda como idea más abajo.
    - `l4d_kick_si_bot_on_death` de Mart (t=344407, mandado después): expulsa a los infectados especiales de la
      IA apenas mueren, y mata al instante a un tank de la IA incapacitado. El juego ya lo hace solo unos 7
      segundos después (nuestros logs: 702 veces "Kicked by Console : death anim finished"), así que solo haría
      volver antes a los especiales de la IA cuando al equipo infectado le faltan jugadores, y cortaría la
      animación de muerte del tank de la IA: un cambio chico de balance y de aspecto sin nada roto que
      arreglar. **No se agregó.**
    - El `l4d_info_editor` de Silvers ahora es un repo de referencia (`Mission_and_Weapons-Info_Editor`, link
      del dueño). Todavía no se usa; es la herramienta general si alguna vez hay que cambiar datos de la
      campaña o de las armas.
- [ ] **Nieve y saludos de Navidad** (`l4d2_xmas` de CyberZoio, idea para el próximo diciembre): nieve en todas
  las zonas abiertas, saludos cada 5 minutos, deseos con `!xmas`, una canción navideña para todos puesta por un
  admin. La nieve son hasta 25 entidades de precipitación a densidad máxima, lo que cuesta FPS en las laptops
  viejas que acabamos de ajustar: si se agrega, bajar `xmas_snow_density` o apagar la nieve.

- **Cambios de rutas y refugios en los mapas**: lo que usamos, lo que NeoMod/AceMod tienen y ZoneMod no, y nuestras
  propias ideas, para decidir en [docs/MAPS.es.md](docs/MAPS.es.md) (análisis 2026-12-13).

### Left 4 Dead 2: Outbreak (para seguir de cerca, 2026-11-11)

Una versión comunitaria, gratis y con licencia de Valve, del motor de L4D2 (anunciada el 2026-10-11, salida
pensada para 2027, pide tener L4D2): **64 bits**, hecha sobre la rama de CS:GO de Source 1, DirectX 11,
8.000 edicts, mapas más grandes, mismo gameplay y addons del Workshop
([wiki](https://left4dead.fandom.com/wiki/Left_4_Dead_2:_Outbreak), [outbreak.team](https://outbreak.team/)).
Qué significa para nosotros:
- Los **plugins `.smx`** en sí deberían servir si SourceMod corre ahí (el equipo está sumando autores de
  plugins y servidores a la prueba cerrada para que SourceMod funcione desde el primer día).
- Todo lo atado a los binarios del juego necesita versiones nuevas: MetaMod, SourceMod, Stripper, l4dtoolz,
  builtinvotes, Actions y REST in Pawn de **64 bits**; **gamedata nuevo** para Left4DHooks y cada plugin de
  arreglos. Dependemos de sus autores para eso.
- Plan: seguir con el servidor de L4D2 normal; cuando salga Outbreak, correr un servidor de prueba al lado y
  cambiar solo cuando Left4DHooks y las extensiones que usamos estén listas.

### Lluvia de ideas con el dueño (2026-12-14)

- **Hecho el mismo día:** `!marcar` (`l4d2_item_hint`), `lef_net_warn`, `lef_weapon_spawns` (mismas armas en las
  dos mitades + probabilidades más parejas), `l4d2_pickup` (no cambia el arma), `l4d_versus_waitforfinalefix`.
- **Le gustaron, para después:** un resumen de cada mapa en Discord (puntaje, MVP, daño al tank, datos
  chistosos: las piezas existen, y ya podemos publicar en Discord); "jugadas de la noche" en la página de
  demos (anotar el minuto de un skeet, un tank muerto rápido o un quad cap, y listarlo junto a la demo).
- **Ofrecido, no elegido (por ahora):** `!faltan` (pedir jugadores en Discord), un aviso en Discord cuando
  arranca la noche, una página por jugador, logros del grupo, sugerir equipos parejos tras un mapa muy
  desparejo, consejos para nuevos, un reporte nocturno para el admin, un vigilante para un servidor colgado;
  los plugins `l4d_forcefinalestart_fix` (el final de Dead Center 4 / The Passing 3 que nunca arranca si un
  superviviente quedó fuera del ascensor: recomendado), `l4d_finale_stage_fix`, `l4d2_reload_fix`,
  `temphealthfix`, `l4d_witch_bash_wandering`, `l4d_witch_behind_fix`, `physics_object_pushfix`, `fix_engine`,
  `finalefix`, `l4dffannounce`, `l4d_witch_damage_announce`, AFK a espectador, `l4d_kickloadstuckers`,
  `l4d_drop`, `noteam_nudging`, `l4d2_team_kill_reactions`, `savechat`, `l4d2_cs_kill_hud`.
- **Revisado y corregido:** `hunter_growl_sound_fix` es sobre el micrófono que hace gruñir a los infectados; el
  `l4d2_voice_mechanics_fix` de ZoneMod (ya lo tenemos) lo cubre. `l4d_rock_lagcomp` es compensación de lag
  para *dispararle* a las rocas del tank, con sus propios valores de daño (solo NeoMod): cambio de balance, no
  se agregó.
- **Arreglos chicos de Stripper de NeoMod / AceMod** (contados el 2026-12-14 contra ZoneMod, mapas oficiales):
  NeoMod tiene ~300 entradas que ZoneMod no tiene en 37 mapas, AceMod ~160 en 27. Por tipo: objetos para
  cubrirse (NeoMod 122), cambios de autos y contenedores que el tank golpea (24: menos o movidos), arreglos de
  "molestias" (22: paredes invisibles donde los supervivientes se traban, tablas rompibles, una puerta que abre
  al revés), cambios de rutas y saferooms (ya en `docs/MAPS.md`), escaleras para infectados (15), lugares de
  trampa bloqueados (10: pararse en carpas, setos, un bus). Vale la pena tomar: las paredes invisibles contra
  trabarse, las escaleras de infectados y los bloqueos de trampas; no los objetos ni los autos (cambian la
  sensación y el balance de los mapas).

### De la lista de plugins de AlliedModders (2026-12-14)

El dueño guardó la lista de plugins de L4D de sourcemod.net (~1700 plugins, ~1000 actualizados desde 2021). Solo
se leyeron los nombres y la descripción de una línea, no el código: antes de agregar alguno, el dueño manda el
`.sp` y revisamos que funcione en Windows, que no choque con ZoneMod y las frases en español. `p=` es el hilo
(`forums.alliedmods.net/showthread.php?p=`). Ese día también se vieron los anuncios por WhatsApp: no hay webhook
para grupos (solo la API de pago de Meta, o bots no oficiales que arriesgan un bloqueo del número). Serviría un
enlace `wa.me` de un clic desde `discord_news.py`; **no por ahora**.

- [ ] **Fireworks Party** (Silvers, p=1441088): las cajas de fuegos artificiales explotan con fuegos de
  verdad. Solo es visual; puede costar algo de FPS en las laptops viejas.
- [x] **Bots supervivientes más listos** (el pendiente del dueño). En versus, los bots llenan los lugares cuando
  somos menos de 8.
  **Hecho 2026-12-15** con los `.sp` que bajó el dueño (ninguno probado en partida todavía; detalles en el CHANGELOG):
  - **Survivor Bot Melee Fix** de MoRanYue (p=2845505) como nuestro `l4d2_bot_melee_fix` parchado: tal como vino
    casi no funcionaba (comparaba distancias al cuadrado con números normales: objetivos solo a ~63 unidades).
    También arreglado: objetivos muertos y ocultos, cuerpo a cuerpo contra tank o boomer, una orden de movimiento
    de VScript en cada tick.
  - De BatoSaiX, **no sacar el botiquín con infectados cerca** (p=2846697) como nuestro
    `l4d2_bot_medkit_threat_blocker` parchado (los fantasmas no cuentan) y **no cambiar a la pistola** (p=2844342,
    1.8.2). La variante de little_froy de este último (p=2845914) no se usó: fuerza el arma de vuelta cada 0,1 s, y
    eso desharía el arreglo del cuerpo a cuerpo.
  - **Bot Healing Values** de Silvers (p=2785360): su gamedata de Windows se comprobó contra el `server.dll` del servidor.
  - **Special Infected Bot On Ladder Glitch Fix** de Zheldorg (p=2780716).
  - **Survivor Bots Avoidance** de BatoSaiX (p=2845028, ahora `l4d2_sb_hazard_avoidance` 2.13.1). También cubre el
    fuego y el ácido, así que el **Push Away From Danger** de Silvers **no** se usa (dueño, 2026-12-15: dos plugins
    moviendo al mismo bot se pelearían). Fijarse que los bots no abandonen a un compañero atrapado; si se porta
    mal, cambiarlo por el de Silvers.
  - **bot takeover** de little_froy (p=2819160, 4.7): ahora la tecla es Usar (E), no Shift, y el dueño eligió dos
    pasos (E y luego la barra del juego; `bot_takeover_skip 0`). Si la barra no responde en versus,
    `bot_takeover_skip 1`. Frases en español nuestras. Cambio de balance elegido a propósito (3v3 con un bot).
  - **M60 y lanzagranadas**: nuestro `lef_bot_t3` (por defecto solo la M60, dueño 2026-12-15: nada de bots
    disparando granadas al lado del equipo; `lef_bot_t3_weapons 3` suma el lanzagranadas) pone su nivel de arma en 2 (el truco del Info Editor que sugirió
    una respuesta del foro), nada más. No el Bots Pickup T3s de DeathChaos25 (p=2292165): la copia de 2026 de
    BloodyBlade solo actualizó la sintaxis y dejó los errores. Tampoco la config completa del Info Editor del foro:
    también le daba 5 tiros al lanzagranadas y cambiaba el daño para los humanos.
  - También visto: **No Camera Shake When Bots Shoot You** de MoRanYue (p=2846057). Más viejos, cubiertos por los
    de arriba: Dynamic Tank / Witch Avoidance de Omixsat (2022), `sb_fix` de DingbatFlat (2021).
  - *Bots mejores que un humano* (un cambio de balance contra el equipo infectado; no se toman): de BatoSaiX,
    Instant Reaction Time, empujón automático (también el de little_froy), No Recoil, Triple Reserve Ammo;
    Indomitable Bot de NoroHime; la reducción de daño de little_froy.
- [ ] **Dar y quitar objetos a los bots, pasar granadas a los compañeros** (idea): **Gear Transfer** de Silvers
  (p=1294082, actualizado 2026-06) hace las dos cosas: los supervivientes se pasan molotovs, pipe bombs, bilis,
  botiquines, desfibriladores y paquetes de munición, y los bots los dan y los toman solos. Su `.sp` está en la
  página de Silvers, no en nuestros repos de referencia. Las pastillas y la adrenalina ya se pueden pasar en el juego.
- [ ] **Tank IA** (qué hacen los tres plugins). En versus un tank IA solo aparece cuando nadie del equipo
  infectado lo toma (faltan infectados, o un tank humano perdió el control), así que nos importa poco; más para
  coop o modos de fiesta:
  - **Smart AI Tank** de BRU7US (p=2711270, 2021): ignora al que está en una ametralladora fija, va por el
    superviviente más cercano, no deja que le peguen por la espalda con melee; por cvar puede ir por los caídos o
    los vomitados (a los caídos solo en Avanzado y Experto).
  - **Tactical Tanks** de Omixsat (p=2789848, 2022): el tank IA usa ataques con salto, haymakers (el golpe grande
    por arriba) y haymakers con salto, con porcentajes que uno elige.
  - **Vigilant Tank Behavior** de cravenge (p=2760493, 2021): el tank IA ataca enseguida en vez de quedarse quieto
    hasta ver a alguien (como en los finales). Tank Auto Chase de TightyWhitey (2026) hace lo mismo.
  - Relacionado: **Stucked Tank Teleport** de blueblur (p=2828726): un tank IA trabado se mueve cerca de los
    supervivientes en vez de morir. Ya tenemos `smart_ai_rock` (las rocas del tank IA).
- [ ] **Modos de juego** encontrados en la lista (cada uno sería su propio modo, ver "Ideas de gameplay"):
  - **Keep Playing** (Zazalng, p=2836097, v0.2): todos empiezan como supervivientes; el que muere pasa a los
    infectados y caza al resto. Un modo de fiesta para amigos; versión temprana.
  - **Murder** (p=2844335) y **Trouble in Terrorist Town** (p=2844983) (HaTs41, 2026-06): juegos de asesino
    oculto y traidor oculto, como en Garry's Mod. Lejos de L4D, solo para reírse.
  - **PvP Modes** (Mezo123451A, p=2830005, 2026-08): todos contra todos y por equipos entre supervivientes.
    Al dueño le parece interesante (2026-12-14).
  - **Zombie Master** (gvazdas, p=2841702, vista previa): un jugador reemplaza al Director de la IA (coop y
    supervivencia).
  - **Survival Tank** (marcel1231, p=2812333): supervivencia solo con tanks.
  - Scavenge: ScavengeRemixDS (scavenge en mapas de coop/versus), Scavenge Hardcore (alfa), Saferoom Lock:
    Scavenge de Earendil (llenar bidones para abrir el saferoom).
  - Ayudas para "Coop grande" / "Versus más grande": AutoTakeOver 5+ y Character_manager de Lux, HUD Display
    Manager de gabuch2 (5+ supervivientes), Wrong Voice Owner Fix de bullet28 (personajes repetidos), Extra
    First Aid Kits 5+ de lippnc.
  - **Plugins que cambian el versus mismo** (cambios de balance; el dueño los quiere como ideas, 2026-12-14),
    mejor cada uno como su propio modo o un interruptor:
    - **Finale Escape Bonus** de PatPeter (p=2847152, 2026-11): puntos extra para los supervivientes que escapan
      en un final de versus, y dice si el equipo que va perdiendo todavía puede alcanzar.
    - **El set de "director nuevo"** de TightyWhitey (2026-06): el Director de la IA del juego decide cuándo
      vienen las hordas, cuándo aparecen el tank y la witch, qué objetos salen y qué tan intenso se pone. Estos
      plugins reemplazan esas decisiones por las suyas: **Horde Director** (hordas por tiempo y por avance,
      p=2841440), **Boss Director** (p=2841442), **Item Director** (p=2844183), **Director Intensity 2.0**
      (p=2844182), **Zero Interval** (sin hordas ni especiales mientras los supervivientes no avanzan,
      p=2841443). Un ritmo distinto al vanilla; hechos primero para coop.
    - **Zombie Character Select** (p=1118704): los infectados eligen su clase siendo fantasma (también en la idea
      de Práctica).
    - **Only Finale Frustration** de eyal282 (p=2777233): el tank solo pierde el control por frustración en los finales.
  - No sirven: Versus Tank Rush y Mass Zombie son solo de L4D1; Chaos Mod (2020) y Evil Random Events
    (discontinuado) están abandonados; RPG, tiendas y perks no son vanilla.
- [ ] **Especiales y tanks mutantes, para una noche loca** (un modo de fiesta, cada uno su propio modo; nada
  elegido todavía):
  - **Mutant Tanks** de Psyk0tik (p=2555153, GitHub `Psykotikism/Mutant_Tanks`, actualizado 2026-12): cada tank
    recibe un tipo con poderes de una lista de más de 30 (fuego, hielo, teletransporte, clones, lanzar
    comunes...), elegidos por config. Funciona en todos los modos y se puede limitar a versus
    (`mt_gamemodetypes 2`), así que un modo "tanks mutantes" es casi solo config. El más completo y mantenido.
  - **Mutant Zombies** de Silvers (p=1623308, 2026-09): comunes poco comunes nuevos (bomba, fuego, fantasma,
    mente, humo, ácido, tesla).
  - **special infected enhances** de little_froy (p=2837919, 2025): 7 cambios chicos, uno por especial; p. ej.
    la explosión del boomer lanza a la gente, el charger explota cuando empieza a golpear, el ataque del hunter
    te hace sangrar.
  - **Charger Actions** de Silvers (p=2605254: saltar mientras carga, tirar a los supervivientes a un lado en
    vez de agarrarlos, ...) y **Charger Steering** (p=1656847: girar mientras carga); **Hunter Advanced Jump** de
    King_OXO (p=2744447, varios saltos); **Jockey Auto Jump** de Silvers (p=2653898); **Spitter Extra
    Projectiles** (p=2739386) y **SI Doors Use** (p=2774797, los especiales abren puertas) de Marttt; **Special
    Infected Slap/Shove** de disawar1 (p=2716362); **Spitter Mines** de Zheka1998 (p=2847581, 2026-12: el
    escupitajo se vuelve minas).
  - Tanks: **Tank Splitting** de edshot99 (p=2832336); **Tank Rock Bounces** / **Tank Rock Pops Explosives** de
    Silvers (p=2807009, p=2807008); **Tank Jump Earthquake** de Moun (p=2829549); Random Tank Rock With Props de
    King_OXO (p=2757193); **Last Boss Reworked** de thaivanco123 (p=2837644, tipos especiales de tank, 2026).
  - Witches: **Hellwitch** de Lux (p=2844826, 2026); DragoWitches de Dragokas (Witch Duplicator: matas una,
    salen dos; Ghost witch; Walking witch).
- **También propuestos ese día, esperando que el dueño elija** (arreglos y avisos): Jockey Ride Stuck Fix
  (p=2756577), Heal Revive Exploit Fix (p=2521272), Healing / Timed Button Distance Exploit Fix de Marttt
  (p=2796406, p=2796348), Choose Door Fix (p=2777016), Block bugpause (p=2846965), Car Alarm Announcer
  (p=2847155), Who Left The Safe Area Announcer (p=2846950), el arbolito de Navidad en el chat al ganar un
  final de Dragokas (p=2744906). Ladder Server Crash Fix (p=2771026) solo si aparece ese crash. Common
  Infected Lagfix es solo para Linux.

## Más adelante

- **Expulsiones más amables para configs de rendimiento** (idea, 2026-11-08): `cl_survivor_light_enable 0`,
  `r_flashlightmuzzleflash 0` y `cl_max_shadow_renderable_dist 0` (9 de nuestras 20 expulsiones por cvars
  hasta ahora) suelen venir de configs para ganar FPS en PCs lentas, no de trampas. Darles sus propias frases
  en `lef_client_cvars` ("Kicked Value <cvar>" / "Kick Reason Value <cvar>"): "tu config de rendimiento cambia
  X; ponlo en Y para jugar aquí", sin el tono de trampa que tiene `mat_fullbright`.
- **Ready-Up solo cuando lo queramos** (idea, 2026-11-08): Ready-Up (todos escriben `!ready` antes de que
  empiece la ronda) está bien en noches entre amigos, pero los randoms se asustan o se van. Idea: apagado
  por defecto, se prende con un voto o un admin cuando la mayoría son amigos, y se apaga solo cuando el
  servidor se vacía. Una forma: cargar/descargar el `readyup.smx` del repo competitivo como hace
  `lef_mode_plugins`, y reiniciar la ronda. A revisar antes: qué plugins nuestros cambian cuando Ready-Up
  está cargado (`pause`, `l4d_tank_control_eq`; el `!wait` de `lef_round_start` se superpone con él), y si
  cargarlo a mitad de mapa funciona.
- **Grabación de demos** para ambas configs (en pausa desde el 2026-10-01). Descubierto el 2026-12-13:
  el servidor del dueño **ya graba cada mapa** con el `tv_autorecord 1` del propio juego (en su
  `custom.cfg`) y la extensión [sourcetvsupport](https://github.com/shqke/sourcetvsupport) (en su
  `addons/`, instalada el 2026-09-15; sus builds de CI son los únicos binarios), como
  `auto-<fecha>-<hora>-<mapa>.dem`, unos 10 MB por mapa (151 demos, 1,9 GB hasta ahora). Así que en ese
  servidor no hace falta un plugin para grabar. Queda para después:
  - incluir sourcetvsupport (y la línea de `tv_autorecord`) en el paquete lite para otros servidores;
  - el `autorecorder` de shqke (sp_public) si alguna vez queremos un archivo por mitad en vez de por
    mapa, o no grabar con solo bots (también necesita la extensión SourceTV Manager).

## Lluvia de ideas (de la primera revisión, 2026-10-01)

1. **Modo de partida Vanilla+**: ver arriba.
2. **Reescritura del panel de equipos**: hecho, ver `plugins/lef_teams_panel`.
3. **Equipos balanceados según el historial**: guardar las estadísticas de cada jugador en el tiempo
   (daño a supervivientes/SI, skeets, muertes, daño al tank) en SQLite, y que `!balance` proponga
   equipos parejos. El `l4d_mix` de Harry Potter hace elección por capitanes; esta sería la versión
   por estadísticas para un grupo que juega junto seguido. Podría alimentar directamente la mezcla
   del panel (una opción "mezcla balanceada" en el menú de admin).
4. **Resumen de la partida**: después de cada mapa, publicar puntajes, MVPs, daño al tank y momentos
   graciosos ("Ellis mató a 3 compañeros"). Ya existen partes: `l4d2_playstats`, `survivor_mvp`,
   `l4d_tank_damage_announce`, `l4d_pig_infected_notify`, `l4dffannounce`. Publicar en Discord
   necesitaría una extensión HTTP (SteamWorks o REST in Pawn), que no está en los repos de referencia.
5. **Un sistema de modos más liviano que confogl**: cambiar "perfiles" de configuración (cvars +
   lista de plugins) sin los extras competitivos de confogl. Solo vale la pena si el modo con
   confogl termina estorbando.

## Más ideas

- **Más cosas en el menú de admin**: el menú `!admin` de SourceMod podría tener más categorías de L4D2:
  - cambiar de mapa/campaña: `l4d2_mm_adminmenu` (mission manager) ya lo hace;
  - revivir a un superviviente muerto donde apuntas: `l4d_sm_respawn` (Harry Potter);
  - hacer aparecer objetos/SI y controlar al director: `all4dead2` tiene un menú;
  - reiniciar la ronda / intercambiar los puntajes (`l4d2_setscores`) para cuando algo sale mal.
  Una categoría de admin "Lefordianos" podría juntar las que usemos.
- **Modernizar más plugins con sintaxis vieja** que encontremos en AlliedModders: el mismo trato que
  el panel de equipos (sintaxis nueva, Left4DHooks en vez de gamedata propia, traducciones).

## Hecho

- **Bots supervivientes más listos** (2026-12-15, elegidos por el dueño de la lista de AlliedModders):
  `l4d2_bot_no_auto_secondary`, `l4d2_bot_melee_fix` (parchado: tal como vino casi no funcionaba),
  `l4d2_bot_medkit_threat_blocker` (parchado: fantasmas), `l4d_bot_healing`, `l4d2_sb_hazard_avoidance` (en vez
  del de Silvers que empuja), `l4d2_SI_bot_OnLadderGlitchFix`, `bot_takeover` (dos pasos; cambio de balance a
  propósito) y nuestro `lef_bot_t3`. Todavía no probado en partida.
- **Marcar, avisos de conexión, armas** (2026-12-14, de la lluvia de ideas): `!marcar` (`l4d2_item_hint`, sin
  marcar infectados especiales), `lef_net_warn`, `lef_weapon_spawns` (mismas armas en las dos mitades,
  probabilidades más parejas: cambio de balance elegido a propósito), `l4d2_pickup` (parchado, en español),
  `l4d_versus_waitforfinalefix`. Todavía no probado con jugadores.
- **Atajos, reportes, novedades, votar revivir** (2026-12-13, más tarde el mismo día, elegidos por el dueño):
  `lef_aliases` (atajos en español/inglés, `!atajos`), `lef_reports` (`!bug` / `!idea` al foro de Discord),
  `lef_news` (novedades una vez en el chat, `!novedades`; el texto sale de `docs/NEWS.es.md`), la votación
  de revivir en `lef_votes` 1.6.0 (solo supervivientes, cuando no hay admin), avisos de "murió solo"
  repetido en `lef_admin_restore` 1.2.0, el aviso al próximo tank en `lef_tank_help` 1.1.0, la página del
  top 10 en `lef_ranks` 1.1.0, el actualizador de DuckDNS en l4d2-server, nombres oficiales de mapas
  (`plugins/include/lef_mapnames.inc`). Todavía no probado con jugadores. Después, la **página de demos**:
  `web/serve.ps1` (l4d2-server) muestra las demos grabadas por noche en `/demos` con los nombres oficiales
  de los mapas (`build_lite.py` escribe `configs/lef_mapnames.txt`), descargas aparte, limpieza opcional
  (`DEMODAYS`); el MOTD muestra la dirección. Las novedades en Discord llevan la hora en que se publicaron.
  El análisis de mapas pasó a [docs/MAPS.es.md](docs/MAPS.es.md).
- **Novedades y reportes en Discord** (2026-12-13, elecciones del dueño): después de una actualización que
  pasa la prueba, `update_server.py` publica las secciones nuevas de `docs/NEWS.es.md` (un texto corto
  para jugadores, escrito a mano, no el registro de cambios) en un webhook de Discord, con `@everyone`;
  el webhook vive en `secrets_discord.cfg` del clon del servidor, ignorado por git. Errores e ideas: un
  canal foro de Discord con etiquetas, sin bot que hostear. Cómo armarlo en
  [docs/DISCORD.es.md](docs/DISCORD.es.md). Todavía no armado en Discord.
- **Tank, revivir y mapas** (2026-12-13, de la noche del dueño con amigos):
  - **Pasar el tank.** La votación "elegir el tank" nunca pasaba un tank que ya estaba en juego (el
    `sm_forcepass` de Harry ignoraba la consola del servidor; los registros muestran cuatro intentos en una
    noche). `!pass` durante un evento final solo rellenaba la barra de control (`l4d_tank_control_eq` lo
    tomaba como barra vacía). Un pase le dejaba una sola barra al que lo recibía. Los tres arreglados en
    nuestras copias parchadas. El que recibe el tank ya no tiene que aceptar en un menú chiquito
    (`l4d_tank_pass_confirm 0`). Nuevo `lef_tank_help`: `!pedirtank`, avisos grandes para el nuevo tank,
    avisos cuando se acaba la barra de control y cuando es la última.
  - **Sin tank seguro antes de cada final**: `lef_boss_spawns` se saltaba los finales, y
    `witch_and_tankifier` pone un tank en cada mapa que no se le dice que salte, así que los finales siempre
    tenían uno. Ahora los finales tiran el mismo 60% / 50% (`lef_boss_skip_finales 0`).
  - **`!revivir`** en `lef_admin_restore` 1.1.0: un superviviente que se mató solo vuelve con lo que tenía;
    a los admins se les avisa cuando alguien muere solo.
  - **Vuelven los cambios de rutas de ZoneMod** en The Fairground, Coaster, Barns, Plank Country, Return to
    Town, Riverbank, The Barge, The Apartments, The Turnpike y The Train Station. Siguen fuera: el mini-evento del
    ascensor de Hotel, la ruta fija del Mall (vanilla elige arriba o abajo al azar), las rejas de The Bridge.
  - **The Park (c5m2) ya no es el mapa de los botiquines**: `lef_map_cvars` deja las pastillas como
    pastillas ahí (`director_vs_convert_pills 0`; vanilla convierte la mitad en botiquines en versus).
  Todavía no probado con jugadores.
- **Herramientas para cuidar el servidor** (2026-12-05): `tools/smoke_test.py` (¿carga todo? se corre antes de una noche), `tools/log_report.py` (el log de errores en pocas líneas, se corre después de una noche), reinicio tras un crash y rotación de `console.log` en el repo del servidor, un zip ya armado del paquete en GitHub Releases, y una revisión de compilación en cada push.
- **Taaannnk!!** (mutation19) jugado con amigos, anda, sin problemas (2026-12-05).
- **Recuperación tras un crash** en `lef_match` 1.1.0 (mapa, modo, puntajes y equipos vuelven después de un crash o reinicio) y **actualización segura** (`tools/update_server.py`: bajar, probar, volver atrás) (2026-12-05). La recuperación todavía no se probó con jugadores.
- **Repos de referencia actualizados otra vez** (2026-11-11): arreglo del charger 1.11 de ZoneMod (un superviviente estampado por un charger no puede disparar ni empujar en el instante antes de los golpes en el suelo), el arreglo de Ellis/hunter cubre cuando un jugador toma un bot, bloqueo de objetos en c10m2, menos errores por comandos desde la consola (`pause` 6.9.2 y `l4d_tank_control_eq` 0.0.30 portados a nuestras copias, `bequiet`, `l4d2lib`, `ratemonitor` deja a los espectadores ver los rates). Sin probar con jugadores.
- **Repos de referencia actualizados** (2026-11-08): todas las versiones fijadas pasaron a su último commit. Los 21 plugins de Harry Potter ahora se compilan desde el código (borró sus compilados; `build_lite.py` usa su `scripting_1.12/include/` común). ZoneMod 2.9.2: `l4d2_vomit_collision_fix` reemplaza a `l4d_vomit_trace_patch`, `fix_pill_pass` a `pill_passer`, nuevos `l4d2_fix_ladder_collision`, `l4d2_fullupdate_fix`, `l4d2_voice_mechanics_fix`, arreglos nuevos de mapas de Stripper; `pause` 6.9.1 pasado a nuestra copia. Ningún cvar que usamos cambió de nombre. Sin probar con jugadores.
- **lef_tanktime** + **lef_mode_plugins** (2026-11-08): Tank!Time! para mutation19, portado con Left4DHooks; sus cambios de Stripper los combina `make_stripper.py`, sus VScripts rehechos sobre los scripts actuales de Valve; los plugins de tank/jefes de versus apagados en ese modo. Sin probar con jugadores.
- **lef_match** (2026-10-08): los puntajes se mantienen cuando un admin cambia el mapa dentro de la campaña, reiniciar capítulo y volver al lobby en `!admin`; `!admin` ordenado con lo útil primero; los SI rompen puertas de un golpe (`z_door_pound_damage 160`). Todavía sin probar en juego.
- **l4dtoolz (lakwsh) para `sv_steam_bypass`** (2026-10-04): en el paquete lite, bypass siempre prendido.
- **lef_round_start**, **lef_game_hints**, **lef_bot_protect**, **lef_steam_bans** (2026-10-02), más la lista de votantes y la votación de final de ACS en `lef_votes` y los avisos de balance en `lef_teams_panel`. REST in Pawn viene de `tools/get_extensions.py`. Falta probarlos en el juego.
- **Mezcla balanceada** (2026-10-02): `sm_balanceteams`, roster en `configs/lef_roster.cfg`. Esperando los SteamID.
- **lef_votes** y **lef_menu**: `!votes` desde un archivo de config (la lista de arriba, expulsar con baneo de 5 minutos, pausa solo por votación, categoría *Lefordianos* de admin con forzar pausa/quitar pausa y aprobar/cancelar) y `!menu` para jugadores. Falta probarlos en el juego. Pendiente: la votación de final estilo ACS, la mezcla balanceada (espera el roster) y mostrar quién votó.
- **lef_client_cvars**: revisión de cvars de cliente (brillo, niebla, linterna...) sin confogl, con la lista de ZoneMod. Falta probarlo en el juego.

- **Paquete de la config lite**: `configs/lite/manifest.txt` + `tools/build_lite.py` (170 plugins, Windows y Linux), nuestras configs en `configs/lite/left4dead2/` (valores de ZoneMod, archivos por modo, mensajes del servidor). Todas las herramientas pasaron a Python para que también corran en Windows.

- **lef_karma_sounds**: nuestro propio sonido al azar en los karma kills, esperando los archivos de sonido.
- **l4d2_tank_horde_monitor (parchado)**: interruptor y recordatorio de la regla.
- **Stripper lite**: generado desde el de ZoneMod con `tools/make_stripper.py`.

- **lef_saferoom_doors**: quién abrió la puerta del refugio inicial, quién cerró la final con compañeros afuera. Falta probarlo en el juego.
- **lef_t1_mode**: modo solo armas T1 que se prende y apaga (cvar, admin, votación `!t1`), lista configurable. Falta probarlo en el juego.

- **lef_admin_restore**: `!heal`, `!restore`, `!teamdamage`, avisos a los admins. Falta probarlo en el juego.
- **lef_score_info** (opción A) y **lef_comeback_bonus** (opción C): hechos, falta probarlos en el juego.
- **lef_boss_spawns**: probabilidad de tank/witch por mapa (igual para ambos equipos), los jefes de la
  segunda mitad aparecen en el lugar de la primera (port del BossSpawning de confogl), % anunciado.
  Funciona con `witch_and_tankifier` / `l4d_boss_percent`, sin Ready-Up ni confogl.
- **l4d_tank_control_eq (parchado)**: rotación de tank sin el requisito de Ready-Up.
- **lef_teams_panel**: reescritura del panel de jugadores de BwA Jester. `!teams`, `!lastteams`,
  `!swapwith` y un menú de admin "Gestión de equipos" (mover, intercambiar, invertir, mezclar, restaurar).
