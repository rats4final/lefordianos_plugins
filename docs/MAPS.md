[Español](MAPS.es.md)

# Maps: what we change and what we could change

To decide together on route, saferoom and path changes on the official maps. Changes are made with
Stripper (the game's files stay untouched): `tools/make_stripper.py` builds our files from ZoneMod's,
minus what `configs/lite/stripper_rules.txt` says, plus what our plugins add (`plugins/*/stripper/maps/`).

How to use this document: put `yes`, `no` or `try` in the **Decision** column; then it's applied, tested
on the map with friends, and the result is written down.

## What we use today

All of ZoneMod's changes on the official maps (bug and skip fixes, infected ladders, cover props),
including its **route reworks**, except three:

| Map | ZoneMod rework | Status |
|---|---|---|
| Dark Carnival 2: Fairground | Starting saferoom, cut scavenge area, carousel room, end saferoom | In use (since 2026-12-13) |
| Dark Carnival 3: Coaster | Starting and end saferooms | In use (since 2026-12-13) |
| Dark Carnival 4: Barns | Saferoom, bumper cars route (5 parts) | In use (since 2026-12-13) |
| Swamp Fever 1: Plank Country | One-way drop into the town | In use (since 2026-12-13) |
| Hard Rain 4: Return to Town | Routes by the playground houses blocked | In use (since 2026-12-13) |
| The Passing 1: Riverbank | Empty apartment rooms | In use (since 2026-12-13) |
| The Sacrifice 2: Barge | One-way drop at the saferoom | In use (since 2026-12-13) |
| No Mercy 1: Apartments | Street blocked, the way goes through the parking lot | In use (since 2026-12-13) |
| Death Toll 1: Turnpike | Solid trees by the saferoom, so the tank can't hide behind them | In use (since 2026-12-13) |
| Blood Harvest 4: Train Station | Warehouse awning | In use (since 2026-12-13) |
| Dead Center 1: Hotel | Elevator mini-holdout | **Out** (vanilla) |
| Dead Center 3: Mall | Always the lower path, saferoom route | **Out**: vanilla picks upper or lower at random |
| The Parish 5: Bridge | Bridge railings | **Out**: no railings, falls stay possible |

## What other configs have and ZoneMod doesn't

Comparing the Stripper files of the other configs in the competitive repo with ZoneMod's (2026-12-13),
these route and saferoom changes exist in **NeoMod** and **AceMod** (the newest, most vanilla-minded).
Using them needs a small change to `make_stripper.py` (it only reads ZoneMod today) and a test on the map.

| # | Map | What changes | From | Recommendation | Decision |
|---|---|---|---|---|---|
| 1 | The Passing 2: Underground | No skipping the Red Flight bar through the alley; a second route opens through the survival tunnel; Jones & Sons makes you go to the top floor. Plus a ladder to the walkway at the first gate | NeoMod, AceMod | Try: makes a short map longer | |
| 2 | Hard Rain 1: Milltown | Hedges and fences so the way to the playground isn't straight; an SUV to jump the fences; infected ladders | NeoMod | Try: completes what Hard Rain 4 already does | |
| 3 | Blood Harvest 4: Train Station | Barriers on the warehouse entrances; a button in the forklift room opens them; the tank can break the office door | NeoMod | Try if the map feels short | |
| 4 | The Parish 2: Park | During the event an AC unit falls and blocks running back through the alley; the entrance door is removed | AceMod | Optional: changes the event | |
| 5 | Dark Carnival 2 and 4 | Fuller versions: more props in front of the Fairground saferoom; the full bumper cars route on Barns (14 parts; ZoneMod has 5) | NeoMod | Optional | |
| 6 | The Parish 3: Cemetery | Always the default versus path, closed with crypt walls | NeoMod, AceMod | No: takes away variety | |
| 7 | Dead Center 3: Mall | The same saferoom rework we already keep out | NeoMod, AceMod | No: already decided | |

NeoMod and AceMod also have many small fixes (infected ladders, stuck spots, cover props) that ZoneMod
doesn't. They aren't listed: they don't change routes, and they can be checked map by map when someone
reports a problem.

## Our own ideas

Improvements we come up with, for any map (custom ones too). One per row; players can suggest them while
playing with `!bug` or in the reports forum.

| Map | Idea | Who | Decision |
|---|---|---|---|
| | | | |

## How a decision is applied

- **Remove a ZoneMod change**: one line in `configs/lite/stripper_rules.txt` and `python3 tools/make_stripper.py`.
- **Add one from NeoMod/AceMod**: first the `make_stripper.py` change (read single sections from another
  config), then one line per section.
- **One of ours**: a file in `plugins/<plugin>/stripper/maps/<map>.cfg` (like `lef_tanktime` does).

Then: `build_lite.py`, update the server, test it on the map, and write it down here.
