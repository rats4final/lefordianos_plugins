[English](README.md)

# l4d2_pickup (parchado)

**L4D2 Pick-up Changes** 1.2.3 de Sir y A1m` (repo competitivo, lo usa ZoneMod). Cuando un compañero te pasa
pastillas o adrenalina, el juego te las pone en la mano, aunque estés en plena pelea. Con esto sigues con el
arma que tenías.

- Recoger un arma cuerpo a cuerpo sigue como en vanilla (te queda en la mano), por elección del dueño.
- Su otra parte (que levantar a un compañero se corte por el ácido, un golpe o una roca del tank) está
  **apagada** en nuestro servidor (`pickup_incap_flags 0`), así levantar a alguien funciona como en vanilla.

## Nuestros cambios (1.2.3-lef2)

- Se quitó `sm_secondary` (`!secondary`): dejaba que cada jugador activara para sí la parte del cuerpo a
  cuerpo, con un mensaje solo en inglés. En nuestro servidor solo se usa la parte de las pastillas. (lef1
  había traducido ese mensaje.)

## Ajustes (en `cfg/lefordianos/common.cfg`)

| Cvar | El nuestro | Qué |
|---|---|---|
| `pickup_switch_flags` | `2` | No cambiar al: 1 = recoger un arma cuerpo a cuerpo, 2 = recibir pastillas/adrenalina (3 = los dos). |
| `pickup_incap_flags` | `0` | Cortar el levantar a un compañero por: 1 = ácido, 2 = golpe del tank, 4 = roca. `0` = vanilla. |
