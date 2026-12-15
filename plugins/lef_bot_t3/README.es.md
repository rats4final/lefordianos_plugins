[English](README.md)

# lef_bot_t3 — Lefordianos Bot T3

Los bots supervivientes recogen la **M60**. El **lanzagranadas** también se puede activar, pero viene
apagado (dueño, 2026-12-15: bots disparando granadas al lado del equipo). Left 4 Dead 2.

## Por qué

Los bots solo recogen armas que el juego marca como nivel (tier) 1 o 2, y esas dos están marcadas
como otra cosa, así que los bots pasan de largo. Esto las marca como nivel 2. Es el truco del Weapons
Info Editor de Silvers (`"Tier" "2"`), hecho con Left4DHooks, que ya va en el paquete, así que no hace
falta otro plugin.

Nada más cambia en las armas: el cargador, el daño y la recarga siguen como en vanilla para todos,
humanos incluidos. (La config que sugerían en el foro también le daba 5 tiros al lanzagranadas y le
cambiaba el daño: eso lo dejamos fuera.)

Los bots que prefieren escopeta o sniper (Ellis, Zoey, Francis, Coach) pueden soltarla igual por su
arma favorita. Esa es decisión del propio juego.

## Ajustes

| Cvar | Por defecto | Qué hace |
|---|---|---|
| `lef_bot_t3_weapons` | `1` | Qué armas recogen los bots: 1 = M60, 2 = lanzagranadas, 3 = las dos, 0 = ninguna (vanilla) |

El nivel se guarda en la lista de armas del juego, que sigue cargada entre mapas, así que el valor
original vuelve cuando apagas un arma aquí o cuando se descarga el plugin.

## Todavía sin probar en partida

Compila. Para probar con `test_bots.cfg`: en un mapa con M60 (por ejemplo, el puente de The Parish 5),
un bot con arma de nivel 1 va y la toma. Si algún día activas el lanzagranadas (`3`), fíjate si un bot
con él se lastima o lastima al equipo de cerca.

Crédito: la idea y el ajuste vienen del Weapons Info Editor de Silvers y de una respuesta en el hilo
"Bots Pickup T3s" de DeathChaos25 (ese plugin de 2015 no se usa: revisa todas las entidades cada 5
segundos y tiene errores).
