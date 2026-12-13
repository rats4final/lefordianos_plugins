[Español](README.es.md)

# lef_map_cvars — Lefordianos Map Cvars

Game settings (cvars) for single maps, from `addons/sourcemod/configs/lef_map_cvars.cfg`. On every other
map they go back to the value they had before. Left 4 Dead 2.

## Why

Some problems belong to one map. **The Parish 2 (The Park, `c5m2_park`)** was "the medkit map": in versus
the game turns half of the pills it places into first aid kits (`director_vs_convert_pills 0.5`, vanilla),
and that park has about 45 pill spots, more than any other map. There the conversion is now 0: pills stay
pills; the saferoom kits are untouched. Other maps keep the vanilla rule.

## How it works

The values are set as soon as the map starts loading (before items are placed) and again after the
server's configs run, so a cfg can't undo them. Hidden cvars that cfg files can't set (like
`director_vs_convert_pills`) work too.

```
"MapCvars"
{
	"c5m2_park"
	{
		"director_vs_convert_pills"	"0"
	}
}
```

Admin (root): `sm_mapcvars` lists what's set and the current values; `sm_mapcvars_reload` reloads the file.

## Not tested in-game yet

Compiles. To check: on The Park, `sm_mapcvars` shows the 0 and the park has pills instead of kits; on the
next map the value is back to 0.5.
