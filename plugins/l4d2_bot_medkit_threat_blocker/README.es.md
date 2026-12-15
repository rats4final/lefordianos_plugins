[English](README.md)

# l4d2_bot_medkit_threat_blocker (parchado)

**Prevent Survivor Bots from switching to their Medkits** 1.4.0 de BatoSaiX
([AlliedModders p=2846697](https://forums.alliedmods.net/showthread.php?p=2846697)). Un bot no saca el
botiquín mientras haya infectados a la vista cerca (comunes a 500 unidades, especiales a 900, tank a
1500), y corta una curación que ya empezó (a sí mismo o a un compañero) si aparece uno. El botiquín no se
gasta cuando se corta. El original está sin cambios en [`alliedmodders/BatoSaiX/`](../../alliedmodders/BatoSaiX/).

## Nuestros cambios (1.4.0-lef1)

- Los infectados que siguen en **modo fantasma** (todavía no aparecieron) no cuentan. En versus andan
  flotando alrededor de los supervivientes todo el tiempo, así que con el original los bots casi nunca
  se curarían.

## Ajustes (valores del plugin, `cfg/sourcemod/l4d2_bot_medkit_threat_blocker.cfg`)

| Cvar | Por defecto | Qué |
|---|---|---|
| `l4d2_bot_medkit_block_common_radius` | `500` | Un común visible así de cerca bloquea el botiquín (0 = se ignoran los comunes) |
| `l4d2_bot_medkit_block_special_radius` | `900` | Lo mismo con un infectado especial |
| `l4d2_bot_medkit_block_tank_radius` | `1500` | Lo mismo con un tank |
| `l4d2_bot_medkit_cancel_teammate_heal` | `1` | También corta a un bot que cura a un compañero (también a un humano) |

## Todavía sin probar en partida

Compila. Para probar con `test_bots.cfg`: baja a un bot a menos de 30 de vida (`l4d_bot_healing_first`)
con comunes alrededor: espera; cuando se van, se cura.
