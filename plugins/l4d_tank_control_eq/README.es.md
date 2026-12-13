[English](README.md)

# l4d_tank_control_eq (parchado: sin Ready-Up, !pass en finales)

**L4D2 Tank Control** de arti, con aportes de Sheo, Sir y Altair-Sossai, de L4D2-Competitive-Rework
(`addons/sourcemod/scripting/l4d_tank_control_eq.sp`, versión 0.0.30, commit de origen `a3f246ae`).

## Qué hace

Le da el tank a cada jugador infectado por turno, así nadie lo tiene dos veces antes de que todos lo
hayan tenido una. Cuando el tank pasa a la IA, vuelve al siguiente jugador en la fila.

- `!tank` / `!boss` / `!witch`: quién recibe el próximo tank (por defecto solo lo ven los infectados).
- Admins: `sm_givetank <jugador>`, `sm_tankshuffle` (vuelve a elegir al azar).
- `tankcontrol_print_all 1` deja que todos vean quién sigue.

## Nuestros cambios

1. **No necesita Ready-Up.** El original incluye `readyup.inc`, lo que convierte al plugin Ready-Up en
   un **requisito obligatorio**: no carga sin él. Pero el plugin nunca usa ni una sola función de
   Ready-Up. Quitamos ese único `#include`, así funciona en un servidor sin Ready-Up.
2. **`!pass` funciona durante el evento final** (2026-12-13). Este plugin le rellena una vez la barra de
   control al tank humano en vez de darle el tank a otro (esa es la "segunda barra"). Durante el evento
   final, `l4d_tank_pass` de Harry Potter pasa el tank con la misma función del juego, así que el pase se
   tomaba como una barra vacía: se rellenaba la barra y el tank se quedaba. Ahora, si la barra del tank
   no está vacía, el pase sigue como se pidió.

La versión queda marcada como `0.0.30-lef2`.

El nombre del archivo no cambia a propósito: es un reemplazo directo, y los otros plugins que lo
buscan por nombre lo siguen encontrando.

Cuando el original se actualice, vuelvan a copiar su archivo, quiten otra vez la línea `#include <readyup>`
y vuelvan a poner el bloque `lef:` al comienzo de `L4D_OnTryOfferingTankBot`.
