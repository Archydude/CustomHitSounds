-- Custom Hit Sounds: sound catalog, custom sound library, random pools, and playback.
-- Supports four sound sources via unified spec strings:
--   "none"          silent
--   "sfx:<key>"     built-in silly cartoon sound shipped in Media\
--   "custom:<slug>" user-registered .ogg/.mp3 file, SoundKit ID, or FileDataID
--   "lsm:<name>"    sound registered in LibSharedMedia-3.0 by another addon

local _, ns = ...

local Sounds = {}
ns.Sounds = Sounds

local SFX_PREFIX = "sfx:"
local CUSTOM_PREFIX = "custom:"
local LSM_PREFIX = "lsm:"

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)

-- Built-in silly cartoon sounds indexed by spec and group.
local SFX_BY_SPEC = {}
local SFX_BY_GROUP = {}
for _, entry in ipairs(ns.SILLY_SOUNDS or {}) do
	local spec = SFX_PREFIX .. entry.key
	local item = {
		spec = spec,
		key = entry.key,
		group = entry.group,
		name = entry.name,
		path = ns.MEDIA_FOLDER .. entry.file,
	}
	SFX_BY_SPEC[spec] = item
	local list = SFX_BY_GROUP[entry.group]
	if not list then
		list = {}
		SFX_BY_GROUP[entry.group] = list
	end
	list[#list + 1] = item
end

function Sounds.SfxList(groupKey)
	return SFX_BY_GROUP[groupKey] or {}
end

function Sounds.IsValidSfxSpec(spec)
	return SFX_BY_SPEC[spec] ~= nil
end

---------------------------------------------------------------------------
-- SharedMedia sounds
---------------------------------------------------------------------------

function Sounds.SharedList()
	if not LSM then return {} end
	local out = {}
	for _, name in ipairs(LSM:List("sound")) do
		if name ~= "None" then out[#out + 1] = name end
	end
	return out
end

function Sounds.SharedSpec(name)
	return LSM_PREFIX .. name
end

---------------------------------------------------------------------------
-- Custom sound parsing and management
---------------------------------------------------------------------------

-- Parses what the user typed as a custom sound source:
--   "8959" or "kit:8959"       -> SoundKit ID
--   "fileid:567478"            -> FileDataID
--   "bonk.mp3" / "bonk.ogg"    -> Interface\AddOns\CustomHitSoundsMedia\bonk.mp3
--   "Interface\AddOns\..."     -> full path (normalized to backslashes)
-- Returns parsed table on success, or nil and a plain-English error message.
function Sounds.ParseCustomSource(raw)
	local text = strtrim(tostring(raw or ""))
	if text == "" then
		return nil, "Enter a filename (like bonk.mp3) or a sound ID (like 8959)."
	end

	local numOnly = text:match("^(%d+)$")
	if numOnly then
		local id = tonumber(numOnly)
		return { kind = "soundkit", id = id, display = "SoundKit " .. id }
	end

	local kitNum = text:match("^[Ss][Oo][Uu][Nn][Dd][Kk][Ii][Tt]:(%d+)$")
		or text:match("^[Kk][Ii][Tt]:(%d+)$")
	if kitNum then
		local id = tonumber(kitNum)
		return { kind = "soundkit", id = id, display = "SoundKit " .. id }
	end

	local fileNum = text:match("^[Ff][Ii][Ll][Ee][Ii][Dd]:(%d+)$")
	if fileNum then
		local id = tonumber(fileNum)
		return { kind = "fileid", id = id, display = "FileDataID " .. id }
	end

	local normalized = text:gsub("/", "\\")
	local lower = normalized:lower()
	if lower:match("%.wav$") then
		return nil, "WoW only plays .ogg and .mp3 files (not .wav). Convert the file to .ogg or .mp3 first."
	end
	if not (lower:match("%.ogg$") or lower:match("%.mp3$")) then
		return nil, "Include the .ogg or .mp3 extension (for example: bonk.mp3), or enter a numeric sound ID."
	end

	local fullPath
	if lower:match("^interface\\") then
		fullPath = normalized
	else
		fullPath = ns.CUSTOM_FOLDER .. normalized:gsub("^\\+", "")
	end

	return { kind = "file", path = fullPath, display = normalized }
end

function Sounds.MakeSlug(name)
	local clean = strtrim(tostring(name or "")):lower()
	clean = clean:gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
	if clean == "" then return nil end
	return clean
end

function Sounds.CustomSpec(slug)
	return CUSTOM_PREFIX .. slug
end

local function customTable()
	return ns.global and ns.global.customSounds
end

-- Adds or updates a custom sound entry in ns.global.customSounds (shared across all profiles).
-- Returns spec, nil on success, or nil, errorMessage on failure.
function Sounds.AddCustom(name, source)
	local cleanName = strtrim(tostring(name or ""))
	if cleanName == "" then
		return nil, "Give the sound a short name first (for example: Bonk)."
	end
	local parsed, err = Sounds.ParseCustomSource(source)
	if not parsed then return nil, err end

	local slug = Sounds.MakeSlug(cleanName)
	if not slug then
		return nil, "The name needs at least one letter or number."
	end

	local customs = customTable()
	if not customs then return nil, "Settings are not loaded yet." end
	customs[slug] = {
		name = cleanName,
		source = strtrim(tostring(source)),
	}
	return Sounds.CustomSpec(slug), nil
end

local function clearCustomFromEvents(events, targetSpec)
	if type(events) ~= "table" then return end
	for eventKey, value in pairs(events) do
		if value == targetSpec then
			events[eventKey] = "none"
		elseif type(value) == "table" then
			local kept = {}
			for _, spec in ipairs(value) do
				if spec ~= targetSpec then kept[#kept + 1] = spec end
			end
			if #kept == 0 then
				events[eventKey] = "none"
			elseif #kept == 1 then
				events[eventKey] = kept[1]
			else
				events[eventKey] = kept
			end
		end
	end
end

-- Removes a custom sound and clears any event references pointing to it across all profiles.
function Sounds.RemoveCustom(slug)
	local customs = customTable()
	if not (customs and customs[slug]) then return false end
	customs[slug] = nil
	local targetSpec = Sounds.CustomSpec(slug)
	if ns.global and type(ns.global.profiles) == "table" then
		for _, profile in pairs(ns.global.profiles) do
			clearCustomFromEvents(profile.events, targetSpec)
		end
	elseif ns.db and ns.db.events then
		clearCustomFromEvents(ns.db.events, targetSpec)
	end
	Sounds.SyncGameMutes()
	return true
end

-- Returns custom sounds sorted alphabetically by display name.
function Sounds.SortedCustom()
	local out = {}
	local customs = customTable()
	if not customs then return out end
	for slug, entry in pairs(customs) do
		if type(entry) == "table" and type(entry.name) == "string" and type(entry.source) == "string" then
			local parsed = Sounds.ParseCustomSource(entry.source)
			out[#out + 1] = {
				slug = slug,
				spec = Sounds.CustomSpec(slug),
				name = entry.name,
				source = entry.source,
				display = parsed and parsed.display or entry.source,
			}
		end
	end
	table.sort(out, function(a, b)
		local al, bl = a.name:lower(), b.name:lower()
		if al ~= bl then return al < bl end
		return a.slug < b.slug
	end)
	return out
end

---------------------------------------------------------------------------
-- Labels and pool helpers
---------------------------------------------------------------------------

function Sounds.SpecLabel(spec)
	if not spec or spec == "none" then return "No sound" end
	if SFX_BY_SPEC[spec] then return SFX_BY_SPEC[spec].name end
	if spec:sub(1, #CUSTOM_PREFIX) == CUSTOM_PREFIX then
		local slug = spec:sub(#CUSTOM_PREFIX + 1)
		local customs = customTable()
		local entry = customs and customs[slug]
		if entry then return entry.name end
		return "Missing custom sound"
	end
	if spec:sub(1, #LSM_PREFIX) == LSM_PREFIX then
		return spec:sub(#LSM_PREFIX + 1)
	end
	return spec
end

-- Returns an array of active sound specs for an event (empty table if silent).
function Sounds.EventPool(eventKey)
	local val = ns.db and ns.db.events and ns.db.events[eventKey]
	if not val or val == "none" then return {} end
	if type(val) == "string" then return { val } end
	if type(val) == "table" then
		local out = {}
		for _, spec in ipairs(val) do
			if type(spec) == "string" and spec ~= "" and spec ~= "none" then
				out[#out + 1] = spec
			end
		end
		return out
	end
	return {}
end

function Sounds.IsInPool(eventKey, spec)
	for _, s in ipairs(Sounds.EventPool(eventKey)) do
		if s == spec then return true end
	end
	return false
end

function Sounds.SetEventSound(eventKey, spec)
	if not (ns.db and ns.db.events) then return end
	ns.db.events[eventKey] = (spec and spec ~= "") and spec or "none"
	Sounds.SyncGameMutes()
end

-- Toggles a sound inside an event's random pool.
function Sounds.TogglePoolSound(eventKey, spec)
	if not (ns.db and ns.db.events) or not spec or spec == "none" then return end
	local pool = Sounds.EventPool(eventKey)
	local found = false
	local nextPool = {}
	for _, s in ipairs(pool) do
		if s == spec then
			found = true
		else
			nextPool[#nextPool + 1] = s
		end
	end
	if not found then nextPool[#nextPool + 1] = spec end
	if #nextPool == 0 then
		ns.db.events[eventKey] = "none"
	elseif #nextPool == 1 then
		ns.db.events[eventKey] = nextPool[1]
	else
		ns.db.events[eventKey] = nextPool
	end
	Sounds.SyncGameMutes()
end

function Sounds.EventLabel(eventKey)
	local pool = Sounds.EventPool(eventKey)
	if #pool == 0 then return "No sound" end
	if #pool == 1 then return Sounds.SpecLabel(pool[1]) end
	return "Random (" .. #pool .. " sounds)"
end

---------------------------------------------------------------------------
-- Playback
---------------------------------------------------------------------------

local lastPicked = {} -- [eventKey] = last spec played from a random pool

-- Plays a single sound spec. Returns willPlay (boolean), detail (string or nil).
function Sounds.PlaySpec(spec, channelOverride)
	if not spec or spec == "none" then return false, nil end
	local channel = channelOverride or (ns.db and ns.db.channel) or "Master"

	local sfx = SFX_BY_SPEC[spec]
	if sfx then
		local ok = PlaySoundFile(sfx.path, channel)
		if not ok then
			return false, "Could not play \"" .. sfx.name
				.. "\". Restart WoW if you just installed or updated the addon."
		end
		return true, nil
	end

	if spec:sub(1, #CUSTOM_PREFIX) == CUSTOM_PREFIX then
		local slug = spec:sub(#CUSTOM_PREFIX + 1)
		local customs = customTable()
		local entry = customs and customs[slug]
		if not entry then
			return false, "That custom sound was removed."
		end
		local parsed, err = Sounds.ParseCustomSource(entry.source)
		if not parsed then return false, err end
		if parsed.kind == "soundkit" then
			local ok = PlaySound(parsed.id, channel)
			if not ok then
				return false, "Game could not play SoundKit ID " .. parsed.id .. "."
			end
			return true, nil
		elseif parsed.kind == "fileid" then
			local ok = PlaySoundFile(parsed.id, channel)
			if not ok then
				return false, "Game could not play FileDataID " .. parsed.id .. "."
			end
			return true, nil
		elseif parsed.kind == "file" then
			local ok = PlaySoundFile(parsed.path, channel)
			if not ok then
				return false, "Could not play \"" .. parsed.path
					.. "\". Check the filename (.ogg or .mp3) and restart WoW if you just added the file."
			end
			return true, nil
		end
	end

	if spec:sub(1, #LSM_PREFIX) == LSM_PREFIX then
		local name = spec:sub(#LSM_PREFIX + 1)
		local file = LSM and LSM:Fetch("sound", name, true)
		if not file then
			return false, "Shared sound \"" .. name .. "\" is not available."
		end
		local ok = PlaySoundFile(file, channel)
		return ok and true or false, nil
	end

	return false, nil
end

-- Picks one sound for `eventKey` (avoiding immediate repeats in random pools) and plays it.
-- Returns willPlay (boolean), pickedSpec (string or nil), err (string or nil).
function Sounds.PlayEvent(eventKey)
	local pool = Sounds.EventPool(eventKey)
	if #pool == 0 then return false, nil, nil end

	local picked
	if #pool == 1 then
		picked = pool[1]
	else
		local prev = lastPicked[eventKey]
		local idx = math.random(1, #pool)
		if pool[idx] == prev then
			idx = (idx % #pool) + 1
		end
		picked = pool[idx]
		lastPicked[eventKey] = picked
	end

	local ok, err = Sounds.PlaySpec(picked)
	return ok, picked, err
end

---------------------------------------------------------------------------
-- Muting default WoW weapon hit/crit/parry/block/miss sounds when replaced
---------------------------------------------------------------------------

local MUTE_CATEGORY_EVENTS = {
	hit   = { "hit", "inHit", "glancing" },
	crit  = { "crit", "inCrit" },
	parry = { "parry", "inParry" },
	block = { "block", "inBlock" },
	miss  = { "miss", "dodge", "inMiss", "inDodge" },
}

local mutedFiles = {} -- [fileDataID] = true

local function categoryHasSound(category)
	local keys = MUTE_CATEGORY_EVENTS[category]
	if not keys then return false end
	for _, key in ipairs(keys) do
		if #Sounds.EventPool(key) > 0 then return true end
	end
	return false
end

-- Mutes default game weapon sounds for every category that currently has a custom sound
-- assigned (while enabled and muteGameHits is on), and unmutes anything no longer active.
function Sounds.SyncGameMutes()
	if not (MuteSoundFile and UnmuteSoundFile and ns.GAME_MUTE_FILES) then return 0 end

	local want = {}
	if ns.IsEnabled() and ns.db and ns.db.muteGameHits then
		for category, ids in pairs(ns.GAME_MUTE_FILES) do
			if categoryHasSound(category) then
				for _, id in ipairs(ids) do
					want[id] = true
				end
			end
		end
	end

	for id in pairs(mutedFiles) do
		if not want[id] then
			UnmuteSoundFile(id)
			mutedFiles[id] = nil
		end
	end

	local count = 0
	for id in pairs(want) do
		if not mutedFiles[id] then
			MuteSoundFile(id)
			mutedFiles[id] = true
		end
		count = count + 1
	end
	return count
end
