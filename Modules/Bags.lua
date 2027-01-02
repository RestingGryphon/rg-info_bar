local _, ns = ...

local function GetSlotColor(free, total)
    if total <= 0 then
        return "AAAAAA"
    end
    local ratio = free / total
    if free <= 2 or ratio <= 0.10 then
        return "FF4444"
    elseif free <= 4 or ratio <= 0.25 then
        return "FFD100"
    else
        return "55DD55"
    end
end

ns:RegisterModule({
    id = "bags",
    label = "Bags",
    defaultSide = "LEFT",
    defaultOrder = 20,
    defaultEnabled = true,
    events = { "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD" },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local freeNormal, totalNormal = ns.API.GetBagCounts()
        local hex = GetSlotColor(freeNormal, totalNormal)
        return "Bags: " .. ns.ColorText(string.format("%d/%d", freeNormal, totalNormal), hex)
    end,

    OnTooltip = function(_, tooltip)
        local freeNormal, totalNormal, details = ns.API.GetBagCounts()
        local normalBags = {}
        local specialBags = {}

        for _, bag in ipairs(details) do
            if bag.isSpecial then
                specialBags[#specialBags + 1] = bag
            else
                normalBags[#normalBags + 1] = bag
            end
        end

        tooltip:AddLine("Bag Space", 1, 0.82, 0)
        tooltip:AddLine(" ")

        for _, bag in ipairs(normalBags) do
            local label
            if bag.bagID == 0 then
                label = "Backpack"
            elseif bag.total > 0 then
                label = string.format("Bag %d: %s", bag.bagID, bag.name or "Bag")
            else
                label = string.format("Bag %d: Empty Slot", bag.bagID)
            end

            if bag.total > 0 then
                local hex = GetSlotColor(bag.free, bag.total)
                local val = ns.ColorText(string.format("%d / %d free", bag.free, bag.total), hex)
                tooltip:AddDoubleLine(label, val, 0.9, 0.9, 0.9, 1, 1, 1)
            else
                tooltip:AddDoubleLine(label, ns.ColorText("--", "777777"), 0.55, 0.55, 0.55, 0.55, 0.55, 0.55)
            end
        end

        local usedNormal = totalNormal - freeNormal
        local totalHex = GetSlotColor(freeNormal, totalNormal)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine(
            "Normal Bags Total",
            ns.ColorText(string.format("%d free (%d/%d used)", freeNormal, usedNormal, totalNormal), totalHex),
            1, 0.82, 0, 1, 1, 1
        )

        if #specialBags > 0 then
            tooltip:AddLine(" ")
            tooltip:AddLine("Special Bags (Excluded)", 0.65, 0.80, 1)
            for _, bag in ipairs(specialBags) do
                local label = string.format("Bag %d: %s", bag.bagID, bag.name or "Special Bag")
                local val = string.format("%d / %d free", bag.free, bag.total)
                tooltip:AddDoubleLine(label, val, 0.8, 0.8, 0.8, 0.85, 0.85, 0.85)
            end
        end

        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Toggle all bags", 0.6, 0.8, 1)
        if _G.RGBagsAPI and type(_G.RGBagsAPI.ToggleSearch) == "function" then
            tooltip:AddLine("Right-click: Search alts' bags & bank", 0.35, 0.95, 0.55)
        end
    end,

    OnClick = function(_, button)
        local api = _G.RGBagsAPI
        if button == "RightButton" and api and type(api.ToggleSearch) == "function" then
            api.ToggleSearch()
            return true
        end
        if button == "LeftButton" then
            if api and type(api.ToggleBags) == "function" then
                api.ToggleBags()
                return true
            elseif ToggleAllBags then
                ToggleAllBags()
                return true
            end
        end
        return false
    end,
})
