# Discord: novedades y reportes

Dos cosas para el servidor de Discord, sin bot que mantener prendido:

1. **Novedades automáticas**: cuando actualizas el servidor y la actualización pasa la prueba, sale
   un anuncio en un canal con lo nuevo, para los jugadores.
2. **Reportes (tickets)**: un canal tipo foro donde cada error o idea es su propio hilo.

## Novedades automáticas

### Prepararlo (una vez)

1. En Discord, crea un canal de texto, por ejemplo `#novedades`. Si quieres que solo tú publiques
   ahí: Editar canal > Permisos > `@everyone` > quitar "Enviar mensajes".
2. Editar canal > **Integraciones** > **Webhooks** > **Nuevo webhook**. Ponle un nombre (por ejemplo
   "Servidor Lefordianos") y una imagen si quieres. **Copiar URL del webhook**.
3. En el clon del servidor (`F:\L4D2SERVER2026\l4d2-server`), copia `secrets_discord.cfg.example`
   como `secrets_discord.cfg` y pega la URL:

   ```
   webhook "https://discord.com/api/webhooks/..."
   mention "@everyone"
   ```

   Ese archivo no se sube a GitHub (está en `.gitignore`, como `secrets_server.cfg`). **La URL es
   una contraseña**: quien la tenga puede publicar en ese canal. Si se filtra, bórrala en Discord y
   crea otra.
4. Prueba sin publicar nada: `python3 tools/discord_news.py --dry-run`.

### Cada actualización

1. Escribe las novedades para los jugadores en [NEWS.es.md](NEWS.es.md): una sección nueva arriba
   con la fecha, pocas líneas, en palabras simples (Claude lo puede escribir junto con el registro
   de cambios).
2. Actualiza como siempre con `tools/update_server.py`. Si la actualización pasa la prueba, publica
   las secciones que todavía no se publicaron. Si falla y vuelve atrás, no publica nada.

La primera vez solo publica la sección más nueva, no toda la historia. Recuerda la última fecha
publicada en `discord_news_last.txt` (en el clon del servidor). Si Discord no responde, la
actualización igual queda bien, y la próxima vez lo vuelve a intentar.

| Comando | Qué hace |
|---|---|
| `python3 tools/discord_news.py` | Publica lo que falte |
| `python3 tools/discord_news.py --dry-run` | Muestra qué publicaría, sin publicar |
| `python3 tools/discord_news.py --date 2026-12-13` | Vuelve a publicar esa fecha |
| `python3 tools/update_server.py --no-discord` | Actualiza sin publicar |

`mention` puede ser `"@everyone"` (notifica a todos), `"<@&ID del rol>"` (solo a un rol; el ID se
copia con el modo desarrollador de Discord, clic derecho en el rol) o `""` (sin notificar).

## Reportes de errores e ideas (foro)

Un canal **Foro** de Discord funciona como sistema de tickets: cada reporte es un hilo con título,
etiquetas y su propia conversación, y se cierra cuando está resuelto.

1. Crear canal > **Foro** > nombre `#reportes`.
2. En la configuración del foro, **Etiquetas**: `Error`, `Idea`, `Mapa`, `Tank`, `Resuelto`,
   `No se hará`. Activa "Requerir etiqueta al publicar", así cada reporte dice si es error o idea.
3. **Directrices** del foro (el texto que ven al crear un hilo):

   ```
   Un reporte por hilo. Para errores, cuenta:
   - mapa (nombre o capítulo) y modo (versus, Taaannnk!!)
   - qué pasó y qué esperabas que pasara
   - más o menos a qué hora, para buscarlo en los registros del servidor
   - captura o clip si tienes
   Para ideas: qué cambiarías y por qué.
   ```

4. Cuando algo se arregla: etiqueta `Resuelto`, un mensaje "arreglado en la actualización del
   DD/MM", y **Cerrar** el hilo. Lo que se descarta: `No se hará` con el porqué.
5. Para que Claude lo trabaje: copia el hilo (o el título y lo importante) en la conversación. La
   hora ayuda a encontrarlo con `tools/log_report.py`.

Si más adelante el foro se queda corto (por ejemplo, reportes privados por un jugador que hace
trampa), se puede sumar un bot de tickets. Para eso hay que tener un programa prendido siempre.
