[Español](README.es.md)

# Other authors' plugins

Original source of plugins by other AlliedModders authors, kept **unchanged** for reference.
One folder per author, one folder per plugin inside it.

When we rewrite or improve one of these, the new version goes in [`plugins/`](../plugins/) and
the original stays here, so we can always compare against it.

| Author | Plugin | Source | Our version |
|---|---|---|---|
| -=BwA=- Jester | `l4d2_bwa_teamspanel` (Players Panel and Switch Menu 1.2.2) | AlliedModders forums | [`lef_teams_panel`](../plugins/lef_teams_panel/) |
| Mart | Throwable / Explosion announcers, Upgrade pack announce, Scripted HUD | AlliedModders | — |
| NoroHime | `l4d_announce_healer` | AlliedModders | — |
| SilverShot | `l4d_fire_glow`, `l4d_pipebomb_ignore` | AlliedModders | — |
| Buster "Mr. Zero" Nielsen; fork by cravenge and Dragokas | `sceneprocessor` 1.33.3 (needed by Harry's `l4d2_survivor_mourn_fix`; copy from Harry Potter's Rotoblin-AZMod repo) | [AlliedModders t=241585](https://forums.alliedmods.net/showthread.php?t=241585) | — |
| pan0s | `l4d2_menu`, `l4d2_srs` (zip contents, without compiled binaries) | AlliedModders | — |
| Merc1less | `l4d2_tanktime` (Tank!Time! 1.2.3 for mutation19: plugin, gamedata, translations, Stripper files, VScripts; without the binary and its bundled colors.inc) | [AlliedModders t=248745](https://forums.alliedmods.net/showthread.php?t=248745) | [`lef_tanktime`](../plugins/lef_tanktime/) |
| Mart | Mall alarm announce, Adrenaline countdown, No Mercy sewers ghost door | AlliedModders | — |
| JustMadMan | `l4d2_who_vomit_me` | AlliedModders | — |
| Mart | `l4d_survivordamagerestore` | AlliedModders | — |
| Garphyield | `L4D2_WorldWideRankTracker` | AlliedModders | — |
| BatoSaiX | `l4d2_sb_norevive` (1.7.2) | AlliedModders | — |
| Haze_of_dream | `discord_server_status` (1.0) | AlliedModders | [`discord_server_status`](../plugins/discord_server_status/) |
| BatoSaiX | `l4d2_bot_no_auto_secondary` (1.8.2), `l4d2_sb_hazard_avoidance` (2.13.1), `l4d2_bot_medkit_threat_blocker` (1.4.0) | AlliedModders | [`l4d2_bot_medkit_threat_blocker`](../plugins/l4d2_bot_medkit_threat_blocker/) |
| SilverShot | `l4d_bot_healing` (Bot Healing Values 2.4, with its gamedata) | AlliedModders | — |
| Zheldorg | `l4d2_SI_bot_OnLadderGlitchFix` (0.6) | AlliedModders | — |
| little_froy | `bot_takeover` (4.7, with its phrases; Spanish is ours) | AlliedModders | — |
| MoRanYue | `l4d2_bot_melee_fix` (1.0, from Emana202's `l4d2_sb_ai_improver`) | AlliedModders | [`l4d2_bot_melee_fix`](../plugins/l4d2_bot_melee_fix/) |

Versions and forum links for each one are in [CREDITS.md](../CREDITS.md). Compiled files (`.smx`, `.so`, `.dll`) are not kept.

To add one: create `alliedmodders/<Author>/<plugin>/`, drop the `.sp` (plus any gamedata or
translation files) in it, and add a row above with the forum link.
