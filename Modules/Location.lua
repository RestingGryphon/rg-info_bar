local _, ns = ...

local PVP_ZONE_COLORS = {
    sanctuary = "69CCF0",
    friendly  = "55DD55",
    contested = "FFD100",
    hostile   = "FF4444",
    arena     = "FF5555",
    combat    = "FF4444",
}

local function GetLocationInfo()
    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "Unknown"
    local subzone = (GetSubZoneText and GetSubZoneText()) or ""
    local pvpType = GetZonePVPInfo and GetZonePVPInfo()
    local x, y = ns.API.GetPlayerMapPosition()
    return zone, subzone, pvpType, x, y
end

ns:RegisterModule({
    id = "location",
    label = "Location",
    defaultSide = "LEFT",
    defaultOrder = 10,
    defaultEnabled = true,
    events = {
        "ZONE_CHANGED",
        "ZONE_CHANGED_INDOORS",
        "ZONE_CHANGED_NEW_AREA",
        "PLAYER_ENTERING_WORLD",
    },
    interval = 0.5,

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local zone, subzone, pvpType, x, y = GetLocationInfo()
        local hex = PVP_ZONE_COLORS[pvpType] or "E8E8E8"
        local displayName = zone
        if subzone ~= "" and subzone ~= zone then
            displayName = zone .. ": " .. subzone
        end

        local text = ns.ColorText(displayName, hex)
        if x and y then
            text = text .. ns.ColorText(string.format(" (%.1f, %.1f)", x * 100, y * 100), "C8C8C8")
        end
        return text
    end,

    OnTooltip = function(_, tooltip)
        local zone, subzone, pvpType, x, y = GetLocationInfo()
        local bindLoc = (GetBindLocation and GetBindLocation()) or "Unknown"

        tooltip:AddLine("Location", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Zone", zone, 0.85, 0.85, 0.85, 1, 1, 1)
        if subzone ~= "" and subzone ~= zone then
            tooltip:AddDoubleLine("Subzone", subzone, 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)
        end
        if pvpType then
            local statusLabel = pvpType:sub(1, 1):upper() .. pvpType:sub(2)
            tooltip:AddDoubleLine("PvP Status", ns.ColorText(statusLabel, PVP_ZONE_COLORS[pvpType] or "FFFFFF"), 0.85, 0.85, 0.85, 1, 1, 1)
        end
        if x and y then
            tooltip:AddDoubleLine("Coordinates", string.format("%.1f, %.1f", x * 100, y * 100), 0.85, 0.85, 0.85, 1, 1, 1)
        else
            tooltip:AddDoubleLine("Coordinates", ns.ColorText("Unavailable (Instance)", "888888"), 0.85, 0.85, 0.85, 1, 1, 1)
        end

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Hearthstone Bind", bindLoc, 0.85, 0.85, 0.85, 0.65, 0.9, 1)
        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Insert location into chat", 0.6, 0.8, 1)
    end,

    OnClick = function(_, button)
        if button ~= "LeftButton" then
            return false
        end
        local zone, _, _, x, y = GetLocationInfo()
        local msg
        if x and y then
            msg = string.format("[%s (%.1f, %.1f)]", zone, x * 100, y * 100)
        else
            msg = string.format("[%s]", zone)
        end

        local editBox = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
        if editBox then
            editBox:Insert(msg)
        elseif ChatFrame1EditBox and ChatFrame1EditBox:IsShown() then
            ChatFrame1EditBox:Insert(msg)
        else
            ns.Print(msg)
        end
        return true
    end,
})
