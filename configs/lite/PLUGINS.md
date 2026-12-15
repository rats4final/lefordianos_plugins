# Lite config: plugin picker · Config lite: selector de plugins

> **Built:** the ticked plugins are packaged by `tools/build_lite.py` from [manifest.txt](manifest.txt);
> install steps in [INSTALL.md](INSTALL.md). If you tick/untick something here, update the manifest too.
> *ES: **Armado:** los plugins marcados los empaqueta `tools/build_lite.py` desde [manifest.txt](manifest.txt);
> los pasos de instalación están en [INSTALL.es.md](INSTALL.es.md). Si marcas/desmarcas algo acá, actualiza
> también el manifest.*

> One file in both languages, so the ticks stay in one place. Each item has the English line first
> and the Spanish line (*ES*) under it.
> Un solo archivo en ambos idiomas, para que las marcas estén en un solo lugar. Cada ítem tiene
> primero la línea en inglés y debajo la línea en español (*ES*).

Tick what you want (`[x]`), untick what you don't (`[ ]`). My suggestions are pre-ticked: bug fixes
and quality-of-life are on, anything that **changes how the game plays** is off.
*ES: Marca lo que quieras (`[x]`) y desmarca lo que no (`[ ]`). Mis sugerencias ya vienen marcadas:
las correcciones de bugs y las mejoras de comodidad están activadas; todo lo que **cambia cómo se
juega** está desactivado.*

How to read the notes · *Cómo leer las notas*:
- **needs X**: requires another plugin or extension to be installed (they ship with the competitive repo).
  *ES: **needs X** = necesita otro plugin o extensión instalado (vienen con el repo competitivo).*
- **ZoneMod tunes it**: ZoneMod changes this plugin's settings. In the lite config we'd use the
  plugin's own defaults unless you say otherwise; the note says what the default does.
  *ES: **ZoneMod tunes it** = ZoneMod cambia la configuración de este plugin. En la config lite
  usaríamos los valores por defecto del plugin salvo que digas lo contrario; la nota dice qué hace
  el valor por defecto.*
- Where it lives: `optional/`, `fixes/`, `anticheat/` = `L4D2-Competitive-Rework/addons/sourcemod/plugins/<folder>/`;
  **Harry** = `L4D1_2-Plugins` (comes compiled); **MoYu** = `MoYu_Server_Stupid_Plugins/The Last Stand`
  (source only, we'd compile it with `build.sh`).
  *ES: Dónde está: `optional/`, `fixes/`, `anticheat/` = `L4D2-Competitive-Rework/addons/sourcemod/plugins/<carpeta>/`;
  **Harry** = `L4D1_2-Plugins` (ya viene compilado); **MoYu** = `MoYu_Server_Stupid_Plugins/The Last Stand`
  (solo código fuente, lo compilaríamos con `build.sh`).*

---

## 1. Required base (always on) · Base requerida (siempre activa)

- [x] `left4dhooks`: the library almost everything below uses.
  *ES: la librería que usa casi todo lo de abajo.*
- [x] Extensions from the competitive repo: `sourcescramble`, `collisionhook`, `actions`,
      `builtinvotes`. Several fixes need one of these; installing all four is simplest.
  *ES: extensiones del repo competitivo. Varias correcciones necesitan alguna; instalar las cuatro es lo más simple.*
- [x] `optional/l4d2lib`: helper library used by a few plugins.
  *ES: librería auxiliar que usan algunos plugins.*
- [x] SourceMod's base plugins: admin menu, bans, basic commands, comms, player commands, fun commands.
  *ES: plugins base de SourceMod: menú de admin, baneos, comandos básicos, chat/voz, comandos de jugador, comandos divertidos.*
- [x] **`lef_teams_panel`** (ours): `!teams`, `!swapwith`, Team Management admin menu.
  *ES: (nuestro) `!teams`, `!swapwith` y el menú de admin "Gestión de equipos".*

## 2. Bug fixes (from the competitive repo's `generalfixes.cfg`) · Correcciones de bugs (del `generalfixes.cfg` del repo competitivo)

These fix engine/game bugs and keep the vanilla behaviour the game *meant* to have.
*ES: Corrigen bugs del motor/juego y mantienen el comportamiento vanilla que el juego *debería* tener.*

**Crashes, server stability, console · Crasheos, estabilidad del servidor, consola**
- [x] `fixes/l4d2_null_cusercmd_fix`: prevents a lag-compensation server crash. *needs sourcescramble*
  *ES: evita un crasheo del servidor relacionado con la compensación de lag.*
- [x] `fixes/l4d2_hltv_crash_fix`: blocks an exploit that crashes servers.
  *ES: bloquea un exploit que crashea servidores.*
- [x] `fixes/command_buffer`: fixes "Cbuf_AddText: buffer overflow", which makes cvars silently reset to defaults.
  *ES: corrige "Cbuf_AddText: buffer overflow", que hace que los cvars vuelvan a su valor por defecto sin avisar.*
- [x] `fixes/l4d2_script_cmd_swap`: safer replacement for the `script` command.
  *ES: reemplazo más seguro del comando `script`.*
- [x] `fixes/l4d_console_spam`: hides useless errors in the server console.
  *ES: oculta errores inútiles en la consola del servidor.*
- [x] `fixes/sv_consistency_fix`: fixes several `sv_consistency` issues.
  *ES: corrige varios problemas de `sv_consistency`.*
- [x] `fixes/l4d2_fix_changelevel`: fixes problems when the map is changed by command/vote.
  *ES: corrige problemas al cambiar de mapa por comando o votación.*
- [x] `fixes/l4d_votepoll_fix`: correct number of eligible voters in votes.
  *ES: cuenta bien cuántos jugadores pueden votar.*
- [x] `fixes/bequiet`: hides "X changed name" / cvar-change spam, and stops spectators' chat
      reaching players during the round.
  *ES: oculta el spam de "X cambió de nombre" y cambios de cvars, y evita que el chat de los
  espectadores llegue a los jugadores durante la ronda.*
- [x] `fixes/l4d_skip_intro`: skip the intro cutscene on first maps so everyone can move right away.
  *ES: salta la escena de introducción en los primeros mapas para que todos se puedan mover de inmediato.*
- [ ] `fixes/TickrateFixes`: fixes door speed, fall damage, etc. **Only needed on 60/100 tick servers.**
  *ES: corrige velocidad de puertas, daño por caída, etc. **Solo hace falta en servidores de 60/100 tick.***
- [ ] `fixes/l4d2_pistol_delay`: caps dual-pistol fire rate. **Only needed on high tickrate.**
  *ES: limita la cadencia de las pistolas dobles. **Solo hace falta con tickrate alto.***

**Survivors · Supervivientes**
- [x] `fixes/firebulletsfix`: bullets come from the right spot (fixes shoot position).
  *ES: las balas salen del lugar correcto (corrige la posición de disparo).*
- [ ] `fixes/fix_fastmelee`: fixes melee swinging faster than it should.
  *ES: corrige el arma cuerpo a cuerpo golpeando más rápido de lo debido.*
- [x] `fixes/l4d2_melee_damage_control`: melee applies the correct damage to infected.
  *ES: el cuerpo a cuerpo hace el daño correcto a los infectados.*
- [ ] `fixes/l4d2_incap_fire_fix`: incapped survivors can shoot normally while holding shove.
  *ES: los supervivientes caídos pueden disparar normal mientras mantienen el empujón.*
- [x] `fixes/l4d2_sg552_zoom_fix`: SG552 zoom no longer gets the camera stuck.
  *ES: el zoom de la SG552 ya no traba la cámara.*
- [x] `fixes/weapon_spawn_duplicate_fix`: weapon spawns can't be looted past their count.
  *ES: no se pueden sacar más armas de un punto de las que tiene.*
- [x] `fixes/l4d_fix_rocket_jump`: some surfaces no longer launch survivors into the air.
  *ES: algunas superficies ya no lanzan a los supervivientes por el aire.*
- [x] `fixes/l4d_fix_stagger_dir`: survivors get staggered in the right direction.
  *ES: los supervivientes se tambalean hacia la dirección correcta.*
- [x] `fixes/l4d2_shove_fix`: fixes shove direction. *needs actions*
  *ES: corrige la dirección del empujón.*
- [x] `fixes/l4d_fix_common_shove`: commons can be shoved while crouching/falling/landing. *needs actions*
  *ES: se puede empujar a los infectados comunes mientras se agachan, caen o aterrizan.*
- [x] `fixes/l4d2_ellis_hunter_bandaid_fix`: Ellis' get-up after a hunter matches the other survivors.
  *ES: Ellis tarda lo mismo que los demás en levantarse después de un hunter.*
- [x] `fixes/l4d_fix_deathfall_cam`: death-fall cameras can't lock your view permanently.
  *ES: las cámaras de caída mortal ya no te dejan la vista trabada para siempre.*
- [x] `optional/nodeathcamskip`: can't skip your death timer by going spectator.
  *ES: no puedes saltarte el tiempo de muerte pasándote a espectador.*
- [x] `optional/l4d_return_thrown_items`: pills/adrenaline you tried to pass come back if the pass failed.
  *ES: si fallas al pasar pastillas/adrenalina, te las devuelve.*

**Special Infected · Infectados especiales**
- [x] `fixes/l4d2_ai_damagefix`: AI SI take and deal damage like human SI.
  *ES: los SI controlados por la IA reciben y hacen daño igual que los humanos.*
- [x] `fixes/l4d_backjump_fix`: hunters can pounce off non-static props.
  *ES: los hunters pueden saltar desde objetos que no son fijos.*
- [x] `fixes/l4d2_no_post_jockey_deadstops`: blocks the melee-spam deadstop exploit after a jockey ride.
  *ES: bloquea el exploit de spamear golpes para hacer deadstop después de un jockey.*
- [x] `fixes/l4d2_jockeyed_ladder_fix`: jockeyed survivors stop sliding down ladders. *needs collisionhook*
  *ES: los supervivientes montados por un jockey dejan de resbalar por las escaleras.*
- [x] `fixes/l4d2_jockey_hitbox_fix`: correct jockey hitbox while riding.
  *ES: hitbox correcta del jockey mientras monta.*
- [x] `fixes/l4d2_boomer_shenanigans`: boomers can't vomit while staggered by a shove.
  *ES: los boomers no pueden vomitar mientras están aturdidos por un empujón.*
- [x] `fixes/l4d2_boomer_ladder_fix`: boomer-on-ladder bug. *needs sourcescramble*
  *ES: bug del boomer en escaleras.*
- [x] `fixes/l4d2_vomit_collision_fix`: downed or pinned survivors who are already covered don't block
  vomit aimed past them. Replaced `l4d_vomit_trace_patch` in ZoneMod 2.9.2 (2026-11). Version 1.0 crashed
  Windows servers; 1.1 fixes it (our report, ZoneMod #1036).
  *ES: los supervivientes caídos o atrapados que ya están vomitados no bloquean el vómito que pasa de
  largo. Reemplazó a `l4d_vomit_trace_patch` en ZoneMod 2.9.2. La versión 1.0 tumbaba los servidores
  Windows; la 1.1 lo arregla (nuestro reporte, ZoneMod #1036).*
- [x] `fixes/l4d2_fix_ladder_collision`: survivors don't collide with the infected-only ladders. *Added 2026-11-08.*
  *ES: los supervivientes no chocan con las escaleras que son solo para infectados.*
- [x] `fixes/l4d2_fullupdate_fix`: blocks a console trick (full update, also used by demo recording) that
  showed hidden survivors' glows and cleared smoker clouds early. *Added 2026-11-08.*
  *ES: bloquea un truco de consola (full update, que también usa la grabación de demos) que mostraba el
  brillo de supervivientes escondidos y borraba antes la nube del smoker.*
- [x] `fixes/l4d2_voice_mechanics_fix`: in-game voice chat stops affecting game mechanics and audio. *Added 2026-11-08.*
  *ES: el chat de voz del juego deja de afectar mecánicas y sonidos.*
- [x] `fixes/l4d_tongue_bend_fix`: tongues don't break for "bending too many times".
  *ES: las lenguas no se cortan por "doblarse demasiadas veces".*
- [x] `fixes/l4d_tongue_block_fix`: infected teammates don't block a tongue. *needs collisionhook, sourcescramble*
  *ES: los compañeros infectados no bloquean la lengua.*
- [x] `fixes/l4d_tongue_float_fix`: fixes instant-choke "floating" pulls.
  *ES: corrige los jalones que dejan al superviviente "flotando" y ahorcado al instante.*
- [x] `fixes/l4d2_fix_rocket_pull`: smoker pulls don't launch survivors upward.
  *ES: los jalones del smoker no lanzan a los supervivientes hacia arriba.*
- [x] `fixes/l4d2_charge_target_fix`: several charger target bugs.
  *ES: varios bugs de objetivo del charger.*
- [x] `fixes/l4d2_spit_cooldown_frozen_fix`: spit cooldown no longer gets stuck.
  *ES: el tiempo de recarga del escupitajo ya no se traba.*
- [x] `fixes/l4d2_spit_spread_patch`: fixes spit spreading wrongly. *needs sourcescramble, collisionhook. ZoneMod tunes it: default = no spit spread in saferooms, as vanilla intends.*
  *ES: corrige el ácido esparciéndose mal. Por defecto no se esparce en los cuartos seguros, como pretende el juego vanilla.*
- [x] `fixes/l4d_fix_shove_duration`: SI don't get shoved by "nothing".
  *ES: los SI no reciben empujones de "la nada".*
- [ ] `fixes/l4d_fix_saferoom_ghostspawn`: ghosts can't spawn inside the saferoom.
  *ES: los fantasmas no pueden aparecer dentro del cuarto seguro.*
- [x] `fixes/l4d_fix_finale_breakable`: SI can break finale-area props before the finale. *needs sourcescramble*
  *ES: los SI pueden romper objetos de la zona del final antes de que empiece.*
- [x] `fixes/l4d2_fix_firsthit`: SI first-hit classes stay consistent between halves.
  *ES: las clases de SI del primer ataque son las mismas en ambas mitades.*

**Tank and props · Tank y objetos**
- [x] `fixes/frozen_tank_fix`: tanks don't stay frozen in place.
  *ES: los tanks no se quedan congelados en su lugar.*
- [x] `fixes/l4d_fix_punch_block`: commons don't block tank punches. *needs sourcescramble, collisionhook*
  *ES: los comunes no bloquean los golpes del tank.*
- [x] `fixes/l4d2_rock_trace_unblock`: SI don't block the rock hit check. *needs sourcescramble*
  *ES: los SI no bloquean la detección de impacto de la roca.*
- [x] `fixes/l4d2_fix_tank_rock_handoff`: cancels a half-thrown rock when tank control passes.
  *ES: cancela una roca a medio lanzar cuando el control del tank pasa a otro.*
- [x] `fixes/l4d2_tank_spawn_antirock_protect`: a new tank player isn't hit by a stray rock at spawn.
  *ES: el nuevo jugador tank no recibe una roca perdida al aparecer.*
- [x] `fixes/l4d2_scripted_tank_stage_fix`: finales don't skip tank stages.
  *ES: los finales no se saltan las etapas de tank.*
- [x] `fixes/l4d_fix_rotated_physblocker`: invisible blockers don't stop hittables wrongly.
  *ES: los bloqueadores invisibles no frenan mal los objetos golpeables.*
- [x] `fixes/l4d_prop_touching_rules`: sane rules for props being pushed by players. *needs sourcescramble*
  *ES: reglas sensatas para objetos empujados por jugadores.*
- [x] `fixes/l4d_fix_prop_los`: thin props block line of sight properly.
  *ES: los objetos delgados bloquean bien la línea de visión.*
- [x] `fixes/l4d2_car_alarm_hittable_fix`: a hittable hitting an alarm car doesn't set it off; survivors touching it always do.
  *ES: un objeto golpeado contra un auto con alarma no la activa; si un superviviente lo toca, siempre la activa.*
- [x] `fixes/l4d2_explosiondmg_prev`: stops explosion damage to infected from entities.
  *ES: evita daño por explosión de entidades a los infectados.*

**Map flow and teams · Flujo del mapa y equipos**
- [x] `fixes/l4d_consistent_escaperoute`: the escape route is the same for both teams. *needs sourcescramble*
  *ES: la ruta de escape es la misma para ambos equipos.*
- [x] `fixes/l4d2_fix_team_shuffle`: puts teams back automatically if they get scrambled on map change.
  *ES: reacomoda los equipos solo si se mezclan al cambiar de mapa.*
- [x] `fixes/l4d2_ladderblock`: players can't block others climbing a ladder.
  *ES: nadie puede bloquear a otros que suben una escalera.*

**These are in `generalfixes.cfg` but change gameplay — your call · Están en `generalfixes.cfg` pero cambian el juego; tú decides**
- [ ] `fixes/l4d_static_punch_getup`: makes the tank-punch get-up a fixed length. **Default
      shortens it to half (0.5)**, which favours survivors. Can be set close to vanilla.
  *ES: hace que levantarse de un golpe de tank dure siempre lo mismo. **Por defecto lo acorta a la
  mitad (0.5)**, lo que favorece a los supervivientes. Se puede ajustar cerca de vanilla.*
- [ ] `fixes/l4d2_jockey_jumpcap_patch`: jockeys can't cap with a normal jump in some situations (3 s block).
  *ES: los jockeys no pueden atrapar con un salto normal en algunas situaciones (bloqueo de 3 s).*
- [x] `fixes/l4d2_tank_flying_incap`: survivors go flying on the punch that incaps them (vanilla just drops them).
  *ES: los supervivientes salen volando con el golpe que los derriba (en vanilla solo caen).*
- [ ] `fixes/l4d2_shadow_removal`: removes shadows so survivors can't see infected through walls.
      Arguably an exploit fix, but it does change what you see.
  *ES: quita las sombras para que los supervivientes no vean infectados a través de paredes.
  Casi una corrección de exploit, pero cambia lo que se ve.*
- [ ] `fixes/annoyance_exploit_fixes`: a bundle of anti-annoyance tweaks. *needs builtinvotes*
  *ES: un paquete de ajustes contra molestias.*
- [ ] `optional/l4d2_sound_manipulation`: can block heartbeat/incap sounds. **Default does nothing**;
      only useful if we set flags.
  *ES: puede bloquear los sonidos de latido/caída. **Por defecto no hace nada**; solo sirve si lo configuramos.*

## 3. Anti-cheat · Antitrampas
- [x] `anticheat/l4d2_noghostcheat`: ghost infected aren't sent to survivors' game, so wallhacks can't see them.
  *ES: los infectados en modo fantasma no se envían al juego de los supervivientes, así los wallhacks no los ven.*
- [x] `optional/l4d2_block_autoaim`: removes controller aim-assist and an autoaim exploit.
  *ES: quita la asistencia de apuntado del control y un exploit de autoaim.*
- [x] `optional/l4d_texture_manager_block`: kicks players trying the "mat_hack" wallhack.
  *ES: expulsa a quien intente el wallhack "mat_hack".*
- [x] `optional/l4d_thirdpersonshoulderblock` (**patched copy**, `plugins/l4d_thirdpersonshoulderblock`): moves players
  using third person (peeking around corners) to spectators, and tells them why and how to come back.
  *ES: (**copia parchada**) pasa a espectadores a quien usa tercera persona (mirar por encima de las esquinas), y
  le dice por qué y cómo volver.*
- [x] **Ours** `lef_client_cvars`: kicks players whose client cvars give an advantage (`mat_fullbright`,
      no fog, flashlight tweaks...). ZoneMod's list of 59 cvars, ported from confogl so it works without it.
  *ES: (nuestro) expulsa a quien tenga cvars de cliente que dan ventaja (`mat_fullbright`, sin niebla,
  cambios a la linterna...). La lista de 59 cvars de ZoneMod, portado de confogl para que funcione sin él.*
- [x] `optional/lerpmonitor`: tracks players' lerp; can kick extreme values. *ZoneMod tunes it*
  *ES: vigila el lerp de los jugadores; puede expulsar valores extremos.*
- [x] `optional/ratemonitor`: tracks players' rate settings.
  *ES: vigila la configuración de rate de los jugadores.*
- [x] **SMAC** (srcdslab fork, `sm-plugin-SMAC`): SourceMod Anti-Cheat. Use the modules that support
      L4D2 (aimbot, commands, eyetest, l4d2 fixes, cvars, client, rcon...). Includes the Feb 2025 fix
      that stops false bans for `fog_enable` (Harry's SMAC fork doesn't have it).
  *ES: (fork de srcdslab) SourceMod Anti-Cheat. Usar los módulos que soportan L4D2. Incluye el arreglo
  de feb. de 2025 que evita baneos falsos por `fog_enable` (el fork de SMAC de Harry no lo tiene).*
- [x] **Little Anti-Cheat** (srcdslab fork, `sm-plugin-lilac`): the most maintained fork (35 commits
      ahead of the original: bug fixes, safer SQL, translations). **Start with `lilac_ban 0`** (log
      only) for a couple of weeks to check for false positives, e.g. bunny-hop detection with `l4d2_nobhaps`.
  *ES: (fork de srcdslab) el fork más mantenido (35 commits por delante del original). **Empezar con
  `lilac_ban 0`** (solo registra) un par de semanas para ver falsos positivos, por ejemplo el detector
  de bunny-hop junto con `l4d2_nobhaps`.*

## 4. Quality of life and info (no balance change) · Comodidad e información (sin cambiar el balance)
- [x] `optional/l4d2_tank_props_glow`: hittables glow while a tank is alive, and don't fade. *ZoneMod tunes colour/range*
  *ES: los objetos golpeables brillan mientras hay un tank vivo y no desaparecen.*
- [x] `optional/l4d_tank_damage_announce`: who did how much damage to the tank.
  *ES: quién le hizo cuánto daño al tank.*
- [x] `optional/l4d2_tank_announce`: chat message + sound when a tank spawns.
  *ES: mensaje en el chat + sonido cuando aparece un tank.*
- [x] **Harry** `tank_witch_spawn_notify`: chat message + sound when a witch spawns (its tank message is
      off: `l4d2_tank_announce` does that). *Added 2026-10-03.*
  *ES: mensaje en el chat + sonido cuando aparece una witch (su aviso de tank está apagado: eso lo hace
  `l4d2_tank_announce`). Agregado el 2026-10-03.*
- [x] `optional/fix_pill_pass`: pass pills/adrenaline with Reload, and fixes not being able to pass to a
  survivor "in combat" and pills being thrown away. Replaced `pill_passer` in ZoneMod 2.9.2 (2026-11).
  *ES: pasa pastillas/adrenalina con la tecla de recargar, y arregla no poder pasarlas a alguien "en
  combate" y que se tiren al suelo. Reemplazó a `pill_passer` en ZoneMod 2.9.2.*
- [x] `optional/current`: `!current` shows how far the survivors are (flow %).
  *ES: `!current` muestra cuánto avanzaron los supervivientes (% del mapa).*
- [x] `optional/coinflip`: `!coinflip` / `!roll`.
  *ES: `!coinflip` (cara o cruz) / `!roll` (dado).*
- [x] `optional/teamflip`: `!teamflip` picks a random team.
  *ES: `!teamflip` elige un equipo al azar.*
- [ ] `optional/l4d2_stats`: skeets/crowns/levels printed to chat.
  *ES: skeets, crowns y levels en el chat.*
- [x] `optional/l4d2_skill_detect`: the full skill detector (skeets, crowns, high pounces, etc.). Overlaps l4d2_stats.
  *ES: el detector completo de jugadas (skeets, crowns, saltos altos, etc.). Se superpone con l4d2_stats.*
- [x] `optional/survivor_mvp`: survivor MVP at the end of the round.
  *ES: el MVP de los supervivientes al final de la ronda.*
- [x] `optional/l4d2_playstats`: detailed round stats (MVP, accuracy, skills), kept across disconnects.
  *ES: estadísticas detalladas de la ronda (MVP, precisión, jugadas), aunque alguien se desconecte.*
- [x] `optional/si_class_announce` (**our patched copy**): when survivors leave the saferoom, survivors
      and spectators see the infected team's classes. (Corrected 2026-10-03: it's not the infected who see it.)
  *ES: (copia parchada nuestra) cuando los sobrevivientes salen del refugio, los sobrevivientes y
  espectadores ven las clases del equipo infectado. (Corregido el 2026-10-03: no lo ven los infectados.)*
- [x] `optional/l4d_common_ragdolls_be_gone`: dead commons' ragdolls vanish (less clutter, less lag).
  *ES: los cuerpos de los comunes muertos desaparecen (menos desorden, menos lag).*
- [x] `optional/caster_assister`: spectators can set their fly speed and move up/down.
  *ES: los espectadores pueden ajustar su velocidad de vuelo y moverse arriba/abajo.*
- [x] `optional/specrates`: low network rates for spectators (saves bandwidth).
  *ES: rates de red bajos para espectadores (ahorra ancho de banda).*
- [ ] `optional/autopause`: auto-pauses if a player crashes, and gives them their spot back. *needs pause.smx*
  *ES: pausa sola si a un jugador se le cierra el juego, y le devuelve su lugar.*
- [x] `optional/l4d2_ghost_warp`: ghost infected can warp to survivors with a command.
  *ES: los infectados en modo fantasma pueden teletransportarse a los supervivientes con un comando.*
- [x] `optional/blocktrolls`: no calling votes while others are still loading.
  *ES: no se pueden iniciar votaciones mientras otros todavía están cargando.*
- [x] `optional/l4d2_block_bot_pills`: bots can't use pills (stops them wasting yours). *needs actions*
  *ES: los bots no pueden usar pastillas (así no las desperdician).*

## 5. Admin and server management · Administración del servidor
- [x] **lakwsh** `l4dtoolz` 2.5.1 (engine plugin, from `tools/get_extensions.py`): used only for
      `sv_steam_bypass 1` (in `server.cfg`), so players stop getting kicked with "No Steam logon" /
      "STEAM validation rejected". **Trade-off, chosen 2026-10-04:** the server then trusts the SteamID
      the game sends without asking Steam, so a hacked client could pose as an admin, and Family Sharing
      blocks and Steam ban checks can be fooled. Its other features (more slots, tickrate) stay off.
  *ES: usado solo para `sv_steam_bypass 1` (en `server.cfg`), así nadie más es echado con "No Steam
  logon" / "STEAM validation rejected". **Compromiso, elegido el 2026-10-04:** el servidor cree el
  SteamID que manda el juego sin preguntarle a Steam, así que un cliente trucho podría hacerse pasar por
  un admin, y se pueden engañar los bloqueos de Family Sharing y los chequeos de baneos de Steam. Sus
  otras funciones (más lugares, tickrate) quedan apagadas.*
- [x] `optional/pause` (**our patched copy**: works without l4dtoolz): `!pause` with both teams readying up to unpause, admin force-pause. *needs builtinvotes*
  *ES: `!pause`; para reanudar ambos equipos tienen que estar listos; los admins pueden forzar la pausa.*
- [x] `l4d_pause_message`: blocks pause commands when the server can't pause.
  *ES: bloquea los comandos de pausa cuando el servidor no puede pausar.*
- [x] **Harry** `l4d_afk_commands`: `!spec`/`!survivors`/`!infected` with anti-abuse rules. **Chosen.**
  *ES: `!spec`/`!survivors`/`!infected` con reglas contra abusos. **Elegido.***
- ~~`optional/playermanagement`~~: not used. It registers the same `!spec` commands as `l4d_afk_commands`.
  *ES: no se usa. Registra los mismos comandos `!spec` que `l4d_afk_commands`.*
- [x] **Ours (patched)** `l4d_tank_control_eq`: everyone on infected gets a turn as tank, in order.
      The original wouldn't load without Ready-Up even though it never uses it; our copy in
      `plugins/l4d_tank_control_eq` drops that requirement, and since 2026-12-13 lets `!pass` work during
      a finale event (before, the pass only refilled the control bar).
  *ES: (nuestro, parchado) todos los infectados tienen su turno de tank, en orden. El original no
  cargaba sin Ready-Up aunque nunca lo usa; nuestra copia en `plugins/l4d_tank_control_eq` quita
  ese requisito, y desde el 2026-12-13 deja que `!pass` funcione durante el evento final (antes el pase
  solo rellenaba la barra de control).*
- [x] **Harry, our patched copy** `l4d_tank_pass`: the player who gets the tank can pass it to a teammate
      (`!pass`); admins can force it. Works alongside the tank rotation. We use one pass per tank and no
      "do you want it?" menu for the receiver (`l4d_tank_pass_confirm 0`: randoms never saw it). Our copy
      (2026-12-13) makes `lef_votes`' "choose the tank" vote work, and a pass no longer eats a control bar.
  *ES: (de Harry, nuestra copia parchada) quien recibe el tank se lo puede pasar a un compañero (`!pass`);
  los admins pueden forzarlo. Funciona junto con la rotación de tank. Usamos un pase por tank y sin el
  menú "¿lo quieres?" para el que lo recibe (`l4d_tank_pass_confirm 0`: los randoms nunca lo veían).
  Nuestra copia (2026-12-13) hace que funcione la votación "elegir el tank" de `lef_votes`, y pasar ya no
  gasta una barra de control.*
- [x] **Ours** `lef_tank_help`: `!pedirtank` asks the tank player for the tank (big on-screen menu and
      sound); the new tank is told in big letters; warnings when the control bar runs out and when it's
      the last one. *Added 2026-12-13 at the owner's request.*
  *ES: (nuestro) `!pedirtank` le pide el tank al que lo tiene (menú grande en pantalla y sonido); al nuevo
  tank se le avisa en grande; avisos cuando se acaba la barra de control y cuando es la última. Agregado
  el 2026-12-13 a pedido del dueño.*
- [x] **Ours** `lef_saferoom_doors`: announces who opened the start saferoom door and who closed the
      end one with teammates still outside.
  *ES: (nuestro) anuncia quién abrió la puerta del refugio inicial y quién cerró la final con
  compañeros todavía afuera.*
- [x] **Ours** `lef_t1_mode`: switchable T1-only weapons mode (cvar, admin or `!t1` vote); the list of
      replaced weapons is configurable. Scout, AWP, grenade launcher and M60 stay by default.
  *ES: (nuestro) modo solo armas T1 que se prende y apaga (cvar, admin o votación `!t1`); la lista de
  armas reemplazadas se configura. Scout, AWP, lanzagranadas y M60 se quedan por defecto.*
- [x] **Harry** `cannounce` (`Sourcemod-Plugins`): custom connect/disconnect messages (with country, if wanted).
  *ES: mensajes propios de conexión/desconexión (con país, si se quiere).*
- [x] **Harry** `smd_advertisements` (`Sourcemod-Plugins`): rotating server messages with translations
      (rules, Discord, commands like `!teams`, `!t1`, `!bosses`).
  *ES: mensajes del servidor que van rotando, con traducciones (reglas, Discord, comandos como
  `!teams`, `!t1`, `!bosses`).*
- [x] **Harry** `l4d2_spec_stays_spec` (MoYu has one too): spectators stay spectators on map change.
  *ES: (MoYu también tiene uno) los espectadores siguen siendo espectadores al cambiar de mapa.*
- [x] **Ours** `lef_votes`: `!votes` on the game's vote screen, from a config file (maps, teams, kick
      with a 5-minute ban like vanilla, AFK, mute, tank/witch chance, T1, alltalk, pause). Players
      can only pause by vote; admins get a *Lefordianos* category in `!admin` (run any option now,
      force pause/unpause, pass/cancel the vote).
  *ES: (nuestro) `!votes` en la pantalla de votación del juego, desde un archivo de config (mapas,
  equipos, expulsar con baneo de 5 minutos como en vanilla, AFK, silenciar, probabilidad de tank/witch,
  T1, voz entre equipos, pausa). Los jugadores solo pueden pausar por votación; los admins tienen una
  categoría *Lefordianos* en `!admin` (hacer cualquier opción ya, forzar pausa/quitar pausa,
  aprobar/cancelar la votación).*
- [x] **Ours** `lef_menu`: `!menu` with every player command on the server; hides what isn't installed.
  *ES: (nuestro) `!menu` con todos los comandos para jugadores del servidor; oculta lo que no está instalado.*
- [x] **Ours** `lef_round_start`: start panel (tank/witch spots, teams) and `!wait`, a vote that keeps
      the saferoom closed until a friend joins. No Ready-Up, no F1.
  *ES: (nuestro) panel de inicio (dónde sale tank/witch, equipos) y `!wait`, una votación que mantiene
  cerrado el refugio hasta que entre un amigo. Sin Ready-Up, sin F1.*
- [x] **Ours** `lef_game_hints`: warnings only (rushing, falling behind, holding an infected) and tank tips.
  *ES: (nuestro) solo avisos (rushear, quedarse atrás, guardar un infectado) y consejos para el tank.*
- [x] **Ours** `lef_bot_protect`: survivor bots take 15% less damage from infected players.
      *Small balance change, chosen 2026-10-02; 0 = vanilla.*
  *ES: (nuestro) los bots sobrevivientes reciben 15% menos daño de los jugadores infectados. Cambio de
  balance chico, elegido el 2026-10-02; 0 = vanilla.*
- [x] **Ours** `lef_ranks`: ranking (Elo from map wins) with `!rank` and `!top`; feeds the balanced
      shuffle. SQLite through SourceMod, practically no cost.
  *ES: (nuestro) ranking (Elo por mapas ganados) con `!rank` y `!top`; alimenta la mezcla balanceada.
  SQLite a través de SourceMod, prácticamente sin costo.*
- [x] **Ours** `lef_steam_bans`: tells admins about VAC/game/community bans of joining players (bans
      only). Needs REST in Pawn (included) and a Steam Web API key.
  *ES: (nuestro) avisa a los admins de baneos VAC/de juego/de comunidad de quien entra (solo baneos).
  Necesita REST in Pawn (incluido) y una clave de la API web de Steam.*
- [x] **Ours** `lef_admin_restore`: `!heal` and `!restore` (undo team damage, incaps, team kills
      and lost items), with admin heads-ups. Replaces Harry Potter's `admin_hp`. Since 2026-12-13
      `!revivir` brings back a survivor who killed themselves, with what they had.
  *ES: (nuestro) `!heal` y `!restore` (deshace daño de equipo, derribos, muertes por compañeros y
  objetos perdidos), con avisos a los admins. Reemplaza el `admin_hp` de Harry Potter. Desde el
  2026-12-13 `!revivir` trae de vuelta a un superviviente que se mató solo, con lo que tenía.*
- [x] **Ours** `lef_map_cvars`: game settings for single maps, put back on the others. Used for The Park
      (`c5m2_park`): in versus the game turns half the pills into first aid kits, and that park has the
      most pill spots ("the medkit map"); there pills stay pills. *Added 2026-12-13.*
  *ES: (nuestro) ajustes del juego para mapas sueltos, que vuelven en los demás. Se usa en The Park
  (`c5m2_park`): en versus el juego convierte la mitad de las pastillas en botiquines, y ese parque tiene
  más lugares de pastillas ("el mapa de los botiquines"); ahí las pastillas se quedan como pastillas.
  Agregado el 2026-12-13.*
- [x] **Ours** `lef_aliases`: Spanish and English shortcuts for the most used commands (`!equipos`,
      `!pasar`, `!votar`, `!pausa`...), from `configs/lef_aliases.cfg`; `!atajos` lists them. Skips names
      another plugin already has. *Added 2026-12-13.*
  *ES: (nuestro) atajos en español e inglés para los comandos más usados; `!atajos` los muestra. Salta los
  nombres que otro plugin ya tiene. Agregado el 2026-12-13.*
- [x] **Ours** `lef_reports`: `!bug` / `!idea` from the game become threads in the Discord reports forum
      (webhook, REST in Pawn), with official map name, mode, progress, server time and player; also
      saved to `logs/lef_reports.log`. *Added 2026-12-13.*
  *ES: (nuestro) `!bug` / `!idea` desde el juego se vuelven hilos en el foro de reportes de Discord, con el
  nombre oficial del mapa, modo, avance, hora del servidor y jugador; también se guardan en un log.
  Agregado el 2026-12-13.*
- [x] **Ours** `lef_news`: each player sees the latest update news once in chat (`configs/lef_news.cfg`,
      generated by `build_lite.py` from `docs/NEWS.md`); `!novedades` / `!news`. *Added 2026-12-13.*
  *ES: (nuestro) cada jugador ve una vez en el chat las novedades de la última actualización (generadas
  desde `docs/NEWS.es.md`); `!novedades`. Agregado el 2026-12-13.*
- [x] **Ours** `lef_crash_slots`: when a regular's (roster or admin) game crashes (or Steam drops them), their spot is kept for
      5 minutes; someone else who would take the last free spot is turned away meanwhile. Idea from steeg's
      `crash_slots`, which needs l4dtoolz's `sv_maxplayers` set. *Added 2026-12-13.*
  *ES: (nuestro) cuando a un habitual (de la lista o admin) se le cierra el juego (o lo saca Steam), su lugar queda guardado 5
  minutos; mientras tanto, a otro que ocuparía el último lugar libre se le rechaza. Idea del `crash_slots`
  de steeg. Agregado el 2026-12-13.*
- [x] **Ours** `lef_net_warn`: tells a player privately when their connection keeps losing packets, choking
      or lagging, what usually fixes it, and the `/rendimiento` guide; `!conexion` shows your numbers,
      `sm_net_all` everyone's (admins). *Added 2026-12-14.*
  *ES: (nuestro) le avisa en privado a un jugador cuando su conexión sigue perdiendo datos, con choke o con
  lag, qué suele arreglarlo y la guía `/rendimiento`; `!conexion` muestra tus números. Agregado el 2026-12-14.*
- [x] **Ours** `lef_weapon_spawns`: the second half gets the first half's random guns; random spots re-rolled
      with gentler odds inside each kind (fewer AKs, military snipers; more MP5, SG552, Scout, AWP), a quarter of
      tier 2 shotguns on "any tier 2" spots become rifles. **Balance change chosen on purpose** (owner
      2026-12-14). Based on Sir's `l4d2_weapon_spawn_variety`. *Added 2026-12-14.*
  *ES: (nuestro) la segunda mitad recibe las armas al azar de la primera; los lugares al azar tiran con
  probabilidades más parejas dentro de cada tipo (menos AK y francotirador militar; más MP5, SG552, Scout, AWP).
  **Cambio de balance elegido a propósito.** Agregado el 2026-12-14.*
- [x] **Our patched copy** `l4d2_pickup` (Sir, A1m`, ZoneMod): passed pills don't switch your gun. Melee
      pick-ups stay vanilla (owner's choice, the `!secondary` toggle is removed); the "pick-up cut by
      spit/tank" part is off.
  *ES: las pastillas que te pasan no te cambian el arma en la mano. Recoger un arma cuerpo a cuerpo sigue como
  en vanilla (elección del dueño); la parte de cortar el levantar por ácido/tank está apagada.*
- [x] **Harry** `l4d2_item_hint`: `!marcar` (or Shift+E, or the "Look" vocalize) marks a gun, item, place, the
      witch or a teammate for your team, with a glow, an on-screen hint and a chat line. Survivors can't mark
      special infected (it would show them through walls). Spanish phrases ours. *Added 2026-12-14.*
  *ES: `!marcar` (o Shift+E, o el comando de voz "Mira") marca un arma, objeto, lugar, la witch o un compañero
  para tu equipo. Los supervivientes no pueden marcar infectados especiales. Agregado el 2026-12-14.*
- [x] **Harry** `l4d_versus_waitforfinalefix`: infected stuck on "Waiting for the finale to begin" in the
      second half (some custom maps) can spawn again; `sm_fix_wff` for admins.
  *ES: los infectados trabados en "Esperando a que empiece el final" en la segunda mitad (algunos mapas
  custom) pueden volver a aparecer.*
- [x] **Harry** `gamemode-based_configs`: runs `cfg/sourcemod/gamemode_cvars/<mode>.cfg` on map start
      and whenever the game mode changes (`versus.cfg`, `coop.cfg`, `realism.cfg`, `mutation12.cfg`...).
      Per-mode settings without confogl. **Note:** it doesn't undo a mode's settings, so every mode
      file should set the same list of cvars.
  *ES: ejecuta `cfg/sourcemod/gamemode_cvars/<modo>.cfg` al cargar el mapa y cada vez que cambia el
  modo de juego (`versus.cfg`, `coop.cfg`, `realism.cfg`, `mutation12.cfg`...). Configuración por
  modo sin confogl. **Ojo:** no deshace lo que puso otro modo, así que cada archivo de modo debería
  configurar la misma lista de cvars.*
- [x] `optional/l4d2_setscores`: admins (or a vote) can fix the scores. *needs builtinvotes*
  *ES: los admins (o una votación) pueden corregir los puntajes.*
- [ ] `optional/slots_vote`: vote to change the number of slots. *needs builtinvotes*
  *ES: votación para cambiar la cantidad de lugares del servidor.*
- [ ] **Harry** `l4d2_vote_manager3`: control who may call the game's built-in votes.
  *ES: controla quién puede iniciar las votaciones propias del juego.*
- [ ] **Harry** `L4DVSAutoSpectateOnAFK`: moves AFK players to spectator after a while.
  *ES: pasa a espectador a quien esté AFK un rato.*
- [ ] **Harry** `l4d_kickloadstuckers`: kicks players stuck on "connecting".
  *ES: expulsa a los jugadores trabados en "conectando".*
- [ ] **Harry** `l4d_reservedslots`: admins can join a full server.
  *ES: los admins pueden entrar aunque el servidor esté lleno.*
- [ ] **Harry** `savechat`: logs chat to a file.
  *ES: guarda el chat en un archivo.*
- [x] **Harry** `l4d2_map_transitions` + `l4d2_transition_info_fix`: join campaigns in versus, e.g.
      `sm_add_map_transition c6m2_bedlam c7m1_docks` (scores carry over). Put the lines in
      `cfg/lefordianos/custom.cfg`. *Added 2026-10-03 at the owner's request.*
  *ES: unir campañas en versus, ej. `sm_add_map_transition c6m2_bedlam c7m1_docks` (los puntajes se
  mantienen). Pon las líneas en `cfg/lefordianos/custom.cfg`. Agregado el 2026-10-03 a pedido del dueño.*
- [x] **Harry** `l4d2_mission_manager` + **Ours** `lef_campaigns`: campaign rotation; the next campaign is
      voted in `!votes` (game's vote screen). `lef_campaigns` replaced rikka0w0's ACS on 2026-10-04.
  *ES: rotación de campañas; la próxima se vota en `!votes` (pantalla de votación del juego).
  `lef_campaigns` reemplazó al ACS de rikka0w0 el 2026-10-04.*
- [x] **Ours** `lef_match`: an admin changing the map inside the campaign (restart chapter, *Change map*,
      mission manager) no longer wipes the scores; `!admin` gets "Restart chapter" and "Return to lobby".
      *Added 2026-10-08 at the owner's request.*
  *ES: (nuestro) si un admin cambia el mapa dentro de la campaña (reiniciar capítulo, *Cambiar mapa*,
  mission manager) ya no se borran los puntajes; `!admin` tiene "Reiniciar capítulo" y "Volver al lobby".
  Agregado el 2026-10-08 a pedido del dueño.*
- [x] **Ours** `lef_tanktime` + `lef_mode_plugins`: the Taaannnk!! mutation (mutation19) playable in versus
      (port of Merc1less' Tank!Time!), with its map changes and finale VScripts active only in that mode;
      the versus tank/boss plugins are turned off while it runs. *Added 2026-11-08 at the owner's request.*
  *ES: (nuestros) la mutación Taaannnk!! (mutation19) jugable en versus (port del Tank!Time! de
  Merc1less), con sus cambios de mapas y VScripts de finales activos solo en ese modo; los plugins de
  tank/jefes de versus se apagan mientras corre. Agregado el 2026-11-08 a pedido del dueño.*

## 5b. Tank and witch every map, with flow % announced · Tank y witch en cada mapa, con el % anunciado

Works **without Ready-Up and without confogl**. Ready-Up is optional for all of these.
*ES: Funciona **sin Ready-Up y sin confogl**. Ready-Up es opcional para todos estos.*
- [x] **Ours** `lef_boss_spawns`: rolls a per-map chance for tank and witch (same for both teams),
      spawns second-half bosses on the first half's spot, and makes sure flows get announced.
  *ES: (nuestro) sortea por mapa si hay tank y witch (igual para ambos equipos), hace aparecer a los
  jefes de la segunda mitad en el mismo lugar que en la primera y se asegura de que se anuncie el %.*
- [x] `optional/witch_and_tankifier`: picks a tank and a witch spawn on every map, avoiding bad
      spots listed per map (108 maps covered in `configs/l4d2lib/mapinfo.txt`) and keeping the witch
      away from the tank. *needs l4d2lib*
  *ES: elige dónde aparecen el tank y la witch en cada mapa, evitando lugares malos listados por mapa
  (108 mapas en `configs/l4d2lib/mapinfo.txt`) y manteniendo a la witch lejos del tank.*
- [x] `optional/l4d_boss_percent`: announces "Tank: 63%, Witch: 28%" when survivors leave the
      saferoom; `!boss` / `!tank` / `!witch` show it any time.
  *ES: anuncia "Tank: 63%, Witch: 28%" cuando los supervivientes salen del cuarto seguro; `!boss` /
  `!tank` / `!witch` lo muestran en cualquier momento.*
- [ ] `optional/l4d_boss_vote`: players can vote to set custom tank/witch flows. *needs builtinvotes*
  *ES: los jugadores pueden votar para poner el % del tank/witch que quieran.*
- [ ] `optional/bossspawningfix`: makes versus boss spawns obey the `versus_*` cvars. *ZoneMod tunes it*
  *ES: hace que la aparición de jefes en versus respete los cvars `versus_*`.*
- Map files: `static_tank_map` / `static_witch_map` lines (maps with scripted tanks, where no
  extra tank should be added) come from ZoneMod's `shared_settings.cfg` and would go in our cfg.
  *ES: Archivos de mapas: las líneas `static_tank_map` / `static_witch_map` (mapas con tanks
  programados, donde no se debe agregar otro) vienen del `shared_settings.cfg` de ZoneMod e irían
  en nuestra cfg.*

## 5c. Scores and comebacks · Puntajes y remontadas

- [x] **Ours** `lef_score_info`: explains the score: what each map is worth, the gap, what's
      needed to win the map / take the lead, and a map wins count. **Changes no points.**
  *ES: (nuestro) explica el puntaje: cuánto vale cada mapa, la diferencia, qué hace falta para ganar
  el mapa o pasar adelante, y un conteo de mapas ganados. **No cambia ningún punto.***
- [ ] **Ours** `lef_comeback_bonus`: the team that's behind by 100+ earns +15% of the distance it
      covers, capped at the gap. **Changes points.** *needs `optional/l4d2_penalty_bonus`*
  *ES: (nuestro) el equipo que va perdiendo por 100+ gana +15% de la distancia que recorre, sin pasar
  de la diferencia. **Cambia los puntos.***

## 6. Extra fixes from Harry and MoYu (not in ZoneMod) · Correcciones extra de Harry y MoYu (no están en ZoneMod)
- [x] **Harry** `l4d_revive_reload_interrupt`: reviving no longer jams your weapon mid-reload.
  *ES: levantar a un compañero ya no te traba el arma a mitad de la recarga.*
- [x] **Harry** `l4d_switch_team_survivor_dead_fix`: switching to survivors no longer spawns you dead/incapped.
  *ES: pasarte a supervivientes ya no te hace aparecer muerto o caído.*
- [x] **Harry** `jockey_ride_team_switch_teleport_fix`: a jockey switching team mid-ride no longer teleports the survivor.
  *ES: si un jockey cambia de equipo mientras monta, el superviviente ya no se teletransporta.*
- [x] **Harry** `l4d_minigun_fly_fix`: blocks the minigun flying glitch.
  *ES: bloquea el glitch de volar con la ametralladora fija.*
- [x] **Harry** `l4d2_gascan_flame_fix`: gascans that sometimes wouldn't ignite now do.
  *ES: los bidones de gasolina que a veces no se encendían ahora sí lo hacen.*
- [x] **Harry** `l4d_witch_retreat_panic_fix`: a retreating witch doesn't come back when a horde starts.
  *ES: una witch que se retira no vuelve cuando empieza una horda.*
- [x] **Harry** `l4d_ghost_spawn_exploit`: blocks a spawn-and-teleport ghost exploit.
  *ES: bloquea un exploit de aparecer y teletransportarse como fantasma.*
- [x] **Harry** `l4d_exploit_dmg_block`: blocks damage exploits (e.g. throw a molotov, then switch teams).
  *ES: bloquea exploits de daño (por ejemplo, tirar una molotov y cambiarse de equipo).*
- [x] **Harry** `l4d2_survivor_mourn_fix`: survivors can mourn L4D1 survivors on the L4D2 set.
      *needs `sceneprocessor` (included, from our alliedmodders/ folder)*
  *ES: los supervivientes pueden lamentar la muerte de los de L4D1 en el grupo de L4D2. Necesita
  `sceneprocessor` (incluido, de nuestra carpeta alliedmodders/).*
- [ ] **Harry** `l4d_shotgun_sound_fix`: shotguns have sound in third person.
  *ES: las escopetas tienen sonido en tercera persona.*
- [x] **Harry** `l4d2_chainsaw_fix`: fixes a server crash with chainsaws (Linux and, since 2026-11, Windows).
  *ES: corrige un crasheo del servidor con la motosierra (Linux y, desde 2026-11, Windows).*
- [x] **MoYu** `l4d2_fix_common_flee`: sitting/lying commons don't get stuck when fleeing.
  *ES: los comunes sentados/acostados no se traban al huir.*
- [x] **MoYu** `l4d_fix_target_replace`: infected keep the right target when a survivor is replaced by a bot.
  *ES: los infectados mantienen el objetivo correcto cuando un bot reemplaza a un superviviente.*
- [x] **MoYu** `l4d_spray_origin_fix`: sprays appear where they should.
  *ES: los sprays aparecen donde deben.*
- [ ] **Harry** `physics_object_pushfix`: walking into gascans/propane no longer pushes them.
  *ES: caminar contra bidones/garrafas de propano ya no los empuja.*
- [ ] **Harry** `l4d_witch_bash_wandering`: shoving a wandering witch startles her (vanilla doesn't).
  *ES: empujar a una witch que camina la asusta (en vanilla no).*

## 6b. New sources (added 2026-10-01) · Fuentes nuevas (agregadas el 2026-10-01)

Where they live: **Lux** = `Left-4-fix`; **Silvers** = `Various_Scripts_Collection` (or its own repo
folder); **AM** = `from_alliedmodders`. `dhooks` is built into SourceMod 1.12.
*ES: Dónde están: **Lux** = `Left-4-fix`; **Silvers** = `Various_Scripts_Collection` (o su propia
carpeta de repo); **AM** = `from_alliedmodders`. `dhooks` ya viene incluido en SourceMod 1.12.*

**Fixes (LuxLuma's Left-4-fix, updated July 2026) · Correcciones (Left-4-fix de LuxLuma, actualizado en julio de 2026)**
- [x] **Lux** `Defib_Fix`: defibs no longer fail or revive the wrong person.
  *ES: el desfibrilador ya no falla ni revive a la persona equivocada.*
- [x] **Lux** `Witch_Target_patch`: the witch goes after the right survivor.
  *ES: la witch persigue al superviviente correcto.*
- [x] **Lux** `witch_prevent_target_loss`: the witch doesn't randomly lose her target.
  *ES: la witch no pierde su objetivo al azar.*
- [x] **Lux** `Witch_Double_Startle_Fix`: a wandering witch doesn't play her startle twice.
  *ES: una witch que camina no se asusta dos veces.*
- [x] **Lux** `stop_air_revive`: can't revive in mid-air to dodge fall damage (exploit).
  *ES: no se puede revivir en el aire para evitar el daño por caída (exploit).*
- [x] **Lux** `survivor_afk_fix`: fixes the game's own "go AFK" function.
  *ES: corrige la función de "irse AFK" del propio juego.*
- [x] **Lux** `witch_pipebomb_exploit_fix_&_death_optmizer`: a pipe bomb + horde can't delete the
      witch; also stops sending far-away zombie deaths to players (less network traffic).
  *ES: una bomba casera + horda ya no puede borrar a la witch; además no envía a los jugadores las
  muertes de zombis lejanos (menos tráfico de red).*
- [ ] **Lux** `l4d2_changelevel`: cleaner map changes than `sm_map` (needed by MoYu's
      `vote_custom_campaigns`). Overlaps the competitive repo's `l4d2_fix_changelevel`.
  *ES: cambios de mapa más limpios que `sm_map` (lo necesita `vote_custom_campaigns` de MoYu). Se
  superpone con `l4d2_fix_changelevel` del repo competitivo.*
- [ ] **Lux** `physics_object_pushfix`: same job as Harry's in section 6; pick one.
  *ES: hace lo mismo que el de Harry de la sección 6; elige uno.*
- [ ] **Lux** `Hunter_pounce_alignment_fix`: L4D1-style hunter alignment on pounce. *Changes gameplay a little.*
  *ES: alineación del hunter al saltar como en L4D1. **Cambia un poco el juego.***
- [ ] **Lux** `Charger_Collision_patch`: chargers can bowl more survivors and hit the same one
      again. *Changes gameplay.* *needs sourcescramble*
  *ES: el charger puede arrollar a más supervivientes y golpear otra vez al mismo. **Cambia el juego.***
- [ ] **Lux** `witch_allow_in_safezone`: a witch can chase into the saferoom. *Changes gameplay.*
  *ES: la witch puede perseguir dentro del cuarto seguro. **Cambia el juego.***

**Fixes and tools (Silvers' collection, updated Sept 2026) · Correcciones y herramientas (colección de Silvers, actualizada en sept. de 2026)**
- [x] **Silvers** `l4d_exploit_fixes`: blocks damage from idle, disconnected or team-switched players
      (e.g. throw a molotov, then go spectator). Overlaps Harry's `l4d_exploit_dmg_block`; pick one.
  *ES: bloquea el daño de jugadores ausentes, desconectados o que cambiaron de equipo (por ejemplo,
  tirar una molotov y pasarse a espectador). Se superpone con `l4d_exploit_dmg_block` de Harry; elige uno.*
- [x] **Silvers** `l4d_unlimited_grenades_fix`: blocks an infinite-grenades exploit.
  *ES: bloquea un exploit de granadas infinitas.*
- [x] **Silvers** `l4d_witch_stumble_fix`: the witch can't get stuck stumbling forever after an explosion.
  *ES: la witch no se queda tambaleando para siempre después de una explosión.*
- [x] **Silvers** `l4d_transition_level`: if the round doesn't end after the saferoom door closes,
      survivors are moved to the middle of the room so it does.
  *ES: si la ronda no termina al cerrar la puerta del cuarto seguro, mueve a los supervivientes al
  centro del cuarto para que termine.*
- [x] **Silvers** `l4d_lagged_movement`: stops plugins fighting over player speed (needed if several
      plugins change speed).
  *ES: evita que los plugins se peleen por la velocidad del jugador (necesario si varios la cambian).*
- [x] **Silvers** `l4d_heartbeat`: black-and-white fixes; our `lef_admin_restore` works through it.
      (Newer than Harry's copy.)
  *ES: correcciones del estado blanco y negro; nuestro `lef_admin_restore` trabaja a través de él.
  (Más nuevo que la copia de Harry.)*
- [ ] **Silvers** `l4d2_vs_rematch`: hides the "rematch?" vote panel at the end of a versus campaign.
  *ES: oculta el panel de votación de "¿revancha?" al final de una campaña versus.*
- [ ] **Silvers** `l4d_item_equip`: being handed pills/adrenaline doesn't switch your weapon to them.
  *ES: cuando te pasan pastillas/adrenalina, no te cambia el arma a ellas.*
- [x] **Silvers** `plugin_updates_checker`: tells you which plugins have newer versions. *Server maintenance.*
  *ES: te dice qué plugins tienen versiones más nuevas. *Mantenimiento del servidor.**
- [ ] **Silvers** `sm_configs`: keeps your config values when a plugin update changes its cfg file.
  *ES: conserva tus valores cuando una actualización de plugin cambia su archivo cfg.*
- [x] Silvers' `l4d_dsp_effects` (sound effects). His lights (`l4d_fire_glow`, `l4d_explosive_flash`,
      `Dynamic_Light`) and Lux's `Enhanced_Throwables` were removed (2026-10-03 and 2026-12-13): dynamic
      lights cost FPS on old laptops, and extra light changes what both teams can see.
  *ES: `l4d_dsp_effects` de Silvers (efectos de sonido). Sus luces (`l4d_fire_glow`, `l4d_explosive_flash`,
  `Dynamic_Light`) y el `Enhanced_Throwables` de Lux se quitaron (2026-10-03 y 2026-12-13): las luces
  dinámicas bajan los FPS en laptops viejas, y más luz cambia lo que ambos equipos pueden ver.*

**Info and QoL (AlliedModders) · Información y comodidad (AlliedModders)**
- [x] **AM** `l4d_throwable_announcer` (Mart): "X threw a bile bomb / molotov / pipe bomb".
  *ES: "X tiró una bomba de bilis / molotov / bomba casera".*
- [x] **AM** `l4d_explosion_announcer` (Mart): "X blew up the gascan / propane / car". Also handy for
      spotting who blew something up next to the team.
  *ES: "X hizo explotar el bidón / propano / auto". También sirve para ver quién hizo explotar algo al
  lado del equipo.*
- [x] **AM** `l4d2_pack_deploy_announce` (Mart): "X deployed incendiary ammo".
  *ES: "X desplegó munición incendiaria".*
- [ ] **AM** `l4d_announce_healer` (NoroHime): shows the health of whoever you heal, revive, pass
      pills to, or aim at.
  *ES: muestra la vida de a quien curas, levantas, le pasas pastillas o apuntas.*
- [x] **AM** `l4d_pipebomb_ignore` (Silvers): bots keep shooting while a pipe bomb is out (better bots).
  *ES: los bots siguen disparando mientras hay una bomba casera (bots mejores).*
- [x] **AM** `l4d2_sb_norevive` (BatoSaiX, 1.7.2): survivor bots don't revive or walk to a downed player
      while a tank (1000 units) or a special infected (600) is near; they back off from the tank and one
      keeps shooting. Ghosts don't count. Commons and witches don't stop them (`common.cfg`, owner 2026-12-13).
  *ES: los bots no reviven ni van hacia un caído si hay un tank (1000 unidades) o un especial (600) cerca;
  se alejan del tank y uno sigue disparando. Los fantasmas no cuentan. Comunes y witch no los frenan.*
- [x] **AM** `l4d2_who_vomit_me` (JustMadMan): tells you which teammate covered you in bile (a popped
      boomer or a bile jar). Spanish phrases are ours.
  *ES: te dice qué compañero te llenó de bilis (un boomer reventado o una bomba de bilis).*
- [x] **AM** `l4d_c1m3_alarm_announce` (Mart): on Dead Center 3, says in chat who set off or stopped the alarm.
  *ES: en Dead Center 3 dice en el chat quién activó o apagó la alarma.*
- [x] **AM** `l4d2_adrenaline_countdown` (Mart): shows how many seconds of adrenaline you have left.
  *ES: muestra cuántos segundos de adrenalina te quedan.*
- [x] **AM** `l4d_nomercy_sewers_whdoor` (Mart): ghost infected can pass through the warehouse door on
      No Mercy 3 (The Sewers). ZoneMod's change on that door (only tanks break it) stays.
  *ES: los infectados fantasma atraviesan la puerta del depósito en No Mercy 3. El cambio de ZoneMod en
  esa puerta (solo el tank la rompe) sigue.*
- [x] **AM** `l4d_survivordamagerestore` (Mart): an infected player who disconnects and comes back in the
      same round keeps their "damage to survivors" in the round summary.
  *ES: un infectado que se desconecta y vuelve en la misma ronda conserva su "daño a supervivientes" del
  resumen de la ronda.*
- [x] **AM** `L4D2_WorldWideRankTracker` (Garphyield): fills the game's own "server rank" display (Valve's
      ranking is long gone) with a rank made up from how many players the server has had. Decorative.
  *ES: llena el cartel de "puesto del servidor" del propio juego (el ranking de Valve ya no existe) con un
      puesto inventado según cuántos jugadores pasaron. Es un adorno.*
- [x] **AM** `l4d_lift_music` (Silvers, 1.6.1 by CyberZoio): the game's jukebox songs play in elevators
      (Dead Center 1 and 4, Hard Rain 2 and 3, The Passing 3, No Mercy 4) and on the Swamp Fever ferry.
  *ES: suenan las canciones de la rocola del juego en los ascensores y en el ferry de Swamp Fever.*
- [x] `optional/l4d2_melee_spawn_control` (competitive repo): every melee weapon, riot shield included,
      can spawn on every map (owner's choice 2026-12-13; vanilla gives each campaign its own set).
      Used instead of CyberZoio's `l4d2_unlock_melees_riotshield`, which needs `l4d_info_editor`.
  *ES: todas las armas cuerpo a cuerpo, con el escudo antidisturbios, pueden aparecer en todos los mapas
  (elección del dueño; en vanilla cada campaña tiene las suyas).*
- [x] **Our patched copy** `l4d2_santa_hats` (CyberZoio): a Santa hat on survivors and specials for the
      holidays; `!gorro` takes yours off, `!gorromenu` adjusts it. Players download the model (~250 KB) from
      the server when they join. Turn off in January (`l4d2_santahat_enable 0`).
  *ES: un gorro de Santa en supervivientes y especiales por las fiestas; `!gorro` te lo quita, `!gorromenu`
  lo ajusta. Cada jugador baja el modelo (~250 KB) del servidor al entrar. Se apaga en enero.*
- [x] **Our patched copy** `discord_server_status` (Haze_of_dream): one Discord message with the map,
      players and score, kept up to date while the server is on. Needs its own webhook.
  *ES: un mensaje en Discord con el mapa, los jugadores y el puntaje, al día mientras el servidor está
  prendido. Necesita su propio webhook.*
- [x] **Silvers** `Vote_Mode`: switch game mode (coop, realism, versus, mutations). Since 2026-10-04 the
      vote is `!votes` > Change game mode (on the game's vote screen), which uses Vote_Mode's list and
      `sm_forcemode`; Vote_Mode's own menu vote is admin-only. Pairs well with `gamemode-based_configs`.
  *ES: votación para cambiar el modo de juego (coop, realismo, versus, mutaciones). Usa una votación
  por menú, no la pantalla de votación del juego. Combina bien con `gamemode-based_configs` (sección 5).*

**Survivor bots (AlliedModders, owner's picks 2026-12-15) · Bots supervivientes (AlliedModders, elegidos por el dueño)**
- [x] **AM** `l4d2_bot_no_auto_secondary` (BatoSaiX, 1.8.2): bots keep their gun out instead of drawing the
      pistol while it still has reserve ammo.
  *ES: los bots siguen con su arma en vez de sacar la pistola mientras le quedan balas de reserva.*
- [x] **Our patched copy** `l4d2_bot_melee_fix` (MoRanYue, from Emana202's `l4d2_sb_ai_improver`): a bot with a
      melee weapon uses it on hordes and specials. Our fix: distances were wrong (it barely did anything),
      only visible living targets, never on a tank or boomer. One bot per team may pick up a melee weapon.
  *ES: un bot con arma cuerpo a cuerpo la usa contra hordas y especiales. Nuestro arreglo: las distancias
  estaban mal (casi no hacía nada), solo objetivos vivos y a la vista, nunca contra un tank o un boomer.
  Un bot por equipo puede recoger un arma cuerpo a cuerpo.*
- [x] **Our patched copy** `l4d2_bot_medkit_threat_blocker` (BatoSaiX, 1.4.0): bots don't take out the first aid
      kit with visible infected near, and stop a heal if one shows up (the kit isn't used up). Our fix:
      ghost infected don't count.
  *ES: los bots no sacan el botiquín con infectados a la vista cerca, y cortan la curación si aparece uno
  (el botiquín no se gasta). Nuestro arreglo: los fantasmas no cuentan.*
- [x] **AM** `l4d_bot_healing` (Silvers, 2.4): bots use first aid below 30 health and pills/adrenaline below 50.
      Patches the game through SourceScramble; Windows gamedata checked against the server's `server.dll`.
  *ES: los bots usan el botiquín con menos de 30 de vida y pastillas/adrenalina con menos de 50.*
- [x] **AM** `l4d2_sb_hazard_avoidance` (BatoSaiX, 2.13.1): bots get out of acid and fire and don't walk into it,
      step away from where spit will land, don't revive someone lying in acid, dodge rocks and the charger,
      keep away from the witch and don't regroup into a tank. Try first: watch that bots don't leave a
      pinned teammate. Used instead of Silvers' Push Away From Danger (it covers that one).
  *ES: los bots salen del ácido y del fuego y no entran, se apartan de donde va a caer el escupitajo, no
  levantan a alguien tirado en ácido, esquivan rocas y al charger, se alejan de la witch y no se juntan
  hacia un tank. A probar: que no abandonen a un compañero atrapado. Se usa en vez del Push Away From
  Danger de Silvers (este ya lo cubre).*
- [x] **AM** `l4d2_SI_bot_OnLadderGlitchFix` (Zheldorg, 0.6): an AI special infected hit on a ladder no longer
      backs off and gets stuck there.
  *ES: un infectado especial bot al que le disparan en una escalera ya no retrocede y se traba ahí.*
- [x] **AM** `bot_takeover` (little_froy, 4.7): a dead survivor watches a free survivor bot, presses Use (E)
      and confirms on the game's takeover bar to play as it. **Balance change chosen on purpose** (owner,
      for 3v3 with a bot). Spanish phrases are ours.
  *ES: un superviviente muerto mira a un bot libre, pulsa Usar (E) y confirma en la barra del juego para
  jugar con él. **Cambio de balance elegido a propósito** (dueño, para 3v3 con un bot).*
- [x] **Ours** `lef_bot_t3`: bots pick up the M60; the grenade launcher only with `lef_bot_t3_weapons 3` (marked tier 2, as in Silvers' Info
      Editor; clip and damage stay vanilla). Not DeathChaos25's 2015 Bots Pickup T3s (heavy and buggy).
  *ES: los bots recogen la M60; el lanzagranadas solo con `lef_bot_t3_weapons 3` (marcadas como nivel 2, como en el Info Editor de
  Silvers; cargador y daño siguen como en vanilla).*

**Looked at, not suggested · Revisados, no sugeridos**
- Checked 2026-12-13, sent by the owner (details in IDEAS): `crash_slots` (steeg; keeps a crasher's slot,
  but kicks everyone while a slot is held unless `sv_maxplayers` is set, and only helps on a full server),
  CyberZoio's `server_optimizer` (removes doors, glass and loose props: not vanilla, and could remove what
  ZoneMod adds), `l4d2_antibhop` (we already block bunny-hopping with `l4d2_nobhaps`), `survivorid` (a library), CyberZoio's anti-rush,
  shop and gift plugins, and his `l4d2_xmas` (snow on every map: heavy for old laptops; kept as an idea).
  *ES: revisados el 2026-12-13, mandados por el dueño (detalles en IDEAS): `crash_slots` (guarda el lugar
  al que crashea, pero echa a todos mientras hay un lugar guardado si no se fija `sv_maxplayers`, y solo
  sirve con el servidor lleno), el `server_optimizer` de CyberZoio (quita puertas, vidrios y objetos
  sueltos: no es vanilla, y podría quitar lo que agrega ZoneMod), `l4d2_antibhop` (ya frenamos el bunnyhop con `l4d2_nobhaps`),
  `survivorid` (una librería), el anti-rush, la tienda y los regalos de CyberZoio, y su `l4d2_xmas` (nieve en todos los mapas: pesada
  para laptops viejas; queda como idea).*
- `Console_Spam_Patches`: already in section 2 (the competitive repo's copy is newer).
  *ES: ya está en la sección 2 (la copia del repo competitivo es más nueva).*
- `Dissolve_Infected`: cosmetic; the competitive repo's ragdoll remover covers the useful part.
  *ES: cosmético; el que quita los cuerpos del repo competitivo cubre la parte útil.*
- pan0s' `l4d2_srs` (stats & ranking): needs three more plugins plus a GeoIP extension, and runs
  database queries in a way that can make the server stutter. Good as a reference for the
  "balanced teams" idea, not to run.
  *ES: (estadísticas y ranking) necesita tres plugins más y una extensión GeoIP, y hace consultas a la
  base de datos de una forma que puede trabar el servidor. Sirve de referencia para la idea de
  "equipos balanceados", no para usarlo.*
- pan0s' `l4d2_menu`: a 93-line `!menu` that lists commands; we'd rather make our own help menu.
  *ES: un `!menu` de 93 líneas que lista comandos; preferimos hacer nuestro propio menú de ayuda.*
- Mart's `l4d2_scripted_hud`: a tool, not something to run as-is. See IDEAS ("on-screen info").
  *ES: una herramienta, no algo para usar tal cual. Ver IDEAS ("información en pantalla").*

## 7. Gameplay and balance changes (ZoneMod's choices — off unless you want them) · Cambios de juego y balance (elecciones de ZoneMod; desactivados salvo que los quieras)

> Decided 2026-10-02: the ones ticked here use **ZoneMod's values**, not each plugin's defaults.
> *ES: Decidido el 2026-10-02: los que están marcados aquí usan **los valores de ZoneMod**, no los
> valores por defecto de cada plugin.*

**Survivors · Supervivientes**
- [x] `optional/l4d2_pickup`: in use as our patched copy (pills only, see above).
  *ES: en uso como copia parchada nuestra (solo pastillas, ver arriba).*
- [ ] `optional/l4dhots`: pills and adrenaline heal over time instead of instantly.
  *ES: las pastillas y la adrenalina curan de a poco en vez de al instante.*
- [ ] `optional/starting_items`: everyone starts each round with items.
  *ES: todos empiezan cada ronda con objetos.*
- [ ] `optional/nosaferoomkits`: removes saferoom medkits.
  *ES: quita los botiquines del cuarto seguro.*
- [ ] `optional/l4d2_saferoom_item_remove`: removes extra saferoom items. *needs l4d2_saferoom_detect*
  *ES: quita los objetos extra del cuarto seguro.*
- [ ] `optional/l4d_weapon_limits`: limits how many of each weapon a team can carry.
  *ES: limita cuántas armas de cada tipo puede llevar un equipo.*
- [ ] `optional/l4d2_weaponrules`: replaces weapon spawns by rules (e.g. T2 → T1).
  *ES: reemplaza armas según reglas (por ejemplo, T2 → T1).*
- [ ] `optional/l4d2_weapon_attributes` + `l4d2_static_shotgun_spread`: changes weapon stats and shotgun spread.
  *ES: cambia las estadísticas de las armas y la dispersión de las escopetas.*
- [ ] `optional/l4d2_magnum_incap`: incapped survivors with a magnum get pistols instead.
  *ES: los supervivientes caídos con magnum reciben pistolas en su lugar.*
- [ ] `optional/l4d2_ladder_rambos`: survivors can shoot while on ladders.
  *ES: los supervivientes pueden disparar en las escaleras.*
- [ ] `optional/noteam_nudging`: survivors don't push each other.
  *ES: los supervivientes no se empujan entre sí.*
- [ ] `optional/fix_engine`: blocks the ladder-speed glitch, no-fall-damage bug and health-boost glitch.
      (Mostly exploit fixes; on by default for 3 of them.)
  *ES: bloquea el glitch de velocidad en escaleras, el bug de no recibir daño por caída y el glitch de
  aumento de vida. (Casi todo correcciones de exploits; 3 vienen activadas por defecto.)*
- [x] `optional/l4d2_nobhaps`: blocks bunny-hopping.
  *ES: bloquea el bunny-hop.*
- [ ] `optional/temphealthfix`: correct temp health after hittable/ledge incaps.
  *ES: vida temporal correcta después de caer por un objeto golpeado o un borde.*
- [ ] `optional/finalefix`: incapped survivors don't get full distance points when the rescue leaves.
  *ES: los supervivientes caídos no reciben todos los puntos de distancia cuando se va el rescate.*
- [ ] `optional/l4d2_melee_shenanigans`: shoves don't slow tank/charger; a punched survivor holding a melee switches to primary.
  *ES: los empujones no frenan al tank/charger; un superviviente golpeado con un arma cuerpo a cuerpo en la mano pasa al arma principal.*

**Special Infected · Infectados especiales**
- [ ] `optional/l4d2_uniform_spit`: spit does a flat damage per second (*this is the reduced-spitter-damage one you didn't like*).
  *ES: el ácido hace un daño fijo por segundo (*es el del daño reducido de la spitter que no te gustó*).*
- [ ] `optional/l4d2_spitblock`: no spit damage in certain map spots.
  *ES: sin daño de ácido en ciertos lugares del mapa.*
- [ ] `optional/si_fire_immunity`: SI burn for less time (default: fire goes out after 1 s; tank can't burn).
  *ES: los SI se queman por menos tiempo (por defecto el fuego se apaga en 1 s; el tank no se quema).*
- [ ] `optional/l4d_bash_kills`: SI can't be shoved to death.
  *ES: no se puede matar a los SI a empujones.*
- [x] `optional/l4d_pounceprotect`: taking damage doesn't stop a hunter from pouncing.
  *ES: recibir daño no impide que el hunter salte.*
- [ ] `optional/l4d2_hunter_no_deadstops`: hunters in the air can't be deadstopped by shoves.
  *ES: a los hunters en el aire no se les puede hacer deadstop con empujones.*
- [ ] `optional/l4d2_m2_control_eq`: no instant re-pounce after a shove; shove penalty tweaks.
  *ES: no hay salto instantáneo después de un empujón; ajustes a la penalidad del empujón.*
- [ ] `optional/l4d2_nobackjumps`: blocks hunter backjumps.
  *ES: bloquea los saltos hacia atrás del hunter.*
- [ ] `optional/l4d_jockey_ledgehang`: changes jockey recharge after a ledge-hang.
  *ES: cambia la recarga del jockey después de dejar a alguien colgando de un borde.*
- [x] `optional/l4d2_unsilent_jockey`: jockeys make sound constantly.
  *ES: los jockeys hacen ruido todo el tiempo.*
- [ ] `optional/l4d2_si_ffblock`: infected can't hurt each other.
  *ES: los infectados no se pueden hacer daño entre sí.*
- [ ] `optional/l4d2_si_staggers`: SI aren't staggered by other SI (boomer, charger, witch).
  *ES: los SI no se tambalean por otros SI (boomer, charger, witch).*
- [x] `optional/l4d2_dominatorscontrol`: allows "quad caps" in native order.
  *ES: permite "quad caps" en el orden nativo.*
- [x] `optional/l4d2_fix_spawn_order`: fixed SI spawn rotation.
  *ES: rotación fija de aparición de SI.*
- [x] ZoneMod's `z_door_pound_damage 160` (game default 60): SI break a door with one hit. A cvar, set in
  `lefordianos/common.cfg`; chosen 2026-10-08.
  *ES: los SI rompen una puerta de un golpe (por defecto 60). Es un cvar, en `lefordianos/common.cfg`;
  elegido el 2026-10-08.*
- [x] `optional/l4d2_nospitterduringtank`: no spitter while a tank is up.
  *ES: no hay spitter mientras hay un tank.*
- [x] `optional/despawn_health`: SI get health back when they despawn.
  *ES: los SI recuperan vida cuando vuelven a ser fantasmas.*
- [x] `optional/l4d2_nosecondchances`: SI bots that were human-controlled with a cap don't die instantly.
  *ES: los bots SI que eran controlados por un humano y tenían a alguien atrapado no mueren al instante.*
- [ ] `optional/charger_incap_damage`: changes charger pound damage on incapped survivors.
  *ES: cambia el daño de los golpes del charger a supervivientes caídos.*
- [x] `optional/l4d2_getup_slide_fix` / `optional/l4d2_getup_fixes` / `optional/l4d2_godframes_control_merge`:
      get-up animations, god frames and friendly-fire rules. *ZoneMod tunes them heavily*
  *ES: animaciones de levantarse, frames de invulnerabilidad y reglas de fuego amigo.*
- [ ] `optional/staggersolver`: no inputs during stumbles.
  *ES: sin controles mientras te tambaleas.*
- [ ] `optional/l4d2_tongue_timer`: changes smoker tongue cooldown in some cases.
  *ES: cambia la recarga de la lengua del smoker en algunos casos.*
- [ ] `optional/l4d2_uncommon_blocker`: removes uncommon infected.
  *ES: quita los infectados poco comunes.*
- [ ] `optional/blockheatseekingchargers`: chargers don't "home in" after a survivor gets up.
  *ES: los chargers no "persiguen" a un superviviente después de que se levanta.*

**Tank and hordes · Tank y hordas**
- [ ] `optional/l4d2_hittable_control`: changes hittable damage. *ZoneMod tunes it heavily*
  *ES: cambia el daño de los objetos golpeables.*
- [ ] `optional/l4d2_tank_damage_cvars`: per-attack tank damage.
  *ES: daño del tank por tipo de ataque.*
- [x] `optional/l4d2_tank_attack_control`: tank rock/punch choice tweaks.
  *ES: ajustes a cómo el tank elige entre roca y golpe.*
- [x] `optional/l4d2_tankrage`: tank keeps rage while survivors run back.
  *ES: el tank no pierde furia mientras los supervivientes corren hacia atrás.*
- [ ] `optional/checkpoint-rage-control`: tank loses rage while survivors hide in the saferoom.
  *ES: el tank pierde furia mientras los supervivientes se esconden en el cuarto seguro.*
- [ ] `optional/l4d_tank_rush`: no distance points while a tank is alive.
  *ES: no se ganan puntos de distancia mientras hay un tank vivo.*
- [ ] `optional/l4d2_tank_horde_monitor`: during infinite-horde events, the horde pauses while a tank
      is up; if survivors push ahead to skip the tank it comes back, stronger the further they go.
      **Undecided:** random players need it explained or they'll rush; idea: make it switchable and
      announce the rule when it's on (see IDEAS).
  *ES: en eventos de horda infinita, la horda se pausa mientras hay un tank; si los supervivientes
  avanzan para saltarse el tank vuelve, más fuerte cuanto más avanzan. **Sin decidir:** hay que
  explicárselo a los randoms o van a rushear; idea: que se pueda prender y apagar y que anuncie la
  regla cuando está activo (ver IDEAS).*
- [ ] `optional/l4d_tank_painfade`: tank's screen flashes red when hurt.
  *ES: la pantalla del tank se pone roja al recibir daño.*
- [x] `optional/l4d_tankpunchstuckfix`: punched survivors don't get stuck in the ceiling. (Close to a pure fix.)
  *ES: los supervivientes golpeados no se quedan trabados en el techo. (Casi una corrección pura.)*
- [x] `optional/rock_stumble_block`: rocks don't vanish if the tank is stumbled mid-throw. (Close to a pure fix.)
  *ES: las rocas no desaparecen si el tank se tambalea a mitad del lanzamiento. (Casi una corrección pura.)*
- [x] `optional/l4d2_bw_rock_hit`: rocks don't pass through black-and-white survivors. (Close to a pure fix.)
  *ES: las rocas no atraviesan a supervivientes en blanco y negro. (Casi una corrección pura.)*
- [x] `optional/smart_ai_rock`: AI tanks don't throw underhand rocks they can't aim.
  *ES: los tanks de la IA no lanzan rocas por abajo que no pueden apuntar.*
- [ ] `optional/l4d2_profitless_ai_tank`: passing the tank to AI doesn't give a free respawn.
  *ES: pasarle el tank a la IA no te da una reaparición gratis.*
- [ ] `optional/boomer_horde_equalizer_refactored` (**off since 2026-10-03**: the owner suspects it misbehaves; to check): the boomer's horde is a fixed size per survivor
      vomited, instead of depending on how many zombies were already nearby (in vanilla the same
      boom can bring 10 zombies to one team and 30 to the other). *needs sourcescramble*
  *ES: la horda del boomer tiene un tamaño fijo por superviviente vomitado, en vez de depender de
  cuántos zombis había cerca (en vanilla el mismo vómito puede traer 10 zombis a un equipo y 30 al otro).*
- [x] `optional/l4d_equalise_alarm_cars`: the same cars are alarmed for both teams.
  *ES: los mismos autos tienen alarma para ambos equipos.*
- [ ] `optional/l4d2_ledgeblock`: no ledge hanging on some maps.
  *ES: en algunos mapas no se puede quedar colgado de los bordes.*
- [ ] `optional/eq_finale_tanks`: changes how many tanks spawn in finales.
  *ES: cambia cuántos tanks aparecen en los finales.*
- [x] `optional/l4d2_antibaiter`: forces a horde if infected wait too long to attack.
  *ES: fuerza una horda si los infectados esperan demasiado para atacar.*
- [x] `optional/l4d2_collision_adjustments`: rocks pass through commons, etc. *needs collisionhook*
  *ES: las rocas atraviesan a los comunes, etc.*

## 8. Competitive-only (not suggested for the lite config) · Solo competitivo (no sugerido para la config lite)

These only make sense with ready-up / scoring / confogl, so they belong in the Vanilla+ match
mode if anywhere: `readyup`, `l4d2_hybrid_scoremod_zone`, `caster_system`, `spechud`,
`panel_text` (only adds text to the Ready-Up screen), `cfg_motd`, `confoglcompmod`, `match_vote`, `predictable_unloader`,
`l4d2_blind_infected`, `l4d2_map_transitions`, `l4d2_saferoom_detect`.
*ES: Estos solo tienen sentido con ready-up / sistema de puntaje / confogl, así que, si van en
algún lado, es en el modo Vanilla+: `readyup`, `l4d2_hybrid_scoremod_zone`, `caster_system`,
`spechud`, `panel_text` (solo agrega texto a la pantalla de Ready-Up), `cfg_motd`, `confoglcompmod`,
`match_vote`, `predictable_unloader`, `l4d2_blind_infected`, `l4d2_map_transitions`, `l4d2_saferoom_detect`.*

> **Ready-Up check (2026-10-01):** of every plugin here, only `l4d_tank_control_eq` (now patched,
> see section 5) and `panel_text` *require* Ready-Up. All the others just use it when it's there.
> *ES: **Revisión de Ready-Up (2026-10-01):** de todos los plugins de aquí, solo `l4d_tank_control_eq`
> (ya parchado, ver sección 5) y `panel_text` *requieren* Ready-Up. Los demás solo lo usan si está.*
