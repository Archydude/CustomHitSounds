-- Custom Hit Sounds: minimap button (LibDBIcon-1.0) and addon compartment entry.
-- Left-click opens options; right-click mutes or unmutes Custom Hit Sounds.

local _, ns = ...

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local NAME = "CustomHitSounds"
local START_POSITION = 80 -- unique angle away from other addons

local LDBIcon = LibStub("LibDBIcon-1.0")
local registered = false

local function countActiveEvents()
	local count = 0
	for _, info in ipairs(ns.EVENTS) do
		if #ns.Sounds.EventPool(info.key) > 0 then
			count = count + 1
		end
	end
	return count
end

local function minimapDB()
	return ns.global and ns.global.minimap
end

local function fillTooltip(tooltip)
	tooltip:SetText(ns.TITLE)
	tooltip:AddLine("Profile: " .. ns.ActiveProfileName(), 1, 0.82, 0)
	local active = countActiveEvents()
	if ns.IsEnabled() then
		tooltip:AddLine("Enabled (" .. active .. " active " .. (active == 1 and "event" or "events") .. ")", 0.25, 1, 0.25)
	else
		tooltip:AddLine("Muted", 1, 0.35, 0.35)
	end
	tooltip:AddLine(" ")
	tooltip:AddLine("Left-click for options, right-click to mute/unmute", 0.6, 0.6, 0.6)
end

local function onClick(mouseButton)
	if mouseButton == "RightButton" then
		ns.SetEnabled(not ns.IsEnabled(), true)
	else
		ns.OpenOptions()
	end
end

function MinimapButton.Create()
	if registered then return end
	registered = true
	ns.global.minimap = ns.global.minimap or { hide = false, minimapPos = START_POSITION }
	local db = minimapDB()
	if db.minimapPos == nil then
		db.minimapPos = START_POSITION
	end
	local launcher = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
		type = "launcher",
		label = ns.TITLE,
		icon = ns.ICON,
		OnClick = function(_, mouseButton) onClick(mouseButton) end,
		OnTooltipShow = fillTooltip,
	})
	LDBIcon:Register(NAME, launcher, db)
end

function MinimapButton.Refresh()
	if not registered then return end
	local db = minimapDB()
	if db and db.hide then
		LDBIcon:Hide(NAME)
	else
		LDBIcon:Show(NAME)
	end
end

function MinimapButton.SetShown(shown)
	local db = minimapDB()
	if not db then return end
	db.hide = not shown
	MinimapButton.Refresh()
end

function MinimapButton.Toggle()
	local db = minimapDB()
	if not db then return end
	MinimapButton.SetShown(db.hide)
	ns.Print("minimap button " ..
		(db.hide and "hidden. Type |cffffff00/chs minimap|r to bring it back." or "shown."))
	if ns.Options and ns.Options.Refresh then ns.Options.Refresh("minimap") end
end

-- Addon compartment (the addon menu on the minimap), named in the .toc.
function CustomHitSounds_OnAddonCompartmentClick(_, mouseButton)
	onClick(mouseButton)
end

function CustomHitSounds_OnAddonCompartmentEnter(_, menuButton)
	GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
	fillTooltip(GameTooltip)
	GameTooltip:Show()
end

function CustomHitSounds_OnAddonCompartmentLeave()
	GameTooltip:Hide()
end
