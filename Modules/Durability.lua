local _, ns = ...

local DURABILITY_SLOTS = {
    { id = 1,  name = "Head" },
    { id = 3,  name = "Shoulder" },
    { id = 5,  name = "Chest" },
    { id = 6,  name = "Waist" },
    { id = 7,  name = "Legs" },
    { id = 8,  name = "Feet" },
    { id = 9,  name = "Wrist" },
    { id = 10, name = "Hands" },
    { id = 16, name = "Main Hand" },
    { id = 17, name = "Off Hand" },
    { id = 18, name = "Ranged" },
}

-- Hidden scan tooltip used strictly to read repair cost estimates (NO auto-repair).
local scanTip = CreateFrame("GameTooltip", "WoWInfoBarDurabilityScanTip", nil, "GameTooltipTemplate")
scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")

local function GetDurabilityColor(pct)
    if pct < 40 then
        return "FF4444"
    elseif pct < 75 then
        return "FFD100"
    else
        return "55DD55"
    end
end

local function ScanDurability()
    if type(GetInventoryItemDurability) ~= "function" then
        return 100, 100, 0, {}
    end

    local lowestPct = 100
    local sumCurrent = 0
    local sumMax = 0
    local totalRepairCost = 0
    local damagedSlots = {}
    local equippedDurableCount = 0

    for _, slot in ipairs(DURABILITY_SLOTS) do
        local current, maximum = GetInventoryItemDurability(slot.id)
        if current and maximum and maximum > 0 then
            equippedDurableCount = equippedDurableCount + 1
            local pct = (current / maximum) * 100
            if pct < lowestPct then
                lowestPct = pct
            end
            sumCurrent = sumCurrent + current
            sumMax = sumMax + maximum

            local repairCost = 0
            if current < maximum then
                scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
                scanTip:ClearLines()
                local _, _, cost = scanTip:SetInventoryItem("player", slot.id)
                if type(cost) == "number" and cost > 0 then
                    repairCost = cost
                    totalRepairCost = totalRepairCost + cost
                end

                local itemLink = GetInventoryItemLink and GetInventoryItemLink("player", slot.id)
                damagedSlots[#damagedSlots + 1] = {
                    slotName = slot.name,
                    itemLink = itemLink,
                    current = current,
                    maximum = maximum,
                    pct = pct,
                    repairCost = repairCost,
                }
            end
        end
    end

    local avgPct = (sumMax > 0) and ((sumCurrent / sumMax) * 100) or 100
    if equippedDurableCount == 0 then
        lowestPct = 100
        avgPct = 100
    end

    table.sort(damagedSlots, function(a, b)
        return a.pct < b.pct
    end)

    return lowestPct, avgPct, totalRepairCost, damagedSlots
end

ns:RegisterModule({
    id = "durability",
    label = "Durability",
    defaultSide = "LEFT",
    defaultOrder = 30,
    defaultEnabled = true,
    events = {
        "UPDATE_INVENTORY_DURABILITY",
        "PLAYER_EQUIPMENT_CHANGED",
        "MERCHANT_CLOSED",
        "PLAYER_ENTERING_WORLD",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local lowestPct, avgPct = ScanDurability()
        local lowInt = math.floor(lowestPct + 0.5)
        local avgInt = math.floor(avgPct + 0.5)
        local hex = GetDurabilityColor(lowInt)

        if lowInt < avgInt then
            return "Dur: " .. ns.ColorText(lowInt .. "%", hex) .. ns.ColorText(" (" .. avgInt .. "%)", "AAAAAA")
        end
        return "Dur: " .. ns.ColorText(lowInt .. "%", hex)
    end,

    OnTooltip = function(_, tooltip)
        local lowestPct, avgPct, totalRepairCost, damagedSlots = ScanDurability()
        local lowInt = math.floor(lowestPct + 0.5)
        local avgInt = math.floor(avgPct + 0.5)

        tooltip:AddLine("Equipment Durability", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Lowest Slot", ns.ColorText(lowInt .. "%", GetDurabilityColor(lowInt)), 0.9, 0.9, 0.9, 1, 1, 1)
        tooltip:AddDoubleLine("Average Equipped", ns.ColorText(avgInt .. "%", GetDurabilityColor(avgInt)), 0.9, 0.9, 0.9, 1, 1, 1)

        if #damagedSlots > 0 then
            tooltip:AddLine(" ")
            tooltip:AddLine("Damaged Equipment", 0.65, 0.82, 1)
            for _, item in ipairs(damagedSlots) do
                local pctInt = math.floor(item.pct + 0.5)
                local left = item.slotName
                if item.itemLink then
                    left = left .. ": " .. item.itemLink
                end
                local right = ns.ColorText(string.format("%d%% (%d/%d)", pctInt, item.current, item.maximum), GetDurabilityColor(pctInt))
                if item.repairCost > 0 then
                    right = right .. "  " .. ns.FormatMoney(item.repairCost, false, true)
                end
                tooltip:AddDoubleLine(left, right, 0.9, 0.9, 0.9, 1, 1, 1)
            end
        else
            tooltip:AddLine(" ")
            tooltip:AddLine("All equipped items are at 100%.", 0.35, 0.9, 0.35)
        end

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine(
            "Estimated Repair Cost",
            totalRepairCost > 0 and ns.FormatMoney(totalRepairCost) or ns.ColorText("None", "55DD55"),
            1, 0.82, 0, 1, 1, 1
        )
    end,
})
