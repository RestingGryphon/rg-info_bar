local _, ns = ...

local function GetCurrentZoneKey()
    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
    local sub = (GetSubZoneText and GetSubZoneText()) or ""
    if sub ~= "" and sub:lower() ~= zone:lower() then
        return zone .. " - " .. sub
    end
    return zone
end

local function FormatDur(sec)
    sec = math.floor((sec or 0) + 0.5)
    if sec < 60 then return string.format("%ds", sec) end
    if sec < 3600 then return string.format("%dm %ds", math.floor(sec / 60), sec % 60) end
    return string.format("%dh %dm", math.floor(sec / 3600), math.floor((sec % 3600) / 60))
end

ns:RegisterModule({
    id = "fishing",
    label = "Fishing",
    defaultSide = "CENTER",
    defaultOrder = 30,
    defaultEnabled = true,
    updateInterval = 0.75,
    events = {
        "PLAYER_ENTERING_WORLD",
        "LOOT_READY",
        "UNIT_SPELLCAST_CHANNEL_STOP",
        "ZONE_CHANGED_NEW_AREA",
        "ZONE_CHANGED",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local db = _G.RGFishingDB
        if type(db) ~= "table" then
            return ns.ColorText("Fish: --", "888888")
        end
        local on = db.fishingMode and true or false
        if on then
            local rec = db.locations and db.locations[GetCurrentZoneKey()]
            local caught = rec and rec.catches or 0
            return "Fish: " .. ns.ColorText("ON (" .. caught .. ")", "55EE77")
        end
        return "Fish: " .. ns.ColorText("OFF", "888888")
    end,

    OnClick = function(self, button)
        local fn = _G.SlashCmdList and _G.SlashCmdList["RGFISHING"]
        if type(fn) ~= "function" then return false end
        if button == "RightButton" then
            fn("stats")
        else
            fn("toggle")
            if self and self.Refresh then
                self:Refresh()
            end
        end
        return true
    end,

    OnTooltip = function(_, tooltip)
        tooltip:AddLine("RG's Simple Fishing", 0.30, 0.72, 1.0)
        local db = _G.RGFishingDB
        if type(db) ~= "table" then
            tooltip:AddLine("Addon not loaded.", 0.7, 0.7, 0.7)
            return
        end
        local on = db.fishingMode and true or false
        tooltip:AddDoubleLine("Fishing Mode", on and "ON" or "OFF", 0.8, 0.8, 0.8, on and 0.35 or 0.7, on and 0.95 or 0.7, on and 0.45 or 0.7)
        local zKey = GetCurrentZoneKey()
        local rec = db.locations and db.locations[zKey]
        if rec then
            tooltip:AddLine(" ")
            tooltip:AddLine(zKey, 1, 0.85, 0.25)
            tooltip:AddDoubleLine("Time", FormatDur(rec.totalSeconds), 0.8, 0.8, 0.8, 1, 1, 1)
            tooltip:AddDoubleLine("Casts / Caught", string.format("%d / %d", rec.casts or 0, rec.catches or 0), 0.8, 0.8, 0.8, 1, 1, 1)
        end
        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Toggle Fishing Mode", 0.7, 0.7, 0.7)
        tooltip:AddLine("Right-click: Open Stats Window", 0.7, 0.7, 0.7)
    end,
})
