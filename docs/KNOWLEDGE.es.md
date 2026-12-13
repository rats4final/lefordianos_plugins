[English](KNOWLEDGE.md)

# Base de conocimientos

Problemas que encontramos corriendo el servidor, qué los causa (o qué sospechamos) y qué hacer. Una
línea cada uno; la explicación larga está en el documento enlazado. **Estado:** *confirmado* = sabemos
la causa y el arreglo funcionó; *sospecha* = la mejor idea, seguimos mirando; *por verificar* = todavía
no se investigó.

Cuando aparezca algo nuevo, agrégalo acá (y en `KNOWLEDGE.md`).

## Entrar al servidor

| Síntoma | Estado | Causa | Qué hacer |
|---|---|---|---|
| "No Steam logon" / "STEAM validation rejected", varios jugadores echados a la vez | arreglo confirmado, causa sospechada | Steam contesta "ticket inválido" (código 8 en el log) para muchos jugadores a la vez, 1.5-2 min después de empezar un mapa: lo más probable es que la conexión del propio server con Steam se cortó | l4dtoolz con `sv_steam_bypass 1` (prendido en nuestro paquete). Costo: los SteamID no se verifican con Steam. [CONNECTION](CONNECTION.es.md#no-steam-logon--steam-validation-rejected) |
| "Duplicate client connection" y después "STEAM validation rejected" | confirmado | El servidor todavía tiene la conexión vieja de ese jugador | Esperar un minuto, o `kickid <userid>`. [CONNECTION](CONNECTION.es.md#duplicate-client-connection-y-después-steam-validation-rejected) |
| "Reservation request with bogus payload data" cuando el dueño inicia la sala | **sospecha** | La PC del dueño llega a su propio servidor por dos caminos (IP local y pública) y los mezcla | Regla de firewall en la PC del dueño que bloquea el camino por la IP pública. Funcionó en la primera prueba. [CONNECTION](CONNECTION.es.md#reservation-request-with-bogus-payload-data-cuando-el-dueño-inicia-la-sala) |
| "La sesión ya no está disponible" con `connect` | sospecha | El servidor sigue reservado por una sala que falló | Esperar un minuto o `sv_cookie 0`; siempre poner el puerto (`:27016`). [CONNECTION](CONNECTION.es.md#la-sesión-ya-no-está-disponible-con-connect) |
| La página del MOTD sale en blanco o no carga | confirmado | El navegador interno del juego es viejo y no abre páginas `https://`; Vercel (y casi todos los hostings gratis) siempre redirigen `http` a `https` | Servirla por `http` simple: `web/serve.ps1` de l4d2-server en el puerto 27080 (2026-11-09) |
| "Server is enforcing consistency for this file: addons/xxx.vpk" | confirmado | `sv_consistency 1` compara los addons por ruta; el servidor y el jugador tienen la campaña en rutas distintas | La misma ruta en los dos: todos usan la copia del Workshop (`addons/workshop/<id>.vpk`). [CONNECTION](CONNECTION.es.md#server-is-enforcing-consistency-for-this-file-addons) |

## Archivos de configuración

| Síntoma | Estado | Causa | Qué hacer |
|---|---|---|---|
| Lluvia de "Unknown command" con pedazos de palabras en español (p. ej. `a de RCON`) | confirmado | El motor corta las líneas de los cfg en las letras con acento | Los cfg del juego van solo en ASCII, comentarios incluidos. `build_lite.py` avisa |
| "Unknown command" para `sv_allowdownload`, `sv_downloadurl` | confirmado | L4D2 esconde algunos cvars de los archivos cfg | Ponerlos con `sm_cvar` |
| Un ajuste cambiado por voto o por un admin vuelve atrás al cambiar de mapa | confirmado | Cada cambio de mapa vuelve a correr todas las configs | Los cambios permanentes van en `cfg/lefordianos/custom.cfg` (corre al final); nuestros plugins vuelven a aplicar solos lo votado |
| Un valor en el `cfg/sourcemod/<plugin>.cfg` de un plugin no hace efecto | confirmado | `lefordianos/common.cfg` y `custom.cfg` corren después y ganan | Cambiarlo en `custom.cfg` |
| En mutation19, "Unknown command" para `static_tank_map`, `reset_static_maps`... | confirmado | `lef_mode_plugins` apaga `witch_and_tankifier` en ese modo, y `common.cfg` sigue teniendo sus comandos | No hace daño; nada que hacer |
| `auto_all_bot_game_enable` da "Unknown command" | confirmado | Ese cvar no existe en L4D2 | Borrar la línea |
| `sm_onlyforce 1` rompe el voto de pausa | confirmado | Solo permite pausas forzadas por un admin | Dejar `sm_onlyforce 0` |

## Plugins

| Síntoma | Estado | Causa | Qué hacer |
|---|---|---|---|
| La votación "elegir el tank" no hace nada si ya hay tank | **arreglado** (2026-12-13) | La votación ejecuta `sm_forcepass` de Harry desde la consola del servidor, y el original la ignora (`if (client && args)`) | Nuestra copia en `plugins/l4d_tank_pass` acepta la consola |
| `!pass` durante el evento final rellena la barra del tank en vez de pasarlo | **arreglado** (2026-12-13) | En un final, `l4d_tank_pass` pasa con `TryOfferingTankBot`; `l4d_tank_control_eq` toma toda oferta de un tank humano como barra vacía | Nuestra copia de `l4d_tank_control_eq` deja pasar la oferta si la barra no está vacía |
| Un final siempre tiene un tank antes del evento | **arreglado** (2026-12-13) | `lef_boss_skip_finales 1` dejaba los finales a `witch_and_tankifier`, que fuerza un tank en todo mapa que no está en la lista de estáticos | `lef_boss_skip_finales 0`: los finales tiran el dado como los demás |
| The Park (c5m2) está lleno de botiquines | **arreglado** (2026-12-13) | El `director_vs_convert_pills 0.5` de vanilla convierte la mitad de las pastillas en botiquines en versus (ZoneMod pone 0); el parque tiene ~45 lugares de pastillas | `lef_map_cvars` pone 0 solo en ese mapa |
| El servidor se cae en plena partida (la consola se corta en una pelea y arranca de cero) | **arreglado** en el origen | `l4d2_vomit_collision_fix` 1.0 de ZoneMod (del 2026-11-08 al 11-13). Cada caída vino justo después de sus errores ("Invalid Handle... wrong hook callback signature", `DHookParam.Get` en `CTerrorPlayer_TestHitboxes`). La causa, encontrada por ZoneMod: en **Windows** el juego revisa los hitboxes desde hilos de trabajo (la caché `target_scan_use_query_cache`), así que un hook puesto todo el tiempo en `TestHitboxes` corría fuera del hilo principal y corrompía la memoria. Linux hace todo en el hilo principal, por eso nadie lo había visto | Lo reportamos ([ZoneMod #1036](https://github.com/SirPlease/L4D2-Competitive-Rework/issues/1036)); la versión **1.1** (2026-11-16) pone el hook solo durante el frame en que se traza el vómito. En el paquete desde el 2026-11-16 (del 11-13 al 11-16 usamos el viejo `l4d_vomit_trace_patch`). Si vuelven las caídas, mirar el último error de plugin antes de cada una |
| `l4d2_chainsaw_fix` no carga en Windows | arreglado | Hasta 2026-11 solo tenía gamedata de Linux | Su versión nueva (compilada del código, 2026-11-08) trae firmas de Windows que coinciden con nuestro servidor; está prendido |
| Un plugin falla por gamedata o traducción faltante | confirmado | El empaquetador no encontró un archivo (los plugins cargan gamedata de varias formas) | Arreglado en `build_lite.py`; si vuelve a pasar, revisar cómo lo carga el plugin |
| Un plugin ya compilado falla con "requires a newer Actions" | confirmado | Los `.smx` de otros repos piden extensiones más nuevas | Incluimos Actions 3.9.2 con `get_extensions.py` |
| Los jugadores latinoamericanos ven inglés | confirmado | SourceMod le da a "Spanish - Latin America" el código `las`, sin caer en `es` | `build_lite.py` copia cada traducción `es` a `las` |
| Plugins competitivos dan error por `sv_maxplayers` o Ready-Up | confirmado | Asumen los lugares de l4dtoolz / Ready-Up, que no usamos | Copias parcheadas en `plugins/pause`, `plugins/si_class_announce` |
| `cannounce` da errores "Language phrase ... not found" (cientos en `errors_*.log`) | confirmado | Con `ServerLang "es"`, SourceMod no usa el inglés de respaldo para la copia del servidor de un mensaje (SourceTV, log), y cannounce no tenía español | Las frases en español vienen en el paquete desde el 2026-10-08; lo mismo para `bequiet` ("SurvivorSay"), `tank_witch_spawn_notify` ("Witch") y Vote_Mode desde el 2026-11-13 |
| No hay tiempo de votar "jugar de nuevo" / lobby al final de una campaña de versus | confirmado | El voto de la pantalla final dura `sv_pz_endgame_vote_period` (12 s) + 5; nuestro cambio de campaña llegaba a los 12 s. Al cerrarse, el juego hace la revancha o manda a todos al lobby (`DisconnectToLobby`) | 30 s desde el 2026-10-08; `lef_campaigns` convierte el lobby en la próxima campaña salvo que los jugadores hayan elegido el lobby |
| Los puntajes vuelven a 0 después de que un admin cambió o reinició el mapa | confirmado | El juego trata cualquier cambio de mapa forzado como una partida nueva | `lef_match` devuelve los puntos dentro de la misma campaña (2026-10-08, sin probar con jugadores) |
| El cuadro de avisos muestra `{green}`, `{default}`... como texto | confirmado | El cuadro de avisos en pantalla no entiende las marcas de color del chat | `lef_game_hints` las quita para el cuadro (2026-11-08) |
| La expulsión por cvar dice "permitido: g" | confirmado | SourceMod no tiene el formato `%g` | Arreglado en `lef_client_cvars` 1.1.0 |
| "Hordas infinitas" | **sospecha** | `boomer_horde_equalizer_refactored` (apagado desde 2026-10-04), o `l4d2_antibaiter` | El equalizer sigue apagado; timer del antibaiter en 30 s |
| No salen quad caps en nuestras partidas (en ZoneMod sí) | por verificar | No son los ajustes: los nuestros son iguales a ZoneMod (`l4d2_dominators 0`, `l4d2_fix_spawn_order`, uno de cada clase, lo que trae el juego). Con la rotación fija de spawns, un quad solo sale cuando las dos clases de apoyo (boomer, spitter) están muertas o esperando en la cola mientras smoker, hunter, jockey y charger están vivos: en ZoneMod los equipos juegan para eso (los de apoyo mueren o se usan rápido) | Probar un mapa con `sm_cvar sackorder_debug 1` (escribe en el chat cada clase que elige): "over limit (reason: Dominator limit)" significaría que algo todavía bloquea al 4.º dominador |
| Al caer el jockey, los sobrevivientes quedan aturdidos más de lo esperado | por verificar | Probablemente vanilla (las caídas de jockey/hunter aturden a los que están cerca) | Si no: sospechosos `l4d2_getup_slide_fix`, `l4d2_godframes_control_merge` |
