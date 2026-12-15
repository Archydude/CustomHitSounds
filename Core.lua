-- Custom Hit Sounds
-- Plays customizable built-in or user-supplied sounds on combat hits, crits, misses,
-- dodges, parries, blocks, resists, heals, and killing blows.
--
-- Files, in load order (see the .toc):
--   Constants.lua     addon metadata, channels, built-in sound catalog, events, defaults
--   GameMuteData.lua  default game weapon sound FileDataIDs for optional muting
--   Sounds.lua        custom sound library, random pools, playback, and game sound muting
--   Combat.lua        UNIT_COMBAT / PARTY_KILL classification, filters, and cooldowns
--   Profiles.lua      profile creation, copying, renaming, deletion, and dialogs
--   Minimap.lua       minimap button (LibDBIcon-1.0) and addon compartment entry
--   Options.lua       Esc > Options > AddOns > Custom Hit Sounds
--   Core.lua          SavedVariables migration, character profile loading, slash commands

local ADDON_NAME, ns = ...

---------------------------------------------------------------------------
-- Active state helpers
---------------------------------------------------------------------------

function ns.IsEnabled()
	return (ns.char and ns.char.enabled) and true or false
end

function ns.ActiveProfileName()
	return (ns.char and ns.char.profile) or ns.DEFAULT_PROFILE
end

---------------------------------------------------------------------------
-- SavedVariables loading, migration, and character resolution
---------------------------------------------------------------------------

local legacyEnabled = nil

-- The saved characters called `name` that have a realm in their key: one's key, and how many.
local function savedAs(chars, name)
	local found, count = nil, 0
	for key in pairs(chars) do
		if key:match("^([^%-]*)%-.+$") == name then found, count = key, count + 1 end
	end
	return found, count
end

-- This character's key in `chars`, "Name-Realm". Handles both Retail ("Name-Realm") and
-- WoW Forever ("First Last-Realm" and sessions where GetRealmName() is empty).
local function resolveChar(chars)
	local first, last
	if UnitName then
		first, last = UnitName("player")
		first = ns.Plain(first)
		last = ns.Plain(last)
	end
	first = (type(first) == "string" and first ~= "") and first or (UNKNOWN or "Unknown")
	local name = (type(last) == "string" and last ~= "") and (first .. " " .. last) or first
	local realm = GetRealmName and ns.Plain(GetRealmName()) or ""
	if type(realm) ~= "string" then realm = "" end
	local key, realmless = name .. "-" .. realm, name .. "-"

	if realm ~= "" then
		if chars[realmless] then
			chars[key] = chars[key] or chars[realmless]
			chars[realmless] = nil
		end
		return key
	end

	local found, count = savedAs(chars, name)
	if count == 1 then return found end
	return key
end

local function loadGlobal()
	local saved = type(CustomHitSoundsDB) == "table" and CustomHitSoundsDB or {}
	CustomHitSoundsDB = saved

	-- Migrate flat pre-profile settings (dbVersion <= 4) into the "Default" profile.
	local hasFlatSettings = saved.profiles == nil and (
		saved.events ~= nil or saved.channel ~= nil or saved.cooldownMs ~= nil
		or saved.muteGameHits ~= nil or saved.inInstances ~= nil or saved.inPvp ~= nil
		or saved.enabled ~= nil or saved.dbVersion ~= nil
	)
	if hasFlatSettings then
		local prevVersion = tonumber(saved.dbVersion) or 1
		local oldProfile = {}
		for key in pairs(ns.PROFILE_DEFAULTS) do
			oldProfile[key], saved[key] = saved[key], nil
		end
		if prevVersion < 3 then
			oldProfile.events = ns.Copy(ns.DEFAULT_EVENT_SOUNDS)
		end
		if prevVersion < 4 and oldProfile.cooldownMs == 150 then
			oldProfile.cooldownMs = 0
		end
		if saved.enabled ~= nil then
			legacyEnabled = saved.enabled ~= false
			saved.enabled = nil
		end
		saved.outgoingSoloOnly = nil
		saved.onlyInCombat = nil
		saved.autoSyncFolders = nil

		saved.profiles = { [ns.DEFAULT_PROFILE] = oldProfile }
		saved.chars = type(saved.chars) == "table" and saved.chars or {}
		saved.dbVersion = ns.DB_VERSION
	end

	for key, defaultVal in pairs(ns.GLOBAL_DEFAULTS) do
		if saved[key] == nil then
			saved[key] = ns.Copy(defaultVal)
		end
	end
	saved.dbVersion = ns.DB_VERSION

	-- Clean minimap settings.
	if type(saved.minimap) ~= "table" then
		saved.minimap = ns.Copy(ns.GLOBAL_DEFAULTS.minimap)
	end
	if saved.minimap.minimapPos == nil then
		saved.minimap.minimapPos = ns.MINIMAP_START_POS
	end
	if saved.minimap.hide == nil then
		saved.minimap.hide = false
	end

	-- Clean shared custom sounds library.
	if type(saved.customSounds) ~= "table" then
		saved.customSounds = {}
	else
		for slug, entry in pairs(saved.customSounds) do
			if type(entry) ~= "table" or type(entry.name) ~= "string" or type(entry.source) ~= "string" then
				saved.customSounds[slug] = nil
			end
		end
	end

	-- Clean profiles and guarantee at least one exists.
	if type(saved.profiles) ~= "table" then
		saved.profiles = {}
	end
	for name, profile in pairs(saved.profiles) do
		if type(name) ~= "string" or name == "" then
			saved.profiles[name] = nil
		else
			saved.profiles[name] = ns.CleanProfile(profile)
		end
	end
	if not next(saved.profiles) then
		saved.profiles[ns.DEFAULT_PROFILE] = ns.NewProfileSettings()
	end

	if type(saved.chars) ~= "table" then
		saved.chars = {}
	end

	ns.global = saved
end

local function loadChar()
	if not ns.global then loadGlobal() end
	local saved = ns.global
	ns.CHAR_KEY = resolveChar(saved.chars)
	saved.chars[ns.CHAR_KEY] = type(saved.chars[ns.CHAR_KEY]) == "table" and saved.chars[ns.CHAR_KEY] or {}
	local char = saved.chars[ns.CHAR_KEY]

	if legacyEnabled ~= nil then
		char.enabled = legacyEnabled
		legacyEnabled = nil
	end
	for key, defaultVal in pairs(ns.CHAR_DEFAULTS) do
		if char[key] == nil then
			char[key] = ns.Copy(defaultVal)
		end
	end

	if not saved.profiles[char.profile] then
		char.profile = ns.FallbackProfile()
	end

	ns.char = char
	ns.db = saved.profiles[char.profile]
end

-- Loads global and active character settings (also called directly by unit tests).
function ns.LoadSettings()
	loadGlobal()
	loadChar()
end

---------------------------------------------------------------------------
-- Settings actions
---------------------------------------------------------------------------

function ns.SetEnabled(enabled, announce)
	if not ns.char then return end
	ns.char.enabled = enabled and true or false
	ns.Combat.UpdateRegistration()
	ns.Sounds.SyncGameMutes()
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh("enabled") end
	if announce then
		ns.Print(ns.char.enabled and "enabled." or "muted. Type |cffffff00/chs on|r to unmute.")
	end
end

function ns.MuteAllEvents()
	if not (ns.db and ns.db.events) then return end
	for _, info in ipairs(ns.EVENTS) do
		ns.db.events[info.key] = "none"
	end
	ns.Sounds.SyncGameMutes()
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh("events") end
	ns.Print("all combat events in profile \"" .. ns.ActiveProfileName() .. "\" set to No sound.")
end

function ns.ResetDefaults()
	local name = ns.ActiveProfileName()
	local fresh = ns.NewProfileSettings()
	ns.global.profiles[name] = fresh
	ns.db = fresh
	ns.Combat.ResetCooldowns()
	ns.Combat.UpdateRegistration()
	ns.Sounds.SyncGameMutes()
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
	ns.Print("profile \"" .. name .. "\" reset to default sounds and playback settings (custom sounds and other profiles kept).")
end

---------------------------------------------------------------------------
-- Startup
---------------------------------------------------------------------------

local started = false

local function finishStartup()
	if started or not ns.global then return end
	started = true
	loadChar()
	ns.Options.Create()
	ns.MinimapButton.Create()
	ns.Combat.UpdateRegistration()
	ns.Sounds.SyncGameMutes()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" then
		if name ~= ADDON_NAME then return end
		self:UnregisterEvent("ADDON_LOADED")
		loadGlobal()
		if IsLoggedIn and IsLoggedIn() then
			self:UnregisterEvent("PLAYER_LOGIN")
			finishStartup()
		end
	elseif event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		finishStartup()
	end
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local function printHelp()
	ns.Print("commands:")
	print("  |cffffff00/chs|r — open options")
	print("  |cffffff00/chs on|r / |cffffff00off|r / |cffffff00toggle|r — enable or mute combat sounds")
	print("  |cffffff00/chs profile [name]|r — show profiles or switch this character's profile")
	print("  |cffffff00/chs test [event]|r — test a sound (default: crit)")
	print("  |cffffff00/chs add <name> <file-or-id>|r — add a custom sound (e.g. /chs add Nani nani.mp3)")
	print("  |cffffff00/chs minimap|r — show or hide the minimap button")
	print("  |cffffff00/chs debug|r — print live combat events in chat")
end

local function handleProfileCommand(rest)
	local target = strtrim(rest or "")
	if target == "" then
		ns.Print("this character uses the profile \"" .. ns.ActiveProfileName()
			.. "\". Profiles: " .. table.concat(ns.ProfileNames(), ", ") .. ".")
		return
	end
	local match = ns.FindProfile(target)
	if match then
		ns.UseProfile(match)
		ns.Print("this character uses the profile \"" .. match .. "\" now.")
		return
	end
	ns.Print("there's no profile called \"" .. target .. "\". Create one in /chs.")
end

SLASH_CUSTOMHITSOUNDS1 = "/customhitsounds"
SLASH_CUSTOMHITSOUNDS2 = "/chs"
SlashCmdList.CUSTOMHITSOUNDS = function(raw)
	if not ns.db then return end
	local msg = strtrim(raw or "")
	if msg == "" then
		ns.OpenOptions()
		return
	end

	local cmd, rest = msg:match("^(%S+)%s*(.*)$")
	local lower = cmd and cmd:lower() or ""

	if lower == "on" or lower == "enable" then
		ns.SetEnabled(true, true)
	elseif lower == "off" or lower == "mute" or lower == "disable" then
		ns.SetEnabled(false, true)
	elseif lower == "toggle" then
		ns.SetEnabled(not ns.IsEnabled(), true)
	elseif lower == "profile" or lower == "profiles" then
		handleProfileCommand(rest)
	elseif lower == "minimap" then
		ns.MinimapButton.Toggle()
	elseif lower == "debug" then
		ns.debug = not ns.debug
		ns.Print("debug output " .. (ns.debug and "on (combat events will print in chat)." or "off."))
	elseif lower == "test" then
		local target = strtrim(rest or "")
		if target == "" then target = "crit" end
		local info = ns.EVENT_BY_KEY[target]
		if not info then
			ns.Print("unknown event \"" .. target .. "\". Try crit, hit, miss, dodge, parry, kill, inCrit, etc.")
			return
		end
		local pool = ns.Sounds.EventPool(target)
		if #pool == 0 then
			ns.Print(info.label .. " has no sound assigned.")
			return
		end
		local ok, spec, err = ns.Sounds.PlayEvent(target)
		if ok then
			ns.Print("played " .. ns.Sounds.SpecLabel(spec) .. " (" .. info.label .. ").")
		elseif err then
			ns.Print(err)
		end
	elseif lower == "add" then
		local soundName, source = (rest or ""):match("^(%S+)%s+(.+)$")
		if not soundName or not source then
			ns.Print("usage: /chs add <name> <file-or-id> (for example: /chs add Bonk bonk.mp3)")
			return
		end
		local spec, err = ns.Sounds.AddCustom(soundName, source)
		if not spec then
			ns.Print(err)
			return
		end
		local ok, playErr = ns.Sounds.PlaySpec(spec)
		if ok then
			ns.Print("added custom sound \"" .. soundName .. "\" and played it.")
		else
			ns.Print("added custom sound \"" .. soundName .. "\". " .. (playErr or ""))
		end
		if ns.Options and ns.Options.Refresh then
			ns.Options.Refresh("custom")
			ns.Options.Refresh("events")
		end
	else
		printHelp()
	end
end
