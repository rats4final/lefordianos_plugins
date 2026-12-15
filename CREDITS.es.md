[English](CREDITS.md)

# Créditos y fuentes

Este repo se apoya en el trabajo de otras personas. Esta página lista de dónde viene todo.

## Repos de referencia

Están al lado de este repo (no adentro). `tools/fetch_refs.py` los clona todos en los commits fijados
en [`tools/refs.txt`](tools/refs.txt), así todo se puede rearmar con un solo comando.

| Repo | Autor(es) principal(es) | Para qué lo usamos |
|---|---|---|
| [L4D2-Competitive-Rework](https://github.com/SirPlease/L4D2-Competitive-Rework) | Sir (SirPlease), con el Confogl Team, A1m`, Forgetest, Visor, Jahze, ProdigySim y los muchos colaboradores de su README | La mayoría de las correcciones y plugins de comodidad, configs de stripper de ZoneMod, extensiones (sourcescramble, collisionhook, actions, builtinvotes) |
| [L4D1_2-Plugins](https://github.com/fbef0102/L4D1_2-Plugins) | Harry Potter (fbef0102) | `l4d_afk_commands`, `gamemode-based_configs`, `!marcar` (`l4d2_item_hint`, con BHaType y fdxx), mission manager/ACS, muchas correcciones |
| [Game-Private_Plugin](https://github.com/fbef0102/Game-Private_Plugin) | Harry Potter (fbef0102) | Tutoriales de servidor (Stripper, l4dtoolz, tickrate) |
| [MoYu_Server_Stupid_Plugins](https://github.com/Target5150/MoYu_Server_Stupid_Plugins) | Forgetest (Target5150) y colaboradores | Correcciones; ideas para `lef_score_info` |
| [Left4DHooks](https://github.com/SilvDev/Left4DHooks) | Silvers (SilverShot) | La librería que usa casi todo plugin |
| [Various_Scripts_Collection](https://github.com/SilvDev/Various_Scripts_Collection) | Silvers | Correcciones de exploits, `l4d_heartbeat`, verificador de actualizaciones, extras visuales |
| [Vote_Mode](https://github.com/SilvDev/Vote_Mode), [Console_Spam_Patches](https://github.com/SilvDev/Console_Spam_Patches), [Dissolve_Infected](https://github.com/SilvDev/Dissolve_Infected), [Dynamic_Light](https://github.com/SilvDev/Dynamic_Light) | Silvers | Votación de modo de juego, consola, visuales |
| [Left-4-fix](https://github.com/LuxLuma/Left-4-fix), [Enhanced Throwables](https://github.com/LuxLuma/-L4D-L4D2-Enhanced-Throwables) | Lux (LuxLuma) | Correcciones del desfibrilador y la witch, exploits |
| [l4d2_mission_manager](https://github.com/rikka0w0/l4d2_mission_manager) | rikka0w0 | API de la lista de mapas; su cambio automático de campaña se usó hasta el 2026-10-04 (reemplazado por `lef_campaigns`) |
| [l4d2-karma-kill-system](https://github.com/eyal282/l4d2-karma-kill-system) | eyal282 (myGaming) | Anuncios de karma kill |
| [l4dtoolz](https://github.com/lakwsh/l4dtoolz) | lakwsh (basado en el L4DToolZ original) | Más de 8 jugadores, desbloqueo de tickrate, arreglo del error de logon de Steam |
| [sm-plugin-SMAC](https://github.com/srcdslab/sm-plugin-SMAC) | srcdslab, fork de SMAC de GoD-Tony, Silenci0 y colaboradores | Antitrampas |
| [sm-plugin-lilac](https://github.com/srcdslab/sm-plugin-lilac) | srcdslab, fork de Little Anti-Cheat de J-Tanzanite | Antitrampas |
| [Sourcemod-Plugins](https://github.com/fbef0102/Sourcemod-Plugins) | Harry Potter (fbef0102) | `cannounce` (mensajes de conexión), `smd_advertisements` (mensajes del servidor) |
| [Multi-Colors](https://github.com/Bara/Multi-Colors) | Bara | Include `multicolors`, necesario para compilar SMAC |
| [sourcetvsupport](https://github.com/shqke/sourcetvsupport) | shqke | Arreglos de SourceTV / grabación de demos (planeado) |
| [Practiceogl-Rework](https://github.com/AoC-Gamers/Practiceogl-Rework) | AoC-Gamers | Ejemplo de un modo de partida hecho sobre ZoneMod |
| [AoC-Gamers](https://github.com/orgs/AoC-Gamers/repositories): CallVote-Manager, L4D2-Family-Share, L4D2-Player-Skills, L4D2-Player-Stats, L4D2-CommSuite, T1-ZM, SuperVanilla, L4D2-Competitive-Rework-Fix y otros | AoC-Gamers | Referencia para seguimiento de votaciones, estadísticas, Family Sharing y variantes casuales de ZoneMod (ver IDEAS) |
| [actions.ext](https://github.com/Vinillia/actions.ext) | Vinillia | Extensión Actions 3.9.2 (más nueva que la del repo competitivo) |
| [sm-ripext](https://github.com/ErikMinekus/sm-ripext) | Erik Minekus | Extensión REST in Pawn (HTTP + JSON), la usa `lef_steam_bans` |

## Plugins de AlliedModders

Guardados sin cambios en [`alliedmodders/`](alliedmodders/), una carpeta por autor.

| Autor | Plugin | Versión | Hilo del foro |
|---|---|---|---|
| -=BwA=- Jester | Players Panel and Switch Menu (`l4d2_bwa_teamspanel`) | 1.2.2 | Foros de AlliedModders |
| Mart | Throwable Announcer (`l4d_throwable_announcer`) | 1.0.8 | [t=327613](https://forums.alliedmods.net/showthread.php?t=327613) |
| Mart | Explosion Announcer (`l4d_explosion_announcer`) | 1.0.8 | [t=328006](https://forums.alliedmods.net/showthread.php?t=328006) |
| Mart | Upgrade Ammo Pack Deploy Announce (`l4d2_pack_deploy_announce`) | 1.0.0 | [t=341472](https://forums.alliedmods.net/showthread.php?t=341472) |
| Mart | Scripted HUD (`l4d2_scripted_hud`) | 1.0.2 | [t=331212](https://forums.alliedmods.net/showthread.php?t=331212) |
| Mart | Dead Center Mall - Alarm Announce (`l4d_c1m3_alarm_announce`) | 1.0.1 | [t=348587](https://forums.alliedmods.net/showthread.php?t=348587) |
| Mart | Adrenaline Countdown (`l4d2_adrenaline_countdown`) | 1.0.0 | [t=353439](https://forums.alliedmods.net/showthread.php?t=353439) |
| Mart | No Mercy Sewers No Ghost Collision Warehouse Door (`l4d_nomercy_sewers_whdoor`) | 1.0.0 | [t=353435](https://forums.alliedmods.net/showthread.php?t=353435) |
| JustMadMan | Who Vomit Me (`l4d2_who_vomit_me`) | 1.0 | AlliedModders (descargado el 2026-12-13) |
| Mart | Restore Mission Survivor Damage on Reconnect (`l4d_survivordamagerestore`) | 1.0.1 | [t=353361](https://forums.alliedmods.net/showthread.php?t=353361) |
| Garphyield | L4D2 Server World Wide Rank & Tracker (`L4D2_WorldWideRankTracker`) | 1.0 | AlliedModders (descargado el 2026-12-13) |
| SilverShot (Silvers); 1.6.1 by CyberZoio | Lift Music (`l4d_lift_music`) | 1.6.1 | [t=157267](https://forums.alliedmods.net/showthread.php?t=157267), [CyberZoio's repo](https://github.com/CyberZoio/cyberzoio-l4d2-plugins-public) |
| CyberZoio | L4D2 Santa Hats (`l4d2_santa_hats`) | 1.5.3 | [GitHub](https://github.com/CyberZoio/cyberzoio-l4d2-plugins-public) |
| BatoSaiX | Survivor Bots - No Revive Under Threat (`l4d2_sb_norevive`) | 1.7.2 | AlliedModders (descargado el 2026-12-13) |
| Haze_of_dream | Discord Server Status (`discord_server_status`) | 1.0 | AlliedModders (descargado el 2026-12-13) |
| BatoSaiX | Prevent Survivor Bots from switching to their secondary (`l4d2_bot_no_auto_secondary`) | 1.8.2 | [p=2844342](https://forums.alliedmods.net/showthread.php?p=2844342) (descargado el 2026-12-15) |
| BatoSaiX | Survivor Bots SI & Tank and Witch Avoidance (`l4d2_sb_hazard_avoidance`) | 2.13.1 | [p=2845028](https://forums.alliedmods.net/showthread.php?p=2845028) (descargado el 2026-12-15) |
| BatoSaiX | Prevent Survivor Bots from switching to their Medkits (`l4d2_bot_medkit_threat_blocker`) | 1.4.0 | [p=2846697](https://forums.alliedmods.net/showthread.php?p=2846697) (descargado el 2026-12-15) |
| SilverShot (Silvers) | Bot Healing Values (`l4d_bot_healing`) | 2.4 | [p=2785360](https://forums.alliedmods.net/showthread.php?p=2785360) |
| Zheldorg | Special Infected Bot On Ladder Glitch Fix (`l4d2_SI_bot_OnLadderGlitchFix`) | 0.6 | [p=2780716](https://forums.alliedmods.net/showthread.php?p=2780716) |
| little_froy | bot takeover (after death) (`bot_takeover`) | 4.7 | [p=2819160](https://forums.alliedmods.net/showthread.php?p=2819160) |
| MoRanYue, del `l4d2_sb_ai_improver` de Emana202 | Survivor Bot Melee Fix (`l4d2_bot_melee_fix`) | 1.0 | [p=2845505](https://forums.alliedmods.net/showthread.php?p=2845505) (descargado el 2026-12-15) |
| NoroHime | Announce Health (`l4d_announce_healer`) | 1.2.1 | [Perfil de Steam](https://steamcommunity.com/id/NoroHime/) |
| SilverShot (Silvers) | Fire Glow (`l4d_fire_glow`) | 1.8 | [t=186617](https://forums.alliedmods.net/showthread.php?t=186617) |
| SilverShot (Silvers) | Bots Ignore PipeBombs and Shoot (`l4d_pipebomb_ignore`) | 2.0 | [t=333464](https://forums.alliedmods.net/showthread.php?t=333464) |
| Buster "Mr. Zero" Nielsen, fork de cravenge y Dragokas | Scene Processor (`sceneprocessor`) | 1.33.3 | [t=241585](https://forums.alliedmods.net/showthread.php?t=241585) |
| pan0s | L4D2 Menu (`l4d2_menu`) | 1.2 | [t=332614](https://forums.alliedmods.net/showthread.php?t=332614) |
| Merc1less | Tank!Time! (`l4d2_tanktime`, para mutation19), con sus cambios de mapas y VScripts | 1.2.3 | [t=248745](https://forums.alliedmods.net/showthread.php?t=248745) |
| pan0s | Statistic And Ranking System (`l4d2_srs`) | 2.5 | Foros de AlliedModders; incluye HexTags (Hexah), Chat-Processor (Drixevel) y GeoResolver (Hattrick HKS) |

## Código que adaptamos

| Nuestro plugin | Basado en |
|---|---|
| `lef_teams_panel` | Players Panel and Switch Menu de -=BwA=- Jester, que a su vez se basó en TeamSWITCH (SkyDavid), l4d_teamspanel (OtterNas3) y SpecStaysSpec (DieTeetasse) |
| `lef_boss_spawns` | Bloqueo de lugar de aparición adaptado del módulo BossSpawning de confogl (Confogl Team) |
| `lef_score_info` | Idea de `l4d2_score_difference` de Forgetest y vikingo12 |
| `lef_comeback_bonus` | Usa `l4d2_penalty_bonus` (Tabun, A1m`; repo competitivo) |
| `lef_admin_restore` | Mejora el `admin_hp` de Harry Potter |
| `lef_client_cvars` | Versión independiente del módulo ClientSettings de confogl (Confogl Team); lista de cvars del `cvar_tracking.cfg` del repo competitivo |
| `lef_votes` | Ideas del `l4d_votes_5` (archivado) y del `l4d2_vote_change` de Harry Potter; include del mission manager de Harry Potter, basado en el de rikka0w0 |
| `lef_round_start` | Método para retener el refugio (`warp_to_start_area`) de Ready-Up (repo competitivo) |
| `lef_game_hints` | Idea de medir la distancia como parte del mapa, del `no-rushing` de Harry Potter |
| `lef_steam_bans` | Idea del VAC Status Checker de StevoTVR ([t=80942](https://forums.alliedmods.net/showthread.php?t=80942)), que Harry Potter tiene como `vacbans` |
| `lef_t1_mode` | Funciones de conversión de armas de l4d2util, como las usa `l4d2_weaponrules` (ProdigySim); la idea de precargar armas de CS viene de `l4d2_sniper_precache` (Visor, A1m`) |
| `l4d2_playstats` (parchado) | Player Statistics de Tabun y A1m` (repo competitivo) |
| `pause` (parchado) | Pause plugin de CanadaRox, Sir, Forgetest y A1m` (repo competitivo) |
| `l4d_thirdpersonshoulderblock` (parchado) | Thirdpersonshoulder Block de Don (repo competitivo) |
| `si_class_announce` (parchado) | Special Infected Class Announce de Tabun y Forgetest (repo competitivo) |
| `l4d_tank_control_eq` (parchado) | L4D2 Tank Control de arti, con Sheo, Sir y Altair-Sossai (repo competitivo) |
| `l4d_tank_pass` (parchado) | Tank Pass de Harry Potter (fbef0102) |
| `discord_server_status` (parchado) | Discord Server Status de Haze_of_dream |
| `l4d2_santa_hats` (parchado) | L4D2 Santa Hats de CyberZoio; modelo del gorro B.M.O.C. de Valve (TF2), preparado por Noel TF2 ([GameBanana 206125](https://gamebanana.com/mods/206125)) |
| `lef_crash_slots` (nuestro, la idea) | Crash Reserved Slots (`crash_slots`) de steeg: guardar el lugar del que crashea, y qué motivos de desconexión son un crash |
| `lef_net_warn` | Nada copiado; la idea viene del pedido de capturas de `net_graph` a los amigos |
| `lef_weapon_spawns` | T1 Weapon Spawn Variety (`l4d2_weapon_spawn_variety`) de Sir: mismas armas en las dos mitades y lugares fijos de nivel 1 como grupos |
| `l4d2_pickup` (parchado) | L4D2 Pick-up Changes de Sir y A1m` (repo competitivo) |
| `l4d2_bot_melee_fix` (parchado) | Survivor Bot Melee Fix de MoRanYue, del `l4d2_sb_ai_improver` de Emana202 |
| `l4d2_bot_medkit_threat_blocker` (parchado) | Prevent Survivor Bots from switching to their Medkits de BatoSaiX |
| `lef_bot_t3` | El ajuste "Tier 2" del Weapons Info Editor de Silvers, sugerido en el hilo Bots Pickup T3s de DeathChaos25 |
| `lef_tank_help` | Usa el pase de `l4d_tank_pass` de Harry Potter y las barras de control de `l4d_tank_control_eq` |
| `lef_tanktime` | Port del Tank!Time! de Merc1less: sus reglas de juego, datos de mapas, cambios de mapas de Stripper y cambios de VScripts. Frases en español en parte de la traducción de Torpedo |

Si falta algo o un crédito está mal, avísennos y lo corregimos.
