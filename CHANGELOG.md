[Español](CHANGELOG.es.md)

# Changelog

What was built, by date. Details and reasons are
in [IDEAS.md](IDEAS.md); what each part gives players is in [docs/BENEFITS.md](docs/BENEFITS.md).


## 2026-12-15

Smarter survivor bots: the owner's picks from the AlliedModders plugin list (2026-12-14). None tested in game yet.

- **`l4d2_bot_no_auto_secondary`** (BatoSaiX 1.8.2): bots don't draw the pistol while their gun has reserve ammo.
- **`l4d2_bot_melee_fix`** (our patched copy of MoRanYue's 1.0, 1.0-lef1): bots with a melee weapon use it on
  hordes and specials. Fixed: distances compared squared against plain numbers (targets only ~63 units away, horde
  count always 0), dead commons counted, targets behind walls, tank/boomer as melee targets, a VScript
  `CommandABot` sent every tick per bot (now every 0.3 s, and cancelled when the approach ends).
  `sb_max_team_melee_weapons` becomes 1.
- **`l4d2_bot_medkit_threat_blocker`** (our patched copy of BatoSaiX's 1.4.0, 1.4.0-lef1): no first aid kit with
  visible infected near; ghost infected no longer count (in versus they would block healing almost always).
- **`l4d_bot_healing`** (Silvers 2.4): bots use first aid below 30 health and pills below 50. SourceScramble
  memory patch; its Windows signature and the four patch spots were checked against the server's `server.dll`.
- **`l4d2_sb_hazard_avoidance`** (BatoSaiX 2.13.1): acid, fire, spit landing spots, rocks, charger, witch, no
  regrouping into a tank. Replaces the plan to add Silvers' `l4d_push_danger` (it covers it; two plugins
  steering the same bot would fight).
- **`l4d2_SI_bot_OnLadderGlitchFix`** (Zheldorg 0.6): AI specials hit on a ladder keep their aim and don't back off.
- **`bot_takeover`** (little_froy 4.7): a dead survivor watches a free bot, presses Use (E) and confirms on the
  takeover bar (`bot_takeover_skip 0`, owner's choice). Balance change on purpose. Spanish phrases ours.
- **`lef_bot_t3`** (new): bots pick up the M60 by setting its weapon tier to 2 with Left4DHooks; the grenade
  launcher only with `lef_bot_t3_weapons 3` (owner: default `1`, M60 only); the original tier comes back when turned off or unloaded. Instead of
  DeathChaos25's Bots Pickup T3s (2015; BloodyBlade's update only changed the syntax: scans 2048 entities every
  5 s, checks the array index instead of the entity) and of the Info Editor config from the forum (which also
  changed clip and damage for humans).

## 2026-12-14

- **`!marcar`** (Harry's `l4d2_item_hint`): mark guns, items, places, the witch and teammates with Shift+E, the
  "Look" vocalize or `!mark`/`!marcar`. Survivors can't mark special infected (owner's choice: it would show
  them through walls); infected mark with Shift+E too (plain Shift is walking). Spanish phrases ours.
- **`lef_net_warn`** (new): private warning when a player's packet loss, choke or ping stays bad for most of
  a minute, with the usual fix and the `/rendimiento` link (found from the `hostfile`); `!conexion`/`sm_net`,
  `sm_net_all` for admins.
- **`lef_weapon_spawns`** (new, from Sir's `l4d2_weapon_spawn_variety`): random gun spots give the second half
  what the first half had; first-half rolls re-weighted inside each kind of gun (defaults: fewer AK and
  military sniper, more MP5/SG552/Scout/AWP; 25% of tier 2 shotguns on `tier2_any` spots become rifles); fixed
  T1 SMG/shotgun spots become pools; CS guns precached on map start; spot counts kept. Kills per gun from our
  logs (403 games) in its README.
- **`l4d2_pickup`** (our patched copy of ZoneMod's, 1.2.3-lef2): passed pills don't switch the gun
  (`pickup_switch_flags 2`); melee pick-ups stay vanilla and the per-player `!secondary` toggle is removed
  (owner: pills only); the incap pick-up interruptions are off (`pickup_incap_flags 0`, vanilla).
- **`l4d_versus_waitforfinalefix`** (Harry): fixes infected stuck on "Waiting for the finale to begin".
- `lef_aliases`: `!marcar`, `!conexion`/`!red`.

## 2026-12-13

From the owner's night with friends: passing the tank "didn't work", griefers killing themselves, and maps.

- **Update news in Discord** (new `tools/discord_news.py`): after an update that passes the smoke test,
  `update_server.py` posts the new player news from `docs/NEWS.es.md` to a Discord channel, with
  `@everyone`. Reports and ideas go to a Discord forum channel. How to set both up:
  [docs/DISCORD.md](docs/DISCORD.md).

- **The "choose the tank" vote works.** When a tank was already in play, the vote asked Harry Potter's
  `l4d_tank_pass` to pass it from the server console, which that plugin ignored. The server logs show the
  same player voting four times in one night with nothing happening. Fixed in our copy of the plugin.
- **`!pass` works during a finale event.** There the pass goes through the same game function as an
  empty control bar, so `l4d_tank_control_eq` refilled the bar and the tank stayed. Fixed in our copy.
- **Passing doesn't eat a control bar**: whoever gets the tank has the bars the old tank had left, with a
  full meter. And they no longer have to accept in a small menu in the corner (randoms never saw it): the
  tank goes straight to them, with "YOU ARE THE TANK NOW!" in big letters.
- **`!pedirtank`** (new `lef_tank_help`): an infected player asks for the tank; the tank player gets a big
  menu "who gets it?" with a sound, or as soon as they get the tank. Also in `!menu`.
- **Control bar warnings**: the tank gets a big warning and a beep when the bar is almost empty, and
  "LAST bar" after it's refilled (the second time it runs out, the tank goes to the AI).
- **No sure tank before every finale.** Finales skipped our per-map roll, and ZoneMod's tank placer put a
  tank on all of them. Now they roll the same 60% tank / 50% witch as any map. The finale event's own
  tanks don't change.
- **`!revivir <player>`** (`lef_admin_restore` 1.1.0): brings back a survivor who killed themselves, next to
  the team, with the health, incaps and items they had a second before. Admins get "X died on their own"
  when someone dies from a fall or console `kill` with no infected involved.
- **ZoneMod's map reworks are back** on Dark Carnival (The Fairground, Coaster, Barns), Swamp Fever 1
  (Plank Country), Hard Rain 4 (Return to Town), The Passing 1 (Riverbank), The Sacrifice 2 (The Barge),
  No Mercy 1 (The Apartments: longer route through the parking lot), Death Toll 1 (The Turnpike) and Blood
  Harvest 4 (The Train Station). Kept vanilla: Dead Center 1's elevator, Dead Center 3's random route, The Parish 5's
  bridge without railings.
- **The Park (The Parish 2) isn't "the medkit map" any more.** In versus the game turns half of the pills it
  places into first aid kits, and that park has the most pill spots of any map. There pills now stay
  pills (new `lef_map_cvars`, settings for single maps).

### Later the same day

- **Crash slots** (new `lef_crash_slots`): a regular (in `configs/lef_roster.cfg` or `admins.cfg`; strangers
  keep nothing) whose game crashes, freezes or is dropped by Steam keeps
  their spot for 5 minutes (`lef_crashslots_minutes`); someone else who would take the last free spot is
  turned away meanwhile. Counts the spots with `lef_crashslots_slots` or the game's own limit, not
  l4dtoolz's `sv_maxplayers` (-1 on our server), which is why steeg's `crash_slots`, the idea behind it,
  wasn't used. Admins: `sm_crashslots` / `sm_lugares` (`clear`). The roster reader moved to
  `plugins/include/lef_roster.inc`, shared with `lef_teams_panel`.
- **Shortcuts in Spanish** (new `lef_aliases`): `!equipos`, `!cambiar`, `!pasar`, `!pedir`, `!votar`,
  `!rango`, `!puntos`, `!esperar`, `!pausa`, `!listo`, `!rev` (admins)... run the usual commands, with the
  same rights. `!atajos` / `!shortcuts` lists them; skips names another plugin already has.
- **`!bug` / `!idea`** (new `lef_reports`): a report from inside the game becomes a thread in the Discord
  reports forum, with the official map name, mode, progress, server time and player; also saved to
  `logs/lef_reports.log`. Webhook in the server's `secrets_server.cfg`.
- **News in the game** (new `lef_news`): after an update each player sees what's new once in chat;
  `!novedades` / `!news`. `build_lite.py` turns the newest section of `docs/NEWS.md` / `NEWS.es.md` into
  `configs/lef_news.cfg`, so the same text goes to Discord and to the game. A second update on the same
  day is `## YYYY-MM-DD (2)`.
- **Revive vote** (`lef_votes` 1.6.0): with no admin on, the survivor team can vote to bring back a dead
  teammate (`!votes` > Revive, runs `!revivir`).
- **Repeated griefers** (`lef_admin_restore` 1.2.0): deaths on their own are counted for the campaign;
  from the second one admins read "maybe a griefer", and with no admin on the survivors are told how to
  vote a revive or a kick.
- **"Get ready, you'll be the tank"** (`lef_tank_help` 1.1.0) for the next tank player, 5% before the
  tank's spot. (The "tank close" warning for everyone was already in `lef_boss_spawns`.)
- **Top 10 in the MOTD** (`lef_ranks` 1.1.0): `lef_ranks_web_file` writes the top 10 page after every
  ranked map; the server's MOTD shows it.
- **Official map names** for our messages: `plugins/include/lef_mapnames.inc` (`No Mercy 1: Apartments`
  instead of `c8m1_apartment`). Blood Harvest 4 is **The Train Station**, not "The Barn" as written
  earlier today (fixed in the docs).
- In the server repo: `dns-update.ps1` keeps a DuckDNS name on the server's public IP (once the owner
  makes the account), and the MOTD lists the new commands.
- Analysis of route and saferoom changes in other configs (NeoMod, AceMod) that ZoneMod doesn't have:
  in [docs/MAPS.md](docs/MAPS.md), a table to decide on them, with room for our own ideas.
- **Demos page** (server repo): the server already recorded every map (`tv_autorecord 1` plus the
  sourcetvsupport extension). `web/serve.ps1` now lists the demos at `/demos`, by night, with official
  map names, and sends downloads from a background thread so the MOTD stays fast; only files named like
  the game's own demos are served. `DEMODAYS` in `start-server.bat` deletes old ones (off by default).
  The MOTD shows the address (`{{HOST}}` is filled with the address the page was asked on).
  `build_lite.py` writes `configs/lef_mapnames.txt` from `lef_mapnames.inc` for it.
- Discord news carry the time they were posted (embed timestamp), and the second news of the day says the
  extras (`!bug`, top 10, demos) only work while the server is on.
- **Plugins the owner sent** (checked one by one, verdicts in IDEAS): BatoSaiX's `l4d2_sb_norevive` (bots
  don't revive with a tank within 1000 or a special within 600; commons and witches don't stop them),
  JustMadMan's `l4d2_who_vomit_me` (with our Spanish phrases), Mart's `l4d_c1m3_alarm_announce`,
  `l4d2_adrenaline_countdown` and `l4d_nomercy_sewers_whdoor`, and `discord_server_status` 1.0-lef1, our
  patched copy of Haze_of_dream's (Spanish, official map names, campaign score; webhook and message ID
  kept out of git; updates on join/leave; its embed time was hours off on Windows). Not added:
  `crash_slots` (would kick everyone while a slot is held, since our server leaves `sv_maxplayers` at -1),
  CyberZoio's optimizer (removes doors and glass, and could remove props ZoneMod adds), and others.
- **Four more of the owner's picks**: Mart's `l4d_survivordamagerestore` (an infected player keeps their
  damage in the round summary after a reconnect), Garphyield's `L4D2_WorldWideRankTracker` (fills the game's
  "server rank" display; decorative), `l4d_lift_music` (Silvers', CyberZoio's 1.6.1) with the game's six
  jukebox songs, and every melee weapon plus the riot shield on every map through the competitive repo's
  `l4d2_melee_spawn_control` (CyberZoio's unlock plugin needs `l4d_info_editor`, which we don't have).
- **Santa hats** for the holidays (`l4d2_santa_hats`, our copy of CyberZoio's with Spanish chat and menus
  instead of Portuguese); the server sends the hat model itself. Lift music now builds from the new
  reference repo `cyberzoio-l4d2-plugins-public` instead of a copy; Silvers' info editor is pinned too.
- **For slow PCs**: `l4d_fire_glow`, `l4d_explosive_flash` and `Enhanced_Throwables` left the package
  (dynamic lights). In the server repo: a `/rendimiento` guide page with a downloadable `autoexec.cfg`
  (`serve.ps1` serves `.cfg` files), linked from the MOTD.

## 2026-12-05

- **Reference repos updated** (all to latest; ZoneMod had no changes). What reaches the server: Lilac 1.7.21
  adds an "Aim-Step" aimbot check (cheats that turn a fixed 4 degrees per tick to stay under the snap checks);
  with `lilac_ban 0` it only writes to Lilac's log. SMAC 0.8.13 and Lilac add Turkish, Ukrainian and Italian
  phrases. Harry's changes are to plugins we don't use.
- **SourceMod compiler** moved to 1.12.0-git7264, so every plugin we compile was rebuilt. Actions stays on
  3.9.2 (4.x removed functions our plugins need).
- **Taaannnk!!** (mutation19) was played with friends: works well, no issues.
- **A crash no longer costs the match** (`lef_match` 1.1.0): about once a minute the plugin writes down the
  map, the game mode, the scores at the start of the chapter and who is on which team. If the server
  dies and people come back within 20 minutes (`lef_match_recover_minutes`), it goes back to that map
  and mode, gives the points back and puts each returning player on their team. The chapter starts
  over. **It compiles but has never run**: it needs a test with a friend (steps in the plugin's README).
- **Updating the server is one command**: `tools/update_server.py` pulls the new version, starts the
  server for half a minute to check everything loads, and if something doesn't, puts the folder back as
  it was. Settings changed by hand on the server are left alone.
- **The server looks after itself** (in the server repo): if it crashes it starts again by itself after
  10 seconds (press Q in that time to keep it stopped), and `console.log` is put aside once it passes
  50 MB, keeping the 5 newest old ones, instead of growing forever.
- **Before a night: `tools/smoke_test.py`.** Starts the server for half a minute on a spare port and
  lists every plugin or extension that did not load, so a broken update shows up before friends join.
- **After a night: `tools/log_report.py`.** Turns thousands of error-log lines into one line per problem:
  which plugin, where, how often, on which maps, whether it is new, and what was logged right before the
  server died. On the 2026-11-13 log it points straight at the vomit fix that was crashing us.
- **Ready-made download:** every version now has a zip of the built package on the repo's Releases page,
  so installing no longer needs Python, git or the reference repos.
- **Housekeeping** (nothing changes in game):
  - **Build check on GitHub**: every push runs the tools' tests, the English/Spanish check, and builds
    our plugins and the whole lite package on Linux and Windows, so a broken build shows up at once.
  - **Tests for the tools** (`tools/tests/`): the packager and the Stripper generator both had silent
    bugs before (missed gamedata files, entries that changed mode); now those cases are tested.
  - **`tools/upstream_diff.py`**: tells us when an original changed that we keep a patched copy of
    (`pause`, `l4d2_playstats`...), and shows what to bring over. The six copies are up to date.
  - **`tools/check_docs.py`**: every doc has its Spanish twin with the same sections, every phrase has
    its Spanish copy. It found two phrases missing in the teams panel's Spanish file ("BOT" and the
    empty-team dash), now added.
  - **License**: GPL-3.0, the license of SourceMod plugins.
  - **`lef_teams_panel`** source split into one file per job (panel, `!swapwith`, balance, admin
    menu...). Same code, easier to change. Compiles; not yet run on the server in this form.
  - **Docs**: AGENTS.md is a third shorter (its dated notes moved to `docs/HISTORY.md`), IDEAS lost its
    repeated sections, and `lef_comeback_bonus` now says clearly that it is parked.

## 2026-11-16

- **Vomit fix back, now fixed:** ZoneMod fixed the crash we reported (`l4d2_vomit_collision_fix` 1.1: on Windows
  the game checks hitboxes from other threads, and the plugin's hook ran there). We use it again instead of the
  old `l4d_vomit_trace_patch`: downed or pinned survivors already covered in bile no longer block vomit aimed
  past them.
- **Reference repos updated** (ZoneMod, Harry Potter). Harry's changes are to plugins we don't use.

## 2026-11-13

- **Server crashes fixed (we think):** ZoneMod's new vomit fix (`l4d2_vomit_collision_fix`) threw errors right
  before each of the night's three crashes. We went back to the previous one, Forgetest's
  `l4d_vomit_trace_patch` (infected teammates don't block the vomit), with `vomit_collide_strict 0` as before.
- **Fewer errors in the log:** Spanish phrases for `bequiet` (team chat copied to spectators), the tank/witch
  notice and the game mode vote; without them SourceMod logged an error for SourceTV's copy of every message.

## 2026-11-11

- **Reference repos updated.** From ZoneMod: a survivor slammed by a charger can no longer shoot or shove in
  the instant before the pummel starts; the Ellis/hunter fix also covers a player taking over a bot; items
  can't roll under the metal grate on c10m2; several plugins (`pause` 6.9.2 and `l4d_tank_control_eq`
  0.0.30 in our patched copies, `bequiet`, `l4d2lib`, `ratemonitor`) stop logging errors when their commands
  are run from the server console, and spectators can now check rates.
- **MOTD over http** (in the server repo): the game's browser can't open https, so the server shows the
  MOTD from its own small web server (port 27080).
- **Ideas** for new modes (big coop with difficulty that grows with the group, 1v1-3v3, hunters only,
  practice, mutation of the week), server chores, and L4D2: Outbreak: see IDEAS.

## 2026-11-08

- **Third person notice**: a player moved to spectators for the third person camera is told why, what to
  type (`c_thirdpersonshoulder 0`) and how to come back, in chat and on screen (patched
  `l4d_thirdpersonshoulderblock`).
- **Client cvar kicks** (`lef_client_cvars` 1.1.0): the kick message said "allowed: g" instead of the
  allowed value; fixed. Any cvar can now have its own message, and `mat_fullbright` says it's cheating.
- **Reference repos updated** to their latest versions. Harry Potter now publishes his plugins only as
  source, so 21 of them (`l4d_afk_commands`, `cannounce`, the mission manager, map transitions...) are
  compiled by our build. From ZoneMod 2.9.2: a new vomit fix (downed or pinned survivors no longer block
  vomit aimed past them; replaces the old one), pill passing that also works on survivors "in combat",
  survivors no longer bump into infected-only ladders, voice chat no longer affects game sounds, a
  console trick that showed hidden survivors is blocked, `!pause` ghosts can't spawn by holding attack,
  and new map fixes (Haunted Forest, c7m3 ladders, Downpour, Amid the Ruins). Not yet tested with players.
- **`!pause` always votes**, admins included: our friends are all admins, so it paused at once for them
  without waiting for the vote. Admins skip the vote with force pause in `!admin`.
- **Tank on 60% of maps** (was 50%; witch stays 50%), for more interesting games. The `!votes` middle option
  is now "tank 60%, witch 50% (normal)".
- **Hint box fixed**: `lef_game_hints` warnings showed color tags like `{green}` as text on screen.
- **Attack together** (`lef_game_hints` 1.2.0): once per map the infected get the tip, and a smoker, hunter,
  jockey or charger that went in alone and died fast gets a private reminder. Boomers and spitters never
  count (sacrificing them to rotate is a tactic), nor falls, suicides, tank time, or downed survivors.
- **No more "shoved" skill reports** (`sm_skill_report_shove 0`): too common, it was noise.
- **Taaannnk!! mode (mutation19)** with the new `lef_tanktime`: a port of Merc1less' Tank!Time! that makes
  the all-tanks mutation playable in versus (4 tanks with respawn timers, same spawn spots in both halves,
  bad spawn spots fixed, finale health bonus, `!slayme`). It uses Left4DHooks instead of signatures that
  broke with game updates, and fixes a few of its bugs (it swallowed every `!command` in chat, among others).
  Its map changes only switch on in mutation19, and its finale scripts were rebuilt on today's Valve
  scripts so other modes stay exactly as the game has them. Its c11m3 change would have kept the fuel
  barricade burning forever in every mode; fixed. Not yet tested with players.
- **`lef_mode_plugins`**: turns off the versus plugins that pick the tank, the class or the bosses (and the
  tank announcements) while mutation19 is on, and turns them back on after.
- `tools/make_stripper.py` appends plugin-owned map changes (`plugins/<plugin>/stripper/maps/`).

## 2026-10-08

- **30 seconds to vote at the end of a versus campaign** (`lef_campaigns` 1.1.0): the game's end screen
  (play again / lobby) had 12 seconds and our campaign change came at 12, so nobody could vote. Now the vote
  lasts 30 s; a rematch is left to the game, a lobby choice (end screen, lobby vote, `!lobby`) is respected,
  and otherwise the next campaign starts. Read from `server.dll`; not yet tested with players.
- **Scores kept when an admin changes the map** (new `lef_match`): restarting the chapter or picking a map of
  the same campaign (SourceMod's *Change map*, the mission manager, `!votes`) used to put both teams at 0. Now
  each team gets back its points from the start of that chapter. `!admin` > Server Commands gets **Restart
  chapter** and **Return to lobby** (the same message the game's lobby vote sends). Not yet tested with players.
- **`!admin` sorted**: kick, ban, heal, undo team damage, gag first; blind, drug and the other fun ones last.
- **Doors break with one hit** from special infected, like ZoneMod (`z_door_pound_damage 160`, game default 60).
- **cannounce in Spanish**: with the server in Spanish it logged an error on every join/leave (~220 so far).
- **Quad caps looked into**: our settings already match ZoneMod; see [docs/KNOWLEDGE.md](docs/KNOWLEDGE.md) for
  how to check in a game.
- Server repo: `start-server.bat` saves the console to `console.log` (`-condebug`); delete it now and then.
- **The server repo uses the lite config:** the owner's private [l4d2-server](https://github.com/rats4final/l4d2-server)
  repo (clone, `setup.ps1`, `start-server.bat`) now holds the lite package and the server's own settings,
  instead of the old ZoneMod setup. New `tools/sync_server.py` copies a fresh build into it, removing files
  that left the package and leaving plugins the owner turned off alone. The RCON password and Steam API
  key moved to a file git never uploads (`cfg/secrets_server.cfg`).
- **Knowledge base** ([docs/KNOWLEDGE.md](docs/KNOWLEDGE.md)): every problem we've hit, whether the cause is
  confirmed or suspected, and the fix. New: the "Server is enforcing consistency for this file" kick, fixed
  by having the campaign at the same path on the server and on the players' games.
- **"No Steam logon" studied** ([docs/CONNECTION.md](docs/CONNECTION.md)): from the engine's code and our logs,
  it was Steam answering "invalid ticket" for many players at once, in one 52-minute window; most likely the
  server's own connection to Steam. `-condebug` would show it next time.

## 2026-10-04

- **Connection guide** ([docs/CONNECTION.md](docs/CONNECTION.md)): "No Steam logon", duplicate
  connections, and "bogus payload data" when the owner starts the lobby from the server's own PC
  (strong suspicion: the game reaches the server two ways; a firewall rule on the owner's PC seems to
  fix it; still to confirm).
- **Saferoom door messages fixed** (`lef_saferoom_doors` 1.0.1): it said "opened by itself" every time
  and never reported the end door; now it names the player, from the game's door events.
- **"No Steam logon" fix:** lakwsh's l4dtoolz 2.5.1 ships in the lite package with `sv_steam_bypass 1`,
  so Steam hiccups no longer kick friends. SteamIDs aren't checked with Steam while it's on (see
  `server.example.cfg`). Its slot and tickrate features stay off.
- **Config files without accents:** the game cut cfg lines at accents, so Spanish comments ran as
  commands ("Unknown command" spam in the console). All game cfg files are plain ASCII now and
  `build_lite.py` warns if an accent comes back. `sv_allowdownload` goes through `sm_cvar` (L4D2 hides it).
- **Mute vote:** pick voice, chat or both; it lasts until the round ends, as a warning (was voice and chat
  for the rest of the map).
- **Choose the tank** in `!votes` (infected team only): the picked teammate gets the next tank, or the
  current one if a tank is in play. Admins already had `sm_forcepass`, `sm_taketank`, `sm_givetank`.
- **Tank tip fixed:** with our tank control, one player gets 2 control bars, then the tank goes to a bot.
- **`lef_campaigns` replaces ACS:** the next campaign is voted in `!votes` on the game's vote screen
  (any time), `!next` shows it; without a vote, the next one in the list.
- **Game mode votes** on the game's vote screen (`!votes` > Change game mode), using Vote_Mode's list;
  its old chat vote is admin-only.
- **Quad caps** possible (`l4d2_dominators 0`, like ZoneMod), at the owner's request.
- **M key** (team menu) works again (`l4d_afk_commands_pressM_block 0`); it follows the same balance
  rules as `!survivors`/`!infected`.
- **Tank tips:** rock controls (right click / E / R), the control meter and `!pass`.
- **Server messages** rewritten: `!menu`, `!votes`, `!wait`, `!rank`, stats, the start panel, tank tips.
- **`lef_ranks`:** a ranking from map wins (Elo for teams), `!rank` and `!top`; the balanced shuffle
  uses its points once a player has 5 ranked maps (roster levels before that).
- **c5m5 (The Parish bridge):** no more 4 medkits in the truck by the tank (ZoneMod meant them as pills,
  via confogl); the map's normal random items are back.
- **`!wait`:** 3-2-1 countdown with Ready-Up's beeps when the wait ends; on a campaign's first map
  (no saferoom box) survivors who wander off while waiting are teleported back to where they stood
  (freezing is an option), which is why the hold didn't work there.
- **Tank reminders** (`lef_boss_spawns`): every 2 minutes while a tank is still to come, and a warning
  when survivors get within 5% of it.
- **Witch spawn sound** changed to the witch's own tune: it used the same sound as the tank notice.
- **Every skill report** (skeets, crowns, deadstops, pops...) is shown in chat.

## 2026-10-03

- **Fix (first night with players):**
  - Harry's witch notifier had no translation file in the package: the packager didn't understand file
    names joined with SourcePawn's `...` operator. Now it does (no other plugin was affected).
  - The tank horde monitor's rule hint used two team colors (`{red}` and `{blue}`), which the color
    library refuses; now `{red}` and `{olive}`.
  - `l4d2_playstats` overflowed its console buffer after a long session with many players coming and
    going. Patched copy with room for 32 blocks instead of 10.
- **Boomer vomit:** `vomit_collide_strict 0`. `l4d_vomit_trace_patch` made the vomit need a survivor's exact
  hitbox (ZoneMod's choice); players felt the range was shorter. Its teammate-blocking fix stays.
- **Turned off** `boomer_horde_equalizer_refactored` for now: the owner suspects it misbehaves.
- **Removed** Silvers' `Dynamic_Light` (the extra light where survivors point their flashlights), at the
  owner's request.
- **Your own settings:** `cfg/lefordianos/custom.cfg` runs at the end of `common.cfg` every map, so its
  values win over server.cfg and plugin configs; updates only ship `custom.example.cfg`.
- **Map transitions** (Harry Potter's `l4d2_map_transitions` + `l4d2_transition_info_fix`) to join
  campaigns in versus.
- **Fix (first server test):** 20 fix plugins failed to load on the server because their gamedata files
  weren't in the package: the packager only found gamedata loaded the old way (`LoadGameConfigFile`),
  not the newer `new GameData(...)`. Now it finds both.
- **Fix:** `l4d_afk_commands` needs a newer Actions extension than the competitive repo ships; the
  package now has Actions 3.9.2 (keeps every older function).
- **Fix:** `l4d2_survivor_mourn_fix` needs `sceneprocessor`; now included.
- **Fix (second server test):**
  - `pause` threw errors every second while paused: it needs `sv_maxplayers`, which only exists with
    l4dtoolz. Patched copy in `plugins/pause`.
  - `si_class_announce` called Ready-Up without checking it was loaded. Patched copy in
    `plugins/si_class_announce`.
  - `lerpmonitor` allowed at most 67 ms (a 100-tick value), so players with the game's default lerp
    (100 ms) were moved to spectators. Now up to 100 ms.
  - Players with Steam in "Spanish - Latin America" saw English: SourceMod treats it as a separate
    language (`las`). Every Spanish translation in the package now also covers it.
- **Start panel:** shows the infected team's starting classes; stays 15 s after survivors leave the
  saferoom and hides at the first infected hit (up to 60 s).
- **Witch spawns are announced** (Harry Potter's `tank_witch_spawn_notify`).
- **Next campaign** entry in `!votes` and `!menu` only shows on finale maps: ACS only allows that vote
  there and answered "only on a finale map" elsewhere (`"finale_only"` key). Changing campaign
  mid-campaign is still `!votes` > Change map.
- **ACS in Spanish:** it only shipped English, Chinese, French and Russian; we add Spanish (and Latin
  American Spanish).
- **Fix:** settings changed by vote or admin (T1 mode, tank/witch chance, horde monitor, all talk) were
  undone on the next map, because every map change re-runs the configs. They now last until the server
  is empty (`lef_votes` `"persist"` key, and `lef_t1_mode` itself).
- **Lite config:** players' workshop addons off for everyone (`l4d2_addons_eclipse 0` in `common.cfg`).
- **Lite config:** an example `server.cfg` (from the competitive repo's and Harry Potter's, checked
  against the Valve wiki) and `test_bots.cfg` / `test_off.cfg` for testing alone with bots.

## 2026-10-02

### New plugins
- **`lef_round_start`**: start-of-round panel (tank/witch spots, teams, commands) and `!wait`, a vote
  that keeps the saferoom closed until a friend joins. `+1` in chat only gives a private tip. No
  Ready-Up needed.
- **`lef_game_hints`**: warnings only, for rushing, falling behind and holding an infected too long.
  Tips for whoever becomes (or is passed) the tank.
- **`lef_bot_protect`**: survivor bots take 15% less damage from infected players, so they aren't
  free kills.
- **`lef_steam_bans`**: tells admins about joining players' VAC, game and community bans (bans only,
  no hours). Uses REST in Pawn and a Steam Web API key.
- **`lef_votes`**:
  - `!votes` from a config file: maps, teams, kick with a 5-minute ban (like vanilla), AFK, mute,
    rules, pause only by vote;
  - a *Lefordianos* category in `!admin`;
  - after every vote, the list of who voted Yes and No;
  - ACS's next-campaign vote opens on finale maps.
- **`lef_menu`**: `!menu` with every player command on the server.
- **`lef_client_cvars`**: kicks players with advantage client cvars (fullbright, no fog...),
  ZoneMod's 59-cvar list, without confogl.
- **`lef_saferoom_doors`**: who opened the start saferoom door, who closed the end one on teammates.
- **`lef_t1_mode`**: switchable T1-only weapons mode (vote, admin or cvar).
- **`lef_karma_sounds`**: our own sounds on karma kills (waiting for the sound files).

### Changed
- **`lef_teams_panel`**:
  - balanced shuffle, using a roster of SteamIDs and levels;
  - tells newcomers and spectators how to even out the teams.
- **`l4d2_tank_horde_monitor`** (patched): on/off switch and a rule reminder; installed off.

### Lite config
- Assembled: 177 plugins for Windows and Linux.
- **Settings:**
  - ZoneMod values for the chosen gameplay plugins;
  - 50% tank and 50% witch chance per map;
  - nobody can join the team that already has more humans;
  - ACS announces its vote in chat.
- **Map files:**
  - Stripper configs generated from ZoneMod's, minus the special reworks and a few global changes;
  - per-game-mode configs through Harry Potter's `gamemode-based_configs`.
- **Plugins from other sources:**
  - anti-cheat: SMAC and Little Anti-Cheat (srcdslab), LAC logging only;
  - REST in Pawn extension.

### Tools and docs
- **Tools:** Python build tools for Windows and Linux: pinned SourceMod 1.12 compiler, pinned
  reference repos, pinned extensions, lite package builder, Stripper generator.
- **Docs:** credits for every source; English/Spanish docs; FastDL guide; AGENTS.md for AI sessions.
- **References:** AlliedModders plugins imported (Mart, NoroHime, Silvers, pan0s). AoC-Gamers repos
  reviewed.

## 2026-10-01

- **Repo started.** Reference repos read; ideas list; bilingual plugin picker for the lite config.
- **`lef_teams_panel`**: rewrite of -=BwA=- Jester's Players Panel (`!teams`, `!swapwith`, Team
  Management admin menu).
- **`lef_boss_spawns`**:
  - per-map tank/witch chance, the same for both teams;
  - same spawn spots in both halves;
  - flows announced.
- **`lef_score_info`**: `!score` explains versus scoring (map value, gap, what's left).
- **`lef_comeback_bonus`**: a bonus for the trailing team (built, not in the lite package).
- **`lef_admin_restore`**: `!heal` and `!restore` to undo griefing (team damage, incaps, lost items).
- **`l4d_tank_control_eq`**: patched to run without Ready-Up.
