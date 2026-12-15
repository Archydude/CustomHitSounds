# Changelog

## 1.0.3

- Added **Mute default game weapon sounds when replaced** (on by default in `/chs`): automatically silences WoW's built-in weapon hit, crit, parry, shield block, and swing sounds for each category where you have a custom sound assigned, and unmutes them again when cleared or when Custom Hit Sounds is muted.

## 1.0.2

- Repeat cooldown now defaults to **Off** (`0 ms`) so there is no delay between hits (you can still raise it in `/chs` if you want throttling).
- Outgoing combat sounds now work in parties and raids while filtering out group members' hits by syncing to your own abilities and weapon swing cadence (with physical-vs-spell filtering).
- Fixed hearing other players' hit sounds when clicking on a mob or target dummy another player is fighting: skips mobs tagged by others and targets you aren't actively attacking.

## 1.0.1

- All combat events now start set to **No sound** on a fresh install (and after clicking **Reset defaults**), so nothing plays until you pick the sounds you want. Existing saved choices are kept.

## 1.0.0

- First release for WoW Forever.
- Ships with 22 built-in silly cartoon combat sounds: Bonk, Super Bonk, Frying Pan Clang, Cartoon Slap, Squeaky Hammer, Anvil Drop, Bubble Pop, Cartoon Boing, Sad Trombone, Slide Whistle Down/Up, Cartoon Zip, Clown Horn Honk, Rubber Duck Squeak, Cartoon Ricochet, Coconut Clack, Game Show Buzzer, Cartoon Ouch, Fairy Sparkle, Angel Harp Flourish, Silly Fanfare, and Party Kazoo.
- Customize 20 outgoing and incoming combat events separately, including random sound pools so multiple sounds rotate without immediate repeats.
- Bring your own sounds: drop `.mp3` or `.ogg` files into `Interface\AddOns\CustomHitSoundsMedia\` (safe across addon updates), restart WoW, and add them by filename inside `/chs` with one-click Test buttons.
- Playback controls: audio channel picker, repeat cooldown slider, and dungeon/raid/PvP toggles (group members never trigger your outgoing sounds).
- Minimap button (left-click for options, right-click to mute/unmute) and `/customhitsounds` (`/chs`) slash commands.
