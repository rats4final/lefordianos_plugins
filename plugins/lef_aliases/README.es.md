[English](README.md)

# lef_aliases — Lefordianos Aliases

Nombres fáciles para los comandos más usados, en español e inglés: `!equipos` hace lo de `!teams`,
`!pasar` lo de `!pass`, `!votar` lo de `!votes`... `!atajos` (`!shortcuts`) los muestra. Left 4 Dead 2.

## Por qué

Los comandos vienen de plugins distintos, cada uno con su nombre en inglés, y los amigos que juegan en
español no se los acuerdan. Una lista de nombres cortos y fáciles de adivinar lo arregla sin tocar
esos plugins.

## Cómo funciona

La lista es `addons/sourcemod/configs/lef_aliases.cfg`, por grupos:

```
"teams"
{
	"title" { "en" "Teams" "es" "Equipos" }
	"sm_teams"     "equipos"
	"sm_swapwith"  "cambiar swap"
}
```

- Un atajo corre el comando real como si el jugador lo escribiera: los mismos argumentos, los mismos
  permisos (un atajo a un comando de admin solo funciona para admins), la respuesta en el chat.
- Un atajo que otro plugin ya tiene se salta (queda en el log una vez), así no se le quita nada a nadie.
- `!atajos` le muestra a cada jugador solo los comandos que existen y que puede usar, en su idioma.

Comandos: `!atajos` / `!shortcuts`; admin (root) `sm_aliases_reload` después de editar el archivo.
También en `!menu`. Muchos atajos ya venían de otros plugins (`!sur`, `!inf`, `!s`, `!afk` de
`l4d_afk_commands`): este solo agrega los que faltaban.

## Todavía no probado en el juego

Compila. Para revisar: `!equipos`, `!pasar`, `!votar`, `!rev` (como admin y como jugador), `!atajos`
en español e inglés.
