[English](README.md)

# lef_news — Lefordianos News

Después de una actualización del servidor, cada jugador ve una vez lo nuevo, en el chat, unos segundos
después de entrar: las mismas novedades que se publican en Discord, para los que no miran Discord.
`!novedades` / `!news` / `!cambios` las muestra otra vez, con el texto completo en la consola. Left 4 Dead 2.

## Cómo funciona

- Las novedades se escriben una sola vez, en [docs/NEWS.es.md](../../docs/NEWS.es.md) y `NEWS.md`.
  `tools/build_lite.py` convierte la sección más nueva en `addons/sourcemod/configs/lef_news.cfg`; Discord
  recibe la misma sección con `tools/discord_news.py`.
- En el chat cada línea sale entera si cabe, o solo su título en negrita si es larga.
- Quién ya vio qué novedades se guarda por jugador (una cookie de clientprefs), así a nadie se le dice
  dos veces, aunque se reconecte. Una sección nueva (otra fecha) vuelve a salirle a todos.
- Los jugadores con Steam en español (España o Latinoamérica) ven el texto en español, los demás en inglés.

## Ajustes

| Cvar | Por defecto | Qué |
|---|---|---|
| `lef_news_enabled` | 1 | Mostrar las novedades una vez al entrar |
| `lef_news_delay` | 20 | Segundos después de entrar |
| `lef_news_max_lines` | 8 | Máximo de líneas en el chat |

Admin (root): `sm_news_reload`.

## Todavía no probado en el juego

Compila. Para revisar: las novedades salen una vez al entrar, no al reconectarse, y otra vez después de
la siguiente actualización; `!novedades` en español e inglés.
