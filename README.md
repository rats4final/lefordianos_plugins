[Español](README.es.md)

# Lefordianos Plugins

SourceMod plugins and server configs for our Left 4 Dead 2 versus server. The goal is
**vanilla versus with the quality-of-life and bug fixes** from ZoneMod and friends, without the
competitive balance changes.

What it gives players and admins: [docs/BENEFITS.md](docs/BENEFITS.md). What was built when:
[CHANGELOG.md](CHANGELOG.md). Known problems and their fixes: [docs/KNOWLEDGE.md](docs/KNOWLEDGE.md).
Context for AI assistants: [AGENTS.md](AGENTS.md). Update news and bug reports in Discord:
[docs/DISCORD.md](docs/DISCORD.md).

## Layout

| Folder | What's in it |
|---|---|
| [`plugins/`](plugins/) | Our plugins: new ones, and rewrites/improvements of older ones. One folder per plugin with `scripting/`, `translations/` and a README. |
| [`alliedmodders/`](alliedmodders/) | Other authors' original sources, kept unchanged for reference. One folder per author. |
| [`configs/`](configs/) | Server setups: a lite one without confogl (plugin list to pick from in [`configs/lite/PLUGINS.md`](configs/lite/PLUGINS.md)), and a confogl match mode later. |
| [`IDEAS.md`](IDEAS.md) | Ideas and what's in progress. |

Every doc has a Spanish version next to it (`*.es.md`); the plugin picker is a single file in both languages.

## Plugins

| Plugin | What it does |
|---|---|
| [`lef_teams_panel`](plugins/lef_teams_panel/) | `!teams` panel, `!swapwith` swap requests, and a Team Management admin menu. |
| [`lef_boss_spawns`](plugins/lef_boss_spawns/) | Per-map tank/witch chance, same spawn spot for both teams, flows announced. |
| [`lef_score_info`](plugins/lef_score_info/) | Explains versus scores: map value, gap, what's needed to come back, map wins. No point changes. |
| [`lef_comeback_bonus`](plugins/lef_comeback_bonus/) | The trailing team earns a capped bonus on the distance it covers. Parked: not in the lite package. |
| [`lef_admin_restore`](plugins/lef_admin_restore/) | `!heal`, `!restore` to undo what teammates did to a survivor (HP, incaps, team kills, items), and `!revivir` to bring back someone who killed themselves. |
| [`lef_saferoom_doors`](plugins/lef_saferoom_doors/) | Announces who opened the start saferoom door and who closed the end one with teammates outside. |
| [`lef_t1_mode`](plugins/lef_t1_mode/) | Switchable T1-only weapons mode (cvar, admin or `!t1` vote), configurable. |
| [`lef_client_cvars`](plugins/lef_client_cvars/) | Kicks players whose client cvars give an advantage (fullbright, no fog...); ZoneMod's list, without confogl. |
| [`lef_votes`](plugins/lef_votes/) | `!votes` on the game's vote screen, from a config file: maps, teams, kick (with a short ban, like vanilla), AFK, mute, rules, pause only by vote. Plus a *Lefordianos* category in `!admin`. |
| [`lef_menu`](plugins/lef_menu/) | `!menu`: every player command on the server in one menu; hides what isn't installed. |
| [`lef_round_start`](plugins/lef_round_start/) | Start panel (tank/witch spots, teams) and `!wait`: a vote keeps the saferoom closed until a friend joins. No Ready-Up needed. |
| [`lef_game_hints`](plugins/lef_game_hints/) | Warnings only: rushing, falling behind, holding an infected too long; tips for the tank. |
| [`lef_bot_protect`](plugins/lef_bot_protect/) | Survivor bots take 15% less damage from infected players, so they aren't free kills. |
| [`lef_campaigns`](plugins/lef_campaigns/) | Campaign rotation (replaces ACS): the next campaign is voted in `!votes`; `!next` shows it. |
| [`lef_match`](plugins/lef_match/) | Admin: keeps the scores when the map is changed inside the campaign, restart chapter, return to lobby. |
| [`lef_tank_help`](plugins/lef_tank_help/) | `!pedirtank` asks the tank player for the tank; big notices when the tank is passed and when the control bar runs out. |
| [`lef_aliases`](plugins/lef_aliases/) | Spanish and English shortcuts for the usual commands (`!equipos`, `!pasar`, `!votar`...); `!atajos` lists them. |
| [`lef_reports`](plugins/lef_reports/) | `!bug` / `!idea` from the game to the Discord reports forum, with map, time and score. |
| [`lef_news`](plugins/lef_news/) | Each player sees the latest update news once in chat; `!novedades`. |
| [`lef_crash_slots`](plugins/lef_crash_slots/) | Keeps a crashed player's spot for 5 minutes, so nobody takes it while they restart the game. |
| [`lef_net_warn`](plugins/lef_net_warn/) | Tells a player privately when their connection keeps losing packets, choking or lagging, with the fix and the guide; `!conexion`. |
| [`lef_weapon_spawns`](plugins/lef_weapon_spawns/) | Same random guns in both halves; gentler odds between guns of the same kind (fewer AKs, more MP5s). |
| [`lef_bot_t3`](plugins/lef_bot_t3/) | Survivor bots pick up the M60 (the grenade launcher is optional; the guns themselves stay vanilla). |
| [`lef_map_cvars`](plugins/lef_map_cvars/) | Game settings for single maps, put back on the others (The Park: pills stay pills, no "medkit map"). |
| [`lef_tanktime`](plugins/lef_tanktime/) | The Taaannnk!! mutation (mutation19) for versus: port of Merc1less' Tank!Time! with Left4DHooks; idle in other modes. |
| [`lef_mode_plugins`](plugins/lef_mode_plugins/) | Turns plugins off while a game mode is on (versus tank/boss plugins in mutation19). |
| [`lef_ranks`](plugins/lef_ranks/) | Ranking from map wins (Elo, adapted to teams): `!rank`, `!top`; feeds the balanced shuffle. |
| [`lef_steam_bans`](plugins/lef_steam_bans/) | Tells admins when a joining player has VAC, game or community bans (bans only, nothing else). Needs REST in Pawn and a Steam API key. |
| [`lef_karma_sounds`](plugins/lef_karma_sounds/) | Our own random sound on karma kills (needs FastDL, see [docs/FASTDL.md](docs/FASTDL.md)). |
| [`l4d2_tank_horde_monitor`](plugins/l4d2_tank_horde_monitor/) | Patched copy of the competitive repo's tank horde monitor with an on/off switch and a rule reminder. |
| [`l4d_tank_control_eq`](plugins/l4d_tank_control_eq/) | Patched copy of the competitive repo's tank rotation: no Ready-Up needed, and `!pass` works during a finale event. |
| [`l4d_tank_pass`](plugins/l4d_tank_pass/) | Patched copy of Harry Potter's tank pass: the "choose the tank" vote works, and a pass doesn't eat a control bar. |
| [`discord_server_status`](plugins/discord_server_status/) | Patched copy of Haze_of_dream's Discord status: one message with the map, players and score, in Spanish, the webhook kept out of git. |
| [`l4d2_santa_hats`](plugins/l4d2_santa_hats/) | Patched copy of CyberZoio's Santa hats for the holidays: Spanish chat and menus instead of Portuguese |
| [`l4d2_pickup`](plugins/l4d2_pickup/) | Patched copy of ZoneMod's pick-up changes: passed pills don't switch your gun (melee stays vanilla) |
| [`l4d2_bot_melee_fix`](plugins/l4d2_bot_melee_fix/) | Patched copy of MoRanYue's bot melee fix: bots with a melee weapon use it on hordes and specials (distances fixed, never on a tank or boomer). |
| [`l4d2_bot_medkit_threat_blocker`](plugins/l4d2_bot_medkit_threat_blocker/) | Patched copy of BatoSaiX's: bots don't take out the first aid kit with infected near (ghost infected don't count). |
| [`l4d_thirdpersonshoulderblock`](plugins/l4d_thirdpersonshoulderblock/) | Patched copy of the competitive repo's third person block: tells the player why they were moved to spectators and how to come back. |

## Building

All tools are Python 3 and work on Windows and Linux (on Windows use `py` instead of `python3`).

```bash
python3 tools/fetch_refs.py       # once: clone the reference repos next to this one (pinned commits)
python3 tools/get_sourcemod.py    # once: download our pinned SourceMod 1.12 compiler into tools/sourcemod/
python3 tools/get_extensions.py   # once: download extensions we ship (REST in Pawn, Actions, l4dtoolz) into tools/extensions/
python3 tools/build.py            # build our plugins into build/   (./build.sh is a shortcut)
python3 tools/build.py lef_t1_mode
python3 tools/build_lite.py       # build the full lite config package into build/lite/
python3 tools/make_stripper.py    # regenerate the lite Stripper files from ZoneMod's
python3 tools/sync_server.py      # copy the lite package into the server repo (../l4d2-server)
python3 tools/extract_vscript.py <game dir> <script>   # print one of Valve's VScripts (decrypted)

# Checks
python3 -m unittest discover -s tools/tests   # tests for the packaging and Stripper tools
python3 tools/check_docs.py       # English and Spanish docs and phrases are in step
python3 tools/upstream_diff.py    # did an original change that we carry a patched copy of? (tools/patched.txt)

# The server
python3 tools/update_server.py    # update the live server: pull, test, and go back by itself if something doesn't load
python3 tools/smoke_test.py       # before a night: start the server briefly, check every plugin and extension loaded
python3 tools/log_report.py       # after a night: the error log in a few lines (what is new, what came before a crash)
python3 tools/make_release.py <version>   # zip the built package (GitHub does this for every version tag)
```

**Just want to install it?** Download the ready-made zip from
[Releases](https://github.com/rats4final/lefordianos_plugins/releases/latest) and follow the install guide.

GitHub runs the tests, the docs check and both builds on every push, on Linux and Windows
(`.github/workflows/build.yml`), so a change that stops compiling shows up before game night.

The compiler version is pinned in `tools/SOURCEMOD_VERSION` (`python3 tools/get_sourcemod.py latest`
updates it). Third-party include files (Left4DHooks, colors, builtinvotes, multicolors...) come from the
reference repos next to this one. Set `REFS=/some/path` if they live elsewhere.

**Lite config:** see [configs/lite/INSTALL.md](configs/lite/INSTALL.md) to build and install it on a server.

**Our own server** is a separate, private repo, [l4d2-server](https://github.com/rats4final/l4d2-server):
the lite config already installed on a Windows server, with its own settings, so a new machine only needs
`git clone`, `setup.ps1` and `start-server.bat`. `tools/sync_server.py` keeps it up to date with this repo.
The pages shown when joining (MOTD and banner) are plain HTML served over http by that server itself (the
game's browser can't open https); a public copy lives at
[lefordianos-motd](https://github.com/rats4final/lefordianos-motd) (Next.js on Vercel).

## Reference repos and credits

See [CREDITS.md](CREDITS.md) for every source, its authors and links.

Kept next to this repo, read-only: L4D2-Competitive-Rework (SirPlease), L4D1_2-Plugins
(Harry Potter), MoYu_Server_Stupid_Plugins (Forgetest), Left4DHooks (Silvers),
Practiceogl-Rework, l4d2_mission_manager, sourcetvsupport (shqke).

## License

[GPL-3.0](LICENSE), the license of SourceMod plugins: you may use, change and share this, as long as
what you share stays under the same license and keeps the authors' credits. Plugins by other authors
kept here (`alliedmodders/`, the patched copies in `plugins/`) remain theirs, under their own terms.
