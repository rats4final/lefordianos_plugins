[Español](IDEAS.es.md)

# Ideas

A running list. Add freely, and move things to "Done" when they ship.

**The rule of thumb:** keep the vanilla feel. Bug fixes and quality-of-life are welcome; anything
that changes game balance should be optional and off by default.

## In progress

- **Lite config (no confogl)**: **package built** (`python3 tools/build_lite.py`, see
  [configs/lite/INSTALL.md](configs/lite/INSTALL.md)); in use on the owner's server since 2026-10-03. A plain-SourceMod server set: the competitive repo's bug fixes
  (`generalfixes.cfg`), the teams panel, and the QoL plugins we like. Per-mode settings come from
  Harry Potter's `gamemode-based_configs` (`cfg/sourcemod/gamemode_cvars/<mode>.cfg`, run on map
  start and on mode change); every mode file should set the same cvars, since it never undoes the
  previous mode's. With Silvers' `Vote_Mode`, players can switch modes and get the right settings.
- **Lefordianos Vanilla+ (confogl match mode)**: a `cfgogl/lefordianos/` mode for `!match`:
  the fixes plus QoL, with none of the competitive balance changes. Lowest priority.
- Lite config plugin list to choose from: [`configs/lite/PLUGINS.md`](configs/lite/PLUGINS.md).
- **Use the game's own vote screen (builtinvotes) in our plugins.** The `builtinvotes`
  extension (ships with the competitive repo) shows the same F1/F2 vote panel as L4D2's own votes.
  What it can and can't do in L4D2:
  - **Yes/No only.** Multiple-choice votes are TF2-only, so "pick one of 3" still needs a menu.
  - Can be shown to everyone or **one team only** (`SetBuiltinVoteTeam`), e.g. an infected-only vote.
  - Only **one vote at a time** server-wide, with the game's cooldown between votes.
  - Already used by `match_vote`, `l4d2_setscores`, `slots_vote`, `l4d_boss_vote`, `caster_system`.

  First uses:
  - Teams panel: `!voteshuffle`, `!voteflip`, `!voterestore`, so players can fix teams without an
    admin (admins keep the instant menu buttons).
  - A small shared include (`lef_votes.inc`) so any of our plugins can start a Yes/No vote with
    one call and get "passed/failed", instead of repeating the setup each time.
  - Not for swap requests: a 1-person vote would block every other vote on the server while it's
    open, so `!swapwith` keeps its private menu.
- **"Tank incoming" warning**: already in `lef_boss_spawns` (`lef_boss_warn_distance`, 5%); since
  2026-12-13 `lef_tank_help` also tells the next tank player to get ready.
- **Comeback scoring for vanilla versus**: chose options A and C (see below), built as
  `lef_score_info` and `lef_comeback_bonus`. Needs testing on the server.

## Decisions and plans (2026-10-02)

### Stripper for the lite config
- Use ZoneMod's stripper files (`cfg/stripper/zonemod/maps/`) **minus the special reworks** on 13
  official maps: c1m1 elevator holdout, c1m3 lower event path / saferoom route, c2m2 & c2m3 & c2m4
  saferoom reworks / scavenge area / carousel room / bumper cars route, c3m1 town one-way drop, c4m4
  playground route, c5m5 bridge railings, c6m1 empty apartment rooms, c7m2 saferoom one-way drop,
  c8m1 block street, c10m1 tree cards, c12m4 warehouse awning. Everything else on those maps stays
  (exploit fixes, out of bounds, stuck spots...).
- **Keep scripted witches and tanks** like vanilla:
  - don't use the witch-removal part of ZoneMod's `global_filters.cfg` (keep its ragdoll removal and
    entity-type fix);
  - also drop these event blocks: c1m4 "spawn tank at 29 seconds" (ZoneMod adds a tank when the
    elevator reaches the bottom of the mall; vanilla has no tank before the finale) and c4m2 / c4m3
    "fix multiple unwanted witches". Fixes like c9m2's generator freeze and c10m3's tank filter stay.
  - **c7m1 is kept** (decided 2026-10-02): the train-car door opens by itself 20 s after the tank
    spawns, and the fake tank sounds are removed. Good QoL; otherwise survivors burn the tank inside
    the car.
  - Scripted map tanks (e.g. c7m1's train car, finales) are never removed by our plugins; the
    `static_tank_map` list only stops `witch_and_tankifier` adding a *second* flow tank there.
- **Done:** `tools/make_stripper.py` + `configs/lite/stripper_rules.txt` generate
  `configs/lite/left4dead2/cfg/stripper/lefordianos/`. Re-run it after ZoneMod updates.
- **Global filters** (`global_filters.cfg`, applies to every map) has 17 sections. Removed: WITCH
  REMOVAL, T2 WEAPON SPAWN FIX (turns every T2 into T1 everywhere), COMPETITIVE ITEM SPAWNS (removes
  miniguns, gas cans, propane, oxygen). Kept: ragdoll removal, entity/item density/hittable/door/prop
  collision fixes, junk prop cleanup, immovable tables, sound and visual cleanups. **Still to decide:**
  PILL CABINET MAX (cabinets give at most 2 pills), ITEM PICKUP FIX (melee/item spawns give one
  pickup), INFECTED CLIP / TRIGGER FIX (removes clips that keep infected out of some spots).

### Tickrate (parked, not for now)
Everything we learned, so we don't have to research it again:
- **It's server-wide.** Set with the launch option `-tickrate 60` / `100` (lakwsh's l4dtoolz; with
  Accelerator74's l4dtoolz you also need `tickrate_enabler`). lakwsh's version also has
  `sv_tickrate N`, which applies after the next map change. It can't differ between the lite config
  and a confogl mode without a map change.
- **Rates to set** (`server.cfg`, many need `sm_cvar`): `sv_minrate`/`sv_maxrate`/`net_splitpacket_maxrate`
  = tickrate × 1000; `sv_minupdaterate`/`sv_maxupdaterate`/`sv_mincmdrate`/`sv_maxcmdrate` = tickrate;
  `sv_client_min_interp_ratio 0`/`sv_client_max_interp_ratio 0`; `fps_max 0`; `nb_update_frequency`
  (how often commons/witches think: lower = smoother but more CPU). The competitive repo's
  `server.cfg` has a ready 100-tick block. lakwsh's l4dtoolz raises `sv_minrate`/`sv_minupdaterate`
  by itself when the tickrate changes.
- **Things that break above 30 tick, and their fixes:**
  - the boomer's vomit range gets shorter in versus → [`lakwsh/l4d2_vomit_fix`](https://github.com/lakwsh/l4d2_vomit_fix)
    (not in our folder yet);
  - dual pistols fire much faster → `l4d2_pistol_delay`;
  - door speed, fall damage and other tick-based timings → `TickrateFixes` (plus `tick_door_speed 1.3`).
- **Quirks:** the client's `net_graph` shows at most 100 even at 128 tick (display only); a client's
  real cmdrate can't exceed their FPS; if the server's FPS (`sv` in net_graph) drops below the
  tickrate during tank + horde, everyone gets fewer updates. The competitive guide suggests a ~3 GHz
  CPU for 100 tick. CPU and upload bandwidth grow roughly with the tickrate (100 tick ≈ 3× 30 tick).

### l4dtoolz: Accelerator74 vs lakwsh
Both are forks of the original by ivailosp. The competitive repo ships Accelerator74's.

| | Accelerator74 (competitive repo) | lakwsh (recommended by Harry for L4D2) |
|---|---|---|
| Max clients (players + bots) | Launch option `-maxplayers N`, else **31**. Fixed for the whole run. | `sv_setmax N` (18–32, default 18). Use `+sv_setmax 31` at launch; can change at runtime (when the server is empty). |
| Human player limit | `sv_maxplayers` (-1 = game default, 0–32) | `sv_maxplayers` (-1 = game default, up to 31) |
| Lobby reservation | `sv_force_unreserved` | `sv_force_unreserved`, plus `sv_cookie` to read/set the lobby cookie (0 removes the lobby) |
| Tickrate | No (needs `tickrate_enabler`) | Yes: `-tickrate N` / `sv_tickrate N` |
| "No Steam logon" workaround | No | `sv_steam_bypass 1` — but SteamIDs are then **not verified**: admins by SteamID and our roster can't be trusted, Family Sharing bans stop working, SteamWorks breaks, and server-browser info needs `l4d2_a2s_fix`. Only switch on while the error is happening. |
| Block Family Sharing accounts | No | `sv_anti_sharing 1` |
| How it finds game code | Symbols/signatures | Offsets with pointer checks: less likely to break on updates |
| Games | L4D1 and L4D2 | L4D2 (Harry points L4D1 users to Accelerator74's) |
| Windows / Linux | Both | Both |

Gotchas: `sv_setmax` ≠ `sv_maxplayers` (all clients incl. bots vs. real players); above 31 crashes
since The Last Stand. The competitive configs set the human limit through `mv_maxplayers` (from
`match_vote`) because `sv_maxplayers` gets reset on map change; with lakwsh we'd set
`sv_maxplayers` + `sv_visiblemaxplayers` in `server.cfg`. For `sv_allow_lobby_connect_only` the
two sources differ: the competitive `server.cfg` uses `0`; Harry's tutorial suggests `1` plus his
`l4d_unreservelobby` for servers with 5+ slots. To test on our server.
**Decision (2026-10-02):** no l4dtoolz for now. lakwsh's is the likely choice once we've tested it
on our server and it causes no problems.
**Update (2026-10-04):** friends kept getting kicked with "No Steam logon" / "STEAM validation rejected",
so lakwsh's l4dtoolz 2.5.1 now ships with `sv_steam_bypass 1` **always on** (the owner's choice, knowing
a hacked client could pose as a root admin). Slots and tickrate stay off. Not added: lakwsh's
`l4d2_a2s_fix` (patches engine memory); add it only if the server browser shows wrong info.

**9+ players and matchmaking (researched 2026-10-02, from Harry's `l4d_unreservelobby` README and his
server tutorial):**
- A lobby **reserves** the server. While reserved and **not full**, Steam's matchmaking sends random
  players to fill it. A versus lobby holds **8**: once 8 are in, matchmaking sends nobody else, and a
  reserved server also refuses the 9th via console or server browser, even with free slots.
- So matchmaking can't send a 9th player. To let extra people in as spectators: l4dtoolz (lakwsh)
  for more slots (`sv_setmax`, `sv_maxplayers`, `sv_visiblemaxplayers`) plus Harry's
  `l4d_unreservelobby`, which drops the reservation when the server is full, so a 9th+ can join through
  the server browser, `connect`, or a friend's "Join game". When everyone leaves, the reservation can
  come back.
- Trade-off to test: once unreserved, matchmaking stops refilling empty spots with randoms until the
  server empties, and randoms are how we fill games on weekdays.

### Karma kill sounds
Only for karma kills. eyal282's karma kill system fires `KarmaKillSystem_OnKarmaEventPost`, so a
small plugin of ours can play a random sound from our own list. Players must download custom sounds:
- **FastDL** is the good way (full guide: [docs/FASTDL.md](docs/FASTDL.md)): a web server with the files, and `sv_downloadurl "http://.../"` on the
  game server. A public IP at home works: run a small web server (nginx, Caddy, or even
  `python3 -m http.server`), forward its port, use `http://` (the game's downloader isn't reliable
  with `https://`), and compress files as `.bz2` so they download faster. If the home IP changes,
  use a dynamic DNS name. Upload speed at home limits how fast players download.
- Without FastDL, players download from the game server itself (slow). Harry's
  `l4d_fastdl_delay_downloader` makes them download only at map change, not on join.

### Anti-cheat
Use **srcdslab's SMAC and srcdslab's Little Anti-Cheat**. Start LAC with `lilac_ban 0` (log only)
for a couple of weeks.

### One front door: `!menu` for players, `!admin` for admins (proposed 2026-10-02)

**Teams panel vs. votes, the difference:** the teams panel's admin menu is **instant, admin-only**
(an admin decides and it happens). `!votes` is for **players deciding together** on the game's vote
screen, no admin needed, for things that affect everyone. Some actions exist in both (shuffle,
flip, restore teams): admins do them instantly, players vote for them.

To keep it simple for everyone:
- **Players:** one `!menu` (alias `!lef`) with: *Teams* (the `!teams` panel, `!swapwith`), *Vote*
  (the `!votes` list), *Info* (`!bosses`, `!score`), *Help* (all our commands, one line each).
- **Admins:** everything in SourceMod's `!admin` menu (the one admins already use): the existing
  *Team Management* category, plus a new *Lefordianos* category to run any vote item instantly,
  and to force-pass / cancel the current vote. Heal/restore stay in *Player Commands*.

**`lef_votes` design** (inspired by Harry Potter's archived `l4d_votes_5` and his private
`l4d2_vote_change`, whose README/screenshots show a menu → Yes/No on the game's vote screen, and
custom votes defined in a config file): every vote item is defined in a config file with a title
(EN/ES), the server command to run if it passes, who can call it, and its pass message. Adding a
vote = adding an entry, no code. Built-in items need code only where a menu is required first
(pick a map, pick a player).

**Suggested votes:**

| Group | Vote | How |
|---|---|---|
| Maps | Change campaign / map (official + custom, names from the mission manager) | menu, then Yes/No |
| Maps | Next campaign at the finale (replaces ACS's vote) | automatic at the finale |
| Maps | Restart the current map | Yes/No |
| Maps | Change game mode (versus, coop, realism...) | menu, then Yes/No (Vote_Mode does this today) |
| Teams | Shuffle / balanced shuffle (with the roster) / flip / restore last round's teams | Yes/No |
| Players | Move a player to spectator (AFK) | pick player, then Yes/No |
| Players | Kick a player, or **troll kick** (kick + can't rejoin for 5 minutes, no real ban) | pick player, then Yes/No |
| Rules | T1-only mode on/off | Yes/No (`sm_forcet1`) |
| Rules | Tank horde monitor on/off | Yes/No |
| Rules | Tank / witch chance per map: 0%, 50%, 100% | menu, then Yes/No (applies next map) |
| Rules | Alltalk on/off | Yes/No |
| Admin only | Force-pass / cancel the current vote | `!admin` |

Not suggested: "give HP" (changes versus balance; `!heal` covers griefing) and ban votes (troll
kick covers it without permanent bans).


**Decided 2026-10-02:** the list above is approved, `!menu` is the name. Additions:
- **Kick vote works like vanilla's:** kick plus a short temporary ban (default 5 minutes,
  configurable; 0 = kick only), so a kicked troll can't rejoin right away. SourceMod's own kick only
  kicks.
- **Pause only by vote:** players can't `!pause` directly any more; they call a Yes/No pause vote
  (randoms can't abuse it). Unpausing still works as in `pause.smx` (both teams ready up). Admins keep
  instant **force pause / force unpause** in the `!admin` *Lefordianos* category.
- **Mute/gag vote** (suggested): silence a player's voice and chat for the rest of the map.
- Client cvar checks are covered by the new `lef_client_cvars` (ZoneMod's list, without confogl).

**Later:** show who voted Yes/No on each vote (user will look for existing plugins), vote cooldowns,
minimum players, whether spectators can call/join votes (Harry's plugin has these as cvars).

### Votes, and replacing Automatic Campaign Switcher
Harry's archived `l4d_votes_5` (L4D1_2-Plugins) is a good base to learn from: a `!votes` menu
(change official/custom map, restart, kick, give HP, alltalk) on the game's vote screen. Its
successor `l4d2_vote_change` is private (paid, no source). Harry's `match_vote` in Sourcemod-Plugins
is another example. Idea: our own `!votes` menu that also replaces ACS: at the finale, pick the next
campaign from a menu (list from the mission manager), then a Yes/No vote on the game's screen
(multiple-choice votes don't exist in L4D2). Other items: T1 mode, tank horde monitor on/off,
balanced shuffle.

### Tank horde monitor (undecided)
Made switchable: our patched copy in `plugins/l4d2_tank_horde_monitor` adds
`l4d2_tank_horde_monitor_enable` (0 = vanilla) and a once-per-round rule reminder. Still undecided
whether to turn it on; a vote for it will go in the `!votes` menu.

### Balanced teams (built 2026-10-02)
Roster file with our SteamIDs, a name and a manual level 1–5 (randoms get a default level).
`!balance` / admin menu "Balanced shuffle" tries every split of the players present (8 players = 70
splits) and picks the most even one. Built into `lef_teams_panel` as `sm_balanceteams` (admin menu and
`!votes`). The roster lives in `configs/lef_roster.cfg` on the server (the package ships only
`lef_roster.example.cfg`, so updates never overwrite it). Since 2026-10-04 `lef_ranks` (team Elo from
map wins) feeds the shuffle once a player has 5 ranked maps, so manual levels are optional.

### New ideas (2026-10-02): decided and built the same day
Decisions: our own light start hold (not Ready-Up); for bots: strict balance on join, hints to
spectators and newcomers, and a mild 15% damage reduction; bans only (no hours: "too much doxxing,
we're not that tryhard"); `+1` in chat must not start a vote by itself (it scares randoms): it gives a
private tip, `!wait` opens a menu. Built: `lef_round_start`, `lef_game_hints`, `lef_bot_protect`,
`lef_steam_bans`, voter list and ACS finale vote in `lef_votes`, balance hints in `lef_teams_panel`.
Still open: better bot AI plugins (user is looking), the Dead Center mall route (needs a
`stripper_dump` from the server), and the second VAC thread the user sent (p=1335581; the forum blocks
automated reading, need its name).

**AoC-Gamers repos (reviewed 2026-10-02)**, cloned next to this repo and pinned in `tools/refs.txt`:
- `CallVote-Manager`: controls the game's own votes (kick limits per player, vote bans, "X voted
  Yes" progress). Needs a database plus `language_manager`/`campaign_manager`; heavier than we need now.
  Our voter list covers "who voted"; worth it later if vote-kick abuse becomes a problem.
- `L4D2-Family-Share`: detects borrowed copies (Steam Family Sharing), the usual way banned players
  come back. Needs AoC's SteamWorks fork and their SteamIDTools web service. Good next step for bans.
- `L4D2-Player-Skills` / `L4D2-Player-Stats`: skeets, levels, crowns, MVP and round stats with an API.
  Could feed the balanced shuffle's levels from real stats instead of manual ones.
- `L4D2-CommSuite`: chat/voice relay for spectators and chat logs.
- `T1-ZM` and `SuperVanilla`: casual ZoneMod variants with the official scoring; good references for
  the Vanilla+ match mode.
- `L4D2-Competitive-Rework-Fix`: maintained fixes for competitive plugins (readyup, tank_control_eq,
  spechud, boss_percent...). Compare with our patched `l4d_tank_control_eq`.
- `AFK-On-Readyup`, `Lilac-SourceTV` (records a demo when LAC detects a cheater: fits the demo idea),
  `L4D2-Mission-Manager` (their mission manager fork).

### New ideas (2026-10-02): what is left of the first proposal
The eleven ideas as first proposed are in this file's git history (before 2026-12-05). Most were built
the same day (previous section): finale campaign vote (now `lef_campaigns`), who voted, strict balance
and hints for bots, the start panel and `!wait`, tank tips, Steam ban checks through REST in Pawn.
Dropped: Steam hours on join (privacy) and the Dead Center mall route. Still open:

1. **Team size vote** (2v2 / 3v3 / 4v4, `survivor_limit` + `z_max_player_zombies`, from the next map),
   so a short-handed night doesn't mean bots on one side. See also the small modes in "Gameplay ideas".
2. **Better survivor bots**: the owner is looking for plugins.
3. **Holding an infected too long**: warning to the player (and optionally the team) after N seconds
   alive or in ghost mode without attacking. Warnings only.
4. **Rushers and players left behind**: warnings by flow distance from the team, with exceptions (last
   one alive, teammates incapped or pinned, crescendo/gauntlet events, finales). Harry's `no-rushing`
   teleports and slays, which is too harsh for us; borrow its distance logic only.
5. **More uses for REST in Pawn** (already shipped for `lef_steam_bans`): Discord messages (match
   recap, admin calls) and update checks.

### Windows and Linux
Everything must run on both:
- Our plugins: the same `.smx` runs on both. Fine.
- Plugins with gamedata (signatures/offsets): check each file has Windows **and** Linux entries.
- Extensions and Metamod plugins need both `.so` and `.dll`: the competitive repo ships both for its
  extensions; lakwsh's l4dtoolz and Stripper:Source have both builds.
- Our tools are Python (`tools/*.py`), so they run the same on both; GitHub's build check runs them
  on Linux and Windows on every push.

## Undo griefing: admin restore (built as `lef_admin_restore`, 2026-10-01)

Improves Harry Potter's `admin_hp` (`!hp` heals *every* survivor to full, root only, no menu).
Working name `lef_admin_restore`.

- **Heal**: `!heal <player|@survivors>`, with an admin menu entry. Replaces `!hp`.
- **Team-damage ledger**: for each survivor, the plugin quietly keeps track of what *teammates*
  did to them: HP lost, incaps caused (which push toward black-and-white), a team kill, and a
  snapshot of their items taken right before the first teammate hit.
- **Undo**: `!restore <player>` (or the menu, which lists who has something to undo, e.g.
  "Nick: 45 HP, 1 incap, lost pills + molotov, by Troll") gives back exactly that:
  the HP teammates took, the incap count, a revive if downed by a teammate, a respawn next to the
  team if team-killed, and the items they had before.
- **Admins get a heads-up** when someone takes heavy team damage: "Troll did 60 team damage to
  Nick. !restore Nick to undo."
- **Possible later**: a Yes/No vote (builtinvotes) so players can restore a victim when no admin
  is online.

**Already in the list**: ZoneMod's `despawn_health` gives SI back part of their missing health
when they turn back into a ghost (`si_restore_ratio`, default 0.5 = half, 1.0 = full). It's in
section 7 of the plugin list. Nothing to build; just tick it.

## Comeback scoring (discussion, 2026-10-01)

**The problem:** vanilla versus scores mostly by distance (plus a 25-point tiebreak for the team
that did more damage). A team wiped early on a map gets almost nothing, so one bad map can mean a
400+ point gap. That demoralises the losing team and anyone who joins it.

**How it could work technically:** the competitive scoring plugins don't replace the scoreboard;
they adjust the game's own scoring settings right before the round's score is counted
(`L4D2_OnEndVersusModeRound`). `l4d2_penalty_bonus` uses a neat trick: it sets a *negative* defib
penalty, which turns it into a bonus that shows on the normal scoreboard and **still counts when a
team is wiped**. ZoneMod's `holdout_bonus` is built on it. Our plugin would use it too.

**Options**, from "keeps vanilla scoring" to "changes it most":

| | Idea | Changes points? | Helps the losing team specifically? |
|---|---|---|---|
| A | **Show it better**: after each map, the score difference and "you need X% of the next map to come back" (MoYu's `l4d2_score_difference` already does this), plus a **map wins** count ("Maps: 3–2"), so one blowout is one lost map, not the whole game. | No | Morale only |
| B | **Effort points**: a wiped team still earns points for what it did: SI killed, tank damage/kill, witch killed/crowned. Same rules for both teams. | Yes, a little | Shrinks blowouts for whoever gets wiped |
| C | **Catch-up bonus**: the team that's behind gets a small bonus on the next maps (e.g. a % of the gap, capped). Tunable, could be off by default. | Yes | Yes, directly |
| D | **Cap per-map swing**: one map can't widen the gap by more than N points. | Yes | Yes, limits blowouts |
| E | **ZoneMod's health-bonus scoring** (`l4d2_hybrid_scoremod_zone`): points for staying healthy. | A lot | No; it's a different game |

## From the new sources (2026-10-01)

- **On-screen info (`lef_hud`)**: Mart's `l4d2_scripted_hud` shows that L4D2's built-in HUD text
  slots (the ones mutations use) can be written directly from SourceMod, with no VScript. We could
  keep a small line on screen, e.g. "Tank 63% · Witch none · Gap 300", fed by `lef_boss_spawns` and
  `lef_score_info`, instead of only announcing in chat. Only 4 slots exist and mutations use them,
  so it should step aside in those modes.
- **Vote_Mode on the game's vote screen**: Silvers' `Vote_Mode` switches game mode by vote but uses
  a menu vote. A version (or wrapper) using builtinvotes would fit the vote-screen idea above. The
  vote screen is Yes/No only, so it would be "Switch to Realism?" after picking from a menu.
- **`!lef` help menu**: one menu listing our commands (`!teams`, `!swapwith`, `!bosses`, `!score`,
  `!comeback`...) instead of pan0s' generic `!menu`.
- **Stats for balanced teams**: pan0s' SRS shows which stats are worth recording; our version
  would use non-blocking database queries and no extra extensions.

## Gameplay ideas (2026-11-11)

New game modes and bigger games. None of these is decided; each would be **its own mode** (picked with the
mode vote, settings in its own `gamemode_cvars` file, extra plugins switched on only there by
`lef_mode_plugins`), so normal versus stays as it is.

1. **Big coop: 5-8 survivors, with difficulty that grows with the group.** Almost everything already exists
   in Harry Potter's repo (L4D1_2-Plugins), made to be used together:
   - lakwsh's **l4dtoolz** (we already ship it) for more slots: `sv_setmax`, `sv_maxplayers`;
   - **`l4dmultislots`**: when a 5th+ player joins, it gives them a new survivor bot to take (or `!join`);
   - **`l4dinfectedbots`**: its config has one section per number of **alive survivors** (1 to 31) with how
     many special infected spawn, how often, their health, and how many tanks and witches and their health.
     That's the "harder the more of us there are" part, already done; we'd only pick the numbers;
   - **`l4d2_rescue_vehicle_multi`**: fixes survivors 5+ being left behind (or not counted) at the rescue;
   - what's left for us: more commons per survivor (`z_common_limit`, `z_mob_spawn_*`; SuperVanilla's
     numbers are a guide) and maybe more medkits. A small `lef_` plugin or just the mode's cfg.

   To check: coop lobbies reserve 4 slots (`sv_force_unreserved` / Harry's `l4d_unreservelobby`), which
   finales or scripted events assume 4 survivors, and how the server handles 8 survivors plus a lot of
   infected (CPU, edicts).
2. **Small versus for weekdays (1v1, 2v2, 3v3).** ZoneMod's `zm1v1`..`zm3v3` show what to change: team size
   (`survivor_limit`, `z_max_player_zombies`), which infected are allowed (1v1: hunter and jockey only),
   fewer commons. AoC's SuperVanilla does the same with official scoring and gives commons per size (1v1: 7,
   2v2: 14, 3v3: 21, 4v4: 34). Joins the older "team size vote" idea; no confogl needed.
3. **Party modes** for a laugh, all vote-able:
   - **Hunters only** (ZoneMod's `zonehunters`): every infected is a hunter;
   - **Practice** (AoC's Practiceogl): survivors with 10,000 HP, infinite ammo, instant infected respawn,
     choose your infected with right click, `!give`. For practicing skeets, levels and charges with friends;
   - **Official mutations** that already work with versus (Realism Versus, Healthpackalypse, Bleed Out...):
     only need a line in the mode vote and a `gamemode_cvars` file. Maybe a **"mutation of the week"**
     chosen by date.
4. **Bigger versus (5v5).** `l4dinfectedbots` can do up to 10v10 and `l4d2_rescue_vehicle_multi` fixes the
   score for survivors 5+. Harder to balance than coop (finales, tank health, scoring), so after 1-3.
5. **Uneven teams helper** (optional, off by default): when survivors are short of humans (e.g. 3 + a bot),
   infected respawn a bit slower. It changes balance, so only as a switch.

Not for us (references only): Deadman, Apex, Equilibrium, NextMod, ProMod Elite and NeoMod are heavier
competitive configs.

### Server ideas (2026-11-11)

- **Rotate `console.log` by itself** and **restart the server by itself if it crashes**: done 2026-12-05
  (`start-server.bat` + `rotate-log.ps1` in the server repo). Not covered yet: a server that freezes
  without closing (a watchdog would have to ask it something every minute and kill it when it stops
  answering).
- **A fixed name instead of the IP** (free dynamic DNS, e.g. DuckDNS): if the public IP changes, the MOTD and
  friends' `connect` keep working. **Built 2026-12-13, not in use**: `dns-update.ps1` is in
  l4d2-server, but the owner postponed making the DuckDNS account (2026-12-13).
- **`!rank` top 10 in the MOTD**: `lef_ranks` writes an HTML page into `web/public/` at the end of each map.
  **Done 2026-12-13** (`lef_ranks` 1.1.0, `lef_ranks_web_file`).
- **FastDL from the MOTD web server**: the karma sounds (and any custom file) download from port 27080; no
  hosting needed any more.

- **Update news in our Discord** (owner's idea, 2026-12-05, for later): when the server gets a new version,
  post what changed in a Discord channel, in plain words (the changelog entry for that date). Easiest
  place to send it from: the release workflow on GitHub, or `update_server.py` after a successful
  update; it needs a Discord webhook address kept as a secret, never in the repo. Could later grow
  into the other Discord ideas (a "game on, 3/8 playing" message, the match recap).
  Raised again 2026-12-13, with a second part: a **small ticket system** in Discord so players can report
  bugs and suggest ideas. **Done 2026-12-13** (see Done): news through a webhook from `update_server.py`,
  tickets as a Discord forum channel, no bot.
- **Other ideas from the same day, not started:** a weekly check on GitHub that tries the build against
  the newest reference repos and says what changed; a `!bug <text>` command that saves a player's note
  with the map, time and score next to the error log (**done 2026-12-13** as `lef_reports`, to the
  Discord forum); a watchdog for a server that freezes without closing.
- **Owner's ideas, 2026-12-13:**
  - **Smarter survivor bots**: e.g. a bot doesn't go revive someone while a tank is close. **Done
    2026-12-13** with BatoSaiX's `l4d2_sb_norevive` (tank or special infected near; see below). The wider
    "survivor bot AI plugins" item is still the owner's pick.
  - **Download the recorded demos from a web page**: **done 2026-12-13**. The server already recorded
    every map (see "Demo recording" in "Later"); `web/serve.ps1` in l4d2-server now lists them at `/demos`.
  - **Smoother for friends on old laptops (2010s)**: **done 2026-12-13**. The server side was already fine
    (30 tick, default rates). What we did: a guide at `/rendimiento` on the server's web page (net_graph
    first, video options, laptop tips) with a downloadable `autoexec.cfg`, and the plugins' extra dynamic
    lights are gone (`l4d_fire_glow`, `l4d_explosive_flash`, `Enhanced_Throwables`). Still to do: ask who
    lags and what net_graph says. If it's loss for everyone at once, look at the owner's upload
    (8 players at 30 tick is about 2 Mbit/s up).
  - **Plugins the owner sent (checked 2026-12-13)**, with what we found:
    - Added: `l4d2_sb_norevive` (BatoSaiX), `l4d2_who_vomit_me` (JustMadMan), Mart's
      `l4d_c1m3_alarm_announce`, `l4d2_adrenaline_countdown`, `l4d_nomercy_sewers_whdoor`, and a patched
      `discord_server_status` (Haze_of_dream). The bot plugin's defaults stop a bot for one common within
      350 units, which in versus would mean bots almost never revive; we use tank 1000 and special 600
      only. Ghosts don't count (it checks).
    - `crash_slots` (steeg): works on Windows (no gamedata) and keeps a crasher's slot for 7 minutes, also
      after "No Steam logon". But it counts the free slots as `sv_maxplayers` minus the held slots, and our
      server sets the limit with `-maxplayers 8`, leaving `sv_maxplayers` at -1: while one slot is held, it
      would kick **everyone** who joins. It needs `sv_maxplayers 8` first. Its messages are English only and
      show the SteamID to everyone. It only helps when the server is full (8/8) and a stranger joins in
      those minutes. **Not added**; then the owner asked for our own version:
      `lef_crash_slots` (counts spots with `lef_crashslots_slots` or the game's limit, Spanish messages, no SteamID, regulars only).
    - CyberZoio's `server_optimizer`: deletes entities from the map before they spawn: every door that
      isn't a saferoom, locked, rescue or scripted door, breakable window glass, loose physics props and static
      ragdolls. Doors and windows are vanilla gameplay (closing a door on a hunter). Its list of protected
      props matches pieces of model names, and does not cover props ZoneMod adds on purpose (traffic barrels
      on Hard Rain 1 and 4 and The Passing 2, oil drums on Swamp Fever 3 and The Parish 3, ...), which it
      would delete if it runs after Stripper (also with doors and glass turned off). The gain is small: official maps are far from the entity limit,
      and a few dozen props cost little FPS next to lights, horde and shaders. **Not added.**
    - Added later the same night (owner's picks): `l4d_survivordamagerestore` (Mart; it is an infected
      player's "damage to survivors" in the round summary, `m_missionSurvivorDamage`, the same number
      `l4d2_karma_kill` adds its reward to; kept on a reconnect within the round), `L4D2_WorldWideRankTracker`
      (sets the game's own `m_iServerRank` / `m_iServerPlayerCount`: Valve's ranking is gone, so the rank is
      25000 minus players/6. It counts each player once per server run, so the same friends count again
      after each restart), `l4d_lift_music` (CyberZoio's 1.6.1 of Silvers'; its track list ships empty, we
      use the game's six jukebox songs in `sound/music/flu/jukebox/`, which every client has), and every melee
      plus the riot shield on every map. For that, CyberZoio's `l4d2_unlock_melees_riotshield` needs
      Silvers' `l4d_info_editor` (not in our reference repos); the competitive repo's
      `l4d2_melee_spawn_control` does the same mission-list change with Windows signatures, so we use it.
    - Not added: `l4d2_antibhop` (ZoneMod's `l4d2_nobhaps` already blocks bunny-hopping), `survivorid` (a library), CyberZoio's anti-rush
      (punishes rushers: a rules change), shop / gifts (not vanilla), and copies of Harry's rescue timer and
      lockdown. Christmas: `l4d2_santa_hats` added (our Spanish copy; the
      server sends the model itself), `l4d2_xmas` parked as an idea below.
    - Mart's `l4d_kick_si_bot_on_death` (t=344407, sent later): kicks AI special infected the moment they die,
      and kills an incapacitated AI tank at once. The game already does it by itself about 7 seconds later
      (our logs: 702 times "Kicked by Console : death anim finished"), so it would only let AI specials come
      back sooner when the infected team is short of players, and cut the AI tank's death animation: a small
      balance and look change with nothing broken to fix. **Not added.**
    - Silvers' `l4d_info_editor` is now a reference repo (`Mission_and_Weapons-Info_Editor`, link from the
      owner). Not used yet; it is the general tool if we ever need to change mission or weapon data.
- [ ] **Christmas snow and greetings** (CyberZoio's `l4d2_xmas`, idea for next December): snow on every outdoor
  area, greetings every 5 minutes, `!xmas` wishes, an admin Christmas song for everyone. The snow is up to 25
  precipitation entities at full density, which costs FPS on the old laptops we just tuned for: if added,
  lower `xmas_snow_density` or turn the snow off.

- **Route and saferoom changes on maps**: what we use, what NeoMod/AceMod have that ZoneMod doesn't, and our own
  ideas, to decide in [docs/MAPS.md](docs/MAPS.md) (analysis 2026-12-13).

### Left 4 Dead 2: Outbreak (to watch, 2026-11-11)

A Valve-licensed, free community remake of L4D2's engine (announced 2026-10-11, release planned for 2027,
needs owning L4D2): **64-bit**, built on the CS:GO branch of Source 1, DirectX 11, 8,000 edicts, bigger
maps, same gameplay and Workshop add-ons ([wiki](https://left4dead.fandom.com/wiki/Left_4_Dead_2:_Outbreak),
[outbreak.team](https://outbreak.team/)). What it means for us:
- The **`.smx` plugins** themselves should carry over if SourceMod runs there (the team is bringing plugin
  and server authors into the closed test for SourceMod support on day one).
- Everything tied to the game's binaries needs new builds: **64-bit** MetaMod, SourceMod, Stripper,
  l4dtoolz, builtinvotes, Actions, REST in Pawn; **new gamedata** for Left4DHooks and every fix plugin.
  We depend on their authors for that.
- Plan: keep the normal L4D2 server; when Outbreak ships, run a test server next to it and switch only
  when Left4DHooks and the extensions we use are ready.

### Brainstorm with the owner (2026-12-14)

- **Built the same day:** `!marcar` (`l4d2_item_hint`), `lef_net_warn`, `lef_weapon_spawns` (same guns in both
  halves + gentler odds), `l4d2_pickup` (no gun switch), `l4d_versus_waitforfinalefix`.
- **Liked, for later:** a recap of each map in Discord (score, MVP, tank damage, funny stats: the pieces exist,
  and we can post to Discord now); "plays of the night" on the demos page (note the minute of a skeet, a fast
  tank kill or a quad cap, and list it next to that map's demo).
- **Offered, not taken (for now):** `!faltan` (ask Discord for players), a Discord ping when the night starts,
  a web page per player, group achievements, suggesting balanced teams after a lopsided map, tips for new
  players, a nightly admin report, a watchdog for a frozen server; plugins `l4d_forcefinalestart_fix`
  (Dead Center 4 / The Passing 3 finale never starting if a survivor stayed out of the elevator: recommended),
  `l4d_finale_stage_fix`, `l4d2_reload_fix`, `temphealthfix`, `l4d_witch_bash_wandering`, `l4d_witch_behind_fix`,
  `physics_object_pushfix`, `fix_engine`, `finalefix`, `l4dffannounce`, `l4d_witch_damage_announce`, AFK to
  spectator, `l4d_kickloadstuckers`, `l4d_drop`, `noteam_nudging`, `l4d2_team_kill_reactions`, `savechat`,
  `l4d2_cs_kill_hud`.
- **Checked and corrected:** `hunter_growl_sound_fix` is about the mic making infected growl; ZoneMod's
  `l4d2_voice_mechanics_fix` (already ours) covers it. `l4d_rock_lagcomp` is lag compensation for *shooting*
  tank rocks, with its own damage values (NeoMod only): a balance change, not added.
- **NeoMod / AceMod small Stripper fixes** (counted 2026-12-14 against ZoneMod, official maps): NeoMod has ~300
  entries ZoneMod lacks on 37 maps, AceMod ~160 on 27. By kind: cover props (NeoMod 122), hittable changes
  (24: fewer or moved cars and dumpsters), "nuisance" fixes (22: clips where survivors get stuck, breakable
  boards, a door that opens the other way), route and saferoom reworks (already in `docs/MAPS.md`), infected
  ladders (15), exploit spots blocked (10: standing on tents, hedges, a bus). Worth taking: the stuck-spot
  clips, infected ladders and exploit blocks; not the props or hittables (they change the maps' feel and
  balance).

### From the AlliedModders plugin list (2026-12-14)

The owner saved sourcemod.net's L4D plugin list (~1700 plugins, ~1000 updated since 2021). Only names and
one-line descriptions were read, not the code: before adding any, the owner sends the `.sp` and we check
Windows support, ZoneMod clashes and Spanish phrases. `p=` is the thread (`forums.alliedmods.net/showthread.php?p=`).
WhatsApp announcements were looked at the same day: no webhook for groups (only Meta's paid Business API, or
unofficial bots that risk a ban). A one-click `wa.me` link from `discord_news.py` would work; **not for now**.

- [ ] **Fireworks Party** (Silvers, p=1441088): firework crates explode with real fireworks. Looks only; may
  cost some FPS on the old laptops.
- [x] **Smarter survivor bots** (the owner's open item). In versus, bots fill in when there are fewer than 8 of us.
  **Done 2026-12-15** from the `.sp` files the owner downloaded (none tested in game yet; details in the CHANGELOG):
  - MoRanYue's **Survivor Bot Melee Fix** (p=2845505) as our patched `l4d2_bot_melee_fix`: as sent it barely
    worked (squared distances compared with plain numbers: targets only ~63 units away). Also fixed: dead and
    hidden targets, melee on a tank or boomer, a VScript move order every tick.
  - BatoSaiX's **no medkit with infected near** (p=2846697) as our patched `l4d2_bot_medkit_threat_blocker`
    (ghost infected don't count) and **no switching to the secondary** (p=2844342, 1.8.2). little_froy's variant
    of the latter (p=2845914) wasn't used: it forces the gun back every 0.1 s, which would undo the melee fix.
  - Silvers' **Bot Healing Values** (p=2785360): Windows gamedata checked against the server's `server.dll`.
  - Zheldorg's **Special Infected Bot On Ladder Glitch Fix** (p=2780716).
  - BatoSaiX's **Survivor Bots Avoidance** (p=2845028, now `l4d2_sb_hazard_avoidance` 2.13.1). It also covers
    fire and acid, so Silvers' **Push Away From Danger** is **not** used (owner, 2026-12-15: two plugins moving
    the same bot would fight). Watch that bots don't leave a pinned teammate; if it misbehaves, swap in Silvers'.
  - little_froy's **bot takeover** (p=2819160, 4.7): the button is Use (E) now (not Shift), and the owner chose
    two steps (E, then the game's takeover bar; `bot_takeover_skip 0`). If the bar doesn't respond in versus,
    `bot_takeover_skip 1`. Spanish phrases ours. Balance change chosen on purpose (3v3 with a bot).
  - **M60 and grenade launcher**: our `lef_bot_t3` (default M60 only, owner 2026-12-15: no bots firing grenades
    next to the team; `lef_bot_t3_weapons 3` adds the launcher) sets their weapon tier to 2 (the Info Editor trick a forum reply
    suggested), nothing else. Not DeathChaos25's Bots Pickup T3s (p=2292165): BloodyBlade's 2026 copy only updated
    the syntax and kept the bugs. Not the forum's full Info Editor config either: it also gave the grenade
    launcher 5 shots and changed damage for humans.
  - Also seen: MoRanYue's **No Camera Shake When Bots Shoot You** (p=2846057). Older, covered by the ones
    above: Omixsat's Dynamic Tank / Witch Avoidance (2022), DingbatFlat's `sb_fix` (2021).
  - *Bots better than a human* (a balance change against the infected team; not taken): BatoSaiX's
    Instant Reaction Time, auto shove (also little_froy's), No Recoil, Triple Reserve Ammo; NoroHime's
    Indomitable Bot; little_froy's damage-taken reduction.
- [ ] **Give and take items with bots, pass grenades to teammates** (idea): Silvers' **Gear Transfer**
  (p=1294082, updated 2026-06) does both: survivors hand over molotovs, pipe bombs, bile jars, kits, defibs
  and ammo packs, and bots give and grab them by themselves. Its `.sp` is on Silvers' site, not in our
  reference repos. Pills and adrenaline can already be passed in the game.
- [ ] **AI tank** (what the three plugins do). In versus an AI tank only shows up when nobody on the infected
  team takes it (a short infected team, or a human tank that lost control), so it matters little for us;
  more for coop or party modes:
  - BRU7US' **Smart AI Tank** (p=2711270, 2021): ignores a survivor on a mounted machine gun, goes for the
    nearest survivor, doesn't let you melee its back; by cvar it can go after incapacitated or vomited
    survivors (incapacitated ones only on Hard and Expert).
  - Omixsat's **Tactical Tanks** (p=2789848, 2022): the AI tank uses jump attacks, haymakers (the big
    overhead punch) and jumping haymakers, with percentages you set.
  - cravenge's **Vigilant Tank Behavior** (p=2760493, 2021): the AI tank attacks right away instead of
    standing idle until it sees someone (like on finales). TightyWhitey's Tank Auto Chase (2026) does the same.
  - Related: blueblur's **Stucked Tank Teleport** (p=2828726): a stuck AI tank is moved near the survivors
    instead of dying. We already have `smart_ai_rock` (AI tank rock throws).
- [ ] **Game modes** found in the list (each would be its own mode, see "Gameplay ideas"):
  - **Keep Playing** (Zazalng, p=2836097, v0.2): everyone starts as a survivor; whoever dies joins the
    infected and hunts the rest. A party mode for friends; early version.
  - **Murder** (p=2844335) and **Trouble in Terrorist Town** (p=2844983) (HaTs41, 2026-06): hidden-killer
    and hidden-traitor games, like Garry's Mod. Far from L4D, just for a laugh.
  - **PvP Modes** (Mezo123451A, p=2830005, 2026-08): team deathmatch and free-for-all between survivors.
    The owner finds it interesting (2026-12-14).
  - **Zombie Master** (gvazdas, p=2841702, preview): a player replaces the AI Director (coop and survival).
  - **Survival Tank** (marcel1231, p=2812333): survival with tanks only.
  - Scavenge: ScavengeRemixDS (scavenge on coop/versus maps), Scavenge Hardcore (alpha), Earendil's
    Saferoom Lock: Scavenge (fill cans to open the saferoom).
  - Helpers for "Big coop" / "Bigger versus": Lux's AutoTakeOver 5+ and Character_manager, gabuch2's HUD
    Display Manager (5+ survivors), bullet28's Wrong Voice Owner Fix (repeated characters), lippnc's Extra
    First Aid Kits 5+.
  - **Plugins that change versus itself** (balance changes; the owner wants them as ideas, 2026-12-14), each
    best as its own mode or a switch:
    - PatPeter's **Finale Escape Bonus** (p=2847152, 2026-11): extra points for survivors who escape on a
      versus finale, and it says whether the trailing team can still catch up.
    - TightyWhitey's **"new director" set** (2026-06): the game's AI Director decides when hordes come, when
      the tank and witch appear, which items spawn and how intense it gets. These plugins replace those
      decisions with their own: **Horde Director** (hordes on timers and by progress, p=2841440), **Boss
      Director** (p=2841442), **Item Director** (p=2844183), **Director Intensity 2.0** (p=2844182),
      **Zero Interval** (no hordes or specials while survivors stand still, p=2841443). A different pace
      from vanilla; made for coop first.
    - **Zombie Character Select** (p=1118704): infected pick their class while a ghost (also in the Practice idea).
    - eyal282's **Only Finale Frustration** (p=2777233): the tank only loses control from frustration on finales.
  - Not usable: Versus Tank Rush and Mass Zombie are L4D1 only; Chaos Mod (2020) and Evil Random Events
    (discontinued) are abandoned; RPG, shops and perks aren't vanilla.
- [ ] **Mutant specials and tanks, for a crazy night** (a party mode, each its own mode; nothing chosen yet):
  - Psyk0tik's **Mutant Tanks** (p=2555153, GitHub `Psykotikism/Mutant_Tanks`, updated 2026-12): every tank
    gets a type with powers from a list of 30+ (fire, ice, teleport, clones, throwing commons...), picked by
    config. Works in every game mode and can be limited to versus (`mt_gamemodetypes 2`), so a "mutant
    tanks" mode is mostly config. The most complete and maintained of all.
  - Silvers' **Mutant Zombies** (p=1623308, 2026-09): new uncommon commons (bomb, fire, ghost, mind, smoke,
    spit, tesla).
  - little_froy's **special infected enhances** (p=2837919, 2025): 7 small changes, one per special; e.g.
    the boomer's explosion flings people, the charger explodes when it starts pounding, the hunter's attack
    makes you bleed.
  - Silvers' **Charger Actions** (p=2605254: jump while charging, throw survivors aside instead of
    grabbing, ...) and **Charger Steering** (p=1656847: turn while charging); King_OXO's **Hunter Advanced
    Jump** (p=2744447, several jumps); Silvers' **Jockey Auto Jump** (p=2653898); Marttt's **Spitter Extra
    Projectiles** (p=2739386) and **SI Doors Use** (p=2774797, specials open doors); disawar1's **Special
    Infected Slap/Shove** (p=2716362); Zheka1998's **Spitter Mines** (p=2847581, 2026-12: spit becomes mines).
  - Tanks: edshot99's **Tank Splitting** (p=2832336); Silvers' **Tank Rock Bounces** / **Tank Rock Pops
    Explosives** (p=2807009, p=2807008); Moun's **Tank Jump Earthquake** (p=2829549); King_OXO's Random Tank
    Rock With Props (p=2757193); thaivanco123's **Last Boss Reworked** (p=2837644, special tank types, 2026).
  - Witches: Lux's **Hellwitch** (p=2844826, 2026); Dragokas' DragoWitches (Witch Duplicator: kill one, get
    two; Ghost witch; Walking witch).
- **Also proposed the same day, waiting for the owner to pick** (fixes and notices): Jockey Ride Stuck Fix
  (p=2756577), Heal Revive Exploit Fix (p=2521272), Marttt's Healing / Timed Button Distance Exploit Fix
  (p=2796406, p=2796348), Choose Door Fix (p=2777016), Block bugpause (p=2846965), Car Alarm Announcer
  (p=2847155), Who Left The Safe Area Announcer (p=2846950), Dragokas' chat Christmas tree on a finale win
  (p=2744906). Ladder Server Crash Fix (p=2771026) only if that crash shows up. Common Infected Lagfix is
  Linux only.

## Later

- **Friendlier kicks for performance configs** (idea, 2026-11-08): `cl_survivor_light_enable 0`,
  `r_flashlightmuzzleflash 0` and `cl_max_shadow_renderable_dist 0` (9 of our 20 client-cvar kicks so far)
  usually come from FPS configs for slow PCs, not cheats. Give them their own `lef_client_cvars` phrases
  ("Kicked Value <cvar>" / "Kick Reason Value <cvar>"): "your performance config changes X; set it to Y to
  play here", without the cheating tone `mat_fullbright` gets.
- **Ready-Up only when we want it** (idea, 2026-11-08): Ready-Up (everyone types `!ready` before the round
  starts) is good on friends' nights, but randoms get scared or leave. Idea: off by default, switched on
  by a vote or an admin when most players are friends, and off again when the server empties. Possible
  way: load/unload the competitive repo's `readyup.smx` like `lef_mode_plugins` does, then restart the
  round. To check first: which of our plugins change behaviour when Ready-Up is loaded (`pause`,
  `l4d_tank_control_eq`, `lef_round_start`'s `!wait` overlaps with it), and whether loading it mid-map
  works.
- **Demo recording** for both configs (parked 2026-10-01). Found on 2026-12-13: the owner's server
  **already records every map** with the game's own `tv_autorecord 1` (in its `custom.cfg`) and the
  [sourcetvsupport](https://github.com/shqke/sourcetvsupport) extension (in its `addons/`, installed
  2026-09-15; its CI builds are the only binaries), as `auto-<date>-<time>-<map>.dem`, ~10 MB a map
  (151 demos, 1.9 GB so far). So no recorder plugin is needed on that server. Left for later:
  - ship sourcetvsupport (and the `tv_autorecord` line) in the lite package for other servers;
  - shqke's `autorecorder` (sp_public) if we ever want one file per half instead of per map, or no
    recording with only bots (it needs the SourceTV Manager extension too).

## Brainstorm (from the first read-through, 2026-10-01)

1. **Vanilla+ match mode**: see above.
2. **Teams panel rewrite**: done, see `plugins/lef_teams_panel`.
3. **Balanced teams from history**: save each player's stats over time (damage dealt to
   survivors/SI, skeets, deaths, tank damage) in SQLite, and have `!balance` propose fair teams.
   Harry Potter's `l4d_mix` does captain picks; this would be the stats-based version for a group
   that plays together often. Could feed straight into the panel's shuffle (a "balanced shuffle"
   admin menu item).
4. **Match recap**: after each map, post scores, MVPs, tank damage and funny moments ("Ellis
   killed 3 teammates"). Pieces exist already: `l4d2_playstats`, `survivor_mvp`,
   `l4d_tank_damage_announce`, `l4d_pig_infected_notify`, `l4dffannounce`. Posting to Discord
   would need an HTTP extension (SteamWorks or REST in Pawn), which isn't in the reference repos.
5. **A lighter mode system than confogl**: switch config "profiles" (cvars + plugin list)
   without confogl's competitive extras. Only worth building if the confogl-based mode turns
   out to get in the way.

## More ideas

- **Admin menu additions**: the SourceMod `!admin` menu could get more L4D2 categories:
  - map/campaign switching: `l4d2_mm_adminmenu` (mission manager) already does this;
  - respawn a dead survivor at the crosshair: `l4d_sm_respawn` (Harry Potter);
  - spawn items/SI and control the director: `all4dead2` has a menu;
  - restart the round / swap the scores (`l4d2_setscores`) for when something goes wrong.
  A "Lefordianos" admin category could collect the ones we use.
- **Modernise more old-syntax plugins** we find on AlliedModders: the same treatment as the
  teams panel (new syntax, Left4DHooks instead of private gamedata, translations).

## Done

- **Smarter survivor bots** (2026-12-15, owner's picks from the AlliedModders list): `l4d2_bot_no_auto_secondary`,
  `l4d2_bot_melee_fix` (patched: it barely worked as sent), `l4d2_bot_medkit_threat_blocker` (patched: ghosts),
  `l4d_bot_healing`, `l4d2_sb_hazard_avoidance` (instead of Silvers' push away), `l4d2_SI_bot_OnLadderGlitchFix`,
  `bot_takeover` (two steps; balance change on purpose) and our `lef_bot_t3`. Not yet tested in game.
- **Marking, connection warnings, guns** (2026-12-14, from the brainstorm): `!marcar` (`l4d2_item_hint`, no
  marking special infected), `lef_net_warn`, `lef_weapon_spawns` (same guns in both halves, gentler odds:
  a balance change chosen on purpose), `l4d2_pickup` (patched, Spanish), `l4d_versus_waitforfinalefix`.
  Not yet tested with players.
- **Shortcuts, reports, news, revive vote** (2026-12-13, later the same day, owner's picks):
  `lef_aliases` (Spanish/English shortcuts, `!atajos`), `lef_reports` (`!bug` / `!idea` to the Discord
  forum), `lef_news` (update news once in chat, `!novedades`; text from `docs/NEWS.md`), the revive vote
  in `lef_votes` 1.6.0 (survivors only, when no admin is on), repeated "died on their own" warnings in
  `lef_admin_restore` 1.2.0, the next-tank heads-up in `lef_tank_help` 1.1.0, the top 10 page in
  `lef_ranks` 1.1.0, DuckDNS updater in l4d2-server, official map names (`plugins/include/lef_mapnames.inc`).
  Not yet tested with players. Then the **demos page**: `web/serve.ps1` (l4d2-server) lists the recorded
  demos by night at `/demos` with official map names (`build_lite.py` writes `configs/lef_mapnames.txt`),
  downloads in the background, optional cleanup (`DEMODAYS`); the MOTD shows the address. Discord news
  carry the time they were posted. The map analysis moved to [docs/MAPS.md](docs/MAPS.md).
- **Discord news and reports** (2026-12-13, owner's choices): after an update that passes the smoke test,
  `update_server.py` posts the new sections of `docs/NEWS.es.md` (a short text for players, written by
  hand, not the changelog) to a Discord webhook, pinging `@everyone`; the webhook lives in the server
  clone's ignored `secrets_discord.cfg`. Bug reports and ideas: a Discord forum channel with tags, no
  bot to host. Setup in [docs/DISCORD.md](docs/DISCORD.md). Not yet set up in Discord.
- **Tank, revive and maps** (2026-12-13, from the owner's night with friends):
  - **Tank passing.** The "choose the tank" vote never passed a tank already in play (Harry's
    `sm_forcepass` ignored the server console; logs show four tries in one night). `!pass` during a finale
    event only refilled the control bar (`l4d_tank_control_eq` took it for an empty meter). A pass gave the
    receiver one control bar. All three fixed in our patched copies. The receiver no longer has to accept
    in a small menu (`l4d_tank_pass_confirm 0`). New `lef_tank_help`: `!pedirtank`, big notices for the new
    tank, warnings when the control bar runs out and when it's the last one.
  - **No sure tank before every finale**: `lef_boss_spawns` skipped finales, and `witch_and_tankifier`
    puts a flow tank on every map it isn't told to skip, so finales always had one. Finales now roll the
    same 60% / 50% (`lef_boss_skip_finales 0`).
  - **`!revivir`** in `lef_admin_restore` 1.1.0: a survivor who killed themselves comes back with what they
    had; admins are told when someone dies on their own.
  - **ZoneMod map reworks back** on The Fairground, Coaster, Barns, Plank Country, Return to Town, Riverbank,
    The Barge, The Apartments, The Turnpike and The Train Station. Still out: Hotel's elevator holdout, the Mall's
    fixed route (vanilla picks upper or lower at random), The Bridge's railings.
  - **The Park (c5m2) isn't the medkit map any more**: `lef_map_cvars` keeps pills as pills there
    (`director_vs_convert_pills 0`; vanilla turns half of them into kits in versus).
  Not yet tested with players.
- **Server care tools** (2026-12-05): `tools/smoke_test.py` (does everything load? run before a night), `tools/log_report.py` (the error log in a few lines, run after a night), crash restart and `console.log` rotation in the server repo, a ready-made zip of the package on GitHub Releases, and a build check on every push.
- **Taaannnk!!** (mutation19) played with friends, works, no issues (2026-12-05).
- **Crash recovery** in `lef_match` 1.1.0 (map, mode, scores and teams come back after a crash or restart) and **safe update** (`tools/update_server.py`: pull, smoke test, roll back) (2026-12-05). The recovery is not yet tested with players.
- **Reference repos updated again** (2026-11-11): ZoneMod's charger fix 1.11 (a survivor slammed by a charger can't shoot or shove in the instant before the pummel), Ellis/hunter fix covers bot takeovers, c10m2 item blocker, fewer console-command errors (`pause` 6.9.2 and `l4d_tank_control_eq` 0.0.30 ported to our copies, `bequiet`, `l4d2lib`, `ratemonitor` lets spectators check rates). Not yet tested with players.
- **Reference repos updated** (2026-11-08): all pins moved to their latest commits. Harry Potter's 21 plugins now compile from source (he deleted his compiled files; `build_lite.py` uses his shared `scripting_1.12/include/`). ZoneMod 2.9.2: `l4d2_vomit_collision_fix` replaces `l4d_vomit_trace_patch`, `fix_pill_pass` replaces `pill_passer`, new `l4d2_fix_ladder_collision`, `l4d2_fullupdate_fix`, `l4d2_voice_mechanics_fix`, new Stripper map fixes; `pause` 6.9.1 ported to our copy. No cvar we set was renamed. Not yet tested with players.
- **lef_tanktime** + **lef_mode_plugins** (2026-11-08): Tank!Time! for mutation19, ported with Left4DHooks; its Stripper changes merged by `make_stripper.py`, its VScripts rebuilt on today's Valve scripts; versus tank/boss plugins off in that mode. Not yet tested with players.
- **lef_match** (2026-10-08): scores kept when an admin changes the map inside the campaign, restart chapter and return to lobby in `!admin`; `!admin` sorted with the useful items first; SI break doors in one hit (`z_door_pound_damage 160`). Not yet tested in game.
- **l4dtoolz (lakwsh) for `sv_steam_bypass`** (2026-10-04): in the lite package, bypass always on.
- **lef_round_start**, **lef_game_hints**, **lef_bot_protect**, **lef_steam_bans** (2026-10-02), plus voter list and ACS finale vote in `lef_votes` and balance hints in `lef_teams_panel`. REST in Pawn comes from `tools/get_extensions.py`. Not yet tested in game.
- **Balanced shuffle** (2026-10-02): `sm_balanceteams`, roster in `configs/lef_roster.cfg`. Waiting for the SteamIDs.
- **lef_votes** and **lef_menu**: `!votes` from a config file (the list above, kick with a 5-minute ban, pause only by vote, admin *Lefordianos* category with force pause/unpause and pass/cancel) and `!menu` for players. Not yet tested in game. Still to do: the ACS-style finale vote, the balanced shuffle (waits for the roster) and showing who voted.
- **lef_client_cvars**: client cvar checks (fullbright, fog, flashlight...) without confogl, ZoneMod's list. Not yet tested in game.

- **Lite config package**: `configs/lite/manifest.txt` + `tools/build_lite.py` (170 plugins, Windows and Linux), our configs in `configs/lite/left4dead2/` (ZoneMod values, per-mode files, server messages). All tools moved to Python so they also run on Windows.

- **lef_karma_sounds**: our own random sound on karma kills, waiting for the sound files.
- **l4d2_tank_horde_monitor (patched)**: on/off switch and rule reminder.
- **Lite stripper**: generated from ZoneMod's with `tools/make_stripper.py`.

- **lef_saferoom_doors**: who opened the start saferoom door, who closed the end one with teammates outside. Not yet tested in game.
- **lef_t1_mode**: switchable T1-only weapons mode (cvar, admin, `!t1` vote), configurable list. Not yet tested in game.

- **lef_admin_restore**: `!heal`, `!restore`, `!teamdamage`, admin heads-ups. Not yet tested in game.
- **lef_score_info** (option A) and **lef_comeback_bonus** (option C): built, not yet tested in game.
- **lef_boss_spawns**: per-map tank/witch chance (same for both teams), second-half bosses spawn on
  the first half's spot (port of confogl's BossSpawning), flows announced. Works with
  `witch_and_tankifier` / `l4d_boss_percent`, without Ready-Up or confogl.
- **l4d_tank_control_eq (patched)**: tank rotation without the Ready-Up requirement.
- **lef_teams_panel**: rewrite of BwA Jester's players panel. `!teams`, `!lastteams`,
  `!swapwith`, and a Team Management admin menu (move, swap, flip, shuffle, restore).
