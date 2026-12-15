[English](README.md)

# Plugins de otros autores

Código original de plugins de otros autores de AlliedModders, guardado **sin cambios** como
referencia. Una carpeta por autor, y dentro una carpeta por plugin.

Cuando reescribimos o mejoramos uno de estos, la versión nueva va en [`plugins/`](../plugins/) y el
original se queda aquí, para poder compararlos siempre.

| Autor | Plugin | Fuente | Nuestra versión |
|---|---|---|---|
| -=BwA=- Jester | `l4d2_bwa_teamspanel` (Players Panel and Switch Menu 1.2.2) | Foros de AlliedModders | [`lef_teams_panel`](../plugins/lef_teams_panel/README.es.md) |
| Mart | Throwable / Explosion announcers, Upgrade pack announce, Scripted HUD | AlliedModders | — |
| NoroHime | `l4d_announce_healer` | AlliedModders | — |
| SilverShot | `l4d_fire_glow`, `l4d_pipebomb_ignore` | AlliedModders | — |
| Buster "Mr. Zero" Nielsen; fork de cravenge y Dragokas | `sceneprocessor` 1.33.3 (lo necesita el `l4d2_survivor_mourn_fix` de Harry; copia del repo Rotoblin-AZMod de Harry Potter) | [AlliedModders t=241585](https://forums.alliedmods.net/showthread.php?t=241585) | — |
| pan0s | `l4d2_menu`, `l4d2_srs` (contenido de los zip, sin binarios compilados) | AlliedModders | — |
| Merc1less | `l4d2_tanktime` (Tank!Time! 1.2.3 para mutation19: plugin, gamedata, traducciones, archivos de Stripper, VScripts; sin el binario ni su colors.inc) | [AlliedModders t=248745](https://forums.alliedmods.net/showthread.php?t=248745) | [`lef_tanktime`](../plugins/lef_tanktime/) |
| Mart | Aviso de la alarma del Mall, contador de adrenalina, puerta de las alcantarillas de No Mercy para fantasmas | AlliedModders | — |
| JustMadMan | `l4d2_who_vomit_me` | AlliedModders | — |
| Mart | `l4d_survivordamagerestore` | AlliedModders | — |
| Garphyield | `L4D2_WorldWideRankTracker` | AlliedModders | — |
| BatoSaiX | `l4d2_sb_norevive` (1.7.2) | AlliedModders | — |
| Haze_of_dream | `discord_server_status` (1.0) | AlliedModders | [`discord_server_status`](../plugins/discord_server_status/README.es.md) |
| BatoSaiX | `l4d2_bot_no_auto_secondary` (1.8.2), `l4d2_sb_hazard_avoidance` (2.13.1), `l4d2_bot_medkit_threat_blocker` (1.4.0) | AlliedModders | [`l4d2_bot_medkit_threat_blocker`](../plugins/l4d2_bot_medkit_threat_blocker/README.es.md) |
| SilverShot | `l4d_bot_healing` (Bot Healing Values 2.4, con su gamedata) | AlliedModders | — |
| Zheldorg | `l4d2_SI_bot_OnLadderGlitchFix` (0.6) | AlliedModders | — |
| little_froy | `bot_takeover` (4.7, con sus frases; el español es nuestro) | AlliedModders | — |
| MoRanYue | `l4d2_bot_melee_fix` (1.0, del `l4d2_sb_ai_improver` de Emana202) | AlliedModders | [`l4d2_bot_melee_fix`](../plugins/l4d2_bot_melee_fix/README.es.md) |

Las versiones y enlaces al foro de cada uno están en [CREDITS.es.md](../CREDITS.es.md). No se guardan archivos compilados (`.smx`, `.so`, `.dll`).

Para agregar uno: crea `alliedmodders/<Autor>/<plugin>/`, pon el `.sp` (más los archivos de gamedata
o traducciones que tenga) adentro, y agrega una fila arriba con el enlace al foro.
