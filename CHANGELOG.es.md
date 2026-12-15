[English](CHANGELOG.md)

# Registro de cambios

Lo que se hizo, por fecha. Los detalles y razones
están en [IDEAS.es.md](IDEAS.es.md); lo que cada parte le da a los jugadores está en
[docs/BENEFITS.es.md](docs/BENEFITS.es.md).


## 2026-12-15

Bots supervivientes más listos: lo que eligió el dueño de la lista de plugins de AlliedModders (2026-12-14). Ninguno probado en partida todavía.

- **`l4d2_bot_no_auto_secondary`** (BatoSaiX 1.8.2): los bots no sacan la pistola mientras su arma tiene balas de reserva.
- **`l4d2_bot_melee_fix`** (nuestra copia parchada del 1.0 de MoRanYue, 1.0-lef1): los bots con arma cuerpo a cuerpo
  la usan contra hordas y especiales. Arreglado: comparaba distancias al cuadrado con números normales (objetivos
  solo a ~63 unidades, conteo de horda siempre 0), contaba comunes muertos y objetivos detrás de paredes, iba con
  el cuerpo a cuerpo contra tank y boomer, y mandaba un `CommandABot` de VScript en cada tick por bot (ahora cada
  0,3 s, y se cancela al terminar). `sb_max_team_melee_weapons` pasa a 1.
- **`l4d2_bot_medkit_threat_blocker`** (nuestra copia parchada del 1.4.0 de BatoSaiX, 1.4.0-lef1): nada de botiquín
  con infectados a la vista cerca; los infectados fantasma ya no cuentan (en versus bloquearían la curación casi siempre).
- **`l4d_bot_healing`** (Silvers 2.4): los bots usan el botiquín con menos de 30 de vida y pastillas con menos de 50.
  Parche de memoria con SourceScramble; su firma de Windows y los cuatro puntos del parche se comprobaron contra
  el `server.dll` del servidor.
- **`l4d2_sb_hazard_avoidance`** (BatoSaiX 2.13.1): ácido, fuego, donde cae el escupitajo, rocas, charger, witch, no
  juntarse hacia un tank. Reemplaza el plan de agregar el `l4d_push_danger` de Silvers (este lo cubre; dos plugins
  moviendo al mismo bot se pelearían).
- **`l4d2_SI_bot_OnLadderGlitchFix`** (Zheldorg 0.6): los especiales bot a los que les disparan en una escalera no
  pierden la mira ni retroceden.
- **`bot_takeover`** (little_froy 4.7): un superviviente muerto mira a un bot libre, pulsa Usar (E) y confirma en la
  barra del juego (`bot_takeover_skip 0`, elección del dueño). Cambio de balance a propósito. Frases en español nuestras.
- **`lef_bot_t3`** (nuevo): los bots recogen la M60 poniendo su nivel de arma en 2 con Left4DHooks; el
  lanzagranadas solo con `lef_bot_t3_weapons 3` (dueño: por defecto `1`, solo la M60); el nivel original vuelve al apagarlo o descargarlo. En vez del Bots Pickup
  T3s de DeathChaos25 (2015; la versión de BloodyBlade solo cambió la sintaxis: revisa 2048 entidades cada 5 s y
  mira el índice del arreglo en vez de la entidad) y de la config del Info Editor del foro (que también cambiaba
  cargador y daño para los humanos).

## 2026-12-14

- **`!marcar`** (`l4d2_item_hint` de Harry): marcar armas, objetos, lugares, la witch y compañeros con Shift+E,
  el comando de voz "Mira" o `!mark`/`!marcar`. Los supervivientes no pueden marcar infectados especiales
  (elección del dueño: los mostraría a través de las paredes); los infectados marcan con Shift+E también
  (Shift solo es caminar). Frases en español nuestras.
- **`lef_net_warn`** (nuevo): aviso privado cuando los datos perdidos, el choke o el ping de un jugador siguen
  mal casi un minuto, con el arreglo de siempre y el link a `/rendimiento` (sacado del `hostfile`);
  `!conexion`/`sm_net`, `sm_net_all` para admins.
- **`lef_weapon_spawns`** (nuevo, del `l4d2_weapon_spawn_variety` de Sir): los lugares de armas al azar le dan a
  la segunda mitad lo que tuvo la primera; las tiradas de la primera mitad usan probabilidades dentro de cada
  tipo de arma (por defecto: menos AK y francotirador militar, más MP5/SG552/Scout/AWP; el 25% de las escopetas
  de nivel 2 en lugares `tier2_any` pasan a rifle); los lugares fijos de subfusil/escopeta de nivel 1 pasan a
  grupos; las armas de CS se precargan al empezar el mapa; se mantiene la cantidad de cada lugar. Las muertes
  por arma de nuestros logs (403 partidas) están en su README.
- **`l4d2_pickup`** (nuestra copia parchada del de ZoneMod, 1.2.3-lef2): las pastillas que te pasan no te
  cambian el arma (`pickup_switch_flags 2`); recoger un arma cuerpo a cuerpo sigue como en vanilla y se quitó
  el `!secondary` de cada jugador (el dueño: solo las pastillas); los cortes al levantar a un compañero están
  apagados (`pickup_incap_flags 0`, vanilla).
- **`l4d_versus_waitforfinalefix`** (Harry): arregla a los infectados trabados en "Esperando a que empiece el
  final".
- `lef_aliases`: `!marcar`, `!conexion`/`!red`.

## 2026-12-13

De la noche del dueño con amigos: pasar el tank "no funcionaba", griefers que se suicidan, y mapas.

- **Novedades en Discord** (nuevo `tools/discord_news.py`): después de una actualización que pasa la
  prueba, `update_server.py` publica las novedades para jugadores de `docs/NEWS.es.md` en un canal de
  Discord, con `@everyone`. Los reportes e ideas van a un canal foro de Discord. Cómo armar las dos
  cosas: [docs/DISCORD.es.md](docs/DISCORD.es.md).

- **La votación "elegir el tank" funciona.** Cuando ya había un tank en juego, la votación le pedía a
  `l4d_tank_pass` de Harry Potter que lo pasara desde la consola del servidor, y ese plugin lo ignoraba.
  Los registros del servidor muestran al mismo jugador votando cuatro veces en una noche sin que pasara
  nada. Arreglado en nuestra copia del plugin.
- **`!pass` funciona durante el evento final.** Ahí el pase usa la misma función del juego que una barra
  de control vacía, así que `l4d_tank_control_eq` rellenaba la barra y el tank se quedaba. Arreglado en
  nuestra copia.
- **Pasar no gasta una barra de control**: el que recibe el tank tiene las barras que le quedaban al
  anterior, con la barra llena. Y ya no tiene que aceptar en un menú chiquito de la esquina (los randoms
  nunca lo veían): el tank le llega directo, con "¡AHORA ERES EL TANK!" en grande.
- **`!pedirtank`** (nuevo `lef_tank_help`): un infectado pide el tank; al que lo tiene le sale un menú grande
  "¿a quién se lo das?" con sonido, o apenas recibe el tank. También en `!menu`.
- **Avisos de la barra de control**: el tank recibe un aviso grande y un pitido cuando la barra está casi
  vacía, y "ÚLTIMA barra" después de que se rellena (la segunda vez que se acaba, el tank pasa a la IA).
- **Sin tank seguro antes de cada final.** Los finales se saltaban nuestro sorteo por mapa, y el que pone
  los tanks de ZoneMod les ponía uno a todos. Ahora tiran el mismo 60% tank / 50% witch que cualquier mapa.
  Los tanks del propio evento final no cambian.
- **`!revivir <jugador>`** (`lef_admin_restore` 1.1.0): trae de vuelta a un superviviente que se mató solo,
  junto al equipo, con la vida, los derribos y los objetos que tenía un segundo antes. Los admins ven "X
  murió solo" cuando alguien muere por una caída o `kill` en la consola sin infectados de por medio.
- **Vuelven los cambios de mapas de ZoneMod** en Dark Carnival (The Fairground, Coaster, Barns), Swamp Fever 1
  (Plank Country), Hard Rain 4 (Return to Town), The Passing 1 (Riverbank), The Sacrifice 2 (The Barge),
  No Mercy 1 (The Apartments: camino más largo por el estacionamiento), Death Toll 1 (The Turnpike) y Blood
  Harvest 4 (The Train Station). Siguen como vanilla: el ascensor de Dead Center 1, la ruta al azar de Dead Center 3,
  el puente de The Parish 5 sin rejas.
- **The Park (The Parish 2) ya no es "el mapa de los botiquines".** En versus el juego convierte la mitad de
  las pastillas que pone en botiquines, y ese parque tiene más lugares de pastillas que cualquier otro
  mapa. Ahí las pastillas ahora se quedan como pastillas (nuevo `lef_map_cvars`, ajustes para mapas sueltos).

### Más tarde el mismo día

- **Lugares guardados** (nuevo `lef_crash_slots`): a un habitual (en `configs/lef_roster.cfg` o `admins.cfg`;
  los desconocidos no guardan nada) al que se le cierra el juego, se le congela o
  lo saca Steam se le guarda el lugar 5 minutos (`lef_crashslots_minutes`); mientras tanto, a otro que
  ocuparía el último lugar libre se le rechaza. Cuenta los lugares con `lef_crashslots_slots` o el límite del
  propio juego, no con el `sv_maxplayers` de l4dtoolz (-1 en nuestro servidor), por eso no se usó el
  `crash_slots` de steeg, del que sale la idea. Admins: `sm_crashslots` / `sm_lugares` (`clear`). El lector de la lista pasó a
  `plugins/include/lef_roster.inc`, compartido con `lef_teams_panel`.
- **Atajos en español** (nuevo `lef_aliases`): `!equipos`, `!cambiar`, `!pasar`, `!pedir`, `!votar`,
  `!rango`, `!puntos`, `!esperar`, `!pausa`, `!listo`, `!rev` (admins)... hacen lo de los comandos de
  siempre, con los mismos permisos. `!atajos` / `!shortcuts` los muestra; salta los nombres que otro
  plugin ya tiene.
- **`!bug` / `!idea`** (nuevo `lef_reports`): un reporte desde el juego se vuelve un hilo en el foro de
  reportes de Discord, con el nombre oficial del mapa, modo, avance, hora del servidor y jugador; también
  se guarda en `logs/lef_reports.log`. El webhook va en `secrets_server.cfg` del servidor.
- **Novedades en el juego** (nuevo `lef_news`): después de una actualización cada jugador ve lo nuevo una
  vez en el chat; `!novedades` / `!news`. `build_lite.py` convierte la sección más nueva de
  `docs/NEWS.md` / `NEWS.es.md` en `configs/lef_news.cfg`, así el mismo texto va a Discord y al juego.
  Una segunda actualización el mismo día es `## AAAA-MM-DD (2)`.
- **Votar revivir** (`lef_votes` 1.6.0): sin admins conectados, el equipo superviviente puede votar traer
  de vuelta a un compañero muerto (`!votar` > Revivir, usa `!revivir`).
- **Griefers repetidos** (`lef_admin_restore` 1.2.0): las muertes solas se cuentan por campaña; desde la
  segunda los admins leen "puede ser un griefer", y sin admins a los supervivientes se les dice cómo votar
  revivirlo o expulsarlo.
- **"Prepárate, vas a ser el tank"** (`lef_tank_help` 1.1.0) para el próximo tank, al 5% del lugar del
  tank. (El aviso "tank cerca" para todos ya estaba en `lef_boss_spawns`.)
- **Top 10 en el MOTD** (`lef_ranks` 1.1.0): `lef_ranks_web_file` escribe la página del top 10 después de
  cada mapa con puntaje; el MOTD del servidor la muestra.
- **Nombres oficiales de mapas** para nuestros mensajes: `plugins/include/lef_mapnames.inc` (`No Mercy 1:
  Apartments` en vez de `c8m1_apartment`). Blood Harvest 4 es **The Train Station**, no "The Barn" como
  se escribió antes hoy (corregido en los documentos).
- En el repo del servidor: `dns-update.ps1` mantiene un nombre de DuckDNS en la IP pública del servidor
  (cuando el dueño cree la cuenta), y el MOTD muestra los comandos nuevos.
- Análisis de cambios de rutas y refugios de otras configs (NeoMod, AceMod) que ZoneMod no tiene: en
  [docs/MAPS.es.md](docs/MAPS.es.md), una tabla para decidir, con lugar para nuestras propias ideas.
- **Página de demos** (repo del servidor): el servidor ya grababa cada mapa (`tv_autorecord 1` más la
  extensión sourcetvsupport). `web/serve.ps1` ahora muestra las demos en `/demos`, por noche, con los
  nombres oficiales de los mapas, y manda las descargas desde un hilo aparte para que el MOTD siga rápido;
  solo se sirven archivos con el nombre de las demos del juego. `DEMODAYS` en `start-server.bat` borra las
  viejas (apagado por defecto). El MOTD muestra la dirección (`{{HOST}}` se llena con la dirección con la
  que se pidió la página). `build_lite.py` escribe `configs/lef_mapnames.txt` desde `lef_mapnames.inc` para eso.
- Las novedades en Discord llevan la hora en que se publicaron (timestamp del embed), y las segundas
  novedades del día dicen que los extras (`!bug`, top 10, demos) solo funcionan con el servidor prendido.
- **Plugins que mandó el dueño** (revisados uno por uno, veredictos en IDEAS): `l4d2_sb_norevive` de
  BatoSaiX (los bots no reviven con un tank a menos de 1000 o un especial a menos de 600; comunes y witch no
  los frenan), `l4d2_who_vomit_me` de JustMadMan (con nuestras frases en español), los de Mart
  `l4d_c1m3_alarm_announce`, `l4d2_adrenaline_countdown` y `l4d_nomercy_sewers_whdoor`, y
  `discord_server_status` 1.0-lef1, nuestra copia parchada del de Haze_of_dream (español, nombres oficiales
  de mapas, puntaje de la campaña; webhook e ID del mensaje fuera de git; se actualiza al entrar/salir; la
  hora de su embed salía corrida varias horas en Windows). No agregados: `crash_slots` (echaría a todos
  mientras hay un lugar guardado, porque nuestro servidor deja `sv_maxplayers` en -1), el optimizador de
  CyberZoio (quita puertas y vidrios, y podría quitar objetos que agrega ZoneMod), y otros.
- **Cuatro más elegidos por el dueño**: `l4d_survivordamagerestore` de Mart (un infectado conserva su daño
  en el resumen de la ronda al reconectar), `L4D2_WorldWideRankTracker` de Garphyield (llena el cartel de
  "puesto del servidor" del juego; un adorno), `l4d_lift_music` (de Silvers, la 1.6.1 de CyberZoio) con las
  seis canciones de la rocola del juego, y todas las armas cuerpo a cuerpo con el escudo en todos los mapas
  con el `l4d2_melee_spawn_control` del repo competitivo (el plugin de CyberZoio necesita `l4d_info_editor`,
  que no tenemos).
- **Gorros de Santa** por las fiestas (`l4d2_santa_hats`, nuestra copia del de CyberZoio con chat y menús
  en español en vez de portugués); el servidor manda el modelo del gorro solo. La música de ascensor ahora
  se compila desde el nuevo repo de referencia `cyberzoio-l4d2-plugins-public` en vez de una copia; también
  quedó fijado el info editor de Silvers.
- **Para PCs lentas**: `l4d_fire_glow`, `l4d_explosive_flash` y `Enhanced_Throwables` salieron del paquete
  (luces dinámicas). En el repo del servidor: una página guía `/rendimiento` con un `autoexec.cfg` para
  bajar (`serve.ps1` sirve archivos `.cfg`), con link en el MOTD.

## 2026-12-05

- **Repos de referencia actualizados** (todos a lo último; ZoneMod no tuvo cambios). Lo que llega al servidor:
  Lilac 1.7.21 agrega un chequeo de aimbot "Aim-Step" (trampas que giran 4 grados fijos por tick para no
  saltar los chequeos de giro brusco); con `lilac_ban 0` solo escribe en el log de Lilac. SMAC 0.8.13 y Lilac
  suman frases en turco, ucraniano e italiano. Los cambios de Harry son en plugins que no usamos.
- **Compilador de SourceMod** pasado a 1.12.0-git7264, así que se recompilaron todos los plugins que
  compilamos. Actions sigue en 3.9.2 (la 4.x quitó funciones que necesitan nuestros plugins).
- **Taaannnk!!** (mutation19) se jugó con amigos: anda bien, sin problemas.
- **Un crash ya no cuesta la partida** (`lef_match` 1.1.0): más o menos una vez por minuto el plugin anota
  el mapa, el modo de juego, los puntajes al empezar el capítulo y quién está en qué equipo. Si el
  servidor muere y la gente vuelve dentro de los 20 minutos (`lef_match_recover_minutes`), vuelve a ese
  mapa y modo, devuelve los puntos y pone a cada jugador que regresa en su equipo. El capítulo empieza
  de nuevo. **Compila pero nunca corrió**: necesita una prueba con un amigo (pasos en el README del
  plugin).
- **Actualizar el servidor es un solo comando**: `tools/update_server.py` baja la versión nueva, arranca
  el servidor medio minuto para revisar que todo carga, y si algo no carga, deja la carpeta como estaba.
  Los ajustes cambiados a mano en el servidor no se tocan.
- **El servidor se cuida solo** (en el repo del servidor): si crashea vuelve a arrancar solo a los
  10 segundos (aprieta Q en ese tiempo para dejarlo apagado), y `console.log` se aparta cuando pasa de
  50 MB, dejando los 5 viejos más nuevos, en vez de crecer para siempre.
- **Antes de una noche: `tools/smoke_test.py`.** Arranca el servidor medio minuto en un puerto libre y
  lista cada plugin o extensión que no cargó, así una actualización rota se ve antes de que entren los
  amigos.
- **Después de una noche: `tools/log_report.py`.** Convierte miles de líneas del log de errores en una
  línea por problema: qué plugin, dónde, cuántas veces, en qué mapas, si es nuevo, y qué se registró
  justo antes de que el servidor muriera. En el log del 2026-11-13 señala directo al arreglo de vómito
  que nos crasheaba.
- **Descarga lista:** cada versión ahora tiene un zip del paquete armado en la página de Releases del
  repo, así instalar ya no necesita Python, git ni los repos de referencia.
- **Orden de la casa** (no cambia nada en el juego):
  - **Revisión automática en GitHub**: cada push corre los tests de las herramientas, la revisión
    inglés/español, y compila nuestros plugins y todo el paquete lite en Linux y Windows, así una
    compilación rota se ve enseguida.
  - **Tests de las herramientas** (`tools/tests/`): el empaquetador y el generador de Stripper ya tuvieron
    bugs silenciosos (archivos de gamedata que faltaban, entradas que cambiaban de modo); ahora esos casos
    están probados.
  - **`tools/upstream_diff.py`**: avisa cuando cambió un original del que guardamos una copia parcheada
    (`pause`, `l4d2_playstats`...), y muestra qué hay que traer. Las seis copias están al día.
  - **`tools/check_docs.py`**: cada doc tiene su gemelo en español con las mismas secciones, cada frase
    tiene su copia en español. Encontró dos frases que faltaban en el archivo en español del panel de
    equipos ("BOT" y el guion de equipo vacío), ya agregadas.
  - **Licencia**: GPL-3.0, la licencia de los plugins de SourceMod.
  - **`lef_teams_panel`**: el código se dividió en un archivo por tarea (panel, `!swapwith`, balance,
    menú de admin...). El mismo código, más fácil de cambiar. Compila; todavía no corrió en el servidor
    en esta forma.
  - **Docs**: AGENTS.md es un tercio más corto (sus notas con fecha pasaron a `docs/HISTORY.md`), IDEAS
    perdió sus secciones repetidas, y `lef_comeback_bonus` ahora dice claro que está en pausa.

## 2026-11-16

- **Vuelve el arreglo del vómito, ya corregido:** ZoneMod arregló la caída que reportamos
  (`l4d2_vomit_collision_fix` 1.1: en Windows el juego revisa los hitboxes desde otros hilos, y el hook del plugin
  corría ahí). Lo usamos de nuevo en vez del viejo `l4d_vomit_trace_patch`: los supervivientes caídos o
  atrapados que ya están vomitados no bloquean el vómito que pasa de largo.
- **Repos de referencia actualizados** (ZoneMod, Harry Potter). Los cambios de Harry son en plugins que no usamos.

## 2026-11-13

- **Caídas del servidor arregladas (creemos):** el arreglo nuevo del vómito de ZoneMod (`l4d2_vomit_collision_fix`)
  tiraba errores justo antes de cada una de las tres caídas de la noche. Volvimos al anterior,
  `l4d_vomit_trace_patch` de Forgetest (los compañeros infectados no bloquean el vómito), con
  `vomit_collide_strict 0` como antes.
- **Menos errores en el log:** frases en español para `bequiet` (el chat de equipo copiado a los espectadores),
  el aviso de tank/witch y el voto de modo de juego; sin ellas SourceMod anotaba un error por la copia de
  SourceTV de cada mensaje.

## 2026-11-11

- **Repos de referencia actualizados.** De ZoneMod: un superviviente estampado por un charger ya no puede
  disparar ni empujar en el instante antes de que empiecen los golpes en el suelo; el arreglo de Ellis/hunter
  también cubre cuando un jugador toma un bot; los objetos ya no ruedan bajo la reja de metal en c10m2;
  varios plugins (`pause` 6.9.2 y `l4d_tank_control_eq` 0.0.30 en nuestras copias parchadas, `bequiet`,
  `l4d2lib`, `ratemonitor`) ya no dejan errores en el log cuando sus comandos se usan desde la consola del
  servidor, y los espectadores ahora pueden ver los rates.
- **MOTD por http** (en el repo del servidor): el navegador del juego no abre https, así que el servidor
  muestra el MOTD desde su propio servidor web chiquito (puerto 27080).
- **Ideas** de modos nuevos (coop grande con dificultad que sube con el grupo, 1v1-3v3, solo hunters,
  práctica, mutación de la semana), tareas del servidor, y L4D2: Outbreak: ver IDEAS.

## 2026-11-08

- **Aviso de tercera persona**: a un jugador que pasan a espectadores por la cámara en tercera persona se le
  dice por qué, qué escribir (`c_thirdpersonshoulder 0`) y cómo volver, en el chat y en pantalla (copia
  parchada de `l4d_thirdpersonshoulderblock`).
- **Expulsiones por cvars de cliente** (`lef_client_cvars` 1.1.0): el mensaje decía "permitido: g" en vez
  del valor permitido; arreglado. Cualquier cvar puede tener su propio mensaje, y `mat_fullbright` dice que
  es trampa.
- **Repos de referencia actualizados** a sus últimas versiones. Harry Potter ahora publica sus plugins solo
  como código, así que 21 de ellos (`l4d_afk_commands`, `cannounce`, el mission manager, las transiciones de
  mapas...) los compila nuestro armado. De ZoneMod 2.9.2: un arreglo nuevo del vómito (los supervivientes
  caídos o atrapados ya no bloquean el vómito que pasa de largo; reemplaza al viejo), pasar pastillas que
  también funciona con supervivientes "en combate", los supervivientes ya no chocan con las escaleras de
  infectados, el chat de voz ya no afecta los sonidos del juego, se bloquea un truco de consola que mostraba
  supervivientes escondidos, en `!pause` los fantasmas no aparecen manteniendo ataque, y arreglos nuevos de
  mapas (Haunted Forest, escaleras de c7m3, Downpour, Amid the Ruins). Sin probar con jugadores todavía.
- **`!pause` siempre vota**, admins incluidos: nuestros amigos son todos admins, así que les pausaba al
  instante sin esperar el voto. Los admins se saltan el voto con forzar pausa en `!admin`.
- **Tank en el 60% de los mapas** (era 50%; la witch sigue en 50%), para partidas más interesantes. La opción
  del medio de `!votes` ahora es "tank 60%, witch 50% (normal)".
- **Cuadro de avisos arreglado**: los avisos de `lef_game_hints` mostraban marcas de color como `{green}` como
  texto en la pantalla.
- **Ataquen juntos** (`lef_game_hints` 1.2.0): una vez por mapa los infectados reciben el consejo, y un smoker,
  hunter, jockey o charger que entró solo y murió rápido recibe un aviso privado. Los boomers y spitters nunca
  cuentan (sacrificarlos para rotar es una táctica), ni las caídas, suicidios, el tank en juego o los
  supervivientes caídos.
- **Ya no se anuncia "empujó" en las jugadas destacadas** (`sm_skill_report_shove 0`): pasa demasiado, era ruido.
- **Modo Taaannnk!! (mutation19)** con el nuevo `lef_tanktime`: un port del Tank!Time! de Merc1less que
  hace jugable en versus la mutación de solo tanks (4 tanks con tiempos de reaparición, los mismos lugares
  de aparición en las dos mitades, lugares malos corregidos, vida extra en finales, `!slayme`). Usa
  Left4DHooks en vez de firmas que se rompían con las actualizaciones del juego, y arregla varios errores
  suyos (se tragaba todos los `!comandos` del chat, entre otros). Sus cambios de mapas solo se activan en
  mutation19, y sus scripts de finales se rehicieron sobre los scripts actuales de Valve para que los otros
  modos queden exactamente como en el juego. Su cambio de c11m3 habría dejado la barricada de combustible
  ardiendo para siempre en todos los modos; arreglado. Sin probar con jugadores todavía.
- **`lef_mode_plugins`**: apaga los plugins de versus que eligen el tank, la clase o los jefes (y los avisos
  de tank) mientras mutation19 está activo, y los vuelve a prender después.
- `tools/make_stripper.py` agrega cambios de mapas que trae un plugin (`plugins/<plugin>/stripper/maps/`).

## 2026-10-08

- **30 segundos para votar al final de una campaña de versus** (`lef_campaigns` 1.1.0): la pantalla final
  del juego (jugar de nuevo / lobby) tenía 12 segundos y nuestro cambio de campaña llegaba a los 12, así que
  nadie podía votar. Ahora el voto dura 30 s; la revancha la hace el juego, elegir el lobby (pantalla final,
  voto de lobby, `!lobby`) se respeta, y si no, empieza la próxima campaña. Leído del `server.dll`; sin probar
  con jugadores todavía.
- **Puntajes mantenidos cuando un admin cambia el mapa** (nuevo `lef_match`): reiniciar el capítulo o elegir un
  mapa de la misma campaña (*Cambiar mapa* de SourceMod, el mission manager, `!votes`) dejaba a los dos equipos
  en 0. Ahora cada equipo recupera sus puntos del inicio de ese capítulo. `!admin` > Comandos de servidor tiene
  **Reiniciar capítulo** y **Volver al lobby** (el mismo mensaje que manda el voto de lobby del juego). Sin probar
  con jugadores todavía.
- **`!admin` ordenado**: expulsar, banear, curar, deshacer daño de equipo, silenciar primero; cegar, drogar y lo
  demás de diversión al final.
- **Las puertas se rompen de un golpe** de los infectados especiales, como en ZoneMod (`z_door_pound_damage 160`,
  por defecto 60).
- **cannounce en español**: con el servidor en español anotaba un error en cada entrada/salida (~220 hasta ahora).
- **Quad caps investigados**: nuestros ajustes ya son iguales a ZoneMod; ver [docs/KNOWLEDGE.es.md](docs/KNOWLEDGE.es.md)
  para revisarlo en una partida.
- Repo del servidor: `start-server.bat` guarda la consola en `console.log` (`-condebug`); hay que borrarlo cada tanto.
- **El repo del servidor usa la config lite:** el repo privado del dueño, [l4d2-server](https://github.com/rats4final/l4d2-server)
  (clonar, `setup.ps1`, `start-server.bat`), ahora tiene el paquete lite y los ajustes propios del servidor,
  en vez de la instalación vieja de ZoneMod. La nueva `tools/sync_server.py` copia un armado nuevo ahí,
  borra los archivos que salieron del paquete y deja en paz los plugins que el dueño apagó. La contraseña
  de RCON y la clave de la API de Steam pasaron a un archivo que git nunca sube (`cfg/secrets_server.cfg`).
- **Base de conocimientos** ([docs/KNOWLEDGE.es.md](docs/KNOWLEDGE.es.md)): cada problema que encontramos, si la
  causa está confirmada o es sospecha, y el arreglo. Nuevo: el kick "Server is enforcing consistency for this
  file", que se arregla teniendo la campaña en la misma ruta en el servidor y en el juego de los jugadores.
- **"No Steam logon" estudiado** ([docs/CONNECTION.es.md](docs/CONNECTION.es.md)): por el código del motor y
  nuestros logs, fue Steam contestando "ticket inválido" para muchos jugadores a la vez, en una ventana de 52
  minutos; lo más probable, la conexión del propio server con Steam. `-condebug` lo mostraría la próxima vez.

## 2026-10-04

- **Guía de conexión** ([docs/CONNECTION.es.md](docs/CONNECTION.es.md)): "No Steam logon", conexiones
  duplicadas y "bogus payload data" cuando el dueño inicia la sala desde la PC del server (sospecha
  fuerte: el juego llega al server por dos caminos; una regla de firewall en la PC del dueño parece
  arreglarlo; falta confirmar).
- **Avisos de la puerta del refugio arreglados** (`lef_saferoom_doors` 1.0.1): decía "se abrió sola"
  siempre y nunca avisaba de la puerta final; ahora nombra al jugador, con los eventos de puertas del juego.
- **Arreglo de "No Steam logon":** el l4dtoolz 2.5.1 de lakwsh viene en el paquete lite con
  `sv_steam_bypass 1`, así los tropiezos de Steam ya no echan a los amigos. Mientras está prendido, los
  SteamID no se verifican con Steam (ver `server.example.cfg`). Sus funciones de lugares y tickrate
  siguen apagadas.
- **Archivos cfg sin tildes:** el juego cortaba las líneas de los cfg en las tildes, así que los
  comentarios en español se ejecutaban como comandos (montones de "Unknown command" en la consola). Todos
  los cfg del juego quedan en ASCII y `build_lite.py` avisa si vuelve una tilde. `sv_allowdownload` va con
  `sm_cvar` (L4D2 lo esconde).
- **Votación de silenciar:** eliges voz, chat o ambos; dura hasta que termina la ronda, como advertencia
  (antes era voz y chat por el resto del mapa).
- **Elegir el tank** en `!votes` (solo el equipo infectado): el compañero elegido recibe el próximo tank, o
  el actual si ya hay uno en juego. Los admins ya tenían `sm_forcepass`, `sm_taketank`, `sm_givetank`.
- **Consejo del tank corregido:** con nuestro control del tank, un jugador tiene 2 barras de control y
  después el tank pasa a un bot.
- **`lef_campaigns` reemplaza a ACS:** la próxima campaña se vota en `!votes` en la pantalla de votación
  del juego (en cualquier momento), `!next` la muestra; sin votación, la siguiente de la lista.
- **Votación de modo de juego** en la pantalla de votación del juego (`!votes` > Cambiar modo de juego),
  con la lista de Vote_Mode; su votación vieja por el chat queda solo para admins.
- **Quad caps** posibles (`l4d2_dominators 0`, como en ZoneMod), a pedido del dueño.
- **Tecla M** (menú de equipos) vuelve a funcionar (`l4d_afk_commands_pressM_block 0`); sigue las mismas
  reglas de balance que `!survivors`/`!infected`.
- **Consejos para el tank:** controles de las rocas (clic derecho / E / R), la barra de control y `!pass`.
- **Mensajes del servidor** reescritos: `!menu`, `!votes`, `!wait`, `!rank`, estadísticas, el panel de
  inicio, consejos del tank.
- **`lef_ranks`:** un ranking por mapas ganados (Elo para equipos), `!rank` y `!top`; la mezcla
  balanceada usa sus puntos cuando un jugador tiene 5 mapas que cuenten (antes, los niveles del roster).
- **c5m5 (puente de The Parish):** ya no aparecen 4 botiquines en el camión junto al tank (ZoneMod los
  pensó como pastillas, con confogl); vuelven los objetos al azar normales del mapa.
- **`!wait`:** cuenta regresiva 3-2-1 con los pitidos de Ready-Up al terminar la espera; en el primer mapa
  de una campaña (sin refugio) quien se aleja mientras se espera vuelve teletransportado a donde estaba
  (congelar es una opción), por eso ahí no funcionaba.
- **Recordatorios del tank** (`lef_boss_spawns`): cada 2 minutos mientras falta el tank, y un aviso
  cuando los sobrevivientes están a 5% o menos.
- **Sonido de aparición de la witch** cambiado por su propia música: usaba el mismo sonido que el aviso
  del tank.
- **Todas las jugadas destacadas** (skeets, crowns, deadstops, pops...) se muestran en el chat.

## 2026-10-03

- **Corrección (primera noche con jugadores):**
  - El aviso de witch de Harry no tenía su archivo de traducción en el paquete: el armador no entendía
    nombres de archivo unidos con el operador `...` de SourcePawn. Ahora sí (ningún otro plugin estaba
    afectado).
  - El recordatorio del tank horde monitor usaba dos colores de equipo (`{red}` y `{blue}`), y la
    librería de colores no lo permite; ahora `{red}` y `{olive}`.
  - `l4d2_playstats` se pasaba de su espacio para la consola después de una sesión larga con muchos
    jugadores entrando y saliendo. Copia parchada con lugar para 32 bloques en vez de 10.
- **Vómito del boomer:** `vomit_collide_strict 0`. `l4d_vomit_trace_patch` hacía que el vómito necesitara
  el hitbox exacto del sobreviviente (elección de ZoneMod); los jugadores sentían que llegaba menos lejos.
  Su arreglo de los infectados que bloqueaban el vómito se mantiene.
- **Apagado** por ahora `boomer_horde_equalizer_refactored`: el dueño sospecha que algo hace mal.
- **Quitado** el `Dynamic_Light` de Silvers (la luz extra donde apuntan las linternas de los
  sobrevivientes), a pedido del dueño.
- **Tus propios ajustes:** `cfg/lefordianos/custom.cfg` se ejecuta al final de `common.cfg` en cada mapa,
  así sus valores ganan sobre server.cfg y las configs de los plugins; las actualizaciones solo traen
  `custom.example.cfg`.
- **Transiciones de mapas** (`l4d2_map_transitions` + `l4d2_transition_info_fix` de Harry Potter) para
  unir campañas en versus.
- **Corrección (primera prueba en el servidor):** 20 plugins de correcciones no cargaban porque sus
  archivos de gamedata no estaban en el paquete: el armador solo encontraba la gamedata cargada a la
  antigua (`LoadGameConfigFile`), no la forma nueva `new GameData(...)`. Ahora encuentra las dos.
- **Corrección:** `l4d_afk_commands` necesita una extensión Actions más nueva que la del repo competitivo;
  el paquete ahora trae Actions 3.9.2 (mantiene todas las funciones anteriores).
- **Corrección:** `l4d2_survivor_mourn_fix` necesita `sceneprocessor`; ahora está incluido.
- **Corrección (segunda prueba en el servidor):**
  - `pause` tiraba errores cada segundo durante la pausa: necesita `sv_maxplayers`, que solo existe con
    l4dtoolz. Copia parchada en `plugins/pause`.
  - `si_class_announce` llamaba a Ready-Up sin revisar que estuviera cargado. Copia parchada en
    `plugins/si_class_announce`.
  - `lerpmonitor` permitía como máximo 67 ms (un valor para 100 tick), así que quien tenía el lerp por
    defecto del juego (100 ms) iba a espectadores. Ahora hasta 100 ms.
  - Los jugadores con Steam en "Español - Latinoamérica" veían todo en inglés: SourceMod lo trata como
    otro idioma (`las`). Ahora cada traducción en español del paquete también lo cubre.
- **Panel de inicio:** muestra las clases iniciales del equipo infectado; se queda 15 s después de que los
  sobrevivientes salen del refugio y se esconde con el primer golpe de un infectado (hasta 60 s).
- **Se anuncia cuando aparece una witch** (`tank_witch_spawn_notify` de Harry Potter).
- La opción **Próxima campaña** de `!votes` y `!menu` solo aparece en los mapas finales: ACS solo permite
  esa votación ahí y en otros mapas respondía "solo en un mapa final" (clave `"finale_only"`). Para
  cambiar de campaña a mitad, sigue `!votes` > Cambiar mapa.
- **ACS en español:** solo traía inglés, chino, francés y ruso; agregamos español (y español
  latinoamericano).
- **Corrección:** los ajustes cambiados por votación o admin (modo T1, probabilidad de tank/witch, tank
  horde monitor, voz entre equipos) se deshacían en el mapa siguiente, porque cada cambio de mapa vuelve a
  ejecutar las configs. Ahora duran hasta que el servidor se vacía (clave `"persist"` de `lef_votes`, y el
  propio `lef_t1_mode`).
- **Config lite:** addons del workshop de los jugadores apagados para todos (`l4d2_addons_eclipse 0` en
  `common.cfg`).
- **Config lite:** un `server.cfg` de ejemplo (a partir del del repo competitivo y del de Harry Potter,
  revisado con la wiki de Valve) y `test_bots.cfg` / `test_off.cfg` para probar solo con bots.

## 2026-10-02

### Plugins nuevos
- **`lef_round_start`**: panel de inicio de ronda (dónde sale tank/witch, equipos, comandos) y `!wait`,
  una votación que mantiene cerrado el refugio hasta que entre un amigo. `+1` en el chat solo da un
  consejo privado. Sin Ready-Up.
- **`lef_game_hints`**: solo avisos, para rushear, quedarse atrás y guardar un infectado mucho tiempo.
  Consejos para quien pasa a ser tank (o recibe el tank).
- **`lef_bot_protect`**: los bots sobrevivientes reciben 15% menos daño de los jugadores infectados,
  para que no sean muertes gratis.
- **`lef_steam_bans`**: avisa a los admins de los baneos VAC, de juego y de comunidad de quien entra
  (solo baneos, sin horas). Usa REST in Pawn y una clave de la API web de Steam.
- **`lef_votes`**:
  - `!votes` desde un archivo de config: mapas, equipos, expulsar con baneo de 5 minutos (como en
    vanilla), AFK, silenciar, reglas, pausa solo por votación;
  - una categoría *Lefordianos* en `!admin`;
  - después de cada votación, la lista de quién votó Sí y No;
  - la votación de próxima campaña de ACS se abre en los mapas finales.
- **`lef_menu`**: `!menu` con todos los comandos para jugadores del servidor.
- **`lef_client_cvars`**: expulsa a quien tenga cvars de cliente que dan ventaja (brillo total, sin
  niebla...), la lista de 59 cvars de ZoneMod, sin confogl.
- **`lef_saferoom_doors`**: quién abrió la puerta del refugio inicial, quién cerró la del final dejando
  compañeros afuera.
- **`lef_t1_mode`**: modo de solo armas T1 que se prende y apaga (votación, admin o cvar).
- **`lef_karma_sounds`**: sonidos propios en los karma kills (esperando los archivos de sonido).

### Cambios
- **`lef_teams_panel`**:
  - mezcla balanceada, con un roster de SteamID y niveles;
  - les dice a los que entran y a los espectadores cómo emparejar los equipos.
- **`l4d2_tank_horde_monitor`** (parchado): interruptor y recordatorio de la regla; instalado apagado.

### Config lite
- Armada: 177 plugins para Windows y Linux.
- **Ajustes:**
  - valores de ZoneMod en los plugins de juego elegidos;
  - 50% de probabilidad de tank y 50% de witch por mapa;
  - nadie puede unirse al equipo que ya tiene más humanos;
  - ACS anuncia su votación en el chat.
- **Archivos de mapas:**
  - configs de Stripper generadas desde las de ZoneMod, sin los reworks especiales y algunos cambios
    globales;
  - configs por modo de juego con el `gamemode-based_configs` de Harry Potter.
- **Plugins de otras fuentes:**
  - antitrampas: SMAC y Little Anti-Cheat (srcdslab), LAC solo registrando;
  - extensión REST in Pawn.

### Herramientas y documentación
- **Herramientas:** de armado en Python para Windows y Linux: compilador fijo de SourceMod 1.12, repos
  de referencia fijados, extensiones fijadas, armador del paquete lite, generador de Stripper.
- **Documentación:** créditos de cada fuente; documentos en inglés y español; guía de FastDL; AGENTS.md
  para sesiones de IA.
- **Referencias:** plugins de AlliedModders importados (Mart, NoroHime, Silvers, pan0s). Repos de
  AoC-Gamers revisados.

## 2026-10-01

- **Inicio del repo.** Lectura de los repos de referencia; lista de ideas; lista bilingüe de plugins
  para la config lite.
- **`lef_teams_panel`**: reescritura del Players Panel de -=BwA=- Jester (`!teams`, `!swapwith`, menú
  de admin Team Management).
- **`lef_boss_spawns`**:
  - probabilidad de tank/witch por mapa, igual para los dos equipos;
  - mismos lugares en las dos mitades;
  - % anunciados.
- **`lef_score_info`**: `!score` explica el puntaje de versus (cuánto vale el mapa, la diferencia, lo
  que falta).
- **`lef_comeback_bonus`**: un bono para el equipo que va perdiendo (hecho, no está en el paquete lite).
- **`lef_admin_restore`**: `!heal` y `!restore` para deshacer el griefing (daño de equipo, derribos,
  objetos perdidos).
- **`l4d_tank_control_eq`**: parchado para funcionar sin Ready-Up.
