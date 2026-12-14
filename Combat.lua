-- Custom Hit Sounds: combat event classification and live listener.
-- Uses UNIT_COMBAT (for target outgoing and player incoming feedback) and PARTY_KILL
-- (for killing blows), with secret-value guards and per-event cooldown throttling.

local _, ns = ...

local Combat = {}
ns.Combat = Combat

local RESIST_EVENTS = {
	RESIST  = true,
	IMMUNE  = true,
	ABSORB  = true,
	DEFLECT = true,
	REFLECT = true,
	EVADE   = true,
}

---------------------------------------------------------------------------
-- Pure classification (no WoW frame state; unit-tested directly)
---------------------------------------------------------------------------

-- Maps a UNIT_COMBAT event into one of our event keys (e.g. "crit", "miss", "inParry"),
-- or nil if the event isn't one we track or if required values are secret.
-- `targetIsPlayer` should be true when UnitIsUnit("target", "player") so self-targeting
-- doesn't fire both outgoing and incoming sounds for the same hit.
-- `targetCanAttack` / `targetCanAssist` ensure friendly group members taking damage never
-- trigger outgoing hit sounds, and enemies healing themselves never trigger heal sounds.
function Combat.ClassifyUnitCombat(unitTarget, eventType, flagText, targetIsPlayer, targetCanAttack, targetCanAssist)
	unitTarget = ns.Plain(unitTarget)
	eventType = ns.Plain(eventType)
	flagText = ns.Plain(flagText)

	if type(unitTarget) ~= "string" or type(eventType) ~= "string" then
		return nil
	end

	local isPlayer = (unitTarget == "player")
	local isTarget = (unitTarget == "target")
	if not isPlayer and not isTarget then return nil end
	if isTarget and targetIsPlayer then return nil end

	local flag = type(flagText) == "string" and flagText or ""

	if eventType == "HEAL" then
		if isTarget and not targetCanAssist then return nil end
		if flag == "CRITICAL" then
			return isPlayer and "inHealCrit" or "healCrit"
		else
			return isPlayer and "inHeal" or "heal"
		end
	end

	-- Non-heal events on "target" only count on attackable enemies (never friendly group members).
	if isTarget and not targetCanAttack then return nil end

	if eventType == "WOUND" then
		if flag == "CRITICAL" then
			return isPlayer and "inCrit" or "crit"
		elseif flag == "GLANCING" then
			return isPlayer and "inHit" or "glancing"
		elseif flag == "BLOCKED" and isPlayer then
			return "inBlock"
		else
			return isPlayer and "inHit" or "hit"
		end
	elseif eventType == "MISS" then
		return isPlayer and "inMiss" or "miss"
	elseif eventType == "DODGE" then
		return isPlayer and "inDodge" or "dodge"
	elseif eventType == "PARRY" then
		return isPlayer and "inParry" or "parry"
	elseif eventType == "BLOCK" then
		return isPlayer and "inBlock" or "block"
	elseif RESIST_EVENTS[eventType] then
		return isPlayer and "inResist" or "resist"
	end

	return nil
end

local ATTACK_WINDOW = 2.0       -- seconds after a player cast or attack start
local INSTANT_CREDIT_TTL = 0.65 -- group credit window after an instant ability
local CAST_CREDIT_TTL = 1.40    -- group credit window after a cast-time spell (projectile travel)
local MAX_CAST_CREDITS = 4      -- allow rapid stacked instants/procs in groups

local inAutoAttack = false
local lastPlayerAttackAt = -999
local nextSwingCreditAt = 0
local castingSpell = false
local pendingCastGUID = nil
local castCredits = {} -- array of { exp = number, guid = string or nil }

function Combat.ResetEngagement()
	inAutoAttack = false
	lastPlayerAttackAt = -999
	nextSwingCreditAt = 0
	castingSpell = false
	pendingCastGUID = nil
	wipe(castCredits)
end

local function swingInterval()
	if not UnitAttackSpeed then return 1.8 end
	local mainSpeed, offSpeed = UnitAttackSpeed("player")
	mainSpeed = ns.Plain(mainSpeed)
	offSpeed = ns.Plain(offSpeed)
	if type(mainSpeed) ~= "number" or mainSpeed <= 0 then return 1.8 end
	if type(offSpeed) == "number" and offSpeed > 0 then
		return math.max(0.35, math.min(mainSpeed, offSpeed) * 0.40)
	end
	return math.max(0.45, mainSpeed * 0.65)
end

local function pruneCredits(now)
	local i = 1
	while i <= #castCredits do
		if castCredits[i].exp < now then
			table.remove(castCredits, i)
		else
			i = i + 1
		end
	end
end

-- In groups, WoW Forever doesn't tell addons which party member dealt each hit on a shared
-- target. To prevent other group members from spamming your sounds, outgoing target events
-- while grouped consume a short-lived credit from YOUR own casts (UNIT_SPELLCAST_SENT /
-- UNIT_SPELLCAST_SUCCEEDED) or YOUR own melee swing cadence (physical school only).
function Combat.ConsumeGroupCredit(now, schoolMask)
	local t = now or GetTime()
	pruneCredits(t)

	if #castCredits > 0 then
		table.remove(castCredits, 1)
		return true
	end

	local school = ns.Plain(schoolMask)
	local isPhysical = (school == nil or school == 0 or school == 1)
	if inAutoAttack and isPhysical and t >= nextSwingCreditAt then
		nextSwingCreditAt = t + swingInterval()
		return true
	end

	return false
end

function Combat.RecordPlayerAttack(now, isCastSpell, castGUID)
	local t = now or GetTime()
	lastPlayerAttackAt = t
	local ttl = isCastSpell and CAST_CREDIT_TTL or INSTANT_CREDIT_TTL
	pruneCredits(t)

	-- If UNIT_SPELLCAST_SENT already added a credit for this castGUID, extend its TTL
	-- (for cast-time projectile spells) instead of adding a duplicate credit.
	if castGUID then
		for _, entry in ipairs(castCredits) do
			if entry.guid == castGUID then
				entry.exp = math.max(entry.exp, t + ttl)
				return
			end
		end
	end

	if #castCredits >= MAX_CAST_CREDITS then
		table.remove(castCredits, 1)
	end
	castCredits[#castCredits + 1] = { exp = t + ttl, guid = castGUID }
end

function Combat.CancelPlayerCast(castGUID)
	if castGUID and castGUID == pendingCastGUID then
		castingSpell = false
		pendingCastGUID = nil
	end
	if not castGUID then return end
	for i = #castCredits, 1, -1 do
		if castCredits[i].guid == castGUID then
			table.remove(castCredits, i)
			return
		end
	end
end

function Combat.SetAutoAttack(active, now)
	local t = now or GetTime()
	inAutoAttack = active and true or false
	if inAutoAttack then
		lastPlayerAttackAt = t
		if nextSwingCreditAt > t then
			nextSwingCreditAt = t
		end
	end
end

-- Checks whether an event is allowed to play right now under the player's context filters.
-- `ctx` is optional (for unit tests); in-game values are read when omitted.
function Combat.ShouldPlay(eventKey, ctx)
	local db = ns.db
	if not (db and db.enabled) then return false, "disabled" end
	local info = ns.EVENT_BY_KEY[eventKey]
	if not info then return false, "unknown" end

	local pool = ns.Sounds.EventPool(eventKey)
	if #pool == 0 then return false, "silent" end

	local inInstance, instanceType
	if ctx and ctx.instanceType ~= nil then
		instanceType = ctx.instanceType
		inInstance = (instanceType ~= "none" and instanceType ~= "")
	elseif IsInInstance then
		inInstance, instanceType = IsInInstance()
		inInstance = ns.Plain(inInstance)
		instanceType = ns.Plain(instanceType)
	end

	if inInstance then
		local isPvp = (instanceType == "pvp" or instanceType == "arena")
		if isPvp and not db.inPvp then return false, "pvp-muted" end
		if not isPvp and not db.inInstances then return false, "instance-muted" end
	end

	if info.group == "outgoing" and eventKey ~= "kill" then
		-- Never play sounds for a mob tagged by someone outside your group.
		local tapDenied
		if ctx and ctx.tapDenied ~= nil then
			tapDenied = ctx.tapDenied
		elseif UnitIsTapDenied then
			tapDenied = ns.Plain(UnitIsTapDenied("target"))
		end
		if tapDenied then return false, "tap-denied" end

		-- For non-heal outgoing events, require the player to be in combat or actively attacking
		-- (prevents passively clicking someone else's mob or target dummy from playing their hits).
		if eventKey ~= "heal" and eventKey ~= "healCrit" then
			local now = (ctx and ctx.now) or GetTime()
			local recentAttack = inAutoAttack or ((now - lastPlayerAttackAt) <= ATTACK_WINDOW)
			local inCombat
			if ctx and ctx.inCombat ~= nil then
				inCombat = ctx.inCombat
			elseif UnitAffectingCombat then
				inCombat = ns.Plain(UnitAffectingCombat("player"))
			end

			if not inCombat and not recentAttack then
				return false, "not-attacking"
			end
		end
	end

	return true, nil
end

---------------------------------------------------------------------------
-- Cooldown throttling and live event handling
---------------------------------------------------------------------------

local lastPlayedAt = {} -- [eventKey] = GetTime()

function Combat.ResetCooldowns()
	wipe(lastPlayedAt)
end

function Combat.Trigger(eventKey, now, ctx, schoolMask)
	local allowed, reason = Combat.ShouldPlay(eventKey, ctx)
	if not allowed then
		ns.Debug(eventKey .. " skipped (" .. tostring(reason) .. ")")
		return false
	end

	local t = now or GetTime()
	local info = ns.EVENT_BY_KEY[eventKey]
	if info and info.group == "outgoing" and eventKey ~= "kill"
		and eventKey ~= "heal" and eventKey ~= "healCrit" then
		local grouped
		if ctx and ctx.grouped ~= nil then
			grouped = ctx.grouped
		else
			local g = IsInGroup and ns.Plain(IsInGroup())
			local r = IsInRaid and ns.Plain(IsInRaid())
			grouped = (g or r) and true or false
		end
		if grouped and not Combat.ConsumeGroupCredit(t, schoolMask) then
			ns.Debug(eventKey .. " skipped (no group credit)")
			return false
		end
	end

	local cooldownSec = (ns.db.cooldownMs or 0) / 1000
	local prev = lastPlayedAt[eventKey]
	if cooldownSec > 0 and prev and (t - prev) < cooldownSec then
		ns.Debug(eventKey .. " throttled")
		return false
	end

	local played, spec, err = ns.Sounds.PlayEvent(eventKey)
	if played then
		lastPlayedAt[eventKey] = t
		ns.Debug(eventKey .. " -> " .. tostring(spec))
	else
		ns.Debug(eventKey .. " failed to play " .. tostring(spec) .. ": " .. tostring(err))
	end
	return played
end

function Combat.OnUnitCombat(unitTarget, eventType, flagText, amount, schoolMask)
	local targetIsPlayer = false
	local targetCanAttack = false
	local targetCanAssist = false
	local rawAttack, rawAssist
	if ns.Plain(unitTarget) == "target" then
		if UnitIsUnit and ns.Plain(UnitIsUnit("target", "player")) then
			targetIsPlayer = true
		end
		if UnitCanAttack then
			rawAttack = UnitCanAttack("player", "target")
			if ns.Plain(rawAttack) then targetCanAttack = true end
		end
		if UnitCanAssist then
			rawAssist = UnitCanAssist("player", "target")
			if ns.Plain(rawAssist) then targetCanAssist = true end
		end
	end

	local key = Combat.ClassifyUnitCombat(
		unitTarget, eventType, flagText, targetIsPlayer, targetCanAttack, targetCanAssist)

	if ns.debug then
		local u = ns.Plain(unitTarget)
		local e = ns.Plain(eventType)
		local f = ns.Plain(flagText)
		local a = ns.Plain(amount)
		ns.Debug(string.format("UNIT_COMBAT unit=%s event=%s flag=%s amt=%s atk=%s ast=%s -> %s",
			tostring(u or "<secret>"), tostring(e or "<secret>"),
			tostring(f or "<secret>"), tostring(a or "<secret>"),
			tostring(rawAttack ~= nil and ns.Plain(rawAttack) == nil and "<secret>" or targetCanAttack),
			tostring(rawAssist ~= nil and ns.Plain(rawAssist) == nil and "<secret>" or targetCanAssist),
			tostring(key or "nil")))
	end

	if not key then return false end

	-- Partial block on player: if "inBlock" has no sound configured, fall back to "inHit".
	if key == "inBlock" and ns.Plain(eventType) == "WOUND" and #ns.Sounds.EventPool("inBlock") == 0 then
		key = "inHit"
	end

	return Combat.Trigger(key, nil, nil, schoolMask)
end

function Combat.OnPartyKill(attackerGUID)
	local attacker = ns.Plain(attackerGUID)
	local me = UnitGUID and ns.Plain(UnitGUID("player"))
	if ns.debug then
		ns.Debug("PARTY_KILL attacker=" .. tostring(attacker or "<secret>")
			.. " match=" .. tostring(attacker ~= nil and attacker == me))
	end
	if type(attacker) == "string" and attacker == me then
		return Combat.Trigger("kill")
	end
	return false
end

---------------------------------------------------------------------------
-- Frame wiring
---------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "UNIT_COMBAT" then
		Combat.OnUnitCombat(...)
	elseif event == "PARTY_KILL" then
		Combat.OnPartyKill(...)
	elseif event == "PLAYER_ENTER_COMBAT" then
		Combat.SetAutoAttack(true)
	elseif event == "PLAYER_LEAVE_COMBAT" then
		Combat.SetAutoAttack(false)
	elseif event == "UNIT_SPELLCAST_SENT" then
		local unit, _, castGUID = ...
		if ns.Plain(unit) == "player" then
			Combat.RecordPlayerAttack(nil, false, ns.Plain(castGUID))
		end
	elseif event == "UNIT_SPELLCAST_START" then
		local unit, castGUID = ...
		if ns.Plain(unit) == "player" then
			castingSpell = true
			pendingCastGUID = ns.Plain(castGUID)
		end
	elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
		local unit, castGUID = ...
		if ns.Plain(unit) == "player" then
			Combat.CancelPlayerCast(ns.Plain(castGUID))
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		local unit, castGUID = ...
		if ns.Plain(unit) == "player" then
			local guid = ns.Plain(castGUID)
			Combat.RecordPlayerAttack(nil, castingSpell, guid)
			if not pendingCastGUID or guid == pendingCastGUID then
				castingSpell = false
				pendingCastGUID = nil
			end
		end
	end
end)

function Combat.UpdateRegistration()
	if ns.db and ns.db.enabled then
		frame:RegisterEvent("UNIT_COMBAT")
		frame:RegisterEvent("PARTY_KILL")
		frame:RegisterEvent("PLAYER_ENTER_COMBAT")
		frame:RegisterEvent("PLAYER_LEAVE_COMBAT")
		frame:RegisterEvent("UNIT_SPELLCAST_SENT")
		frame:RegisterEvent("UNIT_SPELLCAST_START")
		frame:RegisterEvent("UNIT_SPELLCAST_FAILED")
		frame:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
		frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
	else
		frame:UnregisterEvent("UNIT_COMBAT")
		frame:UnregisterEvent("PARTY_KILL")
		frame:UnregisterEvent("PLAYER_ENTER_COMBAT")
		frame:UnregisterEvent("PLAYER_LEAVE_COMBAT")
		frame:UnregisterEvent("UNIT_SPELLCAST_SENT")
		frame:UnregisterEvent("UNIT_SPELLCAST_START")
		frame:UnregisterEvent("UNIT_SPELLCAST_FAILED")
		frame:UnregisterEvent("UNIT_SPELLCAST_INTERRUPTED")
		frame:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED")
		Combat.ResetEngagement()
	end
end
