local _, ns = ...

local function FormatProfessions(profs)
    if type(profs) ~= "table" or #profs == 0 then
        return nil
    end
    local parts = {}
    for _, p in ipairs(profs) do
        if p.name then
            parts[#parts + 1] = string.format("%s %d/%d", p.name, p.rank or 0, p.maxRank or 0)
        end
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, ", ")
end

local function GetAltMoney(alt)
    if alt.isCurrent and GetMoney and ns.playerState and ns.playerState.inWorld and not ns.playerState.isLoggingOut then
        local live = GetMoney()
        if type(live) == "number" and (live > 0 or ns.playerState.moneyConfirmed) then
            return live
        end
    end
    return (alt.data and alt.data.money) or 0
end

local function AddAltEntryToTooltip(tooltip, alt, maxLevel)
    local d = alt.data
    local hex = ns.GetClassColorHex(d.classFile)
    local nameStr = ns.ColorText(alt.name, hex)
    if alt.isCurrent then
        nameStr = nameStr .. ns.ColorText(" (current)", "FFD700")
    end

    local zoneText = (d.zone and d.zone ~= "") and d.zone or "Unknown"
    local leftHeader = string.format("%s  %s  %s",
        nameStr,
        ns.ColorText("Lv " .. tostring(d.level or 0), "E0E0E0"),
        ns.ColorText(zoneText, "A8B8C8"))
    local rightHeader = ns.FormatMoney(GetAltMoney(alt))
    tooltip:AddDoubleLine(leftHeader, rightHeader, 1, 1, 1, 1, 1, 1)

    local detailParts = {}
    if d.bagTotal and d.bagTotal > 0 then
        detailParts[#detailParts + 1] = string.format("Bags: %d/%d free", d.bagFree or 0, d.bagTotal)
    end

    local lvl = d.level or 0
    if lvl < maxLevel and d.xpMax and d.xpMax > 0 then
        local restedPct = math.floor(((d.restedXP or 0) / d.xpMax) * 100 + 0.5)
        if restedPct > 0 then
            detailParts[#detailParts + 1] = ns.ColorText(string.format("Rested: %d%%", restedPct), "69CCF0")
        end
    end

    if d.hearthstone and d.hearthstone ~= "" then
        detailParts[#detailParts + 1] = "HS: " .. d.hearthstone
    end

    local seenStr = alt.isCurrent and ns.ColorText("Online", "55DD55") or ns.FormatRelativeTime(d.lastSeen)
    tooltip:AddDoubleLine("  " .. table.concat(detailParts, "  |  "), seenStr, 0.72, 0.72, 0.72, 0.72, 0.72, 0.72)

    local profStr = FormatProfessions(d.professions)
    if profStr then
        tooltip:AddLine("  " .. ns.ColorText("Professions: ", "90B4D8") .. profStr, 0.82, 0.82, 0.82, true)
    end
end

ns:RegisterModule({
    id = "alts",
    label = "Alts",
    defaultSide = "RIGHT",
    defaultOrder = 10,
    defaultEnabled = true,
    events = {
        "PLAYER_ENTERING_WORLD",
        "PLAYER_MONEY",
        "BAG_UPDATE_DELAYED",
        "PLAYER_XP_UPDATE",
        "UPDATE_EXHAUSTION",
        "PLAYER_LEVEL_UP",
        "HEARTHSTONE_BOUND",
        "SKILL_LINES_CHANGED",
        "ZONE_CHANGED_NEW_AREA",
        "ZONE_CHANGED",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local realmOnly = (ns.db == nil) or (ns.db.showAltRealmOnly ~= false)
        local alts = ns:GetAltSnapshots(realmOnly)
        return "Alts: " .. ns.ColorText(tostring(#alts), "69CCF0")
    end,

    OnTooltip = function(_, tooltip)
        if ns.CaptureAltSnapshot then
            ns:CaptureAltSnapshot("ALTS_TOOLTIP")
        elseif ns.SyncCurrentMoney then
            ns:SyncCurrentMoney("ALTS_TOOLTIP")
        end
        local realmOnly = (ns.db == nil) or (ns.db.showAltRealmOnly ~= false)
        local currentRealm = ns:GetCurrentRealm()
        local alts = ns:GetAltSnapshots(realmOnly)
        local maxLevel = ns.API.GetMaxPlayerLevel()

        tooltip:AddLine(
            realmOnly and ("Tracked Characters (" .. currentRealm .. ")") or "Tracked Characters (All Realms)",
            1, 0.82, 0
        )

        if #alts == 0 then
            tooltip:AddLine(" ")
            tooltip:AddLine("No characters recorded yet.", 0.7, 0.7, 0.7)
            return
        end

        local totalGold = 0
        local lastRealm = nil

        for _, alt in ipairs(alts) do
            if (not realmOnly) and alt.realm ~= lastRealm then
                tooltip:AddLine(" ")
                tooltip:AddLine(alt.realm, 0.65, 0.85, 1)
                lastRealm = alt.realm
            else
                tooltip:AddLine(" ")
            end

            totalGold = totalGold + GetAltMoney(alt)
            AddAltEntryToTooltip(tooltip, alt, maxLevel)
        end

        tooltip:AddLine(" ")
        tooltip:AddDoubleLine(
            string.format("Total (%d character%s)", #alts, #alts == 1 and "" or "s"),
            ns.FormatMoney(totalGold),
            1, 0.82, 0, 1, 1, 1
        )
    end,
})
