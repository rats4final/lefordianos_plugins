[English](README.md)

# lef_weapon_spawns — Lefordianos Weapon Spawns

Las armas tiradas por los mapas: las mismas para los dos equipos, y probabilidades más parejas entre armas del
mismo tipo. Left 4 Dead 2, versus (las probabilidades funcionan en todos los modos).

## Los problemas que arregla

- **Armas distintas para cada equipo.** Un lugar que elige su arma al azar ("cualquier rifle", "cualquier
  nivel 2") vuelve a tirar en la segunda mitad, así que un equipo podía encontrar una AK donde el otro
  encontró un rifle de caza.
- **Siempre las mismas armas.** Los logs de nuestro servidor (403 partidas, 2026-12-14) cuentan las muertes
  por arma: AK-47 6440, SPAS 5962, escopeta automática 5759, francotirador militar 2864... y SG552 518, MP5
  146, AWP 30, Scout 25.

## Qué hace

- **Segunda mitad = primera mitad.** Cada lugar al azar recuerda qué tuvo en la primera mitad y da la misma
  arma en la segunda. (Del `l4d2_weapon_spawn_variety` de Sir, que usa ZoneMod.)
- **Probabilidades dentro de cada tipo de arma.** En la primera mitad, cada lugar al azar vuelve a tirar con
  las probabilidades de abajo, **manteniendo el tipo que eligió el juego**: un lugar de rifle sigue siendo
  rifle, solo cambia cuál. Así la cantidad de rifles, escopetas y francotiradores de un mapa sigue como en
  vanilla.
- En los lugares de "cualquier nivel 2", **el 25% de las escopetas de nivel 2** (SPAS y automática) pasa a
  ser un rifle (`lef_weapons_shotgun_to_rifle`), porque son las únicas escopetas de su nivel y con
  probabilidades solas no se pueden hacer más raras.
- Los lugares fijos de Uzi / subfusil silenciado pasan a ser "cualquier subfusil" y los de escopeta de bombeo
  / cromada "cualquier escopeta de nivel 1" (`lef_weapons_t1_pools`, como hace ZoneMod), así la MP5 también
  puede salir ahí.
- Nunca se tocan: armas fijas de nivel 2, armas puestas por Stripper, cuerpo a cuerpo, pistolas, armas
  especiales.
- Las armas de Counter-Strike (MP5, SG552, Scout, AWP) se cargan al empezar cada mapa, para que un lugar pueda
  convertirse en una sin riesgo (un arma que el mapa no cargó puede tumbar el servidor).

Con las probabilidades por defecto, dentro de cada tipo:

| Tipo | Probabilidad |
|---|---|
| Subfusil | Uzi 43%, silenciado 43%, MP5 13% |
| Rifle | M16 32%, AK-47 24%, rifle de combate 32%, SG552 13% |
| Francotirador | Rifle de caza 42%, militar 31%, Scout 17%, AWP 10% |
| Escopeta de nivel 1 / de nivel 2 | mitad y mitad |

## Ajustes (`cfg/sourcemod/lef_weapon_spawns.cfg`)

Las probabilidades son números relativos en el orden indicado (`100 50` = la primera el doble de probable que
la segunda).

| Cvar | Por defecto | Qué |
|---|---|---|
| `lef_weapons_mirror` | `1` | La segunda mitad recibe las armas al azar de la primera. |
| `lef_weapons_weights` | `1` | Usar las probabilidades de abajo. `0` = las del propio juego (lo de las mitades sigue). |
| `lef_weapons_t1_pools` | `1` | Los lugares fijos de Uzi / silenciado y de bombeo / cromada pasan a ser al azar dentro de su tipo. |
| `lef_weapons_smgs` | `100 100 30` | Uzi, subfusil silenciado, MP5. |
| `lef_weapons_shotguns_t1` | `100 100` | Bombeo, cromada. |
| `lef_weapons_rifles` | `100 75 100 40` | M16, AK-47, rifle de combate (SCAR), SG552. |
| `lef_weapons_shotguns_t2` | `100 100` | Automática, SPAS. |
| `lef_weapons_snipers` | `100 75 40 25` | Rifle de caza, francotirador militar, Scout, AWP. |
| `lef_weapons_shotgun_to_rifle` | `25` | Porcentaje de escopetas de nivel 2 en lugares de "cualquier nivel 2" que pasan a ser rifle. |

Es un cambio de balance elegido a propósito (dueño, 2026-12-14). Para volver a las probabilidades de vanilla:
`sm_cvar lef_weapons_weights 0` y `sm_cvar lef_weapons_t1_pools 0` en `cfg/lefordianos/custom.cfg`.
