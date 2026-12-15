[English](README.md)

# l4d2_bot_melee_fix (parchado)

**Survivor Bot Melee Fix** 1.0 de MoRanYue ([AlliedModders p=2845505](https://forums.alliedmods.net/showthread.php?p=2845505)),
la parte cuerpo a cuerpo del `l4d2_sb_ai_improver` de Emana202. Un bot que lleva un arma cuerpo a cuerpo
la saca cuando se acerca una horda (3 o más comunes) o un infectado especial, va hacia él, apunta y
golpea, y a veces empuja. El original está sin cambios en [`alliedmodders/MoRanYue/`](../../alliedmodders/MoRanYue/).

También pone el `sb_max_team_melee_weapons` del juego en 1 (`l4d2_bot_melee_fix_max_team`), así un bot
del equipo puede recoger un arma cuerpo a cuerpo (en vanilla ninguno lo hace).

## Nuestros cambios (1.0-lef1)

- **Las distancias estaban mal.** Comparaba distancias al cuadrado con números normales, así que un bot
  solo "veía" infectados a unas 63 unidades y el conteo de la horda (500 unidades) casi siempre daba 0:
  casi no hacía nada. Arreglado.
- Solo cuentan los comunes vivos, y el objetivo tiene que estar a la vista del bot (antes apuntaba y
  caminaba hacia infectados detrás de paredes).
- Nunca saca el arma cuerpo a cuerpo contra un **Tank** o un **Boomer** (acercarse es morir o quedar vomitado).
- La orden de "caminar hacia el objetivo" (un `CommandABot` de VScript) salía en cada tick por cada bot;
  ahora como mucho cada 0,3 s, y se cancela cuando el bot deja de acercarse (antes seguía caminando a un
  lugar viejo).

## Ajustes (valores del plugin, `cfg/sourcemod/l4d2_bot_melee_fix.cfg`)

| Cvar | Por defecto | Qué |
|---|---|---|
| `l4d2_bot_melee_fix_enabled` | `1` | Prendido/apagado |
| `l4d2_bot_melee_fix_max_team` | `1` | Armas cuerpo a cuerpo permitidas en el equipo (pone `sb_max_team_melee_weapons`) |
| `l4d2_bot_melee_fix_switch_count` | `3` | Comunes a menos de 500 unidades para sacar el arma cuerpo a cuerpo |
| `l4d2_bot_melee_fix_switch_range` | `250` | El objetivo tiene que estar así de cerca para cambiar |
| `l4d2_bot_melee_fix_approach_range` | `400` | Camina hacia objetivos así de cerca |

## Todavía sin probar en partida

Compila. Funciona junto a `l4d2_bot_no_auto_secondary`: ese bloquea el cambio del propio juego al arma
secundaria, y este equipa el arma cuerpo a cuerpo directamente. Para probar con `test_bots.cfg`: dale un
arma cuerpo a cuerpo a un bot; cerca de una horda debería golpear, y nunca debería correr hacia un tank con ella.
