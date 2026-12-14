[English](README.md)

# l4d2_pickup (parchado)

**L4D2 Pick-up Changes** 1.2.3 de Sir y A1m` (repo competitivo, lo usa ZoneMod). Cuando un compañero te pasa
pastillas o adrenalina, o recoges un arma cuerpo a cuerpo, el juego te la pone en la mano, aunque estés en
plena pelea. Con esto sigues con el arma que tenías.

- `!melee` (`sm_secondary`): cada jugador puede volver a activar el cambio al arma cuerpo a cuerpo para sí.
- Su otra parte (que levantar a un compañero se corte por el ácido, un golpe o una roca del tank) está
  **apagada** en nuestro servidor (`pickup_incap_flags 0`), así levantar a alguien funciona como en vanilla.

## Nuestros cambios (1.2.3-lef1)

- El mensaje de `!melee` estaba solo en inglés: ahora sale de `l4d2_pickup.phrases.txt`, en inglés y español.

## Ajustes (en `cfg/lefordianos/common.cfg`)

| Cvar | El nuestro | Qué |
|---|---|---|
| `pickup_switch_flags` | `3` | No cambiar al: 1 = recoger un arma cuerpo a cuerpo, 2 = recibir pastillas/adrenalina (3 = los dos). |
| `pickup_incap_flags` | `0` | Cortar el levantar a un compañero por: 1 = ácido, 2 = golpe del tank, 4 = roca. `0` = vanilla. |
