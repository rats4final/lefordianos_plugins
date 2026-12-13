[English](README.md)

# l4d2_santa_hats (parchado)

**L4D2 Santa Hats** 1.5.3 de CyberZoio (el original está en el repo de referencia
`cyberzoio-l4d2-plugins-public`, `l4d2_santa_hats/`). Les pone un gorro rojo de Santa a los supervivientes y
a los infectados especiales por las fiestas. El modelo del gorro es el B.M.O.C. (Valve, Team Fortress 2),
preparado por Noel TF2.

- Cada jugador puede quitarse o ponerse el suyo con `!gorro`, y ajustarlo con `!gorromenu` (color rojo o
  azul, posición, giro, tamaño). Su elección queda guardada.
- No ves tu propio gorro en primera persona; los infectados fantasma no muestran el suyo. El tank y la witch
  no llevan (sus gorros todavía no están calibrados en el original).
- El gorro es un modelo nuevo, así que cada jugador lo descarga al entrar (unos 250 KB). Lo manda el propio
  servidor (`sv_allowdownload 1`), no hace falta FastDL. Quien tenga apagado el contenido personalizado del
  servidor simplemente no ve gorros, y `!gorro` le dice dónde activarlo.

## Nuestros cambios (1.5.3-lef1)

- Todos los mensajes del chat y los menús estaban en portugués, escritos en el código. Ahora salen de
  `l4d2_santa_hats.phrases.txt` en inglés y español (`CPrintToChat` de colors.inc).

## Después de las fiestas

Pon `sm_cvar l4d2_santahat_enable 0` en el `cfg/lefordianos/custom.cfg` del servidor, o saca el plugin del
paquete. Los demás ajustes están en `cfg/sourcemod/l4d2_santa_hats.cfg` (supervivientes, especiales, tank,
witch, colores por equipo).
