[English](BENEFITS.md)

# Qué te da la config lite

Un resumen simple de qué cambia en el servidor y por qué es mejor, agrupado según quién lo nota. Cada
plugin, uno por uno, está en [configs/lite/PLUGINS.md](../configs/lite/PLUGINS.md); qué se hizo y cuándo
está en [CHANGELOG.es.md](../CHANGELOG.es.md).

La regla detrás de cada elección: **versus vanilla, sin sus bugs ni molestias**. Los pocos cambios de
balance que elegimos a propósito están al final.

## Partidas justas

- **Mismo tank y witch para los dos equipos** (`lef_boss_spawns`): cada mapa sortea una vez si hay tank
  y/o witch (tank 60%, witch 50% por defecto), y el segundo equipo recibe la misma respuesta **en el mismo
  lugar**. En vanilla un equipo podía tener el tank antes de una caída y el otro después.
- **Todos saben dónde salen**: el panel de inicio y el chat muestran "Tank: 63%, Witch: no hay", así el
  primer equipo no se sorprende con algo que el segundo ya sabe que viene.
- **Misma ruta de escape, mismos autos con alarma y mismas clases de primer golpe de los infectados para
  los dos equipos** (correcciones del repo competitivo).
- **Turnos de tank en orden** (`l4d_tank_control_eq`) y el tank se puede pasar a un compañero que lo
  quiera (`l4d_tank_pass`): `!pedirtank` se lo pide al que lo tiene, que ve un menú grande en pantalla; al
  nuevo tank se le avisa en grande, todo tank recibe un aviso antes de que se acabe su barra de control, y al
  próximo tank se le dice que se prepare cuando los supervivientes se acercan al lugar del tank (`lef_tank_help`).
- **Equipos parejos**:
  - nadie puede unirse al equipo que ya tiene más humanos;
  - a los que entran y a los espectadores se les dice dónde hacen falta;
  - `!wait` mantiene cerrado el refugio hasta que entre un amigo;
  - una **mezcla balanceada** reparte a los habituales por igual.
- **Un ranking** (`!rank`, `!top`) por mapas ganados, que la mezcla balanceada usa cuando los jugadores
  tienen algunos mapas.
- **Los bots no son muertes gratis**: los bots sobrevivientes reciben 15% menos daño de los jugadores
  infectados.

## Menos bugs y exploits

Unas 80 correcciones del repo competitivo (el `generalfixes` de ZoneMod), Harry Potter, MoYu, Lux y
Silvers. Algunas que los jugadores van a notar:
- **Empujones, tambaleos y levantarse**: funcionan siempre igual, como la dirección del empujón, la del
  tambaleo y cómo se levanta Ellis.
- **Habilidades de los infectados**: las lenguas no se cortan ni flotan; chargers, jockeys y boomers
  pierden una docena de bugs.
- **Tank**: el tank no se congela; las rocas y golpes pegan a quien deben; los finales no se saltan
  etapas de tank.
- **Witch**: mantiene su objetivo correcto y no se traba.
- **Desfibriladores y objetos**: los desfibriladores no fallan; las pastillas mal pasadas vuelven; las
  armas no se pueden sacar de más.
- **Exploits bloqueados**: saltos cohete, teletransportes de fantasma, daño después de cambiar de
  equipo, granadas infinitas, revivir en el aire, el spam de deadstop después del jockey, y otros.
- **Estabilidad del servidor**: arreglos de crasheos, desbordes de buffer que reseteaban cvars sin
  avisar, spam de consola.

## Información mientras juegas

- `!score` explica el puntaje: cuánto vale este mapa, la diferencia y lo que todavía se puede.
- Reporte de daño al tank, MVP de sobrevivientes y estadísticas al final de cada ronda.
- **Quién hizo qué**: quién tiró una molotov o una bilis, quién explotó un bidón, quién desplegó munición,
  quién abrió el refugio y quién lo cerró dejando compañeros afuera, karma kills, qué compañero te llenó
  de bilis, quién activó la alarma en Dead Center 3.
- **Contador de adrenalina**: cuántos segundos de adrenalina te quedan.
- Un infectado que se cae y vuelve en la misma ronda conserva su daño en el resumen de la ronda.
- **Aparición de witches**: se anuncia en el chat con su propio sonido (la música de la witch), distinto
  al del tank.
- **Recordatorios del tank**: mientras falta el tank, el chat recuerda dónde aparece cada 2 minutos, y
  avisa cuando los sobrevivientes se acercan.
- **Jugadas destacadas** en el chat: skeets, crowns, deadstops, pops, levels, death charges y más.
- **Quién votó**: después de cada votación, la lista de quién votó Sí y quién votó No.
- **Avisos, nunca castigos**: avisos a los que rushean, a los que se quedan atrás y a los infectados
  guardados mucho tiempo, y consejos para los que juegan de tank.

## Más fácil para todos

- **Inglés y español en todo**: los menús y mensajes siguen el idioma del juego de cada jugador, incluido
  el "Español - Latinoamérica" de Steam.

- **`!menu`**: todos los comandos para jugadores en un solo lugar, para que nadie tenga que memorizarlos.
- **Atajos en español** (`lef_aliases`): `!equipos`, `!pasar`, `!votar`, `!pausa`, `!listo`... hacen lo de
  los comandos de siempre; `!atajos` los muestra.
- **`!bug` e `!idea`** (`lef_reports`): reportar un error o proponer una idea desde el juego. Llega al foro
  de reportes de Discord con el mapa, la hora y el puntaje, así los admins lo encuentran.
- **Novedades** (`lef_news`): después de una actualización, cada jugador ve lo nuevo una vez en el chat;
  `!novedades` lo muestra otra vez. El mismo texto va a Discord.
- **`!marcar`** (`l4d2_item_hint`, también Shift+E o el comando de voz "Mira"): marca un arma, objeto, lugar, la
  witch o un compañero para que tu equipo lo vea brillar.
- **Avisos de conexión** (`lef_net_warn`): si tu conexión sigue perdiendo datos o con lag, te avisa en privado
  qué pasa y cómo arreglarlo; `!conexion` muestra tus números.
- **Las mismas armas al azar para los dos equipos** (`lef_weapon_spawns`).
- **Las pastillas que te pasan no te cambian el arma** (`l4d2_pickup`).
- **El lugar de un habitual lo espera si se le cierra el juego** (`lef_crash_slots`): por 5 minutos nadie más puede ocuparlo.
- **Top 10 en la página de bienvenida** (MOTD), actualizado después de cada mapa (`lef_ranks`).
- **`!votes`**: la pantalla de votación del propio juego para:
  - cambiar de mapa, reiniciar, elegir la próxima campaña;
  - mezclar o balancear equipos;
  - expulsar a un troll (con baneo de 5 minutos, como en vanilla);
  - mover a un AFK, silenciar la voz, el chat o ambos de alguien hasta que termine la ronda;
  - prender o apagar el modo T1, subir o bajar la probabilidad de tank/witch;
  - la voz entre equipos;
  - pausar (solo por votación, así los randoms no abusan).
- **Unirse a equipos**: `!survivors`, `!infected`, `!afk` con reglas razonables contra abusos. Los
  espectadores siguen de espectadores entre mapas.
- **Sin escenas de introducción** en los primeros mapas; **rotación de campañas**, con la próxima
  campaña votada en la pantalla de votación del juego (`!votes`) y mostrada con `!next`.
- **Quad caps** posibles (cuatro infectados que agarran a la vez), como en ZoneMod: un cambio elegido.
- **Modo Taaannnk!!** (mutation19, se vota en `!votes` > modo de juego): todos los infectados son tanks,
  hecho jugable para versus (Tank!Time!): tiempos de reaparición, los mismos lugares de tank en las dos
  mitades, `!slayme` estando caído. Los plugins de tank/jefes de versus se hacen a un lado mientras corre.
- Pasar pastillas con Recargar; los objetos golpeables brillan mientras hay tank; los cadáveres de los
  comunes desaparecen.
- **Gorros de Santa** por las fiestas (cada uno puede quitarse el suyo con `!gorro`).
- Las canciones de la rocola del juego suenan en los ascensores y en el ferry de Swamp Fever.
- **Bots más listos**: no van a revivir a nadie si hay un tank o un infectado especial cerca; siguen con su
  arma en vez de la pistola, usan el arma cuerpo a cuerpo contra la horda, esperan a que no haya infectados
  cerca para curarse (botiquín con menos de 30 de vida, pastillas con menos de 50), salen del fuego y del
  ácido, esquivan rocas, al charger y el escupitajo, se alejan de la witch y recogen la M60.
  Los especiales bot ya no se traban en las escaleras.
- **Estado del servidor en Discord**: un mensaje con el mapa, quién juega y el puntaje, mientras está prendido.
- **¿PC lenta?** Una guía en `/rendimiento` en la página del servidor (net_graph, opciones de video, un
  autoexec), y sin luces dinámicas extra de plugins.

## Para los admins

- **`!admin`** tiene:
  - *Team Management*: mover, intercambiar, invertir, mezclar, mezcla balanceada, restaurar los equipos
    de la ronda pasada;
  - *Lefordianos*: hacer cualquier opción de votación al instante, forzar pausa/quitar pausa, aprobar o
    cancelar una votación;
  - *Comandos de servidor*: reiniciar el capítulo o mandar a todos al lobby;
  - lo útil primero (expulsar, banear, curar, deshacer daño de equipo, silenciar...), lo de diversión (cegar,
    drogar...) al final.
- **Cambiar el mapa dentro de la campaña mantiene los puntajes** (reiniciar capítulo, *Cambiar mapa*,
  mission manager).
- **`!heal` / `!restore`** deshacen el griefing: daño de equipo, derribos, muertes por compañeros y
  objetos perdidos. **`!revivir`** trae de vuelta a quien se mató solo, con lo que tenía, así no hay que
  reiniciar el capítulo; a los admins se les avisa cuando un superviviente muere solo, y otra vez si el mismo
  jugador lo repite. Sin admins conectados, los supervivientes pueden votar revivirlo (`!votar` > Revivir).
- Ajustes por modo de juego en archivos simples (`cfg/sourcemod/gamemode_cvars/<modo>.cfg`), sin
  confogl.
- Mensajes del servidor y de conexión, con traducciones.

## Antitrampas

- **SMAC** y **Little Anti-Cheat** (Little Anti-Cheat al principio solo registra).
- **Ajustes del cliente**: revisa los 59 ajustes del cliente que revisa ZoneMod (brillo total, sin
  niebla, cambios a la linterna...).
- **Espiar y wallhacks**: bloquea mirar en tercera persona y el wallhack "mat_hack", y oculta a los
  infectados fantasma de los wallhacks.
- **Addons del workshop apagados** para todos (`l4d2_addons_eclipse 0`): algunos dan ventaja (mapas más
  claros, props transparentes). Los jugadores pierden sus skins en este servidor.
- **Baneos de Steam**: avisa a los admins cuando alguien que entra tiene baneos VAC, de juego o de
  comunidad. Solo mira baneos: ni horas ni perfil.
- **Sin más expulsiones por "No Steam logon"**: `sv_steam_bypass 1` de l4dtoolz deja entrar a los
  jugadores cuando Steam no logra confirmarlos. El precio: los SteamID no se verifican con Steam, así
  que un cliente trucho podría hacerse pasar por un admin, y los chequeos de baneos de arriba se pueden
  engañar.

## Cambios de balance que elegimos a propósito

Estos cambian vanilla, así que se listan con honestidad. Cada uno se puede apagar en `PLUGINS.md` o en
su config:
- **Probabilidad de tank y witch**: tank 60%, witch 50% por mapa, igual para los dos equipos (vanilla usa sus propias
  probabilidades).
- **Bots sobrevivientes**: reciben 15% menos daño de los jugadores infectados.
- **Tomar un bot al morir** (`bot_takeover`, para 3v3 con un bot): un superviviente muerto puede mirar al bot
  libre, pulsar Usar (E) y confirmar para jugar con él. En el versus vanilla los muertos solo miran.
- **Todas las armas cuerpo a cuerpo en todos los mapas**, con el escudo antidisturbios (en vanilla cada
  campaña tiene las suyas).
- **Probabilidades de armas más parejas** (`lef_weapon_spawns`): los lugares al azar dan menos AK y
  francotiradores militares y más MP5, SG552, Scout y AWP, y un cuarto de las escopetas de "cualquier nivel 2"
  pasa a ser rifle. El tipo de arma de cada lugar sigue como en vanilla.
- **Elecciones de juego de ZoneMod**:
  - sin bunny-hop, jockeys más ruidosos, orden fijo de aparición de infectados, sin spitter mientras hay
    tank;
  - los infectados recuperan vida al desaparecer;
  - autos con alarma iguales;
  - quad caps posibles (`l4d2_dominators 0`);
  - los infectados especiales rompen una puerta de un golpe (`z_door_pound_damage 160`);
  - una horda forzada si los infectados esperan demasiado para atacar;
  - algunos ajustes del tank.
- **Cambios de mapas**: las correcciones de mapas de Stripper de ZoneMod (exploits bloqueados, lugares
  donde trabarse, algunos props y objetos) y, desde el 2026-12-13, la mayoría de sus cambios de rutas (Dark
  Carnival, Plank Country, Return to Town, Riverbank, The Barge, The Apartments, The Turnpike, The Train Station).
  Quedan como vanilla: el ascensor de Hotel, la ruta al azar del Mall, The Bridge sin rejas. Los tanks y
  witches programados se mantienen. The Park ya no es "el mapa de los botiquines" (`lef_map_cvars`).
