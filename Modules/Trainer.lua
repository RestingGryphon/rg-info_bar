local _, ns = ...

local function FormatCostCompact(copper)
    copper = math.floor((copper or 0) + 0.5)
    if copper <= 0 then return nil end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then
        return string.format("%dg %ds", g, s)
    elseif s > 0 then
        return string.format("%ds %dc", s, c)
    end
    return string.format("%dc", c)
end

local function GetTrainerSummary()
    local api = _G.RGTrainerListAPI
    if type(api) == "table" and type(api.GetAvailableSummary) == "function" then
        local ok, count, copper, isEst, fromLive = pcall(api.GetAvailableSummary)
        if ok then
            return count or 0, copper or 0, isEst and true or false, fromLive and true or false
        end
    end
    return nil, 0, false, false
end

ns:RegisterModule({
    id = "trainer",
    label = "Trainer",
    defaultSide = "CENTER",
    defaultOrder = 20,
    defaultEnabled = true,
    updateInterval = 2.0,
    events = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_LEVEL_UP",
        "TRAINER_SHOW",
        "TRAINER_UPDATE",
        "SPELLS_CHANGED",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        if not (_G.SlashCmdList and _G.SlashCmdList["WOWTRAINERLIST"]) then
            return ns.ColorText("Train: --", "888888")
        end
        local count, copper, isEst = GetTrainerSummary()
        if count == nil then
            return "Train: " .. ns.ColorText("...", "99AABB")
        end
        if count == 0 then
            return "Train: " .. ns.ColorText("OK", "99AABB")
        end
        local costStr = FormatCostCompact(copper)
        if costStr then
            local prefix = isEst and "~" or ""
            return "Train: " .. ns.ColorText(tostring(count), "55EE77") .. " (" .. ns.ColorText(prefix .. costStr, "FFD700") .. ")"
        end
        return "Train: " .. ns.ColorText(tostring(count), "55EE77")
    end,

    OnClick = function(_, button)
        local fn = _G.SlashCmdList and _G.SlashCmdList["WOWTRAINERLIST"]
        if type(fn) ~= "function" then return false end
        if button == "RightButton" then
            fn("profs")
        else
            fn("")
        end
        return true
    end,

    OnTooltip = function(_, tooltip)
        tooltip:AddLine("RG's Simple Trainer List", 0.42, 0.85, 1.0)
        if not (_G.SlashCmdList and _G.SlashCmdList["WOWTRAINERLIST"]) then
            tooltip:AddLine("Addon not loaded.", 0.7, 0.7, 0.7)
            return
        end
        local count, copper, isEst, fromLive = GetTrainerSummary()
        if count ~= nil then
            tooltip:AddDoubleLine("Available spells", tostring(count), 0.8, 0.8, 0.8, count > 0 and 0.35 or 0.9, count > 0 and 0.95 or 0.9, count > 0 and 0.45 or 0.9)
            local costStr = FormatCostCompact(copper)
            if count > 0 and costStr then
                local label = isEst and "Est. total cost" or "Total cost"
                tooltip:AddDoubleLine(label, (isEst and "~" or "") .. costStr, 0.8, 0.8, 0.8, 1, 0.85, 0.2)
            end
            tooltip:AddDoubleLine("Data source", fromLive and "Live trainer" or "Built-in catalog", 0.7, 0.7, 0.7, 0.8, 0.85, 0.9)
        end
        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Toggle Class Spells", 0.7, 0.7, 0.7)
        tooltip:AddLine("Right-click: Open Professions Tab", 0.7, 0.7, 0.7)
    end,
})
