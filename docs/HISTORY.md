# History: what happened on the server, by date

For AI assistants and for the owner's memory; English only, like [AGENTS.md](../AGENTS.md), where
these notes lived until 2026-12-05. **Read this when you need the why behind a past decision, or what
was already tried**: it is not loaded every session. The current state is the "Where things stand"
section of AGENTS.md; what was built is in [CHANGELOG.md](../CHANGELOG.md); known problems (symptom,
cause, fix) are in [KNOWLEDGE.md](KNOWLEDGE.md). Add new dated notes at the end.

## The first notes (2026-10-03)

**Built, compiled, in the lite package (180 plugins), in use on the owner's server since 2026-10-03:**
`lef_teams_panel` (teams panel, balanced shuffle with roster, balance hints), `lef_boss_spawns`,
`lef_score_info`, `lef_admin_restore`, `lef_saferoom_doors`, `lef_t1_mode`, `lef_karma_sounds`,
`lef_client_cvars`, `lef_votes` (config-driven votes, vanilla-like kick, pause by vote, who voted,
ACS finale vote, admin category), `lef_menu`, `lef_round_start` (start panel, `!wait`),
`lef_game_hints`, `lef_bot_protect` (15%), `lef_steam_bans` (bans only, via REST in Pawn), patched
`l4d_tank_control_eq` and `l4d2_tank_horde_monitor` (installed off). `lef_comeback_bonus` exists but is
not in the lite package.

**Waiting on the owner:** survivor bot AI plugins, karma sound files, FastDL host.

**Parked:** tickrate, 9+ players (l4dtoolz's slots plus Harry's `l4d_unreservelobby`),
demo recording (the owner's server already has shqke's sourcetvsupport + disable_cameras installed by hand, not from our package; still missing: an auto-recorder, e.g. shqke's autorecorder or AoC's Lilac-SourceTV), Vanilla+ confogl mode,
stats-based balance levels (AoC Player-Stats/Skills), Family Sharing detection (AoC Family-Share).

**Testing (2026-10-03):** first runs on the owner's Windows server, alone with bots. Fixed so far:
missing gamedata (packager), Actions too old, missing sceneprocessor, pause/si_class_announce errors,
lerp limit, Latin American Spanish, panel timing, witch notice, finale-only campaign vote. To verify
with more players: the jockey "longer stagger" report (probably vanilla: jockey/hunter landings stagger
nearby survivors; suspects if not: l4d2_getup_slide_fix, l4d2_godframes_control_merge), votes and
`!wait` with real people, session persistence across map changes.

**Owner's server:** Windows, `F:\L4D2SERVER2026\l4d2-server` (WSL: `/mnt/f/...`), game folder
`l4d2/left4dead2`, started by `start-server.bat` (versus, c2m1_highway, `+tv_enable 1 -hltv`). The lite
package was copied there on 2026-10-03 with rsync (backup in `F:\L4D2SERVER2026\backups\`), leaving out
`l4d2_chainsaw_fix` (Linux-only). Its `cfg/server.cfg` is our example, not yet customised. The owner's own
settings are in its `cfg/lefordianos/custom.cfg` (tv_autorecord, map transitions, z_ghost_delay 16,
bot cvars); two lines are commented out pending a decision: `sm_onlyforce 1` (would break the pause
vote) and `auto_all_bot_game_enable` (no plugin we know creates it). Turned off on 2026-10-03 at the
owner's request (moved to `plugins/disabled` on the server, out of the package): `l4d_dynamic_light`, and
`boomer_horde_equalizer_refactored` (suspected of misbehaving; not yet diagnosed). Friends are root
admins in the server's `admins.cfg` (SteamIDs only there, never in the repo).

**First night with players (2026-10-03):** 8 humans, many maps. Log errors fixed: witch notifier
translation (packager `...` defines), horde monitor two team colors, playstats buffer overflow
(patched copy). Still to verify: boomer vomit after `vomit_collide_strict 0` (then maybe re-enable the
boomer horde equalizer), Crash Course c9m2 transition vs ACS, Big Wat Night (`addons/bwnight.vpk`,
Workshop 3122417079) with `l4d2_addons_eclipse 0`, jockey stagger, votes and `!wait`.

**2026-10-04:** on the server: `ServerLang "es"`, `sv_region 2`, RCON set, `sm_onlyforce 0`
(decided), roster with the owner + 6 friends (no levels; Wilson was a random, not in any file) in its `configs/lef_roster.cfg`.
`auto_all_bot_game_enable` doesn't exist in the game. Built: `!wait` countdown + first-map freeze,
tank reminders, all skill reports, distinct witch sound, vanilla items on c5m5. ZoneMod's Stripper
changes stay (owner: "more good than harm"); only remove specific blocks when reported. The boomer
horde equalizer stays off (owner blames it for "endless hordes"; `l4d2_antibaiter` with
`l4d2_antibaiter_horde_timer 30` is the other suspect). Still waiting on the owner: Steam API key and
Steam group ID. Dropped: the second VAC plugin, the c1m3 stripper_dump. Built the same day: `lef_ranks` (team Elo from map
wins, SQLite via storage-local, `!rank`/`!top`), used by the balanced shuffle after 5 ranked maps;
`!wait` on first maps now teleports wanderers back (leash 300 units) instead of freezing.

**2026-10-04 (later):** `lef_campaigns` replaced rikka's ACS (moved to `plugins/disabled` on the server);
next campaign and game mode are voted on the F1/F2 screen through `!votes` (game mode via Vote_Mode's
`sm_forcemode`, its own vote admin-only). Quad caps on (`l4d2_dominators 0`), M key unblocked
(`l4d_afk_commands_pressM_block 0`: same balance rules). Server got `sv_steamgroup` + exclusive 1 and the
Steam API key (only in its `custom.cfg`). Harry's `sm_l4d_mapchanger` is private (no code), not an option.

Also 2026-10-04: infected-team "choose the tank" vote (sm_givetank / sm_forcepass), tank tip fixed
(tank_control_eq refills one player's bar once, then AI), mute vote now voice/chat/both until round end.
The owner will look for survivor bot AI plugins.

Also 2026-10-04: friends got "No Steam logon" / "Duplicate client connection ... STEAM validation
rejected". lakwsh's l4dtoolz 2.5.1 now ships (`get_extensions.py`, engine plugin `addons/l4dtoolz.vdf`)
with `sv_steam_bypass 1` always on: the owner's choice, knowing SteamIDs (root admins, roster, ranks,
Steam ban checks) are then unverified. On the server it's set in `custom.cfg`. Slots/tickrate stay off;
`l4d2_a2s_fix` not added (only if the server browser shows wrong info).

Also 2026-10-04: "bogus payload data" when the owner starts the lobby (server on the owner's PC).
Read from `engine.dll`: the reservation is ICE-encrypted with the challenge the server keeps per IP
(port ignored); mismatch = `0xFEEDBEEF` missing. Strong suspicion, **not confirmed**: the owner's game
reaches the server both locally and through the public IP (hairpin) and mixes them. A Windows
outbound block to `<public IP>:27016` on the owner's PC removed it in the first test. Keep watching;
details in [docs/CONNECTION.md](CONNECTION.md). saferoom doors 1.0.1 (door events) deployed.

**2026-10-08: the server is a git repo.** The owner's private repo
[rats4final/l4d2-server](https://github.com/rats4final/l4d2-server) (cloned at `../l4d2-server`) is the
ready-to-run Windows server: SourceMod/MetaMod, the lite package, and the server's own files. The live
server on `F:` is a clone of it. **Deploy = `build_lite.py`, `sync_server.py`, commit + push in
l4d2-server, then `git pull` in the F: clone with the server stopped** (no more rsync straight to F:).
`sync_server.py` tracks package files in `lefordianos-package.txt` (removes ones that left the package)
and skips plugins in `plugins/disabled/` (chainsaw_fix lived there until it got Windows support). Secrets (RCON, Steam API key)
moved to the server's ignored `cfg/secrets_server.cfg`, exec'd at the end of `custom.cfg`. That repo has
its own short `AGENTS.md`.

Also 2026-10-08: "No Steam logon" studied in `engine.dll` + logs (CONNECTION.md): codes 1/6/7/8 all give that
kick; ours were 13x code 8 in waves 1.5-2 min after map start, 23:13-00:05 on 10-03 only. Suspect the server's
Steam link; unconfirmable with the bypass on (`-condebug` console would show "Connection to Steam servers lost").
`cannounce` got `es` phrases (configs/lite translations/es) after ~220 LANG_SERVER errors with `ServerLang es`.

Also 2026-10-08: `lef_match` (keeps versus scores on forced map changes inside a campaign, restart chapter,
return to lobby via the `DisconnectToLobby` usermessage, from server.dll's Director::FinishScenarioExit);
`adminmenu_sorting.txt` ships (useful items first); `z_door_pound_damage 160`. Quads: settings equal ZoneMod
(class limits 1 = game default); `sackorder_debug 1` is the in-game check. The owner dropped TankTime 1.2.3
(Merc1less, mutation19 for versus) in `../from_alliedmodders/`: only active in mutation19, Windows signatures
still match, ships its own Stripper files (would need merging into ours); not added yet (idea in IDEAS).
Later the same day: versus end screen read from server.dll: vote `sv_pz_endgame_vote_period` (12, now 30 in
common.cfg) + post 5; then rematch (option 1 won) or `DisconnectToLobby`. `lef_campaigns` 1.1.0 blocks that
message and changes campaign unless lobby votes > rematch votes (`PZEndGameVoteStatsMsg`: per team players,
opt1, opt2, ?), a ReturnToLobby vote passed, or `lef_campaigns_allow_lobby` (lef_match's !lobby).
New public repo `rats4final/lefordianos-motd` (`../lefordianos-motd`, Next.js 16.4, plain CSS for the game's old
browser): `/motd` and `/host`, live at https://lefordianos-motd.vercel.app (Vercel, deployed by the owner). The
server's `left4dead2/mymotd.txt` and `myhost.txt` are tracked in l4d2-server. **2026-11-09:** the game's browser
can't open https and Vercel forces it, so the game now loads a plain-HTML copy served over http by l4d2-server's
`web/serve.ps1` (PowerShell HttpListener, port 27080, started by `start-server.bat`); the Vercel site stays as
the public copy (keep both texts in sync).

**2026-11-08: Taaannnk!! (mutation19).** `lef_tanktime` ports Merc1less' Tank!Time! 1.2.3 (original kept in
`alliedmodders/Merc1less/`): Left4DHooks `L4D_ReplaceTank`/`L4D_TakeOverZombieBot` instead of its gamedata,
idle outside mutation19 (by design always loaded). Its Stripper files live in `plugins/lef_tanktime/stripper/`
(only switch on via `relay_tt_mutation19`; fixed its c11m3 relay name that broke the fuel barricade in all modes,
and a c5m2 target). Its VScripts were old Valve copies; ours = today's Valve + `GetGameMode()=="mutation19"`
changes. `lef_mode_plugins` (configs/lef_mode_plugins.cfg) unloads 9 versus tank/boss/announce plugins in
mutation19 and loads them back. The owner had dropped their own 2023 build in the server's
`plugins/disabled/taaank/` with an `sm plugins load` in `mutation19.cfg`; it lacked its gamedata, so it couldn't
have started. Their edits (relay at round start, no SetFailState) were read from the .smx debug info.
Not yet tested with players.

Later 2026-11-08: tank chance 60 (witch 50; also in the server's custom.cfg), `sm_skill_report_shove 0`,
`lef_game_hints` 1.2.0 (attack-together tip + solo-death reminder; hint box strips color tags),
`lef_votes` `!pause` votes for admins too (`lef_votes_pause_admin_direct 0`). All reference pins moved to
latest; ZoneMod 2.9.2 swaps (vomit_collision_fix, fix_pill_pass) and 3 new fixes; pause 6.9.1 ported.
Ready-Up on demand is an idea in IDEAS.

**2026-11-11:** pins moved again (ZoneMod charger fix 1.11, pause 6.9.2 and tank_control_eq 0.0.30 ported to
our copies, c10m2 Stripper). IDEAS got gameplay modes (big coop via Harry's l4dmultislots + l4dinfectedbots +
l4d2_rescue_vehicle_multi, 1v1-3v3, hunters only, practice, mutation of the week) and L4D2: Outbreak (64-bit
CS:GO-branch engine remake, 2027: extensions and gamedata will need new builds).

**2026-11-13:** three crashes in one night, each right after `l4d2_vomit_collision_fix` errors (DHooks
"Invalid Handle" in its TestHitboxes hook; offsets 16/177 verified correct in server.dll). Back to Forgetest's
`l4d_vomit_trace_patch` (MoYu, `sp`) + `vomit_collide_strict 0`. Reported as ZoneMod issue #1036.
**2026-11-16:** fixed upstream (85139a24, 1.1: Windows checks hitboxes from worker threads via
`target_scan_use_query_cache`; the hook now lives only for the frame of a vomit trace). Back on
`l4d2_vomit_collision_fix` 1.1, `vomit_collide_strict` gone again. Spanish phrases added for bequiet,
tank_witch_spawn_notify and votemode (LANG_SERVER errors, same cause as cannounce).

**2026-12-05:** the owner reports Taaannnk!! (mutation19, `lef_tanktime` + `lef_mode_plugins`) was played with
friends: works well, no issues. Same day: housekeeping (build check on GitHub, tool tests, `upstream_diff.py`,
`check_docs.py`, GPL-3.0 license, `lef_teams_panel` split into files, this file split out of AGENTS.md).
Later the same day: `log_report.py` (run on the real logs: 2026-11-13 shows the vomit fix errors right before
both server deaths), `smoke_test.py` (first try waited for `OnConfigsExecuted` + a timer and never got a report:
an empty L4D2 server doesn't tick; now the helper reports from `OnAllPluginsLoaded`/`OnMapStart` and the tool
stops the server; first real run: 205 plugins running, clean), crash restart + log rotation in l4d2-server, and
GitHub releases with the built zip. The build check's first run found a real Windows bug in `get_sourcemod.py`.
Evening: `lef_match` 1.1.0 (crash recovery: state file `data/lef_match_state.txt`, `.txt` because the server
repo tracks `data/*.cfg` and the file holds SteamIDs; everything waits for the first player because an empty
server doesn't tick; **never run with players**) and `tools/update_server.py` (first real run on the F: clone
pulled three waiting commits and passed). The package with `lef_match` 1.1.0 was pushed to l4d2-server but not
pulled on F:, so the owner decides when the untested recovery goes live. The owner wants update news posted to
their Discord later (IDEAS, server ideas).

**2026-12-13:** after a night with friends the owner reported: passing the tank "doesn't work" and randoms
never notice offers; a quick way to ask for the tank; a quick revive for griefers who kill themselves; ZoneMod
map reworks ("Sonnet" in the voice note = ZoneMod) on more maps; no sure tank on every finale; The Park
(c5m2) has far too many kits. Findings: (1) `lef_votes`' tank vote runs Harry's `sm_forcepass` from the
console, which upstream ignores (`if (client && args)`); the logs show Bad's voting four times on 10-04,
nothing happening. (2) Our `l4d_tank_control_eq` refills a human tank's meter on every `TryOfferingTankBot`
(the ZoneMod "second bar"), and Harry's plugin passes through that function during a finale event, so
`!pass` there only refilled the bar. (3) Harry's quick pass set the game's pass count so the receiver had
one bar. (4) `lef_boss_spawns` skipped finales and `witch_and_tankifier` forces a flow tank on every
non-static map, so finales always had one. (5) c5m2's versus lump has no extra kit entities (the survival
kits are templated, survival only); the kits come from vanilla `director_vs_convert_pills 0.5` (a hidden
cvar, "fraction of pills converted to kits in vs"; ZoneMod sets 0) on the park's ~45 pill spots. Done: patched
copy `plugins/l4d_tank_pass` (console force-pass; quick pass keeps the pass count, full meter), tank control
lef2 (no refill when the meter isn't empty), `l4d_tank_pass_confirm 0` (owner chose direct pass with a big
notice), new `lef_tank_help` (`!pedirtank` asks the holder, not the rotation; pass notice; low-bar and last-bar
warnings; off in mutation19), `lef_boss_skip_finales 0` (finales roll 60/50), `lef_admin_restore` 1.1.0
(`!revivir` from a 1-second life snapshot; "died on their own" heads-up, no `kill` block), new `lef_map_cvars`
(per-map cvars set in `OnMapInit`, c5m2 only). Map reworks: the owner first answered by codes, then
confirmed with official names: back on c2m2-c2m4, c3m1, c4m4, c6m1, c7m2, c8m1, c10m1, c12m4; still out
c1m1 elevator, c1m3 (vanilla's random upper/lower route stays), c5m5 railings. c1m1's railings were already
in (PROPS section). Nothing tested in game yet. The owner also asked again for Discord update posts, plus a
small ticket system for bug reports and ideas (not started).

**2026-12-13 (later):** pin check before the deploy: only Harry Potter's repos moved (l4d_wind,
l4d_MusicMapStart, readmes; nothing we ship), pins moved. Deployed: `update_server.py` passed (207 plugins
running, empty error log); `lef_match` 1.1.0 went live with it. Then Discord: the owner chose news posted by
`update_server.py` after a good update (not by the GitHub release, which can come before the server has the
version), a separate short text for players (`docs/NEWS.es.md`, not the changelog), `@everyone`, and a forum
channel for tickets instead of a bot (nothing to keep running). Webhook in the server clone's ignored
`secrets_discord.cfg`; `discord_news_last.txt` remembers what was posted; the first run posts only the newest
section. Discord's firewall rejects Python's default user agent, so the tool sends its own.

**2026-12-13 (evening):** the owner picked from the open ideas: `!bug` to Discord, a fixed DuckDNS name, the
top 10 in the MOTD, a "tank coming" warning (it already existed in `lef_boss_spawns`; added only a heads-up
for the next tank player), a revive vote with no admin on, repeated-griefer warnings, news inside the game,
Spanish/English shortcuts with memorable names ("los comandos mas usados deberian estar en ingles y espaniol"),
and an analysis of route/saferoom changes in other configs (NeoMod and AceMod have six that ZoneMod lacks;
listed in IDEAS, nothing applied). Built as `lef_aliases`, `lef_reports` (REST in Pawn webhook to the forum,
also a log file), `lef_news` (text generated from docs/NEWS by build_lite), `lef_votes` 1.6.0, `lef_admin_restore`
1.2.0, `lef_tank_help` 1.1.0, `lef_ranks` 1.1.0, plus `dns-update.ps1` in l4d2-server. Found while writing the
official name table: c12m4 is The Train Station, not "The Barn" (already in the posted Discord news). The
owner also raised, for later: smarter survivor bots (no reviving with a tank near), a page to download
recorded demos, and smoother play for friends on 2010s laptops. Deployed with `--no-discord` while the owner
slept, so they can read the `(2)` news before it pings everyone.

**2026-12-13 (night):** the owner postponed DuckDNS, asked for a timestamp on Discord news, a note that the
extras only work while their PC runs the server ("solo lo usamos cuando juego"), the map analysis in its own
doc to decide on (docs/MAPS.md), and then the demo download page. Looking into recording first turned up a
surprise: the server had been recording every map since 2026-09 (`tv_autorecord 1` in its `custom.cfg`, the
sourcetvsupport extension installed by hand in `addons/`), 151 demos, 1.9 GB, about 10 MB a map. So the
planned `lef_demo_recorder` wasn't needed; the work went into `web/serve.ps1`: a `/demos` page grouped by
night (noon to noon, since nights run past midnight), official map names from a table build_lite writes,
and downloads sent from a runspace pool so a 15 MB file doesn't block the MOTD for someone joining (tested
on Windows: the MOTD answered during a download; path tricks get 404). Nothing is deleted by default
(`DEMODAYS 0`): the disk had 700 GB free. MAPS.md describes each ZoneMod rework from ZoneMod's own section
titles (a first draft written from memory had several wrong).

**2026-12-13 (late night):** the owner sent a batch of recent plugins (13 downloads plus CyberZoio's repo)
and asked about smoother play on old laptops. Read each before choosing. Two findings changed the picture:
`l4d2_sb_norevive`'s defaults (one common within 350 units blocks a revive) would make bots almost never
revive in versus, so it runs with tank and special ranges only; and `crash_slots` computes free slots from
l4dtoolz's `sv_maxplayers`, which our server leaves at -1 (the limit comes from `-maxplayers 8`), so it
would kick every joiner while a slot is held. The owner asked to study it and the CyberZoio optimizer
further: the optimizer deletes doors, glass and loose props before spawn, and its name-fragment whitelist
misses props ZoneMod adds (barrels, oil drums), so neither went in. `discord_server_status` became a
patched copy: the server keeps `cfg/sourcemod/` in git, and the original saved the webhook there; its
embed time used `FormatTime("%z")`, which on Windows is the zone's name, so it was hours off. For the
laptops: the server side was already fine (30 tick, default rates), so the work went to the players'
side (a `/rendimiento` page and an autoexec) and to removing the plugins' dynamic lights.
Then the owner picked four of the left-out ones. Two corrections came from reading them again: the "damage
restore" is an infected player's damage to survivors (the round summary number `l4d2_karma_kill` also adds
to), not friendly fire; and the "world rank" plugin isn't just made up, it fills the game's own server-rank
display, which Valve stopped feeding. The melee unlock needed Silvers' `l4d_info_editor`, missing from our
references, so the competitive repo's `l4d2_melee_spawn_control` does the job. Lift music ships with an
empty track list; the client's loose `sound/music/flu/jukebox/` has six songs (one Christmas), so no
download is needed (the dedicated server has no sounds, so the client install was where to look).
Santa hats went in for the holidays; CyberZoio's chat and menus were Portuguese in the code, so we carry a
Spanish copy. The server already had `sv_allowdownload 1`, so it sends the 250 KB model itself and FastDL is
still not needed. His Christmas snow plugin was left as an idea: snow everywhere is the opposite of the
laptop work done the same night. The owner sent the link to Silvers' info editor; it and CyberZoio's repo are
now pinned reference repos.
Later the owner asked for the crash slots after all, built our way: `lef_crash_slots` keeps
the reasons steeg's plugin learned (including caching the SteamID at authorization, because "No Steam
logon" hides it at disconnect) but counts spots from its own cvar or the game's limit, since `sv_maxplayers`
is -1 on this server. Holds expire by clock, checked when someone joins, because an empty server doesn't tick.

**2026-12-14.** A brainstorm with the owner turned into five additions the same day: `!marcar`, connection
warnings, the same guns in both halves with gentler odds, no gun switch on passed pills, and a finale fix for
custom maps. Two plugins I had described from memory were wrong once read: `hunter_growl_sound_fix` is about the
microphone making infected growl (already handled by ZoneMod's voice mechanics fix), and `l4d_rock_lagcomp` is
about shooting rocks, not being hit by them. The gun odds came from data: our own logs (403 games) count kills
per gun, and the AK, SPAS, auto shotgun and military sniper dominate while the Counter-Strike guns barely
exist. The plugin keeps the kind of gun the game chose on each spot (only which rifle, which sniper), because
we don't know the game's own odds between kinds and forcing ours could have filled maps with snipers. Survivors
can't mark special infected: it would be a 10-second wallhack.

**2026-12-15.** The owner read sourcemod.net's L4D plugin list with me and picked the survivor bot plugins, then
downloaded the `.sp` files (AlliedModders blocks scripted downloads, and the threads are too new for the
Internet Archive). Reading the code changed three plans. MoRanYue's melee fix compared squared distances with
plain numbers, so bots only reacted to infected about 63 units away: as sent it did almost nothing, so we carry
a fixed copy. BatoSaiX's "no medkit with infected near" counted ghost infected, which in versus would have
stopped bots from ever healing. The only "bots use T3 guns" plugin (2015, and a 2026 copy that only modernized
the syntax) scans every entity every 5 seconds and has index bugs; a forum reply pointed at the Info Editor's
"Tier 2" setting, but its suggested config also changed the grenade launcher's clip and damage for humans, so
`lef_bot_t3` sets only the tier, through Left4DHooks. BatoSaiX's avoidance plugin turned out to cover fire and
acid too, so Silvers' push-away plugin was dropped rather than have two plugins steer the same bot. Silvers'
bot healing patches the game's code: its Windows signature and the four patch bytes were checked against the
owner's `server.dll` before adding it. For the bot takeover the owner chose two steps (E, then the game's
takeover bar) over one, so nobody takes a bot by accident.
