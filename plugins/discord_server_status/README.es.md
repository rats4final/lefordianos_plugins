[English](README.md)

# discord_server_status (parchado)

**Discord Server Status** 1.0 de Haze_of_dream (original en
[`alliedmodders/Haze_of_dream/discord_server_status`](../../alliedmodders/Haze_of_dream/discord_server_status/)).
Mantiene al día **un** mensaje en un canal de Discord: el mapa, quién juega en cada equipo y el puntaje de
la campaña. Los amigos pueden mirar Discord para saber si el servidor está prendido y quién está.

Solo funciona mientras el servidor está prendido: con la PC del dueño apagada, el mensaje queda como
estaba, y "Actualizado hace 3 horas" muestra que es viejo.

## Nuestros cambios (1.0-lef1)

- El webhook (una contraseña) y la dirección nunca se escriben en el cfg del plugin: el servidor guarda
  `cfg/sourcemod/` en git. Van en el `cfg/secrets_server.cfg` del servidor, que git ignora. El ID del
  mensaje va en `addons/sourcemod/data/discord_server_status.txt` (también ignorado), no en el cfg.
- Texto en español, nombres oficiales de los mapas, el puntaje de la campaña de versus en vez de frags (en
  L4D2 no significan nada).
- "Actualizado hace X" (la hora relativa de Discord) en vez de la hora del embed, que en Windows salía
  corrida varias horas (`FormatTime("%z")` ahí da el nombre de la zona horaria, no el desfase).
- También se actualiza cuando alguien entra o sale (10 s después, una sola edición para varios), y al
  instante cuando sale el último: un servidor vacío deja de funcionar, así que una edición demorada nunca
  correría. Cada 5 minutos mientras juegan (`sm_discordstatus_interval`).
- Sin línea de dirección salvo que pongas `sm_discordstatus_address` (en casa, la dirección propia del
  servidor es una de la red local).

## Cómo se configura

1. En Discord: un canal (p. ej. `#estado-servidor`), *Editar canal > Integraciones > Webhooks > Nuevo
   webhook*, copia su URL.
2. En el `cfg/secrets_server.cfg` del servidor:
   ```
   sm_cvar sm_discordstatus_webhook "https://discord.com/api/webhooks/..."
   sm_cvar sm_discordstatus_address "tu.ip.publica:27015"
   ```
3. Prende el servidor y entra: 30 s después de cargar el mapa aparece el mensaje. Después se edita, no
   se vuelve a publicar. Si lo borras, la siguiente actualización publica uno nuevo.

| Ajuste | Por defecto | Qué hace |
|---|---|---|
| `sm_discordstatus_interval` | `5` | Minutos entre actualizaciones mientras juegan (0 = solo al empezar el mapa y al entrar/salir) |
| `sm_discordstatus_mapstart` | `1` | Actualiza 30 s después de que empieza cada mapa |
| `sm_discordstatus_bots` | `0` | Muestra también los bots |
| `sm_discordstatus_color` | `12597547` | Color del embed (decimal) |

`sm_discordstatus` (admins) lo actualiza al momento.
