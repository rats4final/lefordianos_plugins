[Español](README.es.md)

# lef_aliases — Lefordianos Aliases

Easy names for the commands people use most, in Spanish and English: `!equipos` runs `!teams`,
`!pasar` runs `!pass`, `!votar` runs `!votes`... `!atajos` (`!shortcuts`) lists them. Left 4 Dead 2.

## Why

Most commands come from different plugins, each with its own English name, and friends who play in
Spanish don't remember them. One list of short, guessable names fixes that without touching those
plugins.

## How it works

The list is `addons/sourcemod/configs/lef_aliases.cfg`, in groups:

```
"teams"
{
	"title" { "en" "Teams" "es" "Equipos" }
	"sm_teams"     "equipos"
	"sm_swapwith"  "cambiar swap"
}
```

- An alias runs the real command as if the player typed it: same arguments, the same admin rights
  (an alias to an admin command only works for admins), the answer in chat.
- An alias another plugin already has is skipped (logged once), so nothing is taken away.
- `!atajos` shows each player only the commands that exist and that they can use, in their language.

Commands: `!atajos` / `!shortcuts`; admin (root) `sm_aliases_reload` after editing the file. Also in
`!menu`. Many shortcuts already came from other plugins (`!sur`, `!inf`, `!s`, `!afk` from
`l4d_afk_commands`): this one only adds the missing ones.

## Not yet tested in game

Compiles. To check: `!equipos`, `!pasar`, `!votar`, `!rev` (as admin and as a player), `!atajos` in
Spanish and English.
