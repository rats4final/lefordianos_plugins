# Novedades para los jugadores

Lo que se publica en Discord cuando el servidor se actualiza: corto, sin nombres de plugins, para
los jugadores. El detalle técnico está en el [registro de cambios](../CHANGELOG.es.md).

Cómo se escribe: una sección `## AAAA-MM-DD` por actualización, la más nueva arriba, unas pocas
líneas que empiezan con `-`. `tools/update_server.py` publica las secciones nuevas después de una
actualización que pasó la prueba (`tools/discord_news.py --dry-run` muestra cómo se verá). La
versión en inglés ([NEWS.md](NEWS.md)) es solo para el repo y no se publica.

## 2026-12-13

- **Pasar el tank ya funciona.** La votación "elegir el tank" ahora sí lo pasa, `!pass` funciona también en el evento final, y el que recibe el tank no pierde una barra.
- **`!pedirtank`**: si quieres ser el tank, escríbelo. Al que tiene el tank le sale un menú grande para dártelo (o quedárselo). También está en `!menu`.
- **El tank te avisa**: "¡AHORA ERES EL TANK!" en grande cuando te lo pasan, y un aviso cuando tu barra de control se está acabando o es la última.
- **Los finales ya no traen tank seguro** antes del evento: sale con la misma probabilidad que en cualquier mapa, así las partidas no se acortan.
- **`!revivir`** (admins): si alguien se mata a propósito, vuelve con su vida y sus cosas, sin reiniciar el capítulo.
- **Mapas**: vuelven las rutas cambiadas de ZoneMod en The Fairground, Coaster, Barns, Plank Country, Return to Town, Riverbank, The Barge, The Apartments (No Mercy 1, camino más largo), The Turnpike y The Barn.
- **The Park (The Parish 2)** ya no es el mapa de los botiquines: ahora hay pastillas.
- **Si el servidor se cae**, al volver debería seguir la misma partida con los puntajes y los equipos. Avisen si no pasa.

¿Encontraste un error o tienes una idea? Escríbela en el canal de reportes.
