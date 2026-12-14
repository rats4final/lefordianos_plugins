[English](README.md)

# lef_crash_slots — Lefordianos Crash Slots

Cuando a un habitual se le cierra el juego, su lugar en el servidor queda guardado unos minutos, para que
nadie de afuera se lo quite mientras vuelve a abrir el juego. Los habituales son los jugadores de
`configs/lef_roster.cfg` (la misma lista que usa el reparto balanceado de `lef_teams_panel`) y los admins de
`admins.cfg`. Left 4 Dead 2, cualquier modo.

## El problema que arregla

A un amigo se le cierra el juego (un crash, se congela, o Steam lo saca con "No Steam logon"). Su lugar
queda libre, y si en esos minutos entra otra persona y el servidor llega a 8/8, el amigo ya no puede volver.

## Qué hace

- **Solo para habituales.** Alguien que no está en la lista ni en `admins.cfg` no guarda nada al crashear: un
  desconocido no puede apartar un lugar. Un amigo que debería contar va en la lista (su SteamID: `sm_roster`
  mientras está conectado, o `status` en la consola); la lista se vuelve a leer en cada cambio de mapa.
- **Distingue un crash de una salida a propósito.** El juego dice por qué se fue cada jugador. Un crash o
  congelamiento ("timed out"), que Steam lo saque ("No Steam logon", "auth ticket has been canceled") o que
  un script del mapa lo saque por error (`InputKill`) guardan el lugar `lef_crashslots_minutes` (5) minutos.
  Salir a propósito ("Disconnect by user.") o ser expulsado no guarda nada.
- Todos leen en el chat: "A Juan se le cerró el juego: su lugar queda guardado 5 minutos." Los jugadores
  solo ven nombres, nunca un SteamID.
- **Entra otra persona** mientras hay un lugar guardado: entra si queda un lugar libre después de los
  guardados. Si iba a ocupar el último, se le rechaza con "Servidor lleno: hay 1 lugar guardado para
  jugadores a los que se les cerró el juego. Prueba de nuevo en unos minutos." Queda anotado en el log del servidor.
- **Vuelve el amigo**: entra, el lugar guardado se usa, y el chat avisa que volvió. El juego lo pone solo en
  su equipo, porque solo su equipo tiene un bot en su lugar. Su daño del resumen de la ronda también vuelve
  (`l4d_survivordamagerestore`).
- Si el servidor no está casi lleno, no cambia nada para nadie: solo el aviso en el chat.

## Ajustes (`cfg/sourcemod/lef_crash_slots.cfg`)

| Cvar | Por defecto | Qué |
|---|---|---|
| `lef_crashslots_minutes` | `5` | Minutos que se guarda el lugar de quien crasheó. `0` = apagado. |
| `lef_crashslots_regulars_only` | `1` | `1` = solo los habituales (lista y admins) guardan lugar. `0` = todos. |
| `lef_crashslots_slots` | `0` | Lugares del servidor. `0` = preguntarle al juego (`sv_maxplayers` si l4dtoolz lo pone, si no el límite del propio juego). El log del servidor dice una vez por arranque qué número usó, y cuántos habituales tiene la lista. |

Admins (`!admin`, flag `b`): `sm_crashslots` / `sm_lugares` lista los lugares guardados y los minutos que
quedan; `sm_crashslots clear` los libera todos (por ejemplo, si el amigo avisó que no vuelve).

## Por qué uno nuestro y no `crash_slots`

El **Crash Reserved Slots** de steeg dio la idea y la lista de motivos de crash (con crédito). Cuenta los
lugares libres como `sv_maxplayers` menos los guardados, y nuestro servidor pone su límite con
`-maxplayers 8`, lo que deja `sv_maxplayers` en -1: con un lugar guardado rechazaría a **todos**. Sus
mensajes están solo en inglés y muestran el SteamID del que crasheó a todos los jugadores. Arreglar esas
tres cosas es casi todo el plugin, así que este es uno chico nuestro (sin gamedata, funciona en Windows y Linux).

Los lugares guardados viven solo en memoria: un reinicio del servidor o recargar el plugin los olvida. Los
tiempos se revisan cuando alguien entra, no con temporizadores, porque un servidor de L4D2 vacío no avanza.

## Cómo probarlo

Con un amigo (los dos en la lista o admins): pon `sm_cvar lef_crashslots_slots 2` (así dos personas llenan el servidor). Entran los dos; tú
cierras el juego desde el Administrador de tareas. Después del timeout (~30 s), el chat debería decir que tu
lugar quedó guardado. Tu amigo le pide a otra persona que entre, o entra con una segunda cuenta: se le
rechaza. Tú vuelves: entras.
Después vuelve a poner `lef_crashslots_slots` en `0`.
