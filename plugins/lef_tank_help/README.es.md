[English](README.md)

# lef_tank_help — Lefordianos Tank Help

Hace que pasar el tank sea algo que todos notan, randoms incluidos. Left 4 Dead 2, versus.

## Los problemas que arregla

- **Nadie ve cuando le ofrecen el tank.** Los jugadores pedían "pásame el tank" en el chat, y el que tenía el tank nunca lo veía.
- **Los randoms no conocen las barras de control.** Un tank humano tiene dos barras: bajan mientras el tank
  no golpea a los sobrevivientes; `l4d_tank_control_eq` rellena la primera una vez, y cuando se acaba la
  segunda el tank pasa a la IA. Muchos perdían el tank sin saber por qué.
- **El tank pasado llegaba sin aviso.** El que recibía el tank solo veía una línea en el chat.

## Qué hace

| | |
|---|---|
| `!pedirtank` (también `!quierotank`, `!wanttank`) | Un infectado pide el tank. El equipo infectado ve quién lo pidió. Al que tiene el tank le sale un menú "¿a quién se lo das?" (los que lo pidieron, y "Me lo quedo"), un mensaje grande en el centro de la pantalla y un sonido. Si nadie tiene el tank todavía, se le pregunta apenas lo tenga. |
| Cuando se pasa el tank | El nuevo tank ve "¡AHORA ERES EL TANK!" en grande, con sonido, y cuántas barras de control tiene. |
| Barra de control baja | Al tank le sale un aviso grande y un pitido cuando la barra baja al 25%: "golpea a un sobreviviente". En la última barra: "o el tank pasa a la IA". |
| Barra rellenada | "¡Es la ÚLTIMA!" en grande y en el chat. |
| Viene el tank (1.1.0) | Cuando los supervivientes están al 5% del lugar del tank, el infectado que lo va a recibir ve "¡PREPÁRATE: VAS A SER EL TANK!", con sonido (le pregunta a `l4d_tank_control_eq` quién sigue). El aviso "tank cerca" para todos viene de `lef_boss_spawns`. |

El orden justo en que `l4d_tank_control_eq` reparte los tanks no cambia: el que tiene el tank decide si lo
da. Los pedidos terminan cuando el tank muere, se pasa, o termina la ronda.

El pase en sí lo hace `l4d_tank_pass` de Harry Potter (nuestra copia parchada, `sm_forcepass`): un pase por
tank, no mientras se quema. En `!menu` están "Pedir el tank" y "Pasar mi tank a un compañero". Se apaga en
Taaannnk!! (mutation19), donde todos son tanks.

## Ajustes (`cfg/sourcemod/lef_tank_help.cfg`)

| Cvar | Por defecto | Qué hace |
|---|---|---|
| `lef_tankhelp_request` | `1` | Permite `!pedirtank`. |
| `lef_tankhelp_ask_time` | `20` | Segundos que tiene el del tank para responder. |
| `lef_tankhelp_warn` | `25` | Aviso grande cuando la barra de control baja a este porcentaje. `0` = apagado. |
| `lef_tankhelp_next_warn` | `5` | A qué porcentaje del lugar del tank se le avisa al próximo tank. `0` = apagado. |
| `lef_tankhelp_notify` | `1` | Aviso grande al nuevo tank, y cuando se rellena la barra. |

## Todavía no probado en el juego

Compila. Para revisar con jugadores: `!pedirtank` antes y durante un tank; que el menú quede en pantalla
encima del menú de `l4d_tank_pass`; el aviso de barra baja y "última barra" después del relleno; un pase
durante un evento final.
