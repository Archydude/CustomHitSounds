-- Custom Hit Sounds
-- Plays customizable built-in or user-supplied sounds on combat hits, crits, misses,
-- dodges, parries, blocks, resists, heals, and killing blows.
--
-- Files, in load order (see the .toc):
--   Constants.lua  addon metadata, channels, game sound catalog, event definitions, defaults
--   Sounds.lua     custom sound library, random pools, and sound playback
--   Combat.lua     UNIT_COMBAT / PARTY_KILL classification, filters, and cooldown throttling
--   Minimap.lua    minimap button (LibDBIcon-1.0) and addon compartment entry
--   Options.lua    Esc > Options > AddOns > Custom Hit Sounds
--   Core.lua       SavedVariables loading, reset helpers, and slash commands

local ADDON_NAME, ns = ...

---------------------------------------------------------------------------
-- SavedVariables loading and defaults
---------------------------------------------------------------------------

local function deepCopy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for k, v in pairs(value) do out[k] = deepCopy(v) end
	return out
end

function ns.LoadSettings()
	local saved = type(CustomHitSoundsDB) == "table" and CustomHitSoundsDB or {}
	CustomHitSoundsDB = saved

	for key, defaultVal in pairs(ns.DEFAULTS) do
		if saved[key] == nil then
			saved[key] = deepCopy(defaultVal)
		end
	end

	-- Migrate older installs and drop removed keys.
	local prevVersion = tonumber(saved.dbVersion) or 1
	if prevVersion < 3 then
		saved.events = deepCopy(ns.DEFAULT_EVENT_SOUNDS)
	end
	if prevVersion < 4 then
		if saved.cooldownMs == 150 then
			saved.cooldownMs = 0
		end
		saved.dbVersion = 4
	end
	saved.outgoingSoloOnly = nil
	saved.onlyInCombat = nil
	saved.autoSyncFolders = nil

	-- Ensure nested tables exist and every known event key has a value.
	if type(saved.minimap) ~= "table" then
		saved.minimap = deepCopy(ns.DEFAULTS.minimap)
	end
	if saved.minimap.minimapPos == nil then
		saved.minimap.minimapPos = ns.MINIMAP_START_POS
	end
	if saved.minimap.hide == nil then
		saved.minimap.hide = false
	end

	if type(saved.events) ~= "table" then
		saved.events = deepCopy(ns.DEFAULT_EVENT_SOUNDS)
	else
		for eventKey, defaultSound in pairs(ns.DEFAULT_EVENT_SOUNDS) do
			local val = saved.events[eventKey]
			if val == nil then
				saved.events[eventKey] = defaultSound
			elseif type(val) == "string" and (val:sub(1, 5) == "pack:" or val:sub(1, 4) == "kit:" or val:sub(1, 6) == "media:") then
				saved.events[eventKey] = defaultSound
			elseif type(val) == "table" then
				local kept = {}
				for _, spec in ipairs(val) do
					if type(spec) == "string"
						and spec:sub(1, 5) ~= "pack:"
						and spec:sub(1, 4) ~= "kit:"
						and spec:sub(1, 6) ~= "media:" then
						kept[#kept + 1] = spec
					end
				end
				if #kept == 0 then
					saved.events[eventKey] = defaultSound
				elseif #kept == 1 then
					saved.events[eventKey] = kept[1]
				else
					saved.events[eventKey] = kept
				end
			end
		end
	end

	if type(saved.customSounds) ~= "table" then
		saved.customSounds = {}
	else
		for slug, entry in pairs(saved.customSounds) do
			if type(entry) ~= "table" or type(entry.name) ~= "string" or type(entry.source) ~= "string" then
				saved.customSounds[slug] = nil
			end
		end
	end

	ns.db = saved
end

---------------------------------------------------------------------------
-- Settings actions
---------------------------------------------------------------------------

function ns.SetEnabled(enabled, announce)
	ns.db.enabled = enabled and true or false
	ns.Combat.UpdateRegistration()
	ns.Sounds.SyncGameMutes()
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh("enabled") end
	if announce then
		ns.Print(ns.db.enabled and "enabled." or "muted. Type |cffffff00/chs on|r to unmute.")
	end
end

function ns.MuteAllEvents()
	for _, info in ipairs(ns.EVENTS) do
		ns.db.events[info.key] = "none"
	end
	ns.Sounds.SyncGameMutes()
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh("events") end
	ns.Print("all combat events set to No sound.")
end

function ns.ResetDefaults()
	local keptCustom = ns.db.customSounds
	local keptMinimap = ns.db.minimap
	for key, val in pairs(ns.DEFAULTS) do
		ns.db[key] = deepCopy(val)
	end
	ns.db.customSounds = keptCustom
	ns.db.minimap = keptMinimap
	ns.Combat.ResetCooldowns()
	ns.Combat.UpdateRegistration()
	ns.Sounds.SyncGameMutes()
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
	ns.Print("reset to default sounds and playback settings (custom sounds kept).")
end

---------------------------------------------------------------------------
-- Startup
---------------------------------------------------------------------------

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:SetScript("OnEvent", function(self, _, name)
	if name ~= ADDON_NAME then return end
	self:UnregisterEvent("ADDON_LOADED")
	ns.LoadSettings()
	ns.Options.Create()
	ns.MinimapButton.Create()
	ns.Combat.UpdateRegistration()
	ns.Sounds.SyncGameMutes()
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local function printHelp()
	ns.Print("commands:")
	print("  |cffffff00/chs|r — open options")
	print("  |cffffff00/chs on|r / |cffffff00off|r / |cffffff00toggle|r — enable or mute combat sounds")
	print("  |cffffff00/chs test [event]|r — test a sound (default: crit)")
	print("  |cffffff00/chs add <name> <file-or-id>|r — add a custom sound (e.g. /chs add Nani nani.mp3)")
	print("  |cffffff00/chs minimap|r — show or hide the minimap button")
	print("  |cffffff00/chs debug|r — print live combat events in chat")
end

SLASH_CUSTOMHITSOUNDS1 = "/customhitsounds"
SLASH_CUSTOMHITSOUNDS2 = "/chs"
SlashCmdList.CUSTOMHITSOUNDS = function(raw)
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
		ns.SetEnabled(not ns.db.enabled, true)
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
