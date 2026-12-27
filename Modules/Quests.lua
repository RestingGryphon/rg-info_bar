local _, ns = ...

local function GetQuestCounts()
    local active, ready, maxQ = 0, 0, 40
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local okMax, m = pcall(C_QuestLog.GetMaxNumQuestsCanAccept)
        if okMax and type(m) == "number" and m > 0 then maxQ = m end
        local okN, n = pcall(C_QuestLog.GetNumQuestLogEntries)
        if okN and type(n) == "number" then
            for i = 1, n do
                local okI, info = pcall(C_QuestLog.GetInfo, i)
                if okI and type(info) == "table" and not info.isHeader and not info.isBounty then
                    active = active + 1
                    local qid = info.questID
                    if qid and C_QuestLog.IsComplete then
                        local okC, done = pcall(C_QuestLog.IsComplete, qid)
                        if okC and done == true then
                            ready = ready + 1
                        end
                    end
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local okN, n = pcall(GetNumQuestLogEntries)
        if okN and type(n) == "number" then
            for i = 1, n do
                local okI, _, _, _, isHeader, _, isComplete = pcall(GetQuestLogTitle, i)
                if okI and not isHeader then
                    active = active + 1
                    if isComplete == 1 then ready = ready + 1 end
                end
            end
        end
    end
    return active, ready, maxQ
end

ns:RegisterModule({
    id = "quests",
    label = "Quests",
    defaultSide = "CENTER",
    defaultOrder = 10,
    defaultEnabled = true,
    events = {
        "PLAYER_ENTERING_WORLD",
        "QUEST_LOG_UPDATE",
        "QUEST_ACCEPTED",
        "QUEST_REMOVED",
        "QUEST_TURNED_IN",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local active, ready, maxQ = GetQuestCounts()
        local base = string.format("Q: %d/%d", active, maxQ)
        if ready > 0 then
            return base .. " " .. ns.ColorText("(" .. ready .. " ready)", "55EE77")
        end
        return base
    end,

    OnClick = function(_, button)
        local fn = _G.SlashCmdList and _G.SlashCmdList["WOWQUESTS"]
        if type(fn) ~= "function" then return false end
        if button == "RightButton" then
            fn("")
        else
            fn("tracker")
        end
        return true
    end,

    OnTooltip = function(_, tooltip)
        local active, ready, maxQ = GetQuestCounts()
        tooltip:AddLine("Quests", 1, 0.82, 0)
        tooltip:AddDoubleLine("Active", string.format("%d / %d", active, maxQ), 0.8, 0.8, 0.8, 1, 1, 1)
        tooltip:AddDoubleLine("Ready to turn in", tostring(ready), 0.8, 0.8, 0.8, ready > 0 and 0.35 or 0.7, ready > 0 and 0.95 or 0.7, ready > 0 and 0.45 or 0.7)
        tooltip:AddDoubleLine("Free slots", tostring(math.max(0, maxQ - active)), 0.8, 0.8, 0.8, 0.9, 0.9, 0.9)
        if _G.SlashCmdList and _G.SlashCmdList["WOWQUESTS"] then
            tooltip:AddLine(" ")
            tooltip:AddLine("Left-click: Toggle Quest Tracker", 0.7, 0.7, 0.7)
            tooltip:AddLine("Right-click: Open Quests Options", 0.7, 0.7, 0.7)
        end
    end,
})
