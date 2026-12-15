# Custom Hit Sounds

Play silly cartoon bonks or your own `.mp3` / `.ogg` audio clips whenever you hit, crit, miss, dodge, parry, block, heal, or land a killing blow in **WoW Forever**.

## Features

- **22 built-in silly cartoon sounds ready out of the box:**
  - **Bonks & Hits:** Bonk, Super Bonk, Frying Pan Clang, Cartoon Slap, Squeaky Hammer, Anvil Drop, Bubble Pop.
  - **Misses, Dodges & Fails:** Cartoon Boing, Sad Trombone, Slide Whistle Down, Slide Whistle Up, Cartoon Zip, Clown Horn Honk, Rubber Duck Squeak, Cartoon Ricochet, Coconut Clack, Game Show Buzzer, Cartoon Ouch.
  - **Heals & Kills:** Fairy Sparkle, Angel Harp Flourish, Silly Fanfare, Party Kazoo.
- **20 combat events to customize separately:**
  - **Outgoing (your current target):** Normal hit, Critical hit, Miss, Target dodged, Target parried, Target blocked, Resist / Immune, Glancing blow, Heal, Critical heal, and Killing blow.
  - **Incoming (on you):** Hit taken, Crit taken, Enemy missed, You dodged, You parried, You blocked, You resisted / immune, Heal received, and Crit heal received.
- **Bring your own `.mp3` / `.ogg` files:** Create the folder `Interface\AddOns\CustomHitSoundsMedia\` once (kept separate so addon updates never overwrite your files), drop your clips in, **restart WoW**, then add them by filename (e.g. `nani.mp3`) right inside `/chs` with one-click **Test** buttons. You can also enter a full path or WoW sound ID.
- **Random sound pools & sound packs:** Check multiple sounds in any event's **Random pool** submenu so every crit or miss picks a random clip without repeating twice in a row. Also picks up sounds from other sound-pack addons you already have installed.
- **Playback & mute controls:**
  - **Mute default game weapon sounds when replaced** (on by default): silences WoW's built-in weapon hit, crit, parry, block, and swing sounds for each category where you assign a custom sound, and automatically unmutes them if you clear the event or mute the addon.
  - Choose which audio channel plays (`Master`, `Sound Effects`, `Dialog`, `Ambience`, or `Music`).
  - Set a **repeat cooldown** (`0 ms` – `2000 ms`) so rapid hits or damage-over-time ticks don't overlap.
  - Separate toggles for dungeons & raids and battlegrounds & arenas; targets you aren't attacking or that are tagged by strangers stay quiet automatically.
- **Minimap button & slash commands:** Left-click the minimap button for options, right-click to mute/unmute.

## Good to know (WoW Forever)

- Because WoW Forever restricts addon access to the raw combat log, outgoing sounds listen to combat feedback on your **current enemy target**:
  - **Solo:** every hit, crit, and miss on your target is yours.
  - **In groups and raids:** works on targets you are actively attacking or have threat on. Because WoW Forever does not tell addons who dealt each hit on a shared mob, group members hitting the exact same target can also trigger outgoing sounds (untick **Play in dungeons and raids** if you want quiet instances). Your killing blows and all incoming sounds on your own character are always strictly yours.
  - World of Warcraft only detects newly added `.mp3`/`.ogg` audio files after a **full game restart** (not `/reload`).

## Slash commands

- `/chs` or `/customhitsounds` — open options
- `/chs on` / `/chs off` / `/chs toggle` — enable or mute combat sounds
- `/chs test [event]` — preview an event's sound (defaults to `crit`)
- `/chs add <name> <file-or-id>` — add a custom sound (e.g. `/chs add Nani nani.mp3`)
- `/chs minimap` — show or hide the minimap button
- `/chs debug` — print live combat events in chat

## Made with AI

This addon was made with AI.

## License

MIT — see [LICENSE](LICENSE).
