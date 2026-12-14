[Español](README.es.md)

# l4d2_pickup (patched)

**L4D2 Pick-up Changes** 1.2.3 by Sir and A1m` (competitive repo, used by ZoneMod). When a teammate passes
you pills or adrenaline, or you pick up a melee weapon, the game puts it in your hands, even in the middle
of a fight. With this you keep the gun you were holding.

- `!melee` (`sm_secondary`): each player can turn melee switching back on for themselves.
- Its other part (picking up a teammate is cut by spit, a tank punch or a rock) is **off** on our server
  (`pickup_incap_flags 0`), so helping someone up works as in vanilla.

## Our changes (1.2.3-lef1)

- The `!melee` message was English only: it now comes from `l4d2_pickup.phrases.txt`, English and Spanish.

## Settings (in `cfg/lefordianos/common.cfg`)

| Cvar | Ours | What |
|---|---|---|
| `pickup_switch_flags` | `3` | Don't switch on: 1 = picked-up melee, 2 = passed pills/adrenaline (3 = both). |
| `pickup_incap_flags` | `0` | Cut picking up a teammate on: 1 = spit, 2 = tank punch, 4 = rock. `0` = vanilla. |
