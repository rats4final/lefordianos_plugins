# AGENTS.md — read this first

Context for AI assistants (Claude Code, Codex, etc.) working on this repo. It is the short version of
everything decided so far; the long versions are in [IDEAS.md](IDEAS.md) (decisions, plans, research),
[CHANGELOG.md](CHANGELOG.md) (what was built when), [docs/BENEFITS.md](docs/BENEFITS.md) (what each
part gives players and admins) and [docs/HISTORY.md](docs/HISTORY.md) (the dated story of the server:
what broke, what was tried and why; read it on demand). This file is in English only on purpose: it's for tools, not players.

## What this is

L4D2 SourceMod plugins and server configs for a **friends' vanilla versus server** ("Lefordianos").
They play normal versus with bug fixes and quality-of-life from ZoneMod and others, and want to **keep
the vanilla feel**: no competitive balance changes unless chosen on purpose (the few chosen ones are
marked in [configs/lite/PLUGINS.md](configs/lite/PLUGINS.md)).

- Owner: rats4final (GitHub `rats4final/lefordianos_plugins`, branch `main`, public repo).
- Two configs: the **lite config** (no confogl; assembled, ready to test) and a confogl
  "Lefordianos Vanilla+" match mode (lowest priority, not started).
- Must work on **Windows and Linux** servers (both extension builds, gamedata for both, Python tools).

## Layout

| Path | What |
|---|---|
| `plugins/<name>/` | Our plugins: `scripting/` (a big plugin keeps its parts in `scripting/<name>/*.sp`, `#include`d by the main file; globals shared with the parts can't be `static`), `translations/` (+ `es/`), `configs/`, `README.md` + `README.es.md`; optionally `stripper/maps/` (appended to our Stripper files by `make_stripper.py`) and files the manifest ships (e.g. `lef_tanktime/vscripts/`) |
| `alliedmodders/` | Plugins imported from AlliedModders authors (credited) |
| `configs/lite/` | The lite config (`left4dead2/cfg/server.example.cfg`, `lefordianos/test_bots.cfg` for solo testing): `PLUGINS.md` (bilingual picker), `manifest.txt` (what goes in the package), `stripper_rules.txt`, `left4dead2/` (our cfg files), `INSTALL.md` |
| `tools/` | Python build tools (see below); `refs.txt` pins the reference repos; `patched.txt` lists our patched copies and their upstream versions; `tests/` |
| `docs/` | FastDL guide, benefits overview, connection problems, `KNOWLEDGE.md` (known problems: symptom, status, cause, fix; add new ones there), `HISTORY.md` (dated notes, English only; add new ones at the end) |
| `.github/workflows/build.yml` | The build check GitHub runs on every push (Linux and Windows): the checks below, in order |
| `IDEAS.md`, `CHANGELOG.md`, `CREDITS.md`, `README.md` | Each with a Spanish twin `*.es.md` |

Reference repos live **next to** this one (`../`, pinned in `tools/refs.txt`, fetched with
`tools/fetch_refs.py`). They are read-only references: never edit them.

## Build

```bash
python3 tools/fetch_refs.py       # reference repos (once)
python3 tools/get_sourcemod.py    # pinned SourceMod 1.12 compiler -> tools/sourcemod/
python3 tools/get_extensions.py   # pinned extensions (REST in Pawn) -> tools/extensions/
python3 tools/build.py [plugin]   # compile ours -> build/ (prints compiler output only if any)
python3 tools/build_lite.py       # the full lite package -> build/lite/ (+ CONTENTS.txt); warns on missing files or one-platform files
python3 tools/make_stripper.py    # regenerate lite Stripper files from ZoneMod's, minus stripper_rules.txt, plus plugins/*/stripper/maps/
python3 tools/extract_vscript.py <game dir> <script>   # print one of Valve's VScripts, decrypted (.nuc, ICE)
python3 tools/sync_server.py      # copy build/lite into the server repo ../l4d2-server (see Where things stand)

# Checks (GitHub runs the first two and the builds on every push)
python3 -m unittest discover -s tools/tests   # tests for build_lite.py and make_stripper.py
python3 tools/check_docs.py       # every doc has a Spanish twin with the same headings; every phrase has an es copy
python3 tools/upstream_diff.py    # did upstream change a plugin we carry a patched copy of? (--ours/--theirs/--ported <name>)

# The server (found by itself: $LEF_SERVER, ../l4d2-server, the owner's F: clone; or pass a path)
python3 tools/smoke_test.py       # before a night: starts srcds ~25 s on port 27099, lists plugins/extensions that didn't load (server must be stopped)
python3 tools/log_report.py       # after a night: errors_*.log grouped per problem, NEW ones, what came before the server died (--nights N, --date, --all)
python3 tools/update_server.py    # deploy step on the live clone: git pull --ff-only, smoke test, and back to the old commit if it fails (server must be stopped)
python3 tools/discord_news.py     # post new docs/NEWS.es.md sections to Discord (update_server.py runs it; --dry-run, --date)
python3 tools/make_release.py <version>   # zip of build/lite; .github/workflows/release.yml runs it for every v* tag and publishes a GitHub release
```

After moving a pin in `refs.txt`: run `upstream_diff.py` (port what changed, then `--ported`),
`make_stripper.py`, `build_lite.py`, and commit the regenerated Stripper files. A change to
`build_lite.py` or `make_stripper.py` comes with a test for it.

## Conventions

- **Reuse first.** Before writing a plugin, check whether a proven one in the reference repos does
  the job; build only the gaps, and say in the README which jobs are delegated to what.
- **Docs are bilingual**: every doc has a `*.es.md` twin; `PLUGINS.md` is one bilingual file;
  translations ship `en` and `es`. Write plain language and say *why*.
- **Credit everyone**: original authors in `CREDITS.md`/`.es.md` and in the plugin's README/myinfo.
- Our plugins: `lef_` prefix, cvars `lef_<area>_*`, `AutoExecConfig`, new syntax, Left4DHooks instead
  of private gamedata, colors.inc `CPrintToChat`.
- Adding a plugin means also updating: `configs/lite/manifest.txt`, `PLUGINS.md`, the plugin tables
  in `README.md`/`.es.md`, `CREDITS` (if based on someone's work), `IDEAS` "Done", `CHANGELOG`,
  `docs/BENEFITS`, and the settings table in `configs/lite/INSTALL*.md` if it has things to configure.
- **Every update for players gets a short `## YYYY-MM-DD` section in `docs/NEWS.es.md`** (+ `NEWS.md`):
  plain Spanish, no plugin names; it is what Discord shows (`@everyone`) and what `lef_news` shows in chat
  (`build_lite.py` generates `configs/lef_news.cfg`); the CHANGELOG stays technical. A second update the
  same day: `## YYYY-MM-DD (2)` (only newer headings get posted).
- Shared SourcePawn includes for our plugins live in `plugins/include/` (found by `lefbuild.local_includes`):
  `lef_mapnames.inc` gives official map names (`LefMapName`); `lef_roster.inc` reads the regulars list
  (`configs/lef_roster.cfg`; `lef_teams_panel`, `lef_crash_slots`). Use official names in anything players read.
- Config files the admin fills in (roster, keys) ship as `*.example.cfg` or in `cfg/sourcemod/`
  so an update never overwrites them. **Never commit secrets** (Steam API key) or real SteamIDs.

### Gotchas learned the hard way

- colors.inc already defines `CReplyToCommandEx` and `CheckAccess`: don't reuse those names.
- In translation phrases a literal percent sign must be `%%`.
- **Game cfg files (`cfg/`, exec'd by the engine) must be ASCII only**, comments included: the engine
  breaks a line at an accent, so `// Contraseña de RCON` runs `a de RCON` as a command. Spanish in cfg
  comments goes without accents; `build_lite.py` warns. Stripper map files and SourceMod KeyValues
  configs (`addons/sourcemod/configs`) are fine with UTF-8.
- Some cvars are hidden from cfg files in L4D2 ("Unknown command"), e.g. `sv_allowdownload`,
  `sv_downloadurl`: set them with `sm_cvar`.
- l4d2util defines `TEAM_SPECTATOR`/`TEAM_SURVIVOR`; don't redefine them when including it.
- Our `l4d_tank_control_eq` refills a human tank's meter on `L4D_OnTryOfferingTankBot` (the "second bar")
  instead of passing; anything that hands the tank over through that function must have a non-empty meter
  (our lef2 patch lets those through). Harry's `sm_forcepass`/`sm_taketank` ignored the server console
  upstream: our `plugins/l4d_tank_pass` fixes force-pass only.
- `director_vs_convert_pills` (hidden, default 0.5) turns half the pills into first aid kits in versus;
  set per map with `lef_map_cvars` (it applies in `OnMapInit`, before items are placed).
- Folders starting with `-` or containing spaces (`-L4D-L4D2-Enhanced-Throwables`, `left 4 fix`,
  `The Last Stand`) need `./` or quotes in shell commands and the manifest.
- Stripper entries without a mode line inherit the previous `filter:`/`add:`/`modify:`;
  `make_stripper.py` re-inserts modes when it removes sections.
- Harry's `gamemode-based_configs` runs `cfg/sourcemod/gamemode_cvars/<mode>.cfg` *after* plugin
  autoexec configs, so values there (and in `lefordianos/common.cfg`, which each mode file execs) win.
- `l4d2_chainsaw_fix` was Linux-only until 2026-11; its new version has Windows signatures (checked against the server's server.dll).
- You can't print to chat from inside a usermessage hook: defer with `RequestFrame`.
- **Every map change re-runs the configs** (server.cfg, each plugin's `cfg/sourcemod/*.cfg`, and the
  game-mode cfg that execs `common.cfg`), so a setting changed at runtime (vote, admin) silently reverts.
  Re-apply it in `OnConfigsExecuted` and forget it once the server is empty (wait ~60 s: map changes
  also disconnect everyone briefly). See `lef_votes` (`"persist"`) and `lef_t1_mode`.
- Plugins load gamedata as `LoadGameConfigFile("x")` **or** `new GameData("x")` / `new GameDataWrapper("x")`;
  `build_lite.py` must catch both (it once missed 20 files). Prebuilt `.smx` from other repos may need
  newer extensions than the competitive repo ships (Actions: we ship 3.9.2 via `get_extensions.py`).
- SourceMod gives Steam's "Spanish - Latin America" the code **`las`**, separate from `es`, with no
  fallback. `build_lite.py` copies every `es` translation to `las`; language checks in our plugins
  must accept both.
- Some competitive plugins assume l4dtoolz (`sv_maxplayers`) or Ready-Up natives; we don't run either,
  so check for them (`FindConVar` null, `GetFeatureStatus`). Patched copies live in `plugins/pause` and
  `plugins/si_class_announce`.
- **Loose VScripts in `scripts/vscripts/` override the game's in every mode.** Ship a Valve script only
  as today's version (`tools/extract_vscript.py`, `update/` wins) plus changes behind a mode check.
  Mutations based on versus answer `GetGameModeBase() == "versus"` but `GetGameMode()` is `mutation19`.
- Plugin paths on Windows use `\` (`lefordianos\x.smx`): compare plugin filenames slash-agnostic.
- ZoneMod is mostly run on Linux: a new ZoneMod plugin can break only on Windows. `l4d2_vomit_collision_fix` 1.0
  crashed our server (2026-11-13, fixed in 1.1: Windows runs some traces on worker threads, so hooks on
  them must not stay on); after a pin update, watch the first night's error log for new plugins.
- Settings a game-mode cfg changes (e.g. `mutation19.cfg`) must be set back in `common.cfg`, or they
  stay changed in the next mode (each mode file only sets its own).
- Harry Potter's repos (L4D1_2-Plugins, Sourcemod-Plugins) stopped shipping compiled `.smx` (2026-10-26):
  manifest lines for them are `sp`, and `build_lite.py` compiles them against his shared
  `scripting_1.12/include/` (newer actions.inc, sceneprocessor, localizer...).
- **An empty L4D2 server doesn't tick**: no timers, no `OnConfigsExecuted`, no `RequestFrame` until a player
  connects (`sv_hibernate_when_empty 0` and SourceTV don't help). Only load-time forwards run
  (`OnPluginStart`, `OnAllPluginsLoaded`, `OnMapStart`). That's why `smoke_test.py` stops the server from
  outside, and why it can't see errors that need players.
- From WSL, killing a `.exe` you started doesn't stop the Windows program: use `taskkill.exe /PID`.
- `FormatTime("%z")` gives the time zone's *name* on Windows, not `+0100`: don't build UTC times from it.
  For Discord, send Unix time (`<t:%d:R>` in text) instead.
- l4dtoolz's `sv_maxplayers` stays -1 on the owner's server (the limit comes from `-maxplayers 8`): a plugin
  that reads it as the slot count (e.g. `crash_slots`) gets nonsense.
- GitHub Actions on Windows: a `run:` step with several commands only fails if the **last** one fails
  (PowerShell). One command per step.
- The Valve wiki and AlliedModders block scripted fetches (bot checks); the Internet Archive copy of
  the wiki's L4D2 cvar list works (`web.archive.org/web/2025/<url>`).

## Working with the owner

- Speaks Spanish and English; recent conversations are in Spanish. Explain simply, with the why.
- On real trade-offs (balance changes, privacy, scope), ask with a recommendation; routine choices
  don't need a question.
- **Ask before spawning subagents** (they cost a lot of tokens).
- Commit only when asked (they have approved "commit and push" for this repo's normal flow). Split
  commits by layer (tools / plugin / config / docs), stage explicit paths (never `git add -A`), no AI
  co-author trailers or "generated with" footers. Work happens on `main`.
- WSL machine with 16 GB shared with other work: check `free -g` before heavy runs.
  Builds here are light.

## Where things stand (2026-12-15)

The full dated story (what broke, what was tried, why each choice was made) is in
[docs/HISTORY.md](docs/HISTORY.md): read it before revisiting an old decision. This is the short version.

**In use.** The lite package (188 plugins) has run on the owner's server since 2026-10-03, with up to 8
friends. Ours: `lef_teams_panel`, `lef_boss_spawns`, `lef_score_info`, `lef_admin_restore`,
`lef_saferoom_doors`, `lef_t1_mode`, `lef_karma_sounds`, `lef_client_cvars`, `lef_votes`, `lef_menu`,
`lef_round_start`, `lef_game_hints`, `lef_bot_protect`, `lef_steam_bans`, `lef_ranks`, `lef_campaigns`
(replaced rikka's ACS), `lef_match` (1.1.0 also brings the match back after a crash: **never run, needs a
real test with a friend**), `lef_tanktime` + `lef_mode_plugins` (Taaannnk!!, mutation19; played
with friends, works, no issues: owner, 2026-12-05). Added 2026-12-13, untested in game: `lef_tank_help` (`!pedirtank`, tank
notices), `lef_map_cvars` (per-map cvars; c5m2 pills), `lef_admin_restore` 1.1.0 (`!revivir`); later that day
`lef_aliases` (Spanish shortcuts), `lef_reports` (`!bug` to Discord), `lef_news` (news in chat), revive vote,
griefer count, next-tank heads-up, top 10 MOTD page; that night, from plugins the owner sent: bots that
don't revive near a tank/special (`l4d2_sb_norevive`), Mart's and JustMadMan's notices, and the Discord status
message (`plugins/discord_server_status`, patched); the plugins' dynamic lights left the package (old laptops); then
every melee + riot shield on every map (`l4d2_melee_spawn_control`), lift music, damage restore, server rank, and
Santa hats (`plugins/l4d2_santa_hats`, patched to Spanish; turn off in January with `l4d2_santahat_enable 0`), and `lef_crash_slots`
(keeps a crashed regular's spot 5 minutes; untested with players). 2026-12-14, untested in game: `!marcar`
(`l4d2_item_hint`), `lef_net_warn`, `lef_weapon_spawns` (balance change on purpose), `plugins/l4d2_pickup`, `l4d_versus_waitforfinalefix`. 2026-12-15, untested in game: survivor bot plugins from the owner's downloads
(`l4d2_bot_no_auto_secondary`, `l4d2_sb_hazard_avoidance`, `l4d_bot_healing`, `l4d2_SI_bot_OnLadderGlitchFix`,
`bot_takeover` (two steps, balance change on purpose), patched `plugins/l4d2_bot_melee_fix` and
`plugins/l4d2_bot_medkit_threat_blocker`, our `lef_bot_t3`). Patched copies of other people's plugins from the
reference repos are listed in `tools/patched.txt` (forum downloads keep their original in `alliedmodders/`).
`lef_comeback_bonus` exists but is not in the package (a balance change nobody has chosen yet).

**The owner's server.** Windows, on the owner's PC: `F:\L4D2SERVER2026\l4d2-server` (WSL `/mnt/f/...`),
game folder `l4d2/left4dead2`, started by `start-server.bat`. It is a clone of the owner's private repo
[rats4final/l4d2-server](https://github.com/rats4final/l4d2-server) (also cloned at `../l4d2-server`, with
its own short `AGENTS.md`): SourceMod/MetaMod, the lite package, and the server's own files.

- **Deploy = `build_lite.py`, `sync_server.py`, commit + push in l4d2-server, then `update_server.py`
  with the server stopped** (it pulls in the F: clone, smoke-tests, and rolls back by itself if a
  plugin doesn't load; after a good update it posts the new `docs/NEWS.es.md` sections to Discord,
  see [docs/DISCORD.md](docs/DISCORD.md)). Never copy straight to F:. Every build makes new `.smx` bytes, so each sync
  shows ~85 changed plugins even when one changed. `sync_server.py` tracks package files in
  `lefordianos-package.txt` (removes ones that left the package) and skips plugins found in the server's
  `plugins/disabled/`.
- The owner's own settings live in the server's `cfg/lefordianos/custom.cfg`; secrets (RCON, Steam API key)
  in its ignored `cfg/secrets_server.cfg`; friends' SteamIDs only in its `admins.cfg` and
  `configs/lef_roster.cfg`. None of that ever goes in this repo.
- Choices the owner made on purpose: `ServerLang "es"` (so every plugin needs `es` phrases, or SourceMod
  logs LANG_SERVER errors), l4dtoolz with `sv_steam_bypass 1` (SteamIDs are unverified), quad caps on,
  ZoneMod's Stripper changes stay (remove single blocks only when reported), tank chance 60 / witch 50.
- Off on the server at the owner's request (in its `plugins/disabled/`): `l4d_dynamic_light`,
  `boomer_horde_equalizer_refactored` (blamed for "endless hordes"; `l4d2_antibaiter` is the other suspect).
- MOTD: public repo `rats4final/lefordianos-motd` (`../lefordianos-motd`, on Vercel); the game can't open
  https, so it loads a plain-HTML copy served by l4d2-server's `web/serve.ps1` (port 27080). Keep both
  texts in sync (parts that need the running server, like the top 10 and demos, are only in the server copy).
- Demos: the server records every map itself (`tv_autorecord 1` in its `custom.cfg` + sourcetvsupport in
  its `addons/`, not in our package) as `left4dead2/auto-*.dem`; `serve.ps1` lists them at `/demos` with
  names from our `configs/lef_mapnames.txt`. Everything on port 27080 and `!bug` only work while the
  owner's PC runs the server: say so to players.
- Route/saferoom changes on maps are decided in [docs/MAPS.md](docs/MAPS.md). DuckDNS (`dns-update.ps1`)
  is built but not in use (the owner postponed it).

**Waiting on the owner:** karma sound files, FastDL host.

**Still to verify with players:** crash recovery (`lef_match` 1.1.0; test steps in its README), votes and `!wait` with real people, the jockey "longer
stagger" report, Crash Course c9m2 transition, Big Wat Night, the "bogus payload data" lobby error
(suspect: hairpin NAT, see [docs/CONNECTION.md](docs/CONNECTION.md)), "No Steam logon" waves.

**Parked:** tickrate, 9+ players, demo recording in the package, the Vanilla+ confogl mode, stats-based balance
levels, Family Sharing detection, Ready-Up on demand, the gameplay modes in IDEAS.

**The owner's routine:** to update, `update_server.py`; before a night, `smoke_test.py`; after it, `log_report.py` (exit code 1 = something
new) plus what felt wrong. The server restarts itself after a crash and rotates `console.log`
(`start-server.bat` in l4d2-server). Releases: tag `vYYYY.MM.DD` and push it; GitHub builds the zip.
