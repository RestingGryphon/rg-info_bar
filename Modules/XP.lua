local _, ns = ...

local lastXP = nil
local lastXPMax = nil
local lastLevel = nil

local function SyncXPState(isReset)
    local level = UnitLevel and UnitLevel("player") or 1
    local xp = UnitXP and UnitXP("player") or 0
    local xpMax = UnitXPMax and UnitXPMax("player") or 0

    if isReset or lastXP == nil or lastLevel == nil then
        lastXP = xp
        lastXPMax = xpMax
        lastLevel = level
        return
    end

    local gained = 0
    if level > lastLevel then
        gained = math.max(0, (lastXPMax or 0) - lastXP) + xp
    elseif xp > lastXP then
        gained = xp - lastXP
    end

    if gained > 0 then
        ns.session.sessionXP = (ns.session.sessionXP or 0) + gained
    end

    lastXP = xp
    lastXPMax = xpMax
    lastLevel = level
end

local function GetXPStats()
    local level = UnitLevel and UnitLevel("player") or 1
    local maxLevel = ns.API.GetMaxPlayerLevel()
    local xp = UnitXP and UnitXP("player") or 0
    local xpMax = UnitXPMax and UnitXPMax("player") or 0
    local isMax = (level >= maxLevel) or (xpMax <= 0)
    local rested = (GetXPExhaustion and GetXPExhaustion()) or 0

    local pct = (xpMax > 0) and ((xp / xpMax) * 100) or 0
    local restedPct = (xpMax > 0) and ((rested / xpMax) * 100) or 0
    local remaining = math.max(0, xpMax - xp)

    local elapsed = math.max(0, (GetTime and GetTime() or 0) - (ns.session.startTime or 0))
    local sessionXP = ns.session.sessionXP or 0
    local xpPerHour = 0
    local ttlSeconds = nil
    if elapsed >= 10 and sessionXP > 0 then
        xpPerHour = (sessionXP / elapsed) * 3600
        if xpPerHour > 0 and remaining > 0 then
            ttlSeconds = (remaining / xpPerHour) * 3600
        end
    end

    return {
        level = level,
        maxLevel = maxLevel,
        isMax = isMax,
        xp = xp,
        xpMax = xpMax,
        remaining = remaining,
        pct = pct,
        rested = rested,
        restedPct = restedPct,
        sessionXP = sessionXP,
        xpPerHour = xpPerHour,
        ttlSeconds = ttlSeconds,
        elapsed = elapsed,
    }
end

ns:RegisterModule({
    id = "xp",
    label = "Experience",
    defaultSide = "LEFT",
    defaultOrder = 50,
    defaultEnabled = true,
    events = {
        "PLAYER_XP_UPDATE",
        "PLAYER_LEVEL_UP",
        "UPDATE_EXHAUSTION",
        "PLAYER_ENTERING_WORLD",
    },
    interval = 5.0,

    OnResetSession = function()
        SyncXPState(true)
    end,

    OnEvent = function(self, event)
        if event == "PLAYER_ENTERING_WORLD" and lastXP == nil then
            SyncXPState(true)
        else
            SyncXPState(false)
        end
        self:Refresh()
    end,

    OnUpdate = function()
        local s = GetXPStats()
        if s.isMax then
            return ns.ColorText(string.format("Lv %d (Max)", s.level), "FFD700")
        end

        local text = string.format("Lv %d: %s", s.level, ns.ColorText(string.format("%.1f%%", s.pct), "A882FF"))
        if s.rested > 0 then
            text = text .. " " .. ns.ColorText(string.format("R:%d%%", math.floor(s.restedPct + 0.5)), "69CCF0")
        end
        if s.ttlSeconds then
            text = text .. " " .. ns.ColorText("[" .. ns.FormatDuration(s.ttlSeconds, true) .. "]", "B0B0B0")
        end
        return text
    end,

    OnTooltip = function(_, tooltip)
        local s = GetXPStats()

        tooltip:AddLine("Experience", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Level", string.format("%d / %d", s.level, s.maxLevel), 0.85, 0.85, 0.85, 1, 1, 1)

        if s.isMax then
            tooltip:AddLine("Maximum level reached.", 1, 0.82, 0)
            return
        end

        tooltip:AddDoubleLine(
            "Current XP",
            string.format("%s / %s (%.1f%%)", ns.FormatNumber(s.xp), ns.FormatNumber(s.xpMax), s.pct),
            0.85, 0.85, 0.85, 1, 1, 1
        )
        tooltip:AddDoubleLine(
            "Remaining XP",
            string.format("%s (%.1f%%)", ns.FormatNumber(s.remaining), 100 - s.pct),
            0.85, 0.85, 0.85, 0.9, 0.9, 0.9
        )
        tooltip:AddDoubleLine(
            "Rested XP",
            s.rested > 0
                and ns.ColorText(string.format("%s (%.0f%% of level)", ns.FormatNumber(s.rested), s.restedPct), "69CCF0")
                or ns.ColorText("None", "888888"),
            0.85, 0.85, 0.85, 1, 1, 1
        )

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Session XP", ns.FormatNumber(s.sessionXP), 0.85, 0.85, 0.85, 0.4, 1, 0.4)
        if s.xpPerHour > 0 then
            tooltip:AddDoubleLine("XP / Hour", ns.FormatNumber(math.floor(s.xpPerHour + 0.5)), 0.85, 0.85, 0.85, 1, 1, 1)
            tooltip:AddDoubleLine("Time to Level", s.ttlSeconds and ns.FormatDuration(s.ttlSeconds) or "--", 0.85, 0.85, 0.85, 1, 0.82, 0)
        else
            tooltip:AddDoubleLine("XP / Hour", ns.ColorText("Calculating...", "888888"), 0.85, 0.85, 0.85, 1, 1, 1)
            tooltip:AddDoubleLine("Time to Level", ns.ColorText("--", "888888"), 0.85, 0.85, 0.85, 1, 1, 1)
        end
    end,
})
