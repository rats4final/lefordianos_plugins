[English](README.md)

# lef_net_warn — Lefordianos Net Warn

Le avisa a un jugador, en privado, cuando su conexión sigue andando mal, en palabras simples y con un link a
la guía del servidor. Left 4 Dead 2, cualquier modo.

## El problema que arregla

Casi nadie abre `net_graph`. Cuando su Wi-Fi pierde datos, le echan la culpa al juego ("¡le disparé!"), y el
admin tiene que pedirles capturas para averiguarlo.

## Qué hace

- Cada 10 segundos el servidor mira la conexión de cada jugador, los mismos números que muestra `net_graph`:
  **datos perdidos** (loss), **choke** (el servidor no alcanza a mandarle todo) y **ping**.
- Si uno de ellos anda mal casi todo un minuto (4 de los últimos 6 chequeos), solo ese jugador lee qué pasa y
  qué suele arreglarlo: los datos perdidos casi siempre son el Wi-Fi (un cable o acercarse al router); el
  choke se arregla con `rate 30000` o el archivo de ajustes de la guía; el ping alto, cerrando descargas y
  streams. Como mucho una vez cada 10 minutos, y nunca en el primer minuto y medio después de entrar o de un
  cambio de mapa, cuando los números siempre saltan.
- El link a la guía lo encuentra solo: el archivo del banner del MOTD (`hostfile`, `myhost.txt`) tiene la
  dirección del servidor web, y la guía es `/rendimiento` ahí.
- **`!conexion`** (`!red`, `sm_net`): cualquiera puede ver su ping, datos perdidos y choke cuando quiera.
- **`sm_net_all`** (admins): los números de todos en la consola, para revisar a un amigo sin pedirle capturas
  de `net_graph`.
- Cada aviso queda en el log de SourceMod con los números.

## Ajustes (`cfg/sourcemod/lef_net_warn.cfg`)

| Cvar | Por defecto | Qué |
|---|---|---|
| `lef_netwarn_enable` | `1` | Avisar a los jugadores. `0` = apagado (`!conexion` sigue andando). |
| `lef_netwarn_loss` | `3` | Datos perdidos, en porcentaje, que cuentan como malos. |
| `lef_netwarn_choke` | `10` | Choke, en porcentaje, que cuenta como malo. |
| `lef_netwarn_ping` | `180` | Ping, en milisegundos, que cuenta como malo. |
| `lef_netwarn_cooldown` | `600` | Segundos antes de volver a avisarle al mismo jugador. |
| `lef_netwarn_url` | `auto` | Link a la guía. `auto` = `/rendimiento` en el servidor web del MOTD; vacío = sin link. |
