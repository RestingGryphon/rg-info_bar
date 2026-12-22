local _, ns = ...

local HEARTHSTONE_ITEM_ID = 6948

local function GetHearthstoneStatus()
    local bindLoc = (GetBindLocation and GetBindLocation()) or "Unbound"
    local count = ns.API.GetItemCount(HEARTHSTONE_ITEM_ID, false, false)
    if count <= 0 then
        return bindLoc, false, 0, 0
    end

    local startTime, duration = ns.API.GetItemCooldown(HEARTHSTONE_ITEM_ID)
    startTime = startTime or 0
    duration = duration or 0

    local remaining = 0
    if startTime > 0 and duration > 1.5 then
        local now = GetTime and GetTime() or 0
        remaining = math.max(0, (startTime + duration) - now)
    end

    return bindLoc, true, remaining, duration
end

ns:RegisterModule({
    id = "hearthstone",
    label = "Hearthstone",
    defaultSide = "CENTER",
    defaultOrder = 10,
    defaultEnabled = true,
    events = {
        "HEARTHSTONE_BOUND",
        "BAG_UPDATE_DELAYED",
        "SPELL_UPDATE_COOLDOWN",
        "PLAYER_ENTERING_WORLD",
    },
    interval = 1.0,

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local bindLoc, hasItem, remaining = GetHearthstoneStatus()
        if not hasItem then
            return "HS: " .. bindLoc .. " " .. ns.ColorText("(Missing)", "FF5555")
        elseif remaining > 0 then
            return "HS: " .. bindLoc .. " " .. ns.ColorText("(" .. ns.FormatDuration(remaining) .. ")", "FFD100")
        else
            return "HS: " .. bindLoc .. " " .. ns.ColorText("(Ready)", "55DD55")
        end
    end,

    OnTooltip = function(_, tooltip)
        local bindLoc, hasItem, remaining, duration = GetHearthstoneStatus()

        tooltip:AddLine("Hearthstone", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Bind Location", bindLoc, 0.85, 0.85, 0.85, 0.65, 0.9, 1)

        if not hasItem then
            tooltip:AddDoubleLine("Status", ns.ColorText("Hearthstone not in bags", "FF5555"), 0.85, 0.85, 0.85, 1, 1, 1)
        elseif remaining > 0 then
            tooltip:AddDoubleLine("Status", ns.ColorText("On Cooldown", "FFD100"), 0.85, 0.85, 0.85, 1, 1, 1)
            tooltip:AddDoubleLine("Time Remaining", ns.FormatDuration(remaining), 0.85, 0.85, 0.85, 1, 0.9, 0.4)
            if duration > 0 then
                tooltip:AddDoubleLine("Cooldown Duration", ns.FormatDuration(duration), 0.75, 0.75, 0.75, 0.85, 0.85, 0.85)
            end
        else
            tooltip:AddDoubleLine("Status", ns.ColorText("Ready", "55DD55"), 0.85, 0.85, 0.85, 1, 1, 1)
        end
    end,
})
