local _, ns = ...

local function GetSessionGoldStats()
    local current = GetMoney and GetMoney() or 0
    local startMoney = ns.session.startMoney or current
    local net = current - startMoney
    local elapsed = (GetTime and GetTime() or 0) - (ns.session.startTime or 0)
    local perHour = 0
    if elapsed >= 10 then
        perHour = (net / elapsed) * 3600
    end
    return current, net, perHour, elapsed
end

ns:RegisterModule({
    id = "gold",
    label = "Gold",
    defaultSide = "LEFT",
    defaultOrder = 40,
    defaultEnabled = true,
    events = { "PLAYER_MONEY", "PLAYER_ENTERING_WORLD" },
    interval = 5,

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local current, net = GetSessionGoldStats()
        local text = ns.FormatMoney(current, false, true)
        if net ~= 0 then
            text = text .. " " .. ns.ColorText("(", "999999") .. ns.FormatMoney(net, true, true) .. ns.ColorText(")", "999999")
        end
        return text
    end,

    OnTooltip = function(_, tooltip)
        local current, net, perHour, elapsed = GetSessionGoldStats()

        tooltip:AddLine("Gold & Economy", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Current Character", ns.FormatMoney(current), 0.9, 0.9, 0.9, 1, 1, 1)
        tooltip:AddDoubleLine("Session Net", ns.FormatMoney(net, true), 0.9, 0.9, 0.9, 1, 1, 1)
        if elapsed >= 10 then
            tooltip:AddDoubleLine("Session Rate", ns.FormatMoney(perHour, true) .. "/hr", 0.9, 0.9, 0.9, 1, 1, 1)
        else
            tooltip:AddDoubleLine("Session Rate", ns.ColorText("Calculating...", "888888"), 0.9, 0.9, 0.9, 1, 1, 1)
        end
        tooltip:AddDoubleLine("Session Time", ns.FormatDuration(elapsed), 0.8, 0.8, 0.8, 0.9, 0.9, 0.9)

        local currentRealm = ns:GetCurrentRealm()
        local realmAlts = ns:GetAltSnapshots(true)
        local realmTotal = 0

        if #realmAlts > 0 then
            tooltip:AddLine(" ")
            tooltip:AddLine("Characters on " .. currentRealm, 0.65, 0.82, 1)
            for _, alt in ipairs(realmAlts) do
                local money = alt.isCurrent and current or (alt.data.money or 0)
                realmTotal = realmTotal + money
                local coloredName = ns.ColorText(alt.name, ns.GetClassColorHex(alt.data.classFile))
                if alt.isCurrent then
                    coloredName = coloredName .. ns.ColorText(" *", "FFD700")
                end
                tooltip:AddDoubleLine(coloredName, ns.FormatMoney(money), 1, 1, 1, 1, 1, 1)
            end
        else
            realmTotal = current
        end

        local grandTotal = 0
        local realmCount = 0
        if ns.db and type(ns.db.alts) == "table" then
            for realm, chars in pairs(ns.db.alts) do
                if type(chars) == "table" and next(chars) ~= nil then
                    realmCount = realmCount + 1
                    for charName, data in pairs(chars) do
                        if realm == currentRealm and charName == ns:GetCurrentChar() then
                            grandTotal = grandTotal + current
                        else
                            grandTotal = grandTotal + (data.money or 0)
                        end
                    end
                end
            end
        end
        if grandTotal == 0 then
            grandTotal = realmTotal
        end

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Realm Total (" .. currentRealm .. ")", ns.FormatMoney(realmTotal), 1, 0.82, 0, 1, 1, 1)
        if realmCount > 1 then
            tooltip:AddDoubleLine("Grand Total (All Realms)", ns.FormatMoney(grandTotal), 1, 0.82, 0, 1, 1, 1)
        end
    end,
})
