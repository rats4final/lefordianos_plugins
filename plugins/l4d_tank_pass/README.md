[Español](README.es.md)

# l4d_tank_pass (patched)

**Tank Pass** by Harry Potter (fbef0102), from L4D1_2-Plugins (`l4d_tank_pass/scripting/l4d_tank_pass.sp`,
version 2.6.2-2026/1/28, upstream commit `688dcd41`).

When an infected player becomes the tank, a menu lets them give it to a teammate (`!pass`). Admins can
force a pass (`sm_forcepass`) or take an AI tank (`sm_taketank`), also from `!admin`.

## Our changes (2.6.2-2026/1/28-lef1)

1. **`sm_forcepass` works from the server console.** Upstream only runs it when an admin types it; from
   the console it silently printed its usage line. `lef_votes`' "choose the tank" vote runs it from the
   console, so **that vote never passed a tank that was already in play** (seen in the server logs:
   the same player voting four times in one night, nothing happening). Messages now go to the tank player.
2. **A pass doesn't eat a control bar.** A human tank gets two control bars (`l4d_tank_control_eq` refills
   the meter once before the tank goes to the AI). Upstream marked every quick pass as a used bar, so
   whoever got the tank had only one bar. Now the game's pass count stays as it was, and the new tank gets
   a full meter: they have the same number of bars the old tank had left.

Nothing else changed. Our settings (`cfg/lefordianos/common.cfg`): one pass per tank, and no
"do you want the tank?" menu for the receiver (`l4d_tank_pass_confirm 0`); `lef_tank_help` tells the
new tank in big letters instead.

When upstream updates, re-copy their file and translations, and put back the blocks marked `lef:`
(`python3 tools/upstream_diff.py --ours l4d_tank_pass` shows them).
