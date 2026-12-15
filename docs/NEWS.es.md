# Novedades para los jugadores

Lo que se publica en Discord cuando el servidor se actualiza: corto, sin nombres de plugins, para
los jugadores. El detalle técnico está en el [registro de cambios](../CHANGELOG.es.md).

Cómo se escribe: una sección `## AAAA-MM-DD` por actualización, la más nueva arriba, unas pocas
líneas que empiezan con `-`. `tools/update_server.py` publica las secciones nuevas después de una
actualización que pasó la prueba (`tools/discord_news.py --dry-run` muestra cómo se verá). La
versión en inglés ([NEWS.md](NEWS.md)) es solo para el repo y no se publica.

## 2026-12-15

- **Bots más listos**: ya no sacan la pistola sin necesidad, usan el arma cuerpo a cuerpo contra la horda, no se ponen a curarse con infectados encima y se curan con mejor criterio.
- **Los bots esquivan**: salen del fuego y del ácido (y no se meten), se apartan de donde va a caer el escupitajo, esquivan las rocas del tank y al charger, y no se acercan a la witch.
- **Los bots recogen la M60.**
- **Si te matan y queda un bot en tu equipo, puedes jugar con él**: mientras estás muerto, mira al bot, pulsa **E** y confirma en la barra de abajo.
- Los infectados bot ya no se traban retrocediendo en las escaleras cuando les disparan.

## 2026-12-14

- **`!marcar`**: mira un arma, un botiquín, un lugar o a la witch y escribe `!marcar` (o Shift+E, o el comando de voz "Mira"): tu equipo lo ve brillar y sale en el chat.
- **Las mismas armas para los dos equipos**: donde el primer equipo encontró una AK, el segundo también. Además las armas raras (MP5, SG552, Scout, AWP) salen un poco más y la AK, las escopetas de nivel 2 y el francotirador militar un poco menos.
- **Ya no te cambia el arma** cuando te pasan pastillas: sigues con la que tenías en la mano.
- **Si tu conexión anda mal** (pierde datos o tienes mucho ping), el servidor te avisa en privado qué pasa y cómo arreglarlo. `!conexion` te muestra tus números cuando quieras.
- **Si eres de los habituales y se te cierra el juego, tu lugar te espera 5 minutos**: aunque el servidor se llene, nadie de afuera puede ocuparlo mientras vuelves a entrar. El chat avisa a todos cuando pasa.

## 2026-12-13 (2)

- **Comandos en español**: `!equipos`, `!pasar`, `!pedir` (el tank), `!votar`, `!rango`, `!puntos`, `!esperar`, `!pausa`, `!listo`... `!atajos` te muestra todos.
- **`!bug` y `!idea`**: si algo falla o se te ocurre algo, escríbelo en el chat (por ej. `!bug el tank se trabó en la reja`) y llega solo al canal de reportes de Discord.
- **`!novedades`**: lo nuevo del servidor, también dentro del juego.
- **Si alguien se mata a propósito y no hay admin**, los supervivientes pueden votar revivirlo: `!votar` > Revivir.
- **"¡Prepárate, vas a ser el tank!"**: al que le toca el tank se le avisa antes de que salga.
- **El top 10 de `!rank`** ahora sale en la pantalla de bienvenida.
- **Demos**: el servidor graba todas las partidas. Para bajarlas, abre en tu navegador la dirección que sale en la pantalla de bienvenida (termina en `/demos`). Para verlas: ponla en la carpeta `left4dead2` del juego y escribe `playdemo nombre` en la consola.
- **Los bots ya no van a revivir con un tank o un especial cerca**: se alejan del tank y uno sigue disparando.
- **Gorros de Santa** por las fiestas: `!gorro` te lo quita o te lo vuelve a poner, `!gorromenu` para cambiarle el color o acomodarlo. Se bajan solos al entrar; si no los ves, activa *Opciones > Multijugador > Contenido personalizado del servidor > Permitir todo*.
- **Todas las armas cuerpo a cuerpo en todos los mapas**, incluido el **escudo antidisturbios**. Y en los ascensores y el ferry de Swamp Fever suena la rocola del juego (con canción navideña incluida).
- **Más avisos**: qué compañero te llenó de bilis, quién activó la alarma del centro comercial (Dead Center 3), y cuántos segundos de adrenalina te quedan. En No Mercy 3, los infectados fantasma ya atraviesan la puerta del depósito.
- **¿El juego te va lento?** En la pantalla de bienvenida hay una dirección que termina en `/rendimiento`: una guía corta para laptops y PCs viejas, con un archivo de ajustes para bajar. Además quitamos las luces extra del fuego y las explosiones, que pesaban en gráficos viejos.

Ojo: el servidor corre en una compu de la casa y solo está prendido cuando jugamos. Mientras esté apagado no funcionan `!bug`, el top 10 ni la página de demos. Cuando consigamos un servidor mejor, todo pasa ahí.

## 2026-12-13

- **Pasar el tank ya funciona.** La votación "elegir el tank" ahora sí lo pasa, `!pass` funciona también en el evento final, y el que recibe el tank no pierde una barra.
- **`!pedirtank`**: si quieres ser el tank, escríbelo. Al que tiene el tank le sale un menú grande para dártelo (o quedárselo). También está en `!menu`.
- **El tank te avisa**: "¡AHORA ERES EL TANK!" en grande cuando te lo pasan, y un aviso cuando tu barra de control se está acabando o es la última.
- **Los finales ya no traen tank seguro** antes del evento: sale con la misma probabilidad que en cualquier mapa, así las partidas no se acortan.
- **`!revivir`** (admins): si alguien se mata a propósito, vuelve con su vida y sus cosas, sin reiniciar el capítulo.
- **Mapas**: vuelven las rutas cambiadas de ZoneMod en The Fairground, Coaster, Barns, Plank Country, Return to Town, Riverbank, The Barge, The Apartments (No Mercy 1, camino más largo), The Turnpike y The Train Station.
- **The Park (The Parish 2)** ya no es el mapa de los botiquines: ahora hay pastillas.
- **Si el servidor se cae**, al volver debería seguir la misma partida con los puntajes y los equipos. Avisen si no pasa.

¿Encontraste un error o tienes una idea? Escríbela en el canal de reportes.
