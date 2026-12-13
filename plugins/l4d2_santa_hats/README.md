[Español](README.es.md)

# l4d2_santa_hats (patched)

**L4D2 Santa Hats** 1.5.3 by CyberZoio (upstream in the reference repo `cyberzoio-l4d2-plugins-public`,
`l4d2_santa_hats/`). It puts a red Santa hat on survivors and special infected for the holidays. The hat
model is B.M.O.C. (Valve, Team Fortress 2), prepared by Noel TF2.

- Each player can take theirs off or put it back with `!gorro`, and adjust it with `!gorromenu` (color red or
  blue, position, rotation, size). Their choice is saved.
- You don't see your own hat in first person; ghost infected don't show theirs. Tank and witch have none
  (their hats aren't calibrated yet upstream).
- The hat is a new model, so each player downloads it when they join (about 250 KB). The server sends it
  itself (`sv_allowdownload 1`), no FastDL needed. Players with custom server content turned off simply don't
  see any hat, and `!gorro` tells them where to turn it on.

## Our changes (1.5.3-lef1)

- Every chat message and menu was in Portuguese, written in the code. They now come from
  `l4d2_santa_hats.phrases.txt` in English and Spanish (colors.inc `CPrintToChat`).

## After the holidays

Set `sm_cvar l4d2_santahat_enable 0` in the server's `cfg/lefordianos/custom.cfg`, or take the plugin out of
the package. Other settings are in `cfg/sourcemod/l4d2_santa_hats.cfg` (survivors, specials, tank, witch,
team colors).
