[English](MAPS.md)

# Mapas: qué cambiamos y qué podríamos cambiar

Para decidir juntos los cambios de rutas, refugios y caminos en los mapas oficiales. Los cambios se
hacen con Stripper (sin tocar los archivos del juego): `tools/make_stripper.py` arma nuestros archivos
desde los de ZoneMod, menos lo que dice `configs/lite/stripper_rules.txt`, más lo que agreguen nuestros
plugins (`plugins/*/stripper/maps/`).

Cómo usar este documento: en la columna **Decisión** pon `sí`, `no` o `probar`; después se aplica, se
prueba en el mapa con amigos, y se anota el resultado.

## Lo que usamos hoy

Todos los cambios de ZoneMod en los mapas oficiales (arreglos de bugs y atajos, escaleras para
infectados, objetos para cubrirse), incluidos sus **retrabajos de rutas**, menos tres:

| Mapa | Retrabajo de ZoneMod | Estado |
|---|---|---|
| Dark Carnival 2: Fairground | Refugio inicial, zona de scavenge recortada, cuarto del carrusel, refugio final | Se usa (desde 2026-12-13) |
| Dark Carnival 3: Coaster | Refugios inicial y final | Se usa (desde 2026-12-13) |
| Dark Carnival 4: Barns | Refugio, ruta de los autos chocadores (5 partes) | Se usa (desde 2026-12-13) |
| Swamp Fever 1: Plank Country | Bajada sin vuelta al pueblo | Se usa (desde 2026-12-13) |
| Hard Rain 4: Return to Town | Caminos junto a las casas del parque de juegos bloqueados | Se usa (desde 2026-12-13) |
| The Passing 1: Riverbank | Departamentos vacíos | Se usa (desde 2026-12-13) |
| The Sacrifice 2: Barge | Bajada sin vuelta en el refugio | Se usa (desde 2026-12-13) |
| No Mercy 1: Apartments | Calle bloqueada, el camino pasa por el estacionamiento | Se usa (desde 2026-12-13) |
| Death Toll 1: Turnpike | Árboles sólidos junto al refugio, para que el tank no se esconda detrás | Se usa (desde 2026-12-13) |
| Blood Harvest 4: Train Station | Toldo del depósito | Se usa (desde 2026-12-13) |
| Dead Center 1: Hotel | Mini-evento del ascensor | **Fuera** (vanilla) |
| Dead Center 3: Mall | Camino de abajo siempre, ruta del refugio | **Fuera**: vanilla elige arriba o abajo al azar |
| The Parish 5: Bridge | Rejas en el puente | **Fuera**: sin rejas, se puede caer |

## Lo que traen otras configs y ZoneMod no

Comparando los archivos de Stripper de las otras configs del repo competitivo con los de ZoneMod
(2026-12-13), estos cambios de rutas y refugios existen en **NeoMod** y **AceMod** (las más nuevas y más
cercanas a vanilla). Para usarlos hace falta un cambio chico en `make_stripper.py` (hoy solo lee ZoneMod) y
probarlos en el mapa.

| # | Mapa | Qué cambia | De | Recomendación | Decisión |
|---|---|---|---|---|---|
| 1 | The Passing 2: Underground | Ya no se puede saltar el bar Red Flight por el callejón; se abre una segunda ruta por el túnel de supervivencia; en Jones & Sons hay que subir al último piso. Más una escalera a la pasarela en el primer portón | NeoMod, AceMod | Probar: alarga un mapa corto | |
| 2 | Hard Rain 1: Milltown | Setos y rejas para que el camino al parque de juegos no sea recto; una camioneta para saltar las rejas; escaleras para infectados | NeoMod | Probar: completa lo que ya hace Hard Rain 4 | |
| 3 | Blood Harvest 4: Train Station | Barreras en las entradas del depósito; un botón en el cuarto del montacargas las abre; el tank puede romper la puerta de la oficina | NeoMod | Probar si el mapa se siente corto | |
| 4 | The Parish 2: Park | Durante el evento cae un aire acondicionado que bloquea volver corriendo por el callejón; se quita la puerta de entrada | AceMod | Opcional: cambia el evento | |
| 5 | Dark Carnival 2 y 4 | Versiones más completas: más objetos frente al refugio de Fairground; la ruta de los autos chocadores completa en Barns (14 partes; ZoneMod tiene 5) | NeoMod | Opcional | |
| 6 | The Parish 3: Cemetery | Siempre el camino normal de versus, cerrado con paredes de criptas | NeoMod, AceMod | No: quita variedad | |
| 7 | Dead Center 3: Mall | El mismo retrabajo del refugio que ya dejamos fuera | NeoMod, AceMod | No: ya se decidió | |

Además, NeoMod y AceMod tienen muchos arreglos chicos (escaleras para infectados, lugares donde se traban,
objetos para cubrirse) que ZoneMod no tiene. No están en la lista: no cambian rutas, y se pueden revisar
mapa por mapa cuando alguien reporte un problema.

## Nuestras propias ideas

Mejoras que se nos ocurran a nosotros, para cualquier mapa (también los que no son oficiales). Una por
fila; con `!bug` o en el foro de reportes se pueden proponer jugando.

| Mapa | Idea | Quién | Decisión |
|---|---|---|---|
| | | | |

## Cómo se aplica una decisión

- **Quitar un cambio de ZoneMod**: una línea en `configs/lite/stripper_rules.txt` y `python3 tools/make_stripper.py`.
- **Sumar uno de NeoMod/AceMod**: primero el cambio en `make_stripper.py` (leer secciones sueltas de otra
  config), después una línea por sección.
- **Uno nuestro**: un archivo en `plugins/<plugin>/stripper/maps/<mapa>.cfg` (como hace `lef_tanktime`).

Después: `build_lite.py`, actualizar el servidor, probarlo en el mapa, y anotarlo acá.
