# News for the players

What gets posted to Discord when the server is updated: short, no plugin names, for the players.
The technical detail is in the [changelog](../CHANGELOG.md).

How it's written: one `## YYYY-MM-DD` section per update, newest on top, a few lines starting with
`-`. `tools/update_server.py` posts the new sections after an update that passed the smoke test
(`tools/discord_news.py --dry-run` shows how it will look). Only the Spanish file
([NEWS.es.md](NEWS.es.md)) is posted; this English copy is for the repo.

## 2026-12-15

- **Smarter bots**: they no longer draw the pistol for no reason, use melee weapons on the horde, don't start healing with infected on top of them, and heal at better moments.
- **Bots dodge**: they get out of fire and acid (and don't walk in), step away from where spit will land, dodge tank rocks and the charger, and keep away from the witch.
- **Bots pick up the M60.**
- **If you die and there's a bot left on your team, you can play as it**: while dead, look at the bot, press **E** and confirm on the bar below.
- AI infected no longer get stuck backing off ladders when shot.

## 2026-12-14

- **`!marcar`**: look at a gun, a medkit, a place or the witch and type `!marcar` (or Shift+E, or the "Look" vocalize): your team sees it glow and it shows in chat.
- **The same guns for both teams**: where the first team found an AK, the second does too. Rare guns (MP5, SG552, Scout, AWP) show up a bit more, and the AK, tier 2 shotguns and military sniper a bit less.
- **Your gun no longer switches** when someone passes you pills: you keep what you were holding.
- **If your connection is bad** (losing packets or a high ping), the server tells you privately what's wrong and how to fix it. `!conexion` shows your numbers any time.
- **If you're a regular and your game crashes, your spot waits for you for 5 minutes**: even if the server fills up, no outsider can take it while you come back. Chat tells everyone when it happens.

## 2026-12-13 (2)

- **Commands in Spanish**: `!equipos`, `!pasar`, `!pedir` (the tank), `!votar`, `!rango`, `!puntos`, `!esperar`, `!pausa`, `!listo`... `!atajos` shows them all.
- **`!bug` and `!idea`**: if something breaks or you have an idea, type it in chat (e.g. `!bug the tank got stuck on the fence`) and it goes straight to the Discord reports channel.
- **`!novedades`**: what's new on the server, inside the game too.
- **If someone kills themselves on purpose and no admin is on**, the survivors can vote to revive them: `!votes` > Revive.
- **"Get ready, you'll be the tank!"**: whoever gets the tank is told before it comes.
- **The `!rank` top 10** now shows on the welcome screen.
- **Demos**: the server records every game. To download them, open in your browser the address shown on the welcome screen (it ends in `/demos`). To watch one: put it in the game's `left4dead2` folder and type `playdemo name` in the console.
- **Bots no longer go revive with a tank or a special infected near**: they back off from the tank and one keeps shooting.
- **Santa hats** for the holidays: `!gorro` takes yours off or puts it back, `!gorromenu` changes its color or fits it. They download by themselves when you join; if you don't see them, turn on *Options > Multiplayer > Custom server content > Allow all*.
- **Every melee weapon on every map**, including the **riot shield**. And the game's jukebox plays in elevators and on the Swamp Fever ferry (Christmas song included).
- **More notices**: which teammate covered you in bile, who set off the mall alarm (Dead Center 3), and how many seconds of adrenaline you have left. On No Mercy 3, ghost infected now pass through the warehouse door.
- **Game running slow?** The welcome screen shows an address ending in `/rendimiento`: a short guide for old laptops and PCs, with a settings file to download. We also removed the extra lights on fire and explosions, which were heavy on old graphics.

Note: the server runs on a home PC and is only on while we play. While it's off, `!bug`, the top 10 and the demos page don't work. When we get a better server, everything moves there.

## 2026-12-13

- **Passing the tank works.** The "choose the tank" vote passes it, `!pass` also works in the finale event, and whoever gets the tank doesn't lose a control bar.
- **`!pedirtank`**: if you want to be the tank, type it. The tank player gets a big menu to give it to you (or keep it). Also in `!menu`.
- **The tank tells you**: "YOU ARE THE TANK NOW!" in big letters when it's passed to you, and a warning when your control bar runs low or is the last one.
- **Finales no longer bring a sure tank** before the event: it comes with the same chance as on any map, so games aren't cut short.
- **`!revivir`** (admins): someone who kills themselves on purpose comes back with their health and items, no chapter restart.
- **Maps**: ZoneMod's route changes are back on The Fairground, Coaster, Barns, Plank Country, Return to Town, Riverbank, The Barge, The Apartments (No Mercy 1, longer route), The Turnpike and The Train Station.
- **The Park (The Parish 2)** is no longer the medkit map: it has pills now.
- **If the server crashes**, the same match should come back with scores and teams. Tell us if it doesn't.

Found a bug or have an idea? Post it in the reports channel.
