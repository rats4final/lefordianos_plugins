[English](README.md)

# lef_admin_restore — Lefordianos Admin Restore (restaurar por admin)

**Deshacer el griefing.** Cuando alguien le dispara, quema, derriba o mata a un compañero, un admin
puede devolverle a la víctima exactamente lo que le quitaron. Una mejora del `admin_hp` de Harry
Potter, cuyo `!hp` solo cura a todos los supervivientes al máximo. Left 4 Dead 2.

## Comandos (solo admins, ver Acceso abajo)

| Comando | Qué hace |
|---|---|
| `!heal <jugador>` / `!heal @survivors` | Curación completa, como un botiquín: levanta si está caído, vida al máximo, sin blanco y negro. Sin argumento abre un menú. |
| `!restore <jugador>` | Devuelve lo que le quitaron sus *compañeros* (ver abajo). Sin argumento abre un menú con quién tiene algo para deshacer. |
| `!teamdamage` | Lista el daño de equipo que se puede deshacer, por ejemplo `Nick: 45 HP, 1 derribo(s), objetos (Troll)`. |
| `!revivir <jugador>` / `!revive` | Trae de vuelta a un superviviente muerto junto al equipo, con la vida, los derribos y los objetos que tenía en su último segundo con vida. Para quien se mató a propósito, así no hay que reiniciar el capítulo. Sin argumento abre un menú con los muertos. |

Los menús también están en `!admin` → **Player Commands** (Comandos de jugador): "Curar
supervivientes", "Deshacer daño de equipo" y "Revivir a un superviviente muerto".

## Qué devuelve `!revivir` (1.1.0)

Cada segundo el plugin anota la vida, los derribos y los objetos de cada superviviente vivo (y otra vez
justo antes de una caída, una zona del mapa que mata o un `kill` en la consola). `!revivir` lo hace
reaparecer junto a un compañero con eso: misma vida, mismos derribos (blanco y negro incluido), mismas
armas, cuerpo a cuerpo, arrojable, botiquín y pastillas. Si estaba caído cuando murió, vuelve como si un
compañero lo hubiera levantado (30 de vida temporal, un derribo más). La munición no se guarda. Funciona
con cualquier superviviente muerto: el admin decide cuándo es justo.

## Qué devuelve `!restore`

Para cada superviviente el plugin anota en silencio lo que le hicieron sus compañeros (humanos o
bots). Con el **primer** golpe de un compañero toma una foto de su vida, su conteo de derribos y sus
objetos; después va sumando el daño de equipo, los derribos y una posible muerte por un compañero.

`!restore` entonces:

| Qué pasó | Qué recupera |
|---|---|
| Los compañeros le hicieron 45 de daño | +45 de vida (hasta el máximo) |
| Un compañero lo derribó y lo levantaron | Se le descuenta ese derribo, así no queda en blanco y negro por eso |
| Está caído ahora mismo por un compañero | Lo levanta, y vuelve a la vida/derribos que tenía antes |
| Un compañero lo mató | **Lo revive junto a un compañero** (que no sea el atacante, si se puede), con la vida y los derribos que tenía antes |
| Objetos: arma principal, pistola(s)/cuerpo a cuerpo, arrojable, botiquín/desfibrilador/mejora, pastillas/adrenalina | Cada espacio que ahora está **vacío** recupera lo que tenía. Después de revivir, se reemplaza todo. La munición no se guarda. |

El daño de los infectados **no** se deshace. Solo lo que hicieron los compañeros.

El registro se olvida después de **5 minutos** sin daño de equipo, al empezar la ronda, cuando el
jugador cambia de equipo, o después de restaurar.

## Avisos para los admins

Los admins (quien tenga acceso) reciben un mensaje en el chat cuando:

- un jugador le hizo **25+** de daño de equipo a un compañero (`lef_restore_notify_damage`),
- un jugador derriba a un compañero,
- un jugador mata a un compañero.

> [Restaurar] Troll le hizo 60 de daño de equipo a Nick. !restore para deshacer.

Y cuando un superviviente humano **muere solo**: `kill` en la consola, una caída o una zona del mapa que
mata, sin que un infectado lo golpeara en los últimos 5 segundos (un charger o un golpe de tank que lo
tira de un borde no cuenta; desangrarse en el suelo tampoco):

> [Restaurar] Troll murió solo (una caída o 'kill' en la consola). Si fue a propósito: !revivir Troll

**Repetido (1.2.0).** Las muertes solas se cuentan por jugador (SteamID) durante toda la campaña. Desde
la segunda (`lef_restore_alone_warn`), los admins leen "murió solo otra vez (2 veces esta campaña): puede
ser un griefer". **Si no hay ningún admin en el servidor**, se le avisa al equipo superviviente, con la
salida: `!votar` > Revivir (una votación de `lef_votes`), o expulsarlo por voto si se repite
(`lef_restore_alone_team`).

El daño accidental de los bots se registra, así se puede deshacer, pero no genera mensajes.

## Acceso

`lef_restore_access` define los permisos de admin necesarios. Por defecto es `z` (solo root). Con
cualquiera de los permisos listados alcanza, por ejemplo `"cz"` para kick *o* root. El nombre de
override `lef_admin_restore` también funciona en `admin_overrides.cfg`.

## Configuración (`cfg/sourcemod/lef_admin_restore.cfg`)

| Cvar | Por defecto | Significado |
|---|---|---|
| `lef_restore_access` | `z` | Permisos de admin necesarios. |
| `lef_restore_memory` | `300` | Segundos después del último golpe de un compañero en que todavía se puede deshacer. |
| `lef_restore_notify_damage` | `25` | Daño de equipo que dispara un aviso a los admins (0 = solo derribos/muertes). |
| `lef_restore_alone_warn` | `2` | Muertes solas en una campaña que cuentan como "puede ser un griefer". `0` = nunca. |
| `lef_restore_alone_team` | `1` | Sin admins conectados, avisarle al equipo superviviente (y cómo votar revivir). |

## Funciona con

- [Left4DHooks](https://forums.alliedmods.net/showthread.php?t=321696) (necesario): levantar y revivir.
- `l4d_heartbeat` de Silvers/Harry Potter (opcional): si está cargado, los derribos se ajustan a
  través de él para que los dos no se peleen por el estado de blanco y negro.

## Todavía no probado en el juego

Compila. Cosas para revisar: `!revivir` a alguien que se mató con `kill` le devuelve sus objetos y su vida; el aviso "murió solo" no sale cuando lo mata un infectado; muerte por un compañero → `!restore` lo revive junto al equipo con sus
objetos; derribo por un compañero → `!restore` lo levanta con su vida de antes; las armas cuerpo a
cuerpo y las pistolas dobles vuelven bien; el sonido del latido se detiene cuando se deshace el
blanco y negro.
