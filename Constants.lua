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
	{ key = "arnold", title = "Arnold Voice Pack" },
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

	-- Arnold Voice Pack (original impressions voiced by Ashalar)
	{ key = "arnold_uaaagh",         group = "arnold", name = "Arnold: AAAUUUGHHH!",                    file = "arnold_uaaagh.ogg" },
	{ key = "arnold_get_down",       group = "arnold", name = "Arnold: Get down!",                      file = "arnold_get_down.ogg" },
	{ key = "arnold_get_down_now",   group = "arnold", name = "Arnold: Get down, get down now!",        file = "arnold_get_down_now.ogg" },
	{ key = "arnold_choppa",         group = "arnold", name = "Arnold: Get to the choppa!",             file = "arnold_choppa.ogg" },
	{ key = "arnold_choppa_go",      group = "arnold", name = "Arnold: Get to the CHOPPA! (yell)",      file = "arnold_choppa_go.ogg" },
	{ key = "arnold_choppa_kindly",  group = "arnold", name = "Arnold: Kindly move to the choppa",      file = "arnold_choppa_kindly.ogg" },
	{ key = "arnold_choppa_jump",    group = "arnold", name = "Arnold: Jump, get down from the choppa", file = "arnold_choppa_jump.ogg" },
	{ key = "arnold_hasta1",         group = "arnold", name = "Arnold: Hasta la vista, baby!",          file = "arnold_hasta1.ogg" },
	{ key = "arnold_hasta2",         group = "arnold", name = "Arnold: Hasta la vista, baby! (2)",      file = "arnold_hasta2.ogg" },
	{ key = "arnold_ill_be_back",    group = "arnold", name = "Arnold: I'll be back",                   file = "arnold_ill_be_back.ogg" },
	{ key = "arnold_huagh_back",     group = "arnold", name = "Arnold: Huagh! I'll be back",            file = "arnold_huagh_back.ogg" },
	{ key = "arnold_maybe_back",     group = "arnold", name = "Arnold: Maybe I'll be back, maybe not",  file = "arnold_maybe_back.ogg" },
	{ key = "arnold_do_it",          group = "arnold", name = "Arnold: Come on, do it, do it now!",     file = "arnold_do_it.ogg" },
	{ key = "arnold_do_it_now",      group = "arnold", name = "Arnold: Do it! Do it now!",              file = "arnold_do_it_now.ogg" },
	{ key = "arnold_hit_it_now",     group = "arnold", name = "Arnold: Hit it now! Do it!",             file = "arnold_hit_it_now.ogg" },
	{ key = "arnold_polite_hit",     group = "arnold", name = "Arnold: Asking politely, hit it",        file = "arnold_polite_hit.ogg" },
	{ key = "arnold_come_on",        group = "arnold", name = "Arnold: Come on, augh!",                 file = "arnold_come_on.ogg" },
	{ key = "arnold_bleed_kill",     group = "arnold", name = "Arnold: If it bleeds, we can kill it",   file = "arnold_bleed_kill.ogg" },
	{ key = "arnold_crush",          group = "arnold", name = "Arnold: Crush your enemies!",            file = "arnold_crush.ogg" },
	{ key = "arnold_kill_last",      group = "arnold", name = "Arnold: I lied",                         file = "arnold_kill_last.ogg" },
	{ key = "arnold_no",             group = "arnold", name = "Arnold: NO! NAAA!",                      file = "arnold_no.ogg" },
	{ key = "arnold_no_scream",      group = "arnold", name = "Arnold: AAH-NOOO!",                      file = "arnold_no_scream.ogg" },
	{ key = "arnold_cookie",         group = "arnold", name = "Arnold: Put that cookie down!",          file = "arnold_cookie.ogg" },
	{ key = "arnold_tickles",        group = "arnold", name = "Arnold: Heh, that tickles!",             file = "arnold_tickles.ogg" },
	{ key = "arnold_get_back",       group = "arnold", name = "Arnold: Get back here!",                 file = "arnold_get_back.ogg" },
	{ key = "arnold_why_running",    group = "arnold", name = "Arnold: Hey! Why are you running?",      file = "arnold_why_running.ogg" },
	{ key = "arnold_thank_you",      group = "arnold", name = "Arnold: Thank you!",                     file = "arnold_thank_you.ogg" },
	{ key = "arnold_who_daddy",      group = "arnold", name = "Arnold: Who is your daddy?",             file = "arnold_who_daddy.ogg" },
	{ key = "arnold_duck",           group = "arnold", name = "Arnold: Make like a duck and... duck",   file = "arnold_duck.ogg" },
	{ key = "arnold_ed_boy",         group = "arnold", name = "Arnold: Life has many doors, Ed-boy",    file = "arnold_ed_boy.ogg" },
	{ key = "arnold_nipples",        group = "arnold", name = "Arnold: My nipples are very sensitive",  file = "arnold_nipples.ogg" },
	{ key = "arnold_braunschweiger", group = "arnold", name = "Arnold: Arnold Braunschweiger!",         file = "arnold_braunschweiger.ogg" },
	{ key = "arnold_party",          group = "arnold", name = "Arnold: See you at the party!",          file = "arnold_party.ogg" },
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
	hit        = "none",
	crit       = "none",
	miss       = "none",
	dodge      = "none",
	parry      = "none",
	block      = "none",
	resist     = "none",
	glancing   = "none",
	heal       = "none",
	healCrit   = "none",
	kill       = "none",

	inHit      = "none",
	inCrit     = "none",
	inMiss     = "none",
	inDodge    = "none",
	inParry    = "none",
	inBlock    = "none",
	inResist   = "none",
	inHeal     = "none",
	inHealCrit = "none",
}

ns.DEFAULT_PROFILE = "Default"
ns.DB_VERSION = 5

-- Per-profile settings (each character picks one profile; characters can share a profile).
ns.PROFILE_DEFAULTS = {
	channel      = "Master",
	cooldownMs   = 0,
	muteGameHits = true,
	inInstances  = true,
	inPvp        = true,
	events       = ns.DEFAULT_EVENT_SOUNDS,
}

-- Per-character settings.
ns.CHAR_DEFAULTS = {
	profile = ns.DEFAULT_PROFILE,
	enabled = true,
}

-- Account-wide settings (custom sounds and minimap button are shared across all profiles).
ns.GLOBAL_DEFAULTS = {
	dbVersion    = ns.DB_VERSION,
	profiles     = {}, -- [name] = profile settings
	chars        = {}, -- ["Name-Realm"] = { profile = "Default", enabled = true }
	minimap      = { hide = false, minimapPos = ns.MINIMAP_START_POS },
	customSounds = {}, -- [slug] = { name = "Bonk", source = "bonk.mp3" }
}
