local _, ns = ...

local function GetWaypointSummary()
    local api = _G.WoWWaypointsAPI
    if type(api) ~= "table" or type(api.GetWaypoint) ~= "function" then
        return nil, nil
    end
    local ok, wp = pcall(api.GetWaypoint)
    if not ok or type(wp) ~= "table" then
        return nil, nil
    end
    local distText = nil
    if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and C_Map.GetMapWorldSize then
        local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
        if okM and mapID and mapID == wp.mapID then
            local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
            local okS, w, h = pcall(C_Map.GetMapWorldSize, mapID)
            if okP and pos and okS and w and h and w > 0 and h > 0 then
                local okXY, px, py = pcall(function() return pos.x, pos.y end)
                if okXY and type(px) == "number" and type(py) == "number" then
                    local dx = (wp.x - px) * w
                    local dy = (py - wp.y) * h
                    local d = math.sqrt(dx * dx + dy * dy)
                    distText = string.format("%d yd", math.floor(d + 0.5))
                end
            end
        end
    end
    return wp, distText
end

ns:RegisterModule({
    id = "waypoint",
    label = "Waypoint",
    defaultSide = "CENTER",
    defaultOrder = 40,
    defaultEnabled = true,
    updateInterval = 0.5,
    events = {
        "PLAYER_ENTERING_WORLD",
        "ZONE_CHANGED_NEW_AREA",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local wp, dist = GetWaypointSummary()
        if not wp then
            return ""
        end
        if dist then
            return "WP: " .. ns.ColorText(dist, "69CCF0")
        end
        return "WP: " .. ns.ColorText(wp.title or "Active", "69CCF0")
    end,

    OnClick = function(_, button)
        if button == "RightButton" then
            local api = _G.WoWWaypointsAPI
            if type(api) == "table" and type(api.ClearWaypoint) == "function" then
                pcall(api.ClearWaypoint)
            end
        end
        return true
    end,

    OnTooltip = function(_, tooltip)
        local wp, dist = GetWaypointSummary()
        tooltip:AddLine("RG's Simple Waypoints", 0.36, 0.90, 0.56)
        if not wp then
            tooltip:AddLine("No active waypoint.", 0.7, 0.7, 0.7)
            return
        end
        tooltip:AddDoubleLine("Target", wp.title or "Waypoint", 0.8, 0.8, 0.8, 1, 1, 1)
        tooltip:AddDoubleLine("Coords", string.format("%.1f, %.1f", (wp.x or 0) * 100, (wp.y or 0) * 100), 0.8, 0.8, 0.8, 0.9, 0.9, 0.9)
        if dist then
            tooltip:AddDoubleLine("Distance", dist, 0.8, 0.8, 0.8, 0.4, 0.9, 1)
        end
        tooltip:AddLine(" ")
        tooltip:AddLine("Right-click: Clear waypoint", 0.7, 0.7, 0.7)
    end,
})
