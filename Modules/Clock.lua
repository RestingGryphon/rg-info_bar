local _, ns = ...

local function FormatClockTime(hour, minute, use24h)
    hour = tonumber(hour) or 0
    minute = tonumber(minute) or 0
    if use24h then
        return string.format("%02d:%02d", hour, minute)
    end
    local suffix = (hour >= 12) and "PM" or "AM"
    local h12 = hour % 12
    if h12 == 0 then
        h12 = 12
    end
    return string.format("%d:%02d %s", h12, minute, suffix)
end

local function GetLocalTimeStr(use24h)
    if use24h then
        return date("%H:%M")
    end
    local s = date("%I:%M %p")
    return s:gsub("^0", "")
end

local function GetServerTimeStr(use24h)
    if GetGameTime then
        local h, m = GetGameTime()
        return FormatClockTime(h, m, use24h)
    end
    return GetLocalTimeStr(use24h)
end

ns:RegisterModule({
    id = "clock",
    label = "Clock",
    defaultSide = "RIGHT",
    defaultOrder = 40,
    defaultEnabled = true,
    interval = 1.0,

    OnUpdate = function()
        local use24h = ns.db and ns.db.clock24h == true
        local useServer = ns.db and ns.db.clockServer == true
        if useServer then
            return GetServerTimeStr(use24h) .. ns.ColorText(" S", "88AACC")
        end
        return GetLocalTimeStr(use24h)
    end,

    OnTooltip = function(_, tooltip)
        local use24h = ns.db and ns.db.clock24h == true
        local useServer = ns.db and ns.db.clockServer == true
        local elapsed = (GetTime and GetTime() or 0) - (ns.session.startTime or 0)

        tooltip:AddLine("Clock & Session Time", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Local Time", GetLocalTimeStr(use24h) .. "  (" .. date("%a, %b %d") .. ")", 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Server Time", GetServerTimeStr(use24h), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Bar Mode", useServer and "Server Time" or "Local Time", 0.85, 0.85, 0.85, 0.65, 0.85, 1)

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Session Elapsed", ns.FormatDuration(elapsed), 0.85, 0.85, 0.85, 1, 1, 1)

        if ns.session.totalPlayed and ns.session.playedUpdatedAt then
            local sincePlayed = math.max(0, (GetTime and GetTime() or 0) - ns.session.playedUpdatedAt)
            tooltip:AddDoubleLine("Total /played", ns.FormatDuration(ns.session.totalPlayed + sincePlayed), 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)
            if ns.session.levelPlayed then
                tooltip:AddDoubleLine("This Level /played", ns.FormatDuration(ns.session.levelPlayed + sincePlayed), 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)
            end
        else
            tooltip:AddDoubleLine("/played", ns.ColorText("Run /played to track", "888888"), 0.85, 0.85, 0.85, 1, 1, 1)
        end

        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Toggle Local / Server time", 0.6, 0.8, 1)
    end,

    OnClick = function(self, button)
        if button ~= "LeftButton" or not ns.db then
            return false
        end
        ns.db.clockServer = not (ns.db.clockServer == true)
        self:Refresh()
        if ns.Options and ns.Options.Refresh then
            ns.Options:Refresh()
        end
        return true
    end,
})
