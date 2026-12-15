-- Custom Hit Sounds: options panel (Esc > Options > AddOns > Custom Hit Sounds, or /chs).
-- All text uses 12-unit fonts or larger (GameFontHighlight / GameFontNormal / GameFontDisable).

local _, ns = ...

local Options = {}
ns.Options = Options

local WIDTH = 620
local SOUND_MENU_HEIGHT = 420
local CUSTOM_ROW_HEIGHT = 28
local CUSTOM_LIST_ROWS = 5
local EVENT_ROW_STEP = 34
local RESET_POPUP = "CUSTOMHITSOUNDS_RESET_CONFIRM"

local category
local content
local refreshers = {} -- { tag = string, fn = function }

local function addRefresher(tag, fn)
	refreshers[#refreshers + 1] = { tag = tag, fn = fn }
end

function Options.Refresh(tag)
	if not content then return end
	if tag and not content:IsVisible() then return end
	for _, entry in ipairs(refreshers) do
		if not tag or entry.tag == tag then
			entry.fn()
		end
	end
end

---------------------------------------------------------------------------
-- Opening options safely outside combat
---------------------------------------------------------------------------

local openAfterCombat = false
local combatWatch = CreateFrame("Frame")
combatWatch:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	openAfterCombat = false
	ns.OpenOptions()
end)

function ns.OpenOptions()
	if not category then return end
	if InCombatLockdown() then
		if not openAfterCombat then
			openAfterCombat = true
			combatWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
			ns.Print("the options open when you leave combat.")
		end
		return
	end
	Settings.OpenToCategory(category:GetID())
end

---------------------------------------------------------------------------
-- UI helpers
---------------------------------------------------------------------------

local function attachTooltip(frame, title, body)
	frame:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 1, 1)
		if body then GameTooltip:AddLine(body, nil, nil, nil, true) end
		GameTooltip:Show()
	end)
	frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function makeText(parent, font, value, width)
	local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
	fs:SetJustifyH("LEFT")
	if width then fs:SetWidth(width) end
	if value then fs:SetText(value) end
	return fs
end

local function makeHeading(value, y)
	local fs = makeText(content, "GameFontNormalLarge", value)
	fs:SetPoint("TOPLEFT", 16, y)
	return fs
end

local function makeButton(parent, label, width, onClick)
	local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	btn:SetText(label)
	btn:SetSize(width, 24)
	btn:SetScript("OnClick", onClick)
	return btn
end

local function makeCheckbox(label, help, get, set, tag)
	local check = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
	local fs = makeText(check, "GameFontHighlight", label)
	fs:SetPoint("LEFT", check, "RIGHT", 4, 1)
	check.label = fs
	check:SetHitRectInsets(0, -fs:GetStringWidth() - 8, 0, 0)
	check:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	attachTooltip(check, label, help)
	addRefresher(tag, function() check:SetChecked(get()) end)
	return check
end

local function makeInput(parent, width, placeholder)
	local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	box:SetSize(width, 22)
	box:SetAutoFocus(false)
	box:SetFontObject("GameFontHighlight")
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	local hint = makeText(box, "GameFontDisable", placeholder)
	hint:SetPoint("LEFT", 2, 0)
	hint:SetPoint("RIGHT", -6, 0)
	hint:SetWordWrap(false)
	local function syncHint(self)
		hint:SetShown(self:GetText() == "" and not self:HasFocus())
	end
	box:HookScript("OnTextChanged", syncHint)
	box:HookScript("OnEditFocusGained", function() hint:Hide() end)
	box:HookScript("OnEditFocusLost", syncHint)
	return box
end

---------------------------------------------------------------------------
-- Profiles
---------------------------------------------------------------------------

local function buildProfiles(y)
	makeHeading("Profile", y)
	y = y - 30

	local label = makeText(content, "GameFontHighlight", "This character uses")
	label:SetPoint("TOPLEFT", 20, y - 6)

	local menu = CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate")
	menu:SetWidth(170)
	menu:SetPoint("TOPLEFT", 160, y)
	if menu.Text then menu.Text:SetFontObject("GameFontHighlight") end

	local function refreshProfileMenu()
		local current = ns.ActiveProfileName()
		if menu.SetDefaultText then menu:SetDefaultText(current) end
		if menu.OverrideText then menu:OverrideText(current) end
		menu:GenerateMenu()
	end

	if menu.SetSelectionText then
		menu:SetSelectionText(function() return ns.ActiveProfileName() end)
	end
	if menu.SetDefaultText then
		menu:SetDefaultText(ns.ActiveProfileName())
	end
	if menu.OverrideText then
		menu:OverrideText(ns.ActiveProfileName())
	end
	menu:SetupMenu(function(_, root)
		for _, name in ipairs(ns.ProfileNames()) do
			root:CreateRadio(name,
				function() return ns.ActiveProfileName() == name end,
				function() ns.UseProfile(name) end)
		end
	end)
	attachTooltip(menu, "Profile",
		"A profile stores all 20 event sounds and playback settings. Characters can share one, or each can use its own. Custom sounds stay shared across all profiles.")

	local x = 340
	local specs = {
		{ "New",    56, "New profile",    "Creates a new profile with default settings and switches this character to it.",
			function() ns.AskProfileName("new") end },
		{ "Copy",   56, "Copy profile",   "Duplicates this profile under a new name and switches this character to it.",
			function() ns.AskProfileName("copy", ns.ActiveProfileName()) end },
		{ "Rename", 70, "Rename profile", "Renames this profile for every character using it.",
			function() ns.AskProfileName("rename", ns.ActiveProfileName()) end },
		{ "Delete", 64, "Delete profile", "Deletes this profile, after asking. Characters using it move to Default (or another profile).",
			function() ns.AskDeleteProfile(ns.ActiveProfileName()) end },
	}
	local deleteBtn
	for _, spec in ipairs(specs) do
		local btn = makeButton(content, spec[1], spec[2], spec[5])
		btn:SetPoint("TOPLEFT", x, y - 1)
		attachTooltip(btn, spec[3], spec[4])
		x = x + spec[2] + 6
		deleteBtn = btn
	end
	y = y - 30

	local users = makeText(content, "GameFontDisable", "", WIDTH - 30)
	users:SetPoint("TOPLEFT", 20, y)

	addRefresher("profile", function()
		refreshProfileMenu()
		deleteBtn:SetEnabled(#ns.ProfileNames() > 1)
		local others = {}
		for _, key in ipairs(ns.ProfileUsers(ns.ActiveProfileName())) do
			if key ~= ns.CHAR_KEY then
				others[#others + 1] = (key:gsub("%-$", ""))
			end
		end
		users:SetText(#others > 0
			and ("Also used by " .. table.concat(others, ", ") .. ".")
			or "No other character uses this profile.")
	end)

	return y - 34
end

---------------------------------------------------------------------------
-- Playback and filter settings
---------------------------------------------------------------------------

local function channelLabel(key)
	for _, ch in ipairs(ns.CHANNELS) do
		if ch.key == key then return ch.name end
	end
	return key or "Master"
end

local function buildGeneral(y)
	makeHeading("Playback and filters", y)
	y = y - 32

	-- Sound channel dropdown
	local chanLabel = makeText(content, "GameFontHighlight", "Sound channel")
	chanLabel:SetPoint("TOPLEFT", 20, y - 6)
	local chanMenu = CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate")
	chanMenu:SetWidth(220)
	chanMenu:SetPoint("TOPLEFT", 180, y)
	if chanMenu.Text then chanMenu.Text:SetFontObject("GameFontHighlight") end
	local function refreshChannelMenu()
		local txt = channelLabel(ns.db.channel)
		if chanMenu.SetDefaultText then chanMenu:SetDefaultText(txt) end
		if chanMenu.OverrideText then chanMenu:OverrideText(txt) end
		chanMenu:GenerateMenu()
	end
	if chanMenu.SetSelectionText then
		chanMenu:SetSelectionText(function() return channelLabel(ns.db.channel) end)
	end
	chanMenu:SetupMenu(function(_, root)
		for _, ch in ipairs(ns.CHANNELS) do
			root:CreateRadio(ch.name,
				function() return ns.db.channel == ch.key end,
				function()
					ns.db.channel = ch.key
					refreshChannelMenu()
				end)
		end
	end)
	attachTooltip(chanMenu, "Sound channel",
		"Which WoW audio channel Custom Hit Sounds plays on. Master is heard even when Sound Effects are turned down.")
	addRefresher("general", refreshChannelMenu)
	y = y - 38

	-- Repeat cooldown slider
	local cdLabel = makeText(content, "GameFontHighlight", "Repeat cooldown")
	cdLabel:SetPoint("TOPLEFT", 20, y - 2)
	local slider = CreateFrame("Frame", nil, content, "MinimalSliderWithSteppersTemplate")
	slider:SetSize(220, 20)
	slider:SetPoint("TOPLEFT", 180, y)
	local cdValue = makeText(content, "GameFontHighlight")
	cdValue:SetPoint("LEFT", slider, "RIGHT", 12, 0)

	local function describeCd(ms)
		if ms <= 0 then return "Off" end
		return ms .. " ms"
	end

	local steps = (ns.COOLDOWN_MAX - ns.COOLDOWN_MIN) / ns.COOLDOWN_STEP
	slider:Init(ns.db.cooldownMs, ns.COOLDOWN_MIN, ns.COOLDOWN_MAX, steps)
	local syncing = false
	slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, picked)
		local v = math.floor((picked / ns.COOLDOWN_STEP) + 0.5) * ns.COOLDOWN_STEP
		cdValue:SetText(describeCd(v))
		if syncing or ns.db.cooldownMs == v then return end
		ns.db.cooldownMs = v
	end, slider)
	attachTooltip(slider, "Repeat cooldown",
		"Minimum gap before the same event can play again, so rapid hits or DoTs don't overlap into noise.")
	addRefresher("general", function()
		syncing = true
		slider:SetValue(ns.db.cooldownMs)
		syncing = false
		cdValue:SetText(describeCd(ns.db.cooldownMs))
	end)
	y = y - 36

	local muteGame = makeCheckbox(
		"Mute default game weapon sounds when replaced",
		"Silences WoW's built-in weapon hit, crit, parry, block, and swing sounds for each category where you have a custom sound assigned. Unmutes automatically when cleared or turned off. (Note: WoW mutes those sound files globally, and class-specific spell explosions aren't affected.)",
		function() return ns.db.muteGameHits end,
		function(v)
			ns.db.muteGameHits = v
			ns.Sounds.SyncGameMutes()
		end,
		"general")
	muteGame:SetPoint("TOPLEFT", 16, y)
	y = y - 30

	local inst = makeCheckbox(
		"Play in dungeons and raids",
		"Untick to automatically silence Custom Hit Sounds inside dungeons and raids.",
		function() return ns.db.inInstances end,
		function(v) ns.db.inInstances = v end,
		"general")
	inst:SetPoint("TOPLEFT", 16, y)
	y = y - 30

	local pvp = makeCheckbox(
		"Play in battlegrounds and arenas",
		"Untick to automatically silence Custom Hit Sounds in PvP instances.",
		function() return ns.db.inPvp end,
		function(v) ns.db.inPvp = v end,
		"general")
	pvp:SetPoint("TOPLEFT", 16, y)
	y = y - 30

	local mini = makeCheckbox(
		"Show minimap button",
		"Show the Custom Hit Sounds button on your minimap. Same as /chs minimap.",
		function() return not (ns.global and ns.global.minimap and ns.global.minimap.hide) end,
		function(v) ns.MinimapButton.SetShown(v) end,
		"minimap")
	mini:SetPoint("TOPLEFT", 16, y)

	return y - 42
end

---------------------------------------------------------------------------
-- My custom sounds library
---------------------------------------------------------------------------

local function buildCustomSounds(y)
	makeHeading("My custom sounds", y)
	y = y - 26

	local note = makeText(content, "GameFontDisable",
		"Create the folder Interface\\AddOns\\CustomHitSoundsMedia\\ once (so addon updates never wipe your files), drop .mp3 or .ogg clips in, restart WoW, then add them below by filename (e.g. nani.mp3).",
		WIDTH - 16)
	note:SetPoint("TOPLEFT", 16, y)
	y = y - 46

	local nameBox = makeInput(content, 160, "Name (e.g. Bonk)")
	nameBox:SetPoint("TOPLEFT", 22, y)
	attachTooltip(nameBox, "Custom sound name", "A short name shown in the event dropdowns.")

	local sourceBox = makeInput(content, 290, "bonk.mp3, path, or SoundKit ID")
	sourceBox:SetPoint("LEFT", nameBox, "RIGHT", 14, 0)
	attachTooltip(sourceBox, "File or Sound ID",
		"Examples:\n- bonk.mp3 (loads from Interface\\AddOns\\CustomHitSoundsMedia\\bonk.mp3)\n- Interface\\AddOns\\MyPack\\hit.ogg\n- 8959 (a WoW SoundKit ID)\n- fileid:567478 (a WoW FileDataID)")

	local statusText = makeText(content, "GameFontHighlight", "", WIDTH - 16)
	statusText:SetPoint("TOPLEFT", 16, y - 30)

	local function doAdd()
		local spec, err = ns.Sounds.AddCustom(nameBox:GetText(), sourceBox:GetText())
		if not spec then
			statusText:SetTextColor(1, 0.35, 0.35)
			statusText:SetText(err)
			return
		end
		nameBox:SetText("")
		sourceBox:SetText("")
		nameBox:ClearFocus()
		sourceBox:ClearFocus()
		local ok, playErr = ns.Sounds.PlaySpec(spec)
		if ok then
			statusText:SetTextColor(0.35, 1, 0.35)
			statusText:SetText("Added and played! Pick it from any event dropdown below.")
		else
			statusText:SetTextColor(1, 0.82, 0.25)
			statusText:SetText("Added, but couldn't preview yet: " .. (playErr or "restart WoW if you just added the file."))
		end
		Options.Refresh("custom")
		Options.Refresh("events")
	end

	nameBox:SetScript("OnTabPressed", function() sourceBox:SetFocus() end)
	nameBox:SetScript("OnEnterPressed", function() sourceBox:SetFocus() end)
	sourceBox:SetScript("OnTabPressed", function() nameBox:SetFocus() end)
	sourceBox:SetScript("OnEnterPressed", doAdd)

	local addBtn = makeButton(content, "Add", 76, doAdd)
	addBtn:SetPoint("LEFT", sourceBox, "RIGHT", 12, 0)

	y = y - 34

	local scrollBox = CreateFrame("Frame", nil, content, "WowScrollBoxList")
	scrollBox:SetPoint("TOPLEFT", 16, y)
	scrollBox:SetSize(WIDTH - 30, CUSTOM_ROW_HEIGHT * CUSTOM_LIST_ROWS)

	local inset = CreateFrame("Frame", nil, content, "InsetFrameTemplate")
	inset:SetPoint("TOPLEFT", scrollBox, "TOPLEFT", -4, 4)
	inset:SetPoint("BOTTOMRIGHT", scrollBox, "BOTTOMRIGHT", 4, -4)
	inset:SetFrameLevel(math.max(0, scrollBox:GetFrameLevel() - 1))

	local bar = CreateFrame("EventFrame", nil, content, "MinimalScrollBar")
	bar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, 0)
	bar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 0)

	local function drawCustomRow(row, data)
		if not row.name then
			row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
			row.name = makeText(row, "GameFontHighlight")
			row.name:SetPoint("LEFT", 8, 0)
			row.name:SetWidth(150)
			row.name:SetWordWrap(false)

			row.source = makeText(row, "GameFontDisable")
			row.source:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
			row.source:SetPoint("RIGHT", -96, 0)
			row.source:SetWordWrap(false)

			row.test = makeButton(row, "Test", 56, function(self)
				local ok, err = ns.Sounds.PlaySpec(self:GetParent().spec)
				if not ok and err then
					ns.Print(err)
				end
			end)
			row.test:SetHeight(22)
			row.test:SetPoint("RIGHT", -32, 0)
			attachTooltip(row.test, "Test sound", "Play this custom sound on your selected audio channel.")

			row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
			row.remove:SetSize(22, 22)
			row.remove:SetPoint("RIGHT", -4, 0)
			row.remove:SetScript("OnClick", function(self)
				ns.Sounds.RemoveCustom(self:GetParent().slug)
				Options.Refresh("custom")
				Options.Refresh("events")
			end)
			attachTooltip(row.remove, "Remove", "Deletes this custom sound and clears it from any events using it.")
		end
		row.slug = data.slug
		row.spec = data.spec
		row.name:SetText(data.name)
		row.source:SetText(data.display)
	end

	local view = CreateScrollBoxListLinearView()
	view:SetElementExtent(CUSTOM_ROW_HEIGHT)
	view:SetElementInitializer("Button", drawCustomRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, bar, view)
	bar:SetHideIfUnscrollable(true)

	local emptyText = makeText(content, "GameFontDisable",
		"No custom sounds added yet. Drop .mp3 or .ogg files in CustomHitSoundsMedia, restart WoW, and add them above.",
		WIDTH - 46)
	emptyText:SetPoint("TOPLEFT", scrollBox, "TOPLEFT", 8, -8)

	addRefresher("custom", function()
		local list = ns.Sounds.SortedCustom()
		scrollBox:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.RetainScrollPosition)
		emptyText:SetShown(#list == 0)
	end)

	local afterBoxY = y - (CUSTOM_ROW_HEIGHT * CUSTOM_LIST_ROWS) - 10
	statusText:ClearAllPoints()
	statusText:SetPoint("TOPLEFT", 16, afterBoxY)

	return afterBoxY - 46
end

---------------------------------------------------------------------------
-- Combat event sound pickers
---------------------------------------------------------------------------

local function populateEventMenu(eventKey, root, refreshMenu)
	if root.SetScrollMode then root:SetScrollMode(SOUND_MENU_HEIGHT) end

	local function isSingleSelected(spec)
		local pool = ns.Sounds.EventPool(eventKey)
		if spec == "none" then return #pool == 0 end
		return #pool == 1 and pool[1] == spec
	end

	local function pickSingle(spec)
		ns.Sounds.SetEventSound(eventKey, spec)
		if spec ~= "none" then
			local ok, err = ns.Sounds.PlaySpec(spec)
			if not ok and err then ns.Print(err) end
		end
		refreshMenu()
	end

	root:CreateRadio("No sound",
		function() return isSingleSelected("none") end,
		function() pickSingle("none") end)

	local customs = ns.Sounds.SortedCustom()
	if #customs > 0 then
		root:CreateDivider()
		root:CreateTitle("My custom sounds")
		for _, item in ipairs(customs) do
			root:CreateRadio(item.name,
				function() return isSingleSelected(item.spec) end,
				function() pickSingle(item.spec) end)
		end
	end

	for _, group in ipairs(ns.SFX_GROUPS or {}) do
		local items = ns.Sounds.SfxList(group.key)
		if #items > 0 then
			root:CreateDivider()
			root:CreateTitle(group.title)
			for _, item in ipairs(items) do
				root:CreateRadio(item.name,
					function() return isSingleSelected(item.spec) end,
					function() pickSingle(item.spec) end)
			end
		end
	end

	local shared = ns.Sounds.SharedList()
	if #shared > 0 then
		root:CreateDivider()
		root:CreateTitle("Shared by other addons")
		for _, name in ipairs(shared) do
			local spec = ns.Sounds.SharedSpec(name)
			root:CreateRadio(name,
				function() return isSingleSelected(spec) end,
				function() pickSingle(spec) end)
		end
	end

	-- Random pool submenu: check multiple sounds to play a random one each time.
	root:CreateDivider()
	local poolMenu = root:CreateButton("Random pool (pick multiple)")
	if poolMenu.SetScrollMode then poolMenu:SetScrollMode(SOUND_MENU_HEIGHT) end

	local function poolToggle(parentMenu, label, spec)
		parentMenu:CreateCheckbox(label,
			function() return ns.Sounds.IsInPool(eventKey, spec) end,
			function()
				ns.Sounds.TogglePoolSound(eventKey, spec)
				if ns.Sounds.IsInPool(eventKey, spec) then
					local ok, err = ns.Sounds.PlaySpec(spec)
					if not ok and err then ns.Print(err) end
				end
				refreshMenu()
			end)
	end

	if #customs > 0 then
		poolMenu:CreateTitle("My custom sounds")
		for _, item in ipairs(customs) do poolToggle(poolMenu, item.name, item.spec) end
		poolMenu:CreateDivider()
	end
	for i, group in ipairs(ns.SFX_GROUPS or {}) do
		local items = ns.Sounds.SfxList(group.key)
		if #items > 0 then
			if i > 1 then poolMenu:CreateDivider() end
			poolMenu:CreateTitle(group.title)
			for _, item in ipairs(items) do poolToggle(poolMenu, item.name, item.spec) end
		end
	end
	if #shared > 0 then
		poolMenu:CreateDivider()
		poolMenu:CreateTitle("Shared by other addons")
		for _, name in ipairs(shared) do poolToggle(poolMenu, name, ns.Sounds.SharedSpec(name)) end
	end
end

local function buildEventGroup(title, subtitle, groupName, y)
	makeHeading(title, y)
	y = y - 24
	if subtitle then
		local sub = makeText(content, "GameFontDisable", subtitle, WIDTH - 16)
		sub:SetPoint("TOPLEFT", 16, y)
		y = y - 28
	else
		y = y - 8
	end

	for _, info in ipairs(ns.EVENTS) do
		if info.group == groupName then
			local eventKey = info.key

			local label = makeText(content, "GameFontHighlight", info.label, 180)
			label:SetPoint("TOPLEFT", 20, y - 5)

			local menu = CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate")
			menu:SetWidth(260)
			menu:SetPoint("TOPLEFT", 206, y)
			if menu.Text then menu.Text:SetFontObject("GameFontHighlight") end

			local function refreshMenu()
				local txt = ns.Sounds.EventLabel(eventKey)
				if menu.SetDefaultText then menu:SetDefaultText(txt) end
				if menu.OverrideText then menu:OverrideText(txt) end
				menu:GenerateMenu()
			end

			if menu.SetSelectionText then
				menu:SetSelectionText(function() return ns.Sounds.EventLabel(eventKey) end)
			end
			if menu.SetDefaultText then
				menu:SetDefaultText(ns.Sounds.EventLabel(eventKey))
			end
			if menu.OverrideText then
				menu:OverrideText(ns.Sounds.EventLabel(eventKey))
			end
			menu:SetupMenu(function(_, root)
				populateEventMenu(eventKey, root, refreshMenu)
			end)
			attachTooltip(menu, info.label, info.help)
			addRefresher("events", refreshMenu)

			local testBtn = makeButton(content, "Test", 64, function()
				local pool = ns.Sounds.EventPool(eventKey)
				if #pool == 0 then
					ns.Print(info.label .. " has no sound assigned.")
					return
				end
				local ok, _, err = ns.Sounds.PlayEvent(eventKey)
				if not ok and err then ns.Print(err) end
			end)
			testBtn:SetPoint("LEFT", menu, "RIGHT", 10, 0)
			attachTooltip(testBtn, "Test " .. info.label, "Plays the sound (or a random sound from the pool) assigned to this event.")

			y = y - EVENT_ROW_STEP
		end
	end

	return y - 16
end

---------------------------------------------------------------------------
-- Reset confirmation popup
---------------------------------------------------------------------------

StaticPopupDialogs[RESET_POPUP] = {
	text = "Reset profile \"%s\" to default sounds and playback settings? Your other profiles and custom sounds will be kept.",
	button1 = YES,
	button2 = NO,
	OnAccept = function()
		ns.ResetDefaults()
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Page assembly
---------------------------------------------------------------------------

function Options.Create()
	if category then return end

	local panel = CreateFrame("Frame")
	panel.name = ns.TITLE

	local scroll = CreateFrame("ScrollFrame", nil, panel)
	scroll:SetPoint("TOPLEFT", 0, -4)
	scroll:SetPoint("BOTTOMRIGHT", -22, 4)
	local bar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
	bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, 0)
	bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 0)
	ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
	bar:SetHideIfUnscrollable(true)
	scroll:EnableMouseWheel(true)

	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(WIDTH + 20, 1)
	scroll:SetScrollChild(content)

	local title = makeText(content, "GameFontNormalHuge", ns.TITLE)
	title:SetPoint("TOPLEFT", 16, -16)
	local sub = makeText(content, "GameFontHighlight",
		"Play silly cartoon bonks or your own audio files on hits, crits, misses, dodges, parries, blocks, heals, and killing blows.",
		WIDTH - 16)
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)

	local y = -80
	local enableCheck = makeCheckbox(
		"Enable Custom Hit Sounds",
		"Master switch for combat sounds on this character. Same as /chs on and /chs off.",
		function() return ns.IsEnabled() end,
		function(v) ns.SetEnabled(v, false) end,
		"enabled")
	enableCheck:SetPoint("TOPLEFT", 16, y)

	local muteAllBtn = makeButton(content, "Mute all events", 126, function()
		ns.MuteAllEvents()
	end)
	muteAllBtn:SetPoint("TOPRIGHT", content, "TOPLEFT", WIDTH - 140, y - 2)
	attachTooltip(muteAllBtn, "Mute all events", "Sets every combat event in this profile to No sound without deleting your custom sounds.")

	local resetBtn = makeButton(content, "Reset profile", 126, function()
		StaticPopup_Show(RESET_POPUP, ns.ActiveProfileName())
	end)
	resetBtn:SetPoint("LEFT", muteAllBtn, "RIGHT", 10, 0)
	attachTooltip(resetBtn, "Reset profile", "Restores default event sounds and playback settings for this profile (keeps your custom sounds and other profiles).")

	y = y - 46

	y = buildProfiles(y)
	y = buildGeneral(y)
	y = buildCustomSounds(y)
	y = buildEventGroup(
		"Outgoing combat (your target)",
		"Plays on your current enemy target while you are attacking it.",
		"outgoing", y)
	y = buildEventGroup(
		"Incoming combat (on you)",
		"Triggered by hits, dodges, parries, blocks, and heals landing on your character.",
		"incoming", y)

	content:SetHeight(-y + 24)

	panel:SetScript("OnShow", function() Options.Refresh() end)
	category = Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE)
	Settings.RegisterAddOnCategory(category)
end
