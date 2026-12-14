-- Custom Hit Sounds: constants, event definitions, built-in game sounds, and defaults.

local ADDON_NAME, ns = ...

ns.ADDON_NAME = ADDON_NAME
ns.TITLE = "Custom Hit Sounds"
ns.ICON = "Interface\\Icons\\INV_Misc_Horn_02"
ns.PREFIX = "|cffffa833Custom Hit Sounds:|r "

-- Separate folder for user-supplied .ogg / .mp3 files so addon updates never wipe them.
ns.CUSTOM_FOLDER = "Interface\\AddOns\\CustomHitSoundsMedia\\"
-- Built-in silly cartoon sound effects shipped inside this addon's Media folder.
ns.MEDIA_FOLDER = "Interface\\AddOns\\CustomHitSounds\\Media\\"

ns.MINIMAP_START_POS = 80
ns.COOLDOWN_MIN = 0
ns.COOLDOWN_MAX = 2000
ns.COOLDOWN_STEP = 50

-- Guard against the game's hidden ("secret") combat values, which cannot be compared or indexed.
function ns.Plain(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

function ns.Print(text)
	DEFAULT_CHAT_FRAME:AddMessage(ns.PREFIX .. text)
end

function ns.Debug(text)
	if ns.debug then
		DEFAULT_CHAT_FRAME:AddMessage("|cff808080Custom Hit Sounds debug:|r " .. text)
	end
end

---------------------------------------------------------------------------
-- Sound channels
---------------------------------------------------------------------------

ns.CHANNELS = {
	{ key = "Master",   name = "Master (always heard)" },
	{ key = "SFX",      name = "Sound Effects (SFX)" },
	{ key = "Dialog",   name = "Dialog" },
	{ key = "Ambience", name = "Ambience" },
	{ key = "Music",    name = "Music" },
}

---------------------------------------------------------------------------
-- Built-in silly cartoon sound pack (Media\*.ogg)
---------------------------------------------------------------------------

ns.SFX_GROUPS = {
	{ key = "hits",   title = "Bonks & Hits" },
	{ key = "misses", title = "Misses, Dodges & Fails" },
	{ key = "bonus",  title = "Heals & Kills" },
}

ns.SILLY_SOUNDS = {
	-- Bonks & Hits
	{ key = "bonk",          group = "hits",   name = "Bonk",                file = "bonk.ogg" },
	{ key = "super_bonk",    group = "hits",   name = "Super Bonk",          file = "super_bonk.ogg" },
	{ key = "mega_pan",      group = "hits",   name = "Frying Pan Clang",    file = "mega_pan.ogg" },
	{ key = "slap",          group = "hits",   name = "Cartoon Slap",        file = "slap.ogg" },
	{ key = "squeaky_bonk",  group = "hits",   name = "Squeaky Hammer",      file = "squeaky_bonk.ogg" },
	{ key = "anvil_drop",    group = "hits",   name = "Anvil Drop",          file = "anvil_drop.ogg" },
	{ key = "pop",           group = "hits",   name = "Bubble Pop",          file = "pop.ogg" },

	-- Misses, Dodges & Fails
	{ key = "boing",         group = "misses", name = "Cartoon Boing",       file = "boing.ogg" },
	{ key = "sad_trombone",  group = "misses", name = "Sad Trombone",        file = "sad_trombone.ogg" },
	{ key = "slide_down",    group = "misses", name = "Slide Whistle Down",  file = "slide_down.ogg" },
	{ key = "slide_up",      group = "misses", name = "Slide Whistle Up",    file = "slide_up.ogg" },
	{ key = "whoosh_zip",    group = "misses", name = "Cartoon Zip",         file = "whoosh_zip.ogg" },
	{ key = "clown_honk",    group = "misses", name = "Clown Horn Honk",     file = "clown_honk.ogg" },
	{ key = "rubber_duck",   group = "misses", name = "Rubber Duck Squeak",  file = "rubber_duck.ogg" },
	{ key = "ricochet",      group = "misses", name = "Cartoon Ricochet",    file = "ricochet.ogg" },
	{ key = "coconut_block", group = "misses", name = "Coconut Clack",       file = "coconut_block.ogg" },
	{ key = "nope_buzz",     group = "misses", name = "Game Show Buzzer",    file = "nope_buzz.ogg" },
	{ key = "ouch_spring",   group = "misses", name = "Cartoon Ouch",        file = "ouch_spring.ogg" },

	-- Heals & Kills
	{ key = "sparkle_heal",  group = "bonus",  name = "Fairy Sparkle",       file = "sparkle_heal.ogg" },
	{ key = "angel_harp",    group = "bonus",  name = "Angel Harp Flourish", file = "angel_harp.ogg" },
	{ key = "victory_horn",  group = "bonus",  name = "Silly Fanfare",       file = "victory_horn.ogg" },
	{ key = "party_kazoo",   group = "bonus",  name = "Party Kazoo",         file = "party_kazoo.ogg" },
}

---------------------------------------------------------------------------
-- Combat event definitions
---------------------------------------------------------------------------

ns.EVENTS = {
	-- Outgoing (your current target)
	{ key = "hit",        group = "outgoing", label = "Normal hit",            help = "A normal damage hit on your current target." },
	{ key = "crit",       group = "outgoing", label = "Critical hit",          help = "A critical strike on your current target." },
	{ key = "miss",       group = "outgoing", label = "Miss",                  help = "An attack missed your current target." },
	{ key = "dodge",      group = "outgoing", label = "Target dodged",         help = "Your current target dodged an attack." },
	{ key = "parry",      group = "outgoing", label = "Target parried",        help = "Your current target parried an attack." },
	{ key = "block",      group = "outgoing", label = "Target blocked",        help = "Your current target blocked an attack." },
	{ key = "resist",     group = "outgoing", label = "Resist / Immune",       help = "An attack was resisted, absorbed, deflected, reflected, evaded, or your target was immune." },
	{ key = "glancing",   group = "outgoing", label = "Glancing blow",         help = "A glancing blow on your current target." },
	{ key = "heal",       group = "outgoing", label = "Heal (target)",         help = "A normal heal landing on your current target." },
	{ key = "healCrit",   group = "outgoing", label = "Critical heal (target)", help = "A critical heal landing on your current target." },
	{ key = "kill",       group = "outgoing", label = "Killing blow",          help = "You landed the killing blow on an enemy." },

	-- Incoming (on you)
	{ key = "inHit",      group = "incoming", label = "Hit taken",             help = "A normal damage hit you took." },
	{ key = "inCrit",     group = "incoming", label = "Crit taken",            help = "A critical strike you took." },
	{ key = "inMiss",     group = "incoming", label = "Enemy missed",          help = "An enemy attack missed you." },
	{ key = "inDodge",    group = "incoming", label = "You dodged",            help = "You dodged an incoming attack." },
	{ key = "inParry",    group = "incoming", label = "You parried",           help = "You parried an incoming attack." },
	{ key = "inBlock",    group = "incoming", label = "You blocked",           help = "You blocked an incoming attack." },
	{ key = "inResist",   group = "incoming", label = "You resisted / immune", help = "You resisted, absorbed, deflected, reflected, or were immune to an attack." },
	{ key = "inHeal",     group = "incoming", label = "Heal received",         help = "A normal heal you received." },
	{ key = "inHealCrit", group = "incoming", label = "Crit heal received",    help = "A critical heal you received." },
}

ns.EVENT_BY_KEY = {}
for _, info in ipairs(ns.EVENTS) do
	ns.EVENT_BY_KEY[info.key] = info
end

---------------------------------------------------------------------------
-- Saved settings defaults
---------------------------------------------------------------------------

ns.DEFAULT_EVENT_SOUNDS = {
	hit        = "sfx:bonk",
	crit       = "sfx:super_bonk",
	miss       = "sfx:boing",
	dodge      = "sfx:whoosh_zip",
	parry      = "sfx:ricochet",
	block      = "sfx:coconut_block",
	resist     = "sfx:clown_honk",
	glancing   = "sfx:squeaky_bonk",
	heal       = "none",
	healCrit   = "sfx:angel_harp",
	kill       = "sfx:victory_horn",

	inHit      = "none",
	inCrit     = "sfx:ouch_spring",
	inMiss     = "none",
	inDodge    = "sfx:slide_up",
	inParry    = "sfx:mega_pan",
	inBlock    = "sfx:coconut_block",
	inResist   = "none",
	inHeal     = "none",
	inHealCrit = "sfx:sparkle_heal",
}

ns.DEFAULTS = {
	dbVersion    = 3,
	enabled      = true,
	channel      = "Master",
	cooldownMs   = 150,
	inInstances  = true,
	inPvp        = true,
	minimap      = { hide = false, minimapPos = ns.MINIMAP_START_POS },
	events       = ns.DEFAULT_EVENT_SOUNDS,
	customSounds = {}, -- [slug] = { name = "Bonk", source = "bonk.mp3" }
}
