-- Custom Hit Sounds: profile management and dialogs.
-- A profile holds all 20 combat event sound assignments and playback/filter settings.
-- Each character chooses one profile (characters can share a profile), while custom
-- sounds and minimap button position stay shared across all profiles.

local _, ns = ...

local MAX_NAME = 32

function ns.Copy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for k, v in pairs(value) do out[k] = ns.Copy(v) end
	return out
end

function ns.NewProfileSettings()
	return ns.Copy(ns.PROFILE_DEFAULTS)
end

-- Fills missing keys in a profile, drops removed/unknown keys, and removes deprecated specs.
function ns.CleanProfile(profile)
	if type(profile) ~= "table" then return ns.NewProfileSettings() end

	for key, defaultVal in pairs(ns.PROFILE_DEFAULTS) do
		if profile[key] == nil then
			profile[key] = ns.Copy(defaultVal)
		end
	end
	for key in pairs(profile) do
		if ns.PROFILE_DEFAULTS[key] == nil then
			profile[key] = nil
		end
	end

	if type(profile.events) ~= "table" then
		profile.events = ns.Copy(ns.DEFAULT_EVENT_SOUNDS)
	else
		for eventKey, defaultSound in pairs(ns.DEFAULT_EVENT_SOUNDS) do
			local val = profile.events[eventKey]
			if val == nil then
				profile.events[eventKey] = defaultSound
			elseif type(val) == "string" and (val:sub(1, 5) == "pack:" or val:sub(1, 4) == "kit:" or val:sub(1, 6) == "media:") then
				profile.events[eventKey] = defaultSound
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
					profile.events[eventKey] = defaultSound
				elseif #kept == 1 then
					profile.events[eventKey] = kept[1]
				else
					profile.events[eventKey] = kept
				end
			end
		end
	end

	return profile
end

-- Profile names, sorted alphabetically (case-insensitive).
function ns.ProfileNames()
	local names = {}
	if not (ns.global and ns.global.profiles) then return names end
	for name in pairs(ns.global.profiles) do names[#names + 1] = name end
	table.sort(names, function(a, b)
		local al, bl = a:lower(), b:lower()
		if al ~= bl then return al < bl end
		return a < b
	end)
	return names
end

-- Finds an existing profile name matching `name` (case-insensitive), or nil.
function ns.FindProfile(name)
	if type(name) ~= "string" or not (ns.global and ns.global.profiles) then return nil end
	if ns.global.profiles[name] then return name end
	local want = name:lower()
	for existing in pairs(ns.global.profiles) do
		if existing:lower() == want then return existing end
	end
	return nil
end

-- The profile a character falls back to when theirs is gone: Default, or the first other one.
function ns.FallbackProfile(leaving)
	local profiles = ns.global and ns.global.profiles
	if not profiles then return ns.DEFAULT_PROFILE end
	if leaving ~= ns.DEFAULT_PROFILE and profiles[ns.DEFAULT_PROFILE] then
		return ns.DEFAULT_PROFILE
	end
	for _, name in ipairs(ns.ProfileNames()) do
		if name ~= leaving then return name end
	end
	return ns.DEFAULT_PROFILE
end

-- Characters using profile `name`, as "Name-Realm", sorted.
function ns.ProfileUsers(name)
	local users = {}
	if not (ns.global and ns.global.chars) then return users end
	for key, char in pairs(ns.global.chars) do
		if type(char) == "table" and char.profile == name and not char.legacy then
			users[#users + 1] = key
		end
	end
	table.sort(users)
	return users
end

-- Why `name` can't be used as a profile name, or nil when it can.
function ns.ProfileNameProblem(name, ignoreName)
	if name == "" then return "type a name for the profile." end
	if #name > MAX_NAME then return "profile names can be up to " .. MAX_NAME .. " characters." end
	local existing = ns.FindProfile(name)
	if existing and existing ~= ignoreName then
		return "there's already a profile called \"" .. existing .. "\"."
	end
	return nil
end

local function onProfileChanged()
	if ns.Combat and ns.Combat.ResetCooldowns then ns.Combat.ResetCooldowns() end
	if ns.Sounds and ns.Sounds.SyncGameMutes then ns.Sounds.SyncGameMutes() end
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
end

-- Switches this character to profile `name`.
function ns.UseProfile(name)
	if not (ns.global and ns.global.profiles and ns.global.profiles[name] and ns.char) then
		return false
	end
	ns.char.profile = name
	ns.db = ns.global.profiles[name]
	onProfileChanged()
	return true
end

-- Makes profile `name`, with default settings or a copy of profile `from`, and switches to it.
-- Returns an error string on failure, or nil on success.
function ns.NewProfile(name, from)
	name = strtrim(name or "")
	local problem = ns.ProfileNameProblem(name)
	if problem then return problem end
	local source = from and ns.global.profiles[from]
	ns.global.profiles[name] = source and ns.CleanProfile(ns.Copy(source)) or ns.NewProfileSettings()
	ns.UseProfile(name)
	return nil
end

-- Renames profile `old` for every character using it. Returns an error string or nil.
function ns.RenameProfile(old, name)
	name = strtrim(name or "")
	if name == old then return nil end
	local profiles = ns.global and ns.global.profiles
	if not (profiles and profiles[old]) then return "there's no profile called \"" .. tostring(old) .. "\"." end
	local problem = ns.ProfileNameProblem(name, old)
	if problem then return problem end
	local data = profiles[old]
	profiles[old] = nil
	profiles[name] = data
	for _, char in pairs(ns.global.chars) do
		if type(char) == "table" and char.profile == old then
			char.profile = name
		end
	end
	ns.db = profiles[ns.char.profile]
	onProfileChanged()
	return nil
end

-- Deletes profile `name`; characters using it move to the fallback profile. The last profile stays.
-- Returns an error string or nil.
function ns.DeleteProfile(name)
	local profiles = ns.global and ns.global.profiles
	if not (profiles and profiles[name]) then
		return "there's no profile called \"" .. tostring(name) .. "\"."
	end
	if #ns.ProfileNames() == 1 then
		return "that's your only profile, so it stays."
	end
	local fallback = ns.FallbackProfile(name)
	profiles[name] = nil
	for _, char in pairs(ns.global.chars) do
		if type(char) == "table" and char.profile == name then
			char.profile = fallback
		end
	end
	ns.db = profiles[ns.char.profile]
	onProfileChanged()
	return nil
end

---------------------------------------------------------------------------
-- Dialogs for creating, copying, renaming, and deleting profiles
---------------------------------------------------------------------------

local NAME_POPUP = "CUSTOMHITSOUNDS_PROFILE_NAME"
local DELETE_POPUP = "CUSTOMHITSOUNDS_PROFILE_DELETE"

local function dialogBox(dialog)
	return dialog.editBox or dialog.EditBox or (dialog.GetEditBox and dialog:GetEditBox())
end

local ACTIONS = {
	new = function(name) return ns.NewProfile(name) end,
	copy = function(name, from) return ns.NewProfile(name, from) end,
	rename = function(name, old) return ns.RenameProfile(old, name) end,
}

local function finishNameDialog(dialog, data)
	local box = dialogBox(dialog)
	local problem = ACTIONS[data.action](box and box:GetText() or "", data.profile)
	if problem then ns.Print(problem) end
end

StaticPopupDialogs[NAME_POPUP] = {
	text = "%s",
	button1 = OKAY,
	button2 = CANCEL,
	hasEditBox = true,
	maxLetters = MAX_NAME,
	OnShow = function(self, data)
		local box = dialogBox(self)
		if box then
			box:SetText(data and data.start or "")
			box:HighlightText()
			box:SetFocus()
		end
	end,
	OnAccept = function(self, data) finishNameDialog(self, data) end,
	EditBoxOnEnterPressed = function(box, data)
		local dialog = box:GetParent()
		finishNameDialog(dialog, data or dialog.data)
		dialog:Hide()
	end,
	EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs[DELETE_POPUP] = {
	text = "Delete the profile \"%s\"? Characters using it will switch to \"%s\".",
	button1 = DELETE,
	button2 = CANCEL,
	OnAccept = function(_, name)
		local problem = ns.DeleteProfile(name)
		if problem then ns.Print(problem) end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	showAlert = true,
	preferredIndex = 3,
}

function ns.AskProfileName(action, profile)
	local prompts = {
		new = "Name for the new profile (starts with default settings):",
		copy = "Name for the copy of \"" .. (profile or "") .. "\":",
		rename = "New name for \"" .. (profile or "") .. "\":",
	}
	local start = action == "rename" and profile
		or (action == "copy" and profile and (profile .. " copy"))
		or ""
	StaticPopup_Show(NAME_POPUP, prompts[action], nil, {
		action = action,
		profile = profile,
		start = start,
	})
end

function ns.AskDeleteProfile(name)
	if #ns.ProfileNames() == 1 then
		ns.Print("that's your only profile, so it stays.")
		return
	end
	StaticPopup_Show(DELETE_POPUP, name, ns.FallbackProfile(name), name)
end
