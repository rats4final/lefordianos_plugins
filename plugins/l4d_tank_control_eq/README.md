[Español](README.es.md)

# l4d_tank_control_eq (patched: no Ready-Up, !pass in finales)

**L4D2 Tank Control** by arti, with contributions by Sheo, Sir and Altair-Sossai, from
L4D2-Competitive-Rework (`addons/sourcemod/scripting/l4d_tank_control_eq.sp`, version 0.0.30,
upstream commit `a3f246ae`).

## What it does

Gives the tank to every infected player in turn, so nobody gets it twice before everyone has had
it once. When a tank is passed to the AI, it goes back to the next player in line instead.

- `!tank` / `!boss` / `!witch`: who's getting the next tank (infected only by default).
- Admins: `sm_givetank <player>`, `sm_tankshuffle` (re-pick at random).
- `tankcontrol_print_all 1` lets everyone see who's next.

## Our changes

1. **No Ready-Up needed.** The original includes `readyup.inc`, which makes the Ready-Up plugin a
   **hard requirement**: it won't load without it. But the plugin never calls a single Ready-Up
   function. We removed that one `#include`, so it runs on a server without Ready-Up.
2. **`!pass` works during a finale event** (2026-12-13). This plugin refills a human tank's control
   meter once instead of giving the tank to someone else (that's the "second bar"). During a finale
   event, Harry Potter's `l4d_tank_pass` hands the tank over through the same game function, so the
   pass was taken for an empty meter: the meter was refilled and the tank stayed. Now, when the tank's
   meter isn't empty, the hand-over goes ahead as asked.

The version is marked `0.0.30-lef2`.

The file name is unchanged on purpose: it's a drop-in replacement, and other plugins that look
for it by name still find it.

When upstream updates, re-copy their file, remove the `#include <readyup>` line again and put back the
`lef:` block at the top of `L4D_OnTryOfferingTankBot`.
