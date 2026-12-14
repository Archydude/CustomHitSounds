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
		local grouped
		if ctx and ctx.grouped ~= nil then
			grouped = ctx.grouped
		else
			local g = IsInGroup and ns.Plain(IsInGroup())
			local r = IsInRaid and ns.Plain(IsInRaid())
			grouped = (g or r) and true or false
		end
		if grouped then return false, "grouped" end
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

function Combat.Trigger(eventKey, now, ctx)
	local allowed, reason = Combat.ShouldPlay(eventKey, ctx)
	if not allowed then
		ns.Debug(eventKey .. " skipped (" .. tostring(reason) .. ")")
		return false
	end

	local t = now or GetTime()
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

function Combat.OnUnitCombat(unitTarget, eventType, flagText, amount)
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

	return Combat.Trigger(key)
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
	end
end)

function Combat.UpdateRegistration()
	if ns.db and ns.db.enabled then
		frame:RegisterEvent("UNIT_COMBAT")
		frame:RegisterEvent("PARTY_KILL")
	else
		frame:UnregisterEvent("UNIT_COMBAT")
		frame:UnregisterEvent("PARTY_KILL")
	end
end
