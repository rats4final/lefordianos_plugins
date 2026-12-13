[Español](README.es.md)

# lef_tank_help — Lefordianos Tank Help

Makes passing the tank something every player notices, randoms included. Left 4 Dead 2, versus.

## The problems it fixes

- **Nobody notices tank offers.** Players asked "pass me the tank" in chat, and the tank player never saw it.
- **Randoms don't know the control bars.** A human tank has two control bars: they drain while the tank
  doesn't hit survivors; `l4d_tank_control_eq` refills the first one once, and when the second runs out
  the tank goes to the AI. Many lost the tank without knowing why.
- **A passed tank had no warning.** Who got the tank only saw a chat line.

## What it does

| | |
|---|---|
| `!pedirtank` (also `!quierotank`, `!wanttank`) | An infected player asks for the tank. The infected team sees who asked. The tank player gets a menu "who gets it?" (the players who asked, plus "I keep it"), a big message in the middle of the screen and a sound. If nobody has the tank yet, they're asked as soon as they get it. |
| When the tank is passed | The new tank gets "YOU ARE THE TANK NOW!" in big letters, a sound, and how many control bars they have. |
| Control bar low | The tank gets a big warning and a beep when the bar drops to 25%: "hit a survivor". On the last bar: "or the tank goes to the AI". |
| Bar refilled | "It's your LAST one!" in big letters and in chat. |
| Tank coming (1.1.0) | When the survivors are 5% from the tank's spot, the infected player who gets it reads "GET READY: YOU'LL BE THE TANK SOON!", with a sound (asks `l4d_tank_control_eq` who's next). Everyone's "tank close" warning comes from `lef_boss_spawns`. |

The fair order in which `l4d_tank_control_eq` hands out tanks doesn't change: the tank player decides
whether to give it away. Requests end when the tank dies, is passed, or the round ends.

The pass itself is done by Harry Potter's `l4d_tank_pass` (our patched copy, `sm_forcepass`): one pass
per tank, not while burning. Entries "Ask for the tank" and "Give my tank to a teammate" are in `!menu`.
Turned off in Taaannnk!! (mutation19), where everyone is a tank.

## Settings (`cfg/sourcemod/lef_tank_help.cfg`)

| Cvar | Default | Meaning |
|---|---|---|
| `lef_tankhelp_request` | `1` | Allow `!pedirtank`. |
| `lef_tankhelp_ask_time` | `20` | Seconds the tank player has to answer. |
| `lef_tankhelp_warn` | `25` | Big warning when the control bar drops to this percent. `0` = off. |
| `lef_tankhelp_next_warn` | `5` | Percent from the tank's spot at which the next tank player is told. `0` = off. |
| `lef_tankhelp_notify` | `1` | Big notice for the new tank, and when the bar is refilled. |

## Not tested in-game yet

Compiles. To check with players: `!pedirtank` before and during a tank; the menu stays on screen over
`l4d_tank_pass`'s own menu; the low-bar warning and "last bar" after the refill; a pass during a finale event.
