[English](README.md)

# lef_reports — Lefordianos Reports

Los jugadores reportan un error o proponen una idea sin salir del juego: `!bug <qué pasó>` o
`!idea <qué cambiarías>`. Cada uno se vuelve un hilo en el foro de reportes de Discord. Left 4 Dead 2,
necesita REST in Pawn (viene en el paquete).

## Por qué

Los randoms que encuentran un error se van sin avisar, y los amigos se olvidan para el día siguiente.
Escrito en el momento, el reporte además lleva lo que el admin necesita para encontrarlo, que nadie
se acuerda de poner.

## Qué lleva un reporte

El texto, más: el nombre oficial del mapa y su archivo (`No Mercy 1: Apartments (c8m1_apartment)`), el
modo y la mitad de la ronda, cuánto avanzaron los supervivientes, **la fecha y hora del servidor** (para
encontrarlo en el log de errores con `tools/log_report.py`), y el nombre, equipo y SteamID del jugador.
Las menciones en el texto nunca notifican a nadie.

Cada reporte también se guarda en `addons/sourcemod/logs/lef_reports.log`, así no se pierde nada si
Discord no responde o no hay webhook.

Comandos: `!bug`, `!reporte`, `!reportar` (errores); `!idea`, `!sugerencia` (ideas). Sin texto, explican
cómo usarlos.

## Ajustes

| Cvar | Por defecto | Qué |
|---|---|---|
| `lef_reports_webhook` | vacío | Webhook del canal foro de Discord. **Es una contraseña**: ponlo en `cfg/secrets_server.cfg` del servidor, que git ignora. Vacío = solo el archivo de log |
| `lef_reports_cooldown` | 60 | Segundos entre dos reportes del mismo jugador |
| `lef_reports_min_length` | 8 | Texto más corto que se acepta |
| `lef_reports_tag_bug` / `_idea` | vacío | IDs de etiquetas del foro para los hilos (opcional) |

Si el foro tiene "requerir etiqueta" activado y no hay ID de etiqueta, Discord rechaza el hilo (el log
de errores lo dice): apaga esa regla, o pon los IDs. Cómo armarlo: [docs/DISCORD.es.md](../../docs/DISCORD.es.md).

## Todavía no probado en el juego

Compila. Para revisar: `!bug` con y sin webhook, un texto largo con tildes, la respuesta 400 de un foro
que exige etiquetas.
