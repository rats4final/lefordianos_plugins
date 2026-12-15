[English](README.md)

# Lefordianos Plugins

Plugins de SourceMod y configuraciones para nuestro servidor de versus de Left 4 Dead 2. El objetivo
es **versus vanilla con las mejoras de comodidad y correcciones de bugs** de ZoneMod y compañía, sin
los cambios de balance competitivo.

Qué les da a jugadores y admins: [docs/BENEFITS.es.md](docs/BENEFITS.es.md). Qué se hizo y cuándo:
[CHANGELOG.es.md](CHANGELOG.es.md). Problemas conocidos y cómo se arreglan:
[docs/KNOWLEDGE.es.md](docs/KNOWLEDGE.es.md). Contexto para asistentes de IA: [AGENTS.md](AGENTS.md) (en inglés). Novedades y reportes
en Discord: [docs/DISCORD.es.md](docs/DISCORD.es.md).

## Estructura

| Carpeta | Qué contiene |
|---|---|
| [`plugins/`](plugins/) | Nuestros plugins: nuevos, y reescrituras/mejoras de otros más viejos. Una carpeta por plugin con `scripting/`, `translations/` y un README. |
| [`alliedmodders/`](alliedmodders/) | Código original de otros autores, sin cambios, como referencia. Una carpeta por autor. |
| [`configs/`](configs/) | Configuraciones del servidor: una lite sin confogl (lista de plugins para elegir en [`configs/lite/PLUGINS.md`](configs/lite/PLUGINS.md)), y más adelante un modo de partida con confogl. |
| [`IDEAS.es.md`](IDEAS.es.md) | Ideas y lo que está en progreso. |

Cada documento tiene su versión en español al lado (`*.es.md`); el selector de plugins es un solo archivo en ambos idiomas.

## Plugins

| Plugin | Qué hace |
|---|---|
| [`lef_teams_panel`](plugins/lef_teams_panel/README.es.md) | Panel `!teams`, pedidos de cambio `!swapwith` y un menú de admin "Gestión de equipos". |
| [`lef_boss_spawns`](plugins/lef_boss_spawns/README.es.md) | Probabilidad de tank/witch por mapa, mismo lugar de aparición para ambos equipos, % anunciado. |
| [`lef_score_info`](plugins/lef_score_info/README.es.md) | Explica los puntajes de versus: cuánto vale el mapa, la diferencia, qué hace falta para remontar, mapas ganados. No cambia puntos. |
| [`lef_comeback_bonus`](plugins/lef_comeback_bonus/README.es.md) | El equipo que va perdiendo gana un bono limitado sobre la distancia que recorre. En pausa: no va en el paquete lite. |
| [`lef_admin_restore`](plugins/lef_admin_restore/README.es.md) | `!heal`, `!restore` para deshacer lo que los compañeros le hicieron a un superviviente (vida, derribos, muertes, objetos), y `!revivir` para traer de vuelta a quien se mató solo. |
| [`lef_saferoom_doors`](plugins/lef_saferoom_doors/README.es.md) | Anuncia quién abrió la puerta del refugio inicial y quién cerró la final con compañeros afuera. |
| [`lef_t1_mode`](plugins/lef_t1_mode/README.es.md) | Modo solo armas T1 que se prende y apaga (cvar, admin o votación `!t1`), configurable. |
| [`lef_client_cvars`](plugins/lef_client_cvars/README.es.md) | Expulsa a quien tenga cvars de cliente que dan ventaja (brillo total, sin niebla...); la lista de ZoneMod, sin confogl. |
| [`lef_votes`](plugins/lef_votes/README.es.md) | `!votes` en la pantalla de votación del juego, desde un archivo de config: mapas, equipos, expulsar (con un baneo corto, como en vanilla), AFK, silenciar, reglas, pausa solo por votación. Más una categoría *Lefordianos* en `!admin`. |
| [`lef_menu`](plugins/lef_menu/README.es.md) | `!menu`: todos los comandos para jugadores del servidor en un menú; oculta lo que no está instalado. |
| [`lef_round_start`](plugins/lef_round_start/README.es.md) | Panel de inicio (dónde sale tank/witch, equipos) y `!wait`: una votación mantiene cerrado el refugio hasta que entre un amigo. Sin Ready-Up. |
| [`lef_game_hints`](plugins/lef_game_hints/README.es.md) | Solo avisos: rushear, quedarse atrás, guardar un infectado mucho tiempo; consejos para el tank. |
| [`lef_bot_protect`](plugins/lef_bot_protect/README.es.md) | Los bots sobrevivientes reciben 15% menos daño de los jugadores infectados, para que no sean muertes gratis. |
| [`lef_campaigns`](plugins/lef_campaigns/README.es.md) | Rotación de campañas (reemplaza a ACS): la próxima campaña se vota en `!votes`; `!next` la muestra. |
| [`lef_match`](plugins/lef_match/README.es.md) | Admin: mantiene los puntajes cuando se cambia el mapa dentro de la campaña, reiniciar capítulo, volver al lobby. |
| [`lef_tank_help`](plugins/lef_tank_help/README.es.md) | `!pedirtank` le pide el tank al que lo tiene; avisos grandes cuando se pasa el tank y cuando se acaba la barra de control. |
| [`lef_aliases`](plugins/lef_aliases/README.es.md) | Atajos en español e inglés para los comandos de siempre (`!equipos`, `!pasar`, `!votar`...); `!atajos` los muestra. |
| [`lef_reports`](plugins/lef_reports/README.es.md) | `!bug` / `!idea` desde el juego al foro de reportes de Discord, con mapa, hora y puntaje. |
| [`lef_news`](plugins/lef_news/README.es.md) | Cada jugador ve una vez en el chat las novedades de la última actualización; `!novedades`. |
| [`lef_crash_slots`](plugins/lef_crash_slots/README.es.md) | Guarda 5 minutos el lugar de quien crasheó, para que nadie se lo quite mientras vuelve a abrir el juego. |
| [`lef_net_warn`](plugins/lef_net_warn/README.es.md) | Le avisa en privado a un jugador cuando su conexión sigue perdiendo datos, con choke o con lag, con el arreglo y la guía; `!conexion`. |
| [`lef_weapon_spawns`](plugins/lef_weapon_spawns/README.es.md) | Las mismas armas al azar en las dos mitades; probabilidades más parejas entre armas del mismo tipo (menos AK, más MP5). |
| [`lef_bot_t3`](plugins/lef_bot_t3/README.es.md) | Los bots supervivientes recogen la M60 (el lanzagranadas es opcional; las armas siguen como en vanilla). |
| [`lef_map_cvars`](plugins/lef_map_cvars/README.es.md) | Ajustes del juego para mapas sueltos, que vuelven en los demás (The Park: las pastillas se quedan como pastillas, sin "mapa de los botiquines"). |
| [`lef_tanktime`](plugins/lef_tanktime/README.es.md) | La mutación Taaannnk!! (mutation19) en versus: port del Tank!Time! de Merc1less con Left4DHooks; no hace nada en otros modos. |
| [`lef_mode_plugins`](plugins/lef_mode_plugins/README.es.md) | Apaga plugins mientras un modo de juego está activo (los de tank/jefes de versus en mutation19). |
| [`lef_ranks`](plugins/lef_ranks/README.es.md) | Ranking por mapas ganados (Elo, adaptado a equipos): `!rank`, `!top`; alimenta la mezcla balanceada. |
| [`lef_steam_bans`](plugins/lef_steam_bans/README.es.md) | Avisa a los admins cuando alguien que entra tiene baneos VAC, de juego o de la comunidad (solo baneos, nada más). Necesita REST in Pawn y una clave de la API de Steam. |
| [`lef_karma_sounds`](plugins/lef_karma_sounds/README.es.md) | Nuestro propio sonido al azar en los karma kills (necesita FastDL, ver [docs/FASTDL.es.md](docs/FASTDL.es.md)). |
| [`l4d2_tank_horde_monitor`](plugins/l4d2_tank_horde_monitor/README.es.md) | Copia parchada del tank horde monitor del repo competitivo, con interruptor y recordatorio de la regla. |
| [`l4d_tank_control_eq`](plugins/l4d_tank_control_eq/README.es.md) | Copia parchada de la rotación de tank del repo competitivo: no necesita Ready-Up, y `!pass` funciona durante el evento final. |
| [`l4d_tank_pass`](plugins/l4d_tank_pass/README.es.md) | Copia parchada del pase de tank de Harry Potter: la votación "elegir el tank" funciona, y pasar no gasta una barra de control. |
| [`discord_server_status`](plugins/discord_server_status/README.es.md) | Copia parchada del estado en Discord de Haze_of_dream: un mensaje con el mapa, los jugadores y el puntaje, en español, sin el webhook en git. |
| [`l4d2_santa_hats`](plugins/l4d2_santa_hats/README.es.md) | Copia parchada de los gorros de Santa de CyberZoio para las fiestas: chat y menús en español en vez de portugués |
| [`l4d2_pickup`](plugins/l4d2_pickup/README.es.md) | Copia parchada de los cambios al recoger de ZoneMod: las pastillas que te pasan no te cambian el arma (el cuerpo a cuerpo sigue como en vanilla) |
| [`l4d2_bot_melee_fix`](plugins/l4d2_bot_melee_fix/README.es.md) | Copia parchada del arreglo de cuerpo a cuerpo de MoRanYue: los bots con arma cuerpo a cuerpo la usan contra hordas y especiales (distancias arregladas, nunca contra un tank o un boomer). |
| [`l4d2_bot_medkit_threat_blocker`](plugins/l4d2_bot_medkit_threat_blocker/README.es.md) | Copia parchada de la de BatoSaiX: los bots no sacan el botiquín con infectados cerca (los fantasmas no cuentan). |
| [`l4d_thirdpersonshoulderblock`](plugins/l4d_thirdpersonshoulderblock/README.es.md) | Copia parchada del bloqueo de tercera persona del repo competitivo: le dice al jugador por qué lo pasaron a espectadores y cómo volver. |

## Compilar

Todas las herramientas son de Python 3 y funcionan en Windows y Linux (en Windows usa `py` en vez de `python3`).

```bash
python3 tools/fetch_refs.py       # una vez: clona los repos de referencia al lado de este (commits fijados)
python3 tools/get_sourcemod.py    # una vez: descarga nuestro compilador fijo de SourceMod 1.12 en tools/sourcemod/
python3 tools/get_extensions.py   # una vez: descarga las extensiones que incluimos (REST in Pawn, Actions, l4dtoolz) en tools/extensions/
python3 tools/build.py            # compila nuestros plugins en build/   (./build.sh es un atajo)
python3 tools/build.py lef_t1_mode
python3 tools/build_lite.py       # arma el paquete completo de la config lite en build/lite/
python3 tools/make_stripper.py    # regenera los archivos de Stripper lite desde los de ZoneMod
python3 tools/sync_server.py      # copia el paquete lite al repo del servidor (../l4d2-server)
python3 tools/extract_vscript.py <carpeta del juego> <script>   # muestra un VScript de Valve (descifrado)

# Revisiones
python3 -m unittest discover -s tools/tests   # tests de las herramientas de empaquetado y de Stripper
python3 tools/check_docs.py       # los docs y las frases en inglés y español van a la par
python3 tools/upstream_diff.py    # ¿cambió un original del que llevamos una copia parcheada? (tools/patched.txt)

# El servidor
python3 tools/update_server.py    # actualiza el servidor: baja lo nuevo, lo prueba, y vuelve atrás solo si algo no carga
python3 tools/smoke_test.py       # antes de una noche: arranca el servidor un momento y revisa que todo cargó
python3 tools/log_report.py       # después de una noche: el log de errores en pocas líneas (qué es nuevo, qué hubo antes de un crash)
python3 tools/make_release.py <versión>   # hace el zip del paquete armado (GitHub lo hace por cada etiqueta de versión)
```

**¿Solo quieres instalarlo?** Descarga el zip ya armado desde
[Releases](https://github.com/rats4final/lefordianos_plugins/releases/latest) y sigue la guía de instalación.

GitHub corre los tests, la revisión de docs y las dos compilaciones en cada push, en Linux y Windows
(`.github/workflows/build.yml`), así un cambio que deja de compilar se ve antes de la noche de juego.

La versión del compilador está fijada en `tools/SOURCEMOD_VERSION` (`python3 tools/get_sourcemod.py latest`
la actualiza). Los archivos include de terceros (Left4DHooks, colors, builtinvotes, multicolors...) vienen de
los repos de referencia que están al lado de este. Usa `REFS=/alguna/ruta` si están en otro lugar.

**Config lite:** ver [configs/lite/INSTALL.es.md](configs/lite/INSTALL.es.md) para armarla e instalarla en un servidor.

**Nuestro propio servidor** está en un repo aparte y privado, [l4d2-server](https://github.com/rats4final/l4d2-server):
la config lite ya instalada en un servidor Windows, con sus propios ajustes, así una PC nueva solo necesita
`git clone`, `setup.ps1` y `start-server.bat`. `tools/sync_server.py` lo mantiene al día con este repo.
Las páginas que se ven al entrar (MOTD y banner) son HTML simple que ese mismo servidor sirve por http (el
navegador del juego no abre https); hay una copia pública en
[lefordianos-motd](https://github.com/rats4final/lefordianos-motd) (Next.js en Vercel).

## Repos de referencia y créditos

Ver [CREDITS.es.md](CREDITS.es.md) para cada fuente, sus autores y enlaces.

Están al lado de este repo, solo para leer: L4D2-Competitive-Rework (SirPlease), L4D1_2-Plugins
(Harry Potter), MoYu_Server_Stupid_Plugins (Forgetest), Left4DHooks (Silvers),
Practiceogl-Rework, l4d2_mission_manager, sourcetvsupport (shqke).

## Licencia

[GPL-3.0](LICENSE), la licencia de los plugins de SourceMod: puedes usar, cambiar y compartir esto,
siempre que lo que compartas siga bajo la misma licencia y mantenga los créditos de los autores. Los
plugins de otros autores que se guardan aquí (`alliedmodders/`, las copias parcheadas en `plugins/`)
siguen siendo de ellos, bajo sus propios términos.
