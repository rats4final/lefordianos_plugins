[Español](CREDITS.es.md)

# Credits and sources

This repo stands on other people's work. This page lists where everything comes from.

## Reference repos

These live next to this repo (not inside it). `tools/fetch_refs.py` clones them all at the commits
pinned in [`tools/refs.txt`](tools/refs.txt), so the setup can be rebuilt with one command.

| Repo | Main author(s) | What we use it for |
|---|---|---|
| [L4D2-Competitive-Rework](https://github.com/SirPlease/L4D2-Competitive-Rework) | Sir (SirPlease), with the Confogl Team, A1m`, Forgetest, Visor, Jahze, ProdigySim and the many contributors in its README | Most of the bug fixes and QoL plugins, ZoneMod stripper configs, extensions (sourcescramble, collisionhook, actions, builtinvotes) |
| [L4D1_2-Plugins](https://github.com/fbef0102/L4D1_2-Plugins) | Harry Potter (fbef0102) | `l4d_afk_commands`, `gamemode-based_configs`, `!marcar` (`l4d2_item_hint`, with BHaType and fdxx), mission manager/ACS, many fixes |
| [Game-Private_Plugin](https://github.com/fbef0102/Game-Private_Plugin) | Harry Potter (fbef0102) | Server tutorials (Stripper, l4dtoolz, tickrate) |
| [MoYu_Server_Stupid_Plugins](https://github.com/Target5150/MoYu_Server_Stupid_Plugins) | Forgetest (Target5150) and contributors | Fixes; ideas for `lef_score_info` |
| [Left4DHooks](https://github.com/SilvDev/Left4DHooks) | Silvers (SilverShot) | The library almost every plugin uses |
| [Various_Scripts_Collection](https://github.com/SilvDev/Various_Scripts_Collection) | Silvers | Exploit fixes, `l4d_heartbeat`, plugin updates checker, visual extras |
| [Vote_Mode](https://github.com/SilvDev/Vote_Mode), [Console_Spam_Patches](https://github.com/SilvDev/Console_Spam_Patches), [Dissolve_Infected](https://github.com/SilvDev/Dissolve_Infected), [Dynamic_Light](https://github.com/SilvDev/Dynamic_Light) | Silvers | Game mode votes, console fixes, visuals |
| [Left-4-fix](https://github.com/LuxLuma/Left-4-fix), [Enhanced Throwables](https://github.com/LuxLuma/-L4D-L4D2-Enhanced-Throwables) | Lux (LuxLuma) | Defib and witch fixes, exploit fixes |
| [l4d2_mission_manager](https://github.com/rikka0w0/l4d2_mission_manager) | rikka0w0 | Map list API; its automatic campaign switcher was used until 2026-10-04 (replaced by `lef_campaigns`) |
| [l4d2-karma-kill-system](https://github.com/eyal282/l4d2-karma-kill-system) | eyal282 (myGaming) | Karma kill announcements |
| [l4dtoolz](https://github.com/lakwsh/l4dtoolz) | lakwsh (based on the original L4DToolZ) | More than 8 players, tickrate unlock, Steam logon workaround |
| [sm-plugin-SMAC](https://github.com/srcdslab/sm-plugin-SMAC) | srcdslab, fork of SMAC by GoD-Tony, Silenci0 and contributors | Anti-cheat |
| [sm-plugin-lilac](https://github.com/srcdslab/sm-plugin-lilac) | srcdslab, fork of Little Anti-Cheat by J-Tanzanite | Anti-cheat |
| [Sourcemod-Plugins](https://github.com/fbef0102/Sourcemod-Plugins) | Harry Potter (fbef0102) | `cannounce` (connect messages), `smd_advertisements` (server messages) |
| [Multi-Colors](https://github.com/Bara/Multi-Colors) | Bara | `multicolors` include, needed to compile SMAC |
| [sourcetvsupport](https://github.com/shqke/sourcetvsupport) | shqke | SourceTV / demo recording fixes (planned) |
| [Practiceogl-Rework](https://github.com/AoC-Gamers/Practiceogl-Rework) | AoC-Gamers | Example of a match mode built on ZoneMod |
| [AoC-Gamers](https://github.com/orgs/AoC-Gamers/repositories): CallVote-Manager, L4D2-Family-Share, L4D2-Player-Skills, L4D2-Player-Stats, L4D2-CommSuite, T1-ZM, SuperVanilla, L4D2-Competitive-Rework-Fix and others | AoC-Gamers | Reference for vote tracking, stats, Family Sharing and casual ZoneMod variants (see IDEAS) |
| [actions.ext](https://github.com/Vinillia/actions.ext) | Vinillia | Actions extension 3.9.2 (newer than the competitive repo's build) |
| [sm-ripext](https://github.com/ErikMinekus/sm-ripext) | Erik Minekus | REST in Pawn extension (HTTP + JSON), used by `lef_steam_bans` |

## AlliedModders plugins

Kept unchanged in [`alliedmodders/`](alliedmodders/), one folder per author.

| Author | Plugin | Version | Forum thread |
|---|---|---|---|
| -=BwA=- Jester | Players Panel and Switch Menu (`l4d2_bwa_teamspanel`) | 1.2.2 | AlliedModders forums |
| Mart | Throwable Announcer (`l4d_throwable_announcer`) | 1.0.8 | [t=327613](https://forums.alliedmods.net/showthread.php?t=327613) |
| Mart | Explosion Announcer (`l4d_explosion_announcer`) | 1.0.8 | [t=328006](https://forums.alliedmods.net/showthread.php?t=328006) |
| Mart | Upgrade Ammo Pack Deploy Announce (`l4d2_pack_deploy_announce`) | 1.0.0 | [t=341472](https://forums.alliedmods.net/showthread.php?t=341472) |
| Mart | Scripted HUD (`l4d2_scripted_hud`) | 1.0.2 | [t=331212](https://forums.alliedmods.net/showthread.php?t=331212) |
| Mart | Dead Center Mall - Alarm Announce (`l4d_c1m3_alarm_announce`) | 1.0.1 | [t=348587](https://forums.alliedmods.net/showthread.php?t=348587) |
| Mart | Adrenaline Countdown (`l4d2_adrenaline_countdown`) | 1.0.0 | [t=353439](https://forums.alliedmods.net/showthread.php?t=353439) |
| Mart | No Mercy Sewers No Ghost Collision Warehouse Door (`l4d_nomercy_sewers_whdoor`) | 1.0.0 | [t=353435](https://forums.alliedmods.net/showthread.php?t=353435) |
| JustMadMan | Who Vomit Me (`l4d2_who_vomit_me`) | 1.0 | AlliedModders (downloaded 2026-12-13) |
| Mart | Restore Mission Survivor Damage on Reconnect (`l4d_survivordamagerestore`) | 1.0.1 | [t=353361](https://forums.alliedmods.net/showthread.php?t=353361) |
| Garphyield | L4D2 Server World Wide Rank & Tracker (`L4D2_WorldWideRankTracker`) | 1.0 | AlliedModders (downloaded 2026-12-13) |
| SilverShot (Silvers); 1.6.1 by CyberZoio | Lift Music (`l4d_lift_music`) | 1.6.1 | [t=157267](https://forums.alliedmods.net/showthread.php?t=157267), [CyberZoio's repo](https://github.com/CyberZoio/cyberzoio-l4d2-plugins-public) |
| CyberZoio | L4D2 Santa Hats (`l4d2_santa_hats`) | 1.5.3 | [GitHub](https://github.com/CyberZoio/cyberzoio-l4d2-plugins-public) |
| BatoSaiX | Survivor Bots - No Revive Under Threat (`l4d2_sb_norevive`) | 1.7.2 | AlliedModders (downloaded 2026-12-13) |
| Haze_of_dream | Discord Server Status (`discord_server_status`) | 1.0 | AlliedModders (downloaded 2026-12-13) |
| BatoSaiX | Prevent Survivor Bots from switching to their secondary (`l4d2_bot_no_auto_secondary`) | 1.8.2 | [p=2844342](https://forums.alliedmods.net/showthread.php?p=2844342) (downloaded 2026-12-15) |
| BatoSaiX | Survivor Bots SI & Tank and Witch Avoidance (`l4d2_sb_hazard_avoidance`) | 2.13.1 | [p=2845028](https://forums.alliedmods.net/showthread.php?p=2845028) (downloaded 2026-12-15) |
| BatoSaiX | Prevent Survivor Bots from switching to their Medkits (`l4d2_bot_medkit_threat_blocker`) | 1.4.0 | [p=2846697](https://forums.alliedmods.net/showthread.php?p=2846697) (downloaded 2026-12-15) |
| SilverShot (Silvers) | Bot Healing Values (`l4d_bot_healing`) | 2.4 | [p=2785360](https://forums.alliedmods.net/showthread.php?p=2785360) |
| Zheldorg | Special Infected Bot On Ladder Glitch Fix (`l4d2_SI_bot_OnLadderGlitchFix`) | 0.6 | [p=2780716](https://forums.alliedmods.net/showthread.php?p=2780716) |
| little_froy | bot takeover (after death) (`bot_takeover`) | 4.7 | [p=2819160](https://forums.alliedmods.net/showthread.php?p=2819160) |
| MoRanYue, from Emana202's `l4d2_sb_ai_improver` | Survivor Bot Melee Fix (`l4d2_bot_melee_fix`) | 1.0 | [p=2845505](https://forums.alliedmods.net/showthread.php?p=2845505) (downloaded 2026-12-15) |
| NoroHime | Announce Health (`l4d_announce_healer`) | 1.2.1 | [Steam profile](https://steamcommunity.com/id/NoroHime/) |
| SilverShot (Silvers) | Fire Glow (`l4d_fire_glow`) | 1.8 | [t=186617](https://forums.alliedmods.net/showthread.php?t=186617) |
| SilverShot (Silvers) | Bots Ignore PipeBombs and Shoot (`l4d_pipebomb_ignore`) | 2.0 | [t=333464](https://forums.alliedmods.net/showthread.php?t=333464) |
| Buster "Mr. Zero" Nielsen, fork by cravenge and Dragokas | Scene Processor (`sceneprocessor`) | 1.33.3 | [t=241585](https://forums.alliedmods.net/showthread.php?t=241585) |
| pan0s | L4D2 Menu (`l4d2_menu`) | 1.2 | [t=332614](https://forums.alliedmods.net/showthread.php?t=332614) |
| Merc1less | Tank!Time! (`l4d2_tanktime`, for mutation19), with its map changes and VScripts | 1.2.3 | [t=248745](https://forums.alliedmods.net/showthread.php?t=248745) |
| pan0s | Statistic And Ranking System (`l4d2_srs`) | 2.5 | AlliedModders forums; bundles HexTags (Hexah), Chat-Processor (Drixevel) and GeoResolver (Hattrick HKS) |

## Code we adapted

| Our plugin | Based on |
|---|---|
| `lef_teams_panel` | Players Panel and Switch Menu by -=BwA=- Jester, which built on TeamSWITCH (SkyDavid), l4d_teamspanel (OtterNas3) and SpecStaysSpec (DieTeetasse) |
| `lef_boss_spawns` | Spawn locking ported from confogl's BossSpawning module (Confogl Team) |
| `lef_score_info` | Idea from `l4d2_score_difference` by Forgetest and vikingo12 |
| `lef_comeback_bonus` | Uses `l4d2_penalty_bonus` (Tabun, A1m`; competitive repo) |
| `lef_admin_restore` | Improves `admin_hp` by Harry Potter |
| `lef_client_cvars` | Port of confogl's ClientSettings module (Confogl Team); cvar list from the competitive repo's `cvar_tracking.cfg` |
| `lef_votes` | Ideas from Harry Potter's `l4d_votes_5` (archived) and `l4d2_vote_change`; mission manager include by Harry Potter, based on rikka0w0's |
| `lef_round_start` | Saferoom hold method (`warp_to_start_area`) from Ready-Up (competitive repo) |
| `lef_game_hints` | Distance-as-share-of-the-map idea from Harry Potter's `no-rushing` |
| `lef_steam_bans` | Idea from StevoTVR's VAC Status Checker ([t=80942](https://forums.alliedmods.net/showthread.php?t=80942)), forked by Harry Potter as `vacbans` |
| `lef_t1_mode` | Weapon conversion stocks from l4d2util, as used by `l4d2_weaponrules` (ProdigySim); CS weapon precache idea from `l4d2_sniper_precache` (Visor, A1m`) |
| `l4d2_playstats` (patched) | Player Statistics by Tabun and A1m` (competitive repo) |
| `pause` (patched) | Pause plugin by CanadaRox, Sir, Forgetest and A1m` (competitive repo) |
| `l4d_thirdpersonshoulderblock` (patched) | Thirdpersonshoulder Block by Don (competitive repo) |
| `si_class_announce` (patched) | Special Infected Class Announce by Tabun and Forgetest (competitive repo) |
| `l4d_tank_control_eq` (patched) | L4D2 Tank Control by arti, with Sheo, Sir and Altair-Sossai (competitive repo) |
| `l4d_tank_pass` (patched) | Tank Pass by Harry Potter (fbef0102) |
| `discord_server_status` (patched) | Discord Server Status by Haze_of_dream |
| `l4d2_santa_hats` (patched) | L4D2 Santa Hats by CyberZoio; hat model B.M.O.C. by Valve (TF2), prepared by Noel TF2 ([GameBanana 206125](https://gamebanana.com/mods/206125)) |
| `lef_crash_slots` (ours, the idea) | Crash Reserved Slots (`crash_slots`) by steeg: keeping a crasher's spot, and which disconnect reasons mean a crash |
| `lef_net_warn` | Nothing copied; the idea came from asking friends for `net_graph` screenshots |
| `lef_weapon_spawns` | T1 Weapon Spawn Variety (`l4d2_weapon_spawn_variety`) by Sir: same guns in both halves, fixed tier 1 spots as pools |
| `l4d2_pickup` (patched) | L4D2 Pick-up Changes by Sir and A1m` (competitive repo) |
| `l4d2_bot_melee_fix` (patched) | Survivor Bot Melee Fix by MoRanYue, from Emana202's `l4d2_sb_ai_improver` |
| `l4d2_bot_medkit_threat_blocker` (patched) | Prevent Survivor Bots from switching to their Medkits by BatoSaiX |
| `lef_bot_t3` | The "Tier 2" setting from Silvers' Weapons Info Editor, suggested in DeathChaos25's Bots Pickup T3s thread |
| `lef_tank_help` | Uses the pass of Harry Potter's `l4d_tank_pass` and the control bars of `l4d_tank_control_eq` |
| `lef_tanktime` | Port of Tank!Time! by Merc1less: its game rules, map data, Stripper map changes and VScript changes. Spanish phrases partly from Torpedo's translation |

If something is missing or a credit is wrong, please tell us and we'll fix it.
