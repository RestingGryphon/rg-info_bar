local _, ns = ...

local baselineLifetimeHK = nil

local function GetSafePVPRank()
    if type(UnitPVPRank) == "function" and type(GetPVPRankInfo) == "function" then
        local pvpRank = UnitPVPRank("player")
        if pvpRank and pvpRank > 0 then
            local rankName, rankNumber = GetPVPRankInfo(pvpRank, "player")
            if rankNumber and rankNumber > 0 then
                return rankName or ("Rank " .. rankNumber), rankNumber
            end
        end
    end
    return nil, 0
end

local function GetSafePVPStats()
    local todayHK, todayHonor = 0, 0
    if type(GetPVPSessionStats) == "function" then
        local hk, hon = GetPVPSessionStats()
        todayHK = hk or 0
        todayHonor = hon or 0
    end

    local weekHK, weekHonor = 0, 0
    if type(GetPVPThisWeekStats) == "function" then
        local hk, hon = GetPVPThisWeekStats()
        weekHK = hk or 0
        weekHonor = hon or 0
    end

    local lifetimeHK, lifetimeDK = 0, 0
    if type(GetPVPLifetimeStats) == "function" then
        local hk, dk = GetPVPLifetimeStats()
        lifetimeHK = hk or 0
        lifetimeDK = dk or 0
    end

    return {
        todayHK = todayHK,
        todayHonor = todayHonor,
        weekHK = weekHK,
        weekHonor = weekHonor,
        lifetimeHK = lifetimeHK,
        lifetimeDK = lifetimeDK,
    }
end

local function SyncHKBaseline(reset)
    local stats = GetSafePVPStats()
    if reset or baselineLifetimeHK == nil then
        baselineLifetimeHK = stats.lifetimeHK
        ns.session.sessionHKs = 0
        return
    end
    if stats.lifetimeHK >= baselineLifetimeHK then
        ns.session.sessionHKs = stats.lifetimeHK - baselineLifetimeHK
    end
end

ns:RegisterModule({
    id = "honor",
    label = "Honor",
    defaultSide = "LEFT",
    defaultOrder = 60,
    defaultEnabled = true,
    events = {
        "PLAYER_PVP_KILLS_CHANGED",
        "PLAYER_PVP_RANK_CHANGED",
        "CHAT_MSG_COMBAT_HONOR_GAIN",
        "PLAYER_ENTERING_WORLD",
    },

    OnResetSession = function()
        SyncHKBaseline(true)
    end,

    OnEvent = function(self, event, msg)
        if event == "PLAYER_ENTERING_WORLD" and baselineLifetimeHK == nil then
            SyncHKBaseline(true)
        elseif event == "PLAYER_PVP_KILLS_CHANGED" then
            SyncHKBaseline(false)
        elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" and type(msg) == "string" then
            local honorNum = tonumber(msg:match("(%d+)"))
            if honorNum and honorNum > 0 then
                ns.session.sessionHonor = (ns.session.sessionHonor or 0) + honorNum
            end
            SyncHKBaseline(false)
        end
        self:Refresh()
    end,

    OnUpdate = function()
        local rankName, rankNumber = GetSafePVPRank()
        local sessionHKs = ns.session.sessionHKs or 0
        local sessionHonor = ns.session.sessionHonor or 0

        local base
        if rankNumber > 0 and rankName then
            base = ns.ColorText(string.format("R%d %s", rankNumber, rankName), "E6CC80")
        else
            base = ns.ColorText("Unranked", "A0A0A0")
        end

        if sessionHKs > 0 or sessionHonor > 0 then
            return string.format("%s %s",
                base,
                ns.ColorText(string.format("(%d HK, %s)", sessionHKs, ns.FormatNumber(sessionHonor)), "FF7777"))
        end
        return base
    end,

    OnTooltip = function(_, tooltip)
        local rankName, rankNumber = GetSafePVPRank()
        local stats = GetSafePVPStats()
        local sessionHKs = ns.session.sessionHKs or 0
        local sessionHonor = ns.session.sessionHonor or 0

        tooltip:AddLine("PvP & Honor", 1, 0.82, 0)
        tooltip:AddLine(" ")

        if rankNumber > 0 and rankName then
            tooltip:AddDoubleLine("PvP Rank", ns.ColorText(string.format("Rank %d - %s", rankNumber, rankName), "E6CC80"), 0.85, 0.85, 0.85, 1, 1, 1)
        else
            tooltip:AddDoubleLine("PvP Rank", ns.ColorText("Unranked", "888888"), 0.85, 0.85, 0.85, 1, 1, 1)
        end

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Session HKs / Honor", string.format("%s HK  /  %s", ns.FormatNumber(sessionHKs), ns.FormatNumber(sessionHonor)), 0.85, 0.85, 0.85, 0.4, 1, 0.4)
        tooltip:AddDoubleLine("Today", string.format("%s HK  /  %s Honor", ns.FormatNumber(stats.todayHK), ns.FormatNumber(stats.todayHonor)), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("This Week", string.format("%s HK  /  %s Honor", ns.FormatNumber(stats.weekHK), ns.FormatNumber(stats.weekHonor)), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Lifetime HKs", ns.FormatNumber(stats.lifetimeHK), 0.85, 0.85, 0.85, 1, 0.82, 0)
        if stats.lifetimeDK > 0 then
            tooltip:AddDoubleLine("Dishonorable Kills", ns.ColorText(ns.FormatNumber(stats.lifetimeDK), "FF4444"), 0.85, 0.85, 0.85, 1, 1, 1)
        end
    end,
})
