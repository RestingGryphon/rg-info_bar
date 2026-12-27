local _, ns = ...

local function GetTrainerAvailableCount()
    local db = _G.WoWTrainerListDB
    if type(db) ~= "table" then
        return nil, nil
    end
    local _, classFile = UnitClass("player")
    local lvl = (UnitLevel and UnitLevel("player")) or 1
    local list = db.trainedClassSpells and classFile and db.trainedClassSpells[classFile]
    if type(list) ~= "table" then
        return nil, "Visit trainer or open /wt"
    end
    local count = 0
    for i = 1, #list do
        local e = list[i]
        if type(e) == "table" and (e.level or 999) <= lvl and e.status == "available" then
            count = count + 1
        end
    end
    return count, nil
end

ns:RegisterModule({
    id = "trainer",
    label = "Trainer",
    defaultSide = "CENTER",
    defaultOrder = 20,
    defaultEnabled = true,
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
        local count = GetTrainerAvailableCount()
        if count and count > 0 then
            return "Train: " .. ns.ColorText(tostring(count), "55EE77")
        elseif count == 0 then
            return "Train: " .. ns.ColorText("OK", "99AABB")
        end
        return "Train: " .. ns.ColorText("/wt", "69CCF0")
    end,

    OnClick = function(_, button)
        local fn = _G.SlashCmdList and _G.SlashCmdList["WOWTRAINERLIST"]
        if type(fn) ~= "function" then return end
        if button == "RightButton" then
            fn("profs")
        else
            fn("")
        end
    end,

    OnTooltip = function(_, tooltip)
        tooltip:AddLine("RG's Simple Trainer List", 0.42, 0.85, 1.0)
        if not (_G.SlashCmdList and _G.SlashCmdList["WOWTRAINERLIST"]) then
            tooltip:AddLine("Addon not loaded.", 0.7, 0.7, 0.7)
            return
        end
        local count, note = GetTrainerAvailableCount()
        if count ~= nil then
            tooltip:AddDoubleLine("Cached available spells", tostring(count), 0.8, 0.8, 0.8, count > 0 and 0.35 or 0.9, count > 0 and 0.95 or 0.9, count > 0 and 0.45 or 0.9)
        elseif note then
            tooltip:AddLine(note, 0.75, 0.75, 0.75)
        end
        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Toggle Class Spells", 0.7, 0.7, 0.7)
        tooltip:AddLine("Right-click: Open Professions Tab", 0.7, 0.7, 0.7)
    end,
})
