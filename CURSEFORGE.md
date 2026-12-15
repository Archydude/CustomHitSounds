# Custom Hit Sounds: CurseForge upload sheet

What to type into each CurseForge field, ready to copy and paste. The steps for a first upload and for releasing an update are in [UPLOADING.md](../UPLOADING.md).

Update this sheet with every release: the zip, the display name and the changelog, and rewrite the description so it covers everything in the new version.

## A. Project form

**Project name**
```
Custom Hit Sounds
```

**Summary**
```
Play silly cartoon bonks, Arnold impression voices, or your own .mp3/.ogg audio clips on hits, crits, misses, dodges, parries, blocks, heals, and killing blows.
```

**Main category:** `Combat`
**Additional categories:** `Audio & Video`

**License:** `MIT License`

**Logo / avatar:** `CustomHitSounds\images\logo-v1.png`

**Description** (paste everything between the lines)

---
```markdown
## Make every hit, crit, and miss ridiculously fun

Custom Hit Sounds turns combat in **WoW Retail** and **WoW Forever** into a soundboard—with **55 built-in silly cartoon and Arnold impression sounds** ready to pick, plus full support for dropping in **your own `.mp3` / `.ogg` clips**.

### 55 built-in sounds
- **Bonks & Hits:** Bonk, Super Bonk, Frying Pan Clang, Cartoon Slap, Squeaky Hammer, Anvil Drop, Bubble Pop.
- **Misses, Dodges & Fails:** Cartoon Boing, Sad Trombone, Slide Whistle Up/Down, Cartoon Zip, Clown Horn Honk, Rubber Duck Squeak, Cartoon Ricochet, Coconut Clack, Game Show Buzzer, Cartoon Ouch.
- **Heals & Kills:** Fairy Sparkle, Angel Harp Flourish, Silly Fanfare, Party Kazoo.
- **Arnold Voice Pack (33 clips — thanks to Ashalar!):** Original Arnold impressions (*"Get to the choppa!"*, *"Hasta la vista, baby!"*, *"AAAUUUGHHH!"*, *"Crush your enemies!"*, *"Put that cookie down!"*, *"Heh, that tickles!"*, *"I'll be back"*, and more).

### 20 combat events, outgoing and incoming
Configure each event separately with a one-click **Test** button: Normal hit, Critical hit, Miss, Dodge, Parry, Block, Resist / Immune, Glancing blow, Heal, Critical heal, Killing blow, plus incoming hits, crits, dodges, parries, blocks, and heals on your own character.

### Bring your own sounds & random pools
- **Your own `.mp3` or `.ogg` files:** Create the folder `Interface\AddOns\CustomHitSoundsMedia\` once (safe across addon updates), drop clips in, restart WoW, and add them by filename inside `/chs` with one-click **Test** buttons.
- **Random sound pools:** Assign one sound per event, or check multiple sounds in **Random pool** to vary every crit or miss without back-to-back repeats. Also works with other sound-pack addons.

### Built for comfortable combat
- **Profiles:** Create, copy, rename, and delete named profiles in `/chs` (or switch quickly with `/chs profile <name>`). Share a profile across alts or give each character its own sound setup while keeping your custom sounds shared.
- **Mute default game weapon sounds when replaced** silences WoW's built-in weapon hit, crit, parry, block, and swing audio for any category you customize, and unmutes automatically when cleared.
- Audio channel picker (`Master`, `SFX`, `Dialog`, `Ambience`, `Music`), repeat cooldown slider, dungeon/raid & PvP toggles, and a minimap button (left-click for options, right-click to mute/unmute).

This addon was made with AI.

**Feedback, suggestions, and bug reports are welcome** in the comments or by sending me a message on Discord.
```
---

**Source / Issues links:** `https://github.com/Archydude/CustomHitSounds` and `https://github.com/Archydude/CustomHitSounds/issues`

## B. Upload File form

**File:** `dist\CustomHitSounds-1.1.0.zip`

**Display name**
```
Custom Hit Sounds 1.1.0
```

**Release type:** `Release`

**Game versions:** Retail `12.1.7`, Forever `1.60.1`.

**Changelog**
```markdown
1.1.0
- Added Retail (12.1.7) support alongside WoW Forever.
- Added Profiles: create, copy, rename, and delete named sound profiles in /chs or switch with /chs profile <name>. Characters can share a profile or use separate ones, while custom sounds stay shared across all profiles.
- Added the Arnold Voice Pack (huge thanks to Ashalar for recording all the voices!): 33 original Arnold impression clips ("Get to the choppa!", "Hasta la vista, baby!", "AAAUUUGHHH!", "Crush your enemies!", "Put that cookie down!", "If it bleeds, we can kill it", "Heh, that tickles!", "I'll be back", and more), available in every event dropdown and Random Pool.

1.0.3
- Added Mute default game weapon sounds when replaced (on by default in /chs): automatically silences WoW's built-in weapon hit, crit, parry, block, and swing sounds for each category where you have a custom sound assigned, and unmutes them when cleared or turned off.

1.0.2
- Repeat cooldown now defaults to Off (0 ms) so there is no delay between hits.
- Outgoing combat sounds now work in parties and raids while filtering out group members' hits by syncing to your own abilities and weapon swing cadence.
- Fixed hearing other players' hit sounds when clicking on a mob or target dummy another player is fighting: skips mobs tagged by others and targets you aren't actively attacking.

1.0.1
- All combat events now start set to No sound on a fresh install (and after Reset defaults), so nothing plays until you pick the sounds you want. Existing saved choices are kept.

1.0.0
- First release for WoW Forever.
- Includes 22 built-in silly cartoon combat sounds (Bonk, Super Bonk, Frying Pan Clang, Cartoon Boing, Sad Trombone, Clown Horn Honk, Rubber Duck Squeak, Anvil Drop, Slide Whistles, Silly Fanfare, and more).
- Add your own .mp3/.ogg files from CustomHitSoundsMedia\ inside Options with instant Test buttons and random sound pools.
- Includes audio channel selector, repeat cooldown slider, dungeon/raid/PvP toggles, minimap button, and /chs slash commands.
```
