local _, ns = ...

local AMMO_SLOT_ID = INVSLOT_AMMO or 0
local SOUL_SHARD_ID = 6265

local CLASS_REAGENTS = {
    MAGE = {
        { id = 17031, name = "Rune of Teleportation", short = "Tele" },
        { id = 17032, name = "Rune of Portals",       short = "Portal" },
        { id = 17020, name = "Arcane Powder",         short = "Powder" },
    },
    PRIEST = {
        { id = 17029, name = "Sacred Candle", short = "Candle" },
        { id = 17028, name = "Holy Candle",   short = "Candle" },
    },
    ROGUE = {
        { id = 5140, name = "Flash Powder",    short = "Flash" },
        { id = 5530, name = "Blinding Powder", short = "Blind" },
    },
    DRUID = {
        { id = 17026, name = "Wild Thornroot",    short = "Thornroot" },
        { id = 17021, name = "Wild Berries",      short = "Berries" },
        { id = 17038, name = "Ironwood Seed",     short = "Seed" },
        { id = 17037, name = "Hornbeam Seed",     short = "Seed" },
        { id = 17036, name = "Ashwood Seed",      short = "Seed" },
        { id = 17035, name = "Stranglethorn Seed", short = "Seed" },
        { id = 17034, name = "Maple Seed",        short = "Seed" },
    },
    PALADIN = {
        { id = 21177, name = "Symbol of Kings",    short = "Kings" },
        { id = 17033, name = "Symbol of Divinity", short = "Divinity" },
    },
    SHAMAN = {
        { id = 17030, name = "Ankh",              short = "Ankh" },
        { id = 17057, name = "Shiny Fish Scales", short = "Scales" },
        { id = 17058, name = "Fish Oil",          short = "Oil" },
    },
    WARLOCK = {
        { id = SOUL_SHARD_ID, name = "Soul Shard",       short = "Shards" },
        { id = 5565,          name = "Infernal Stone",   short = "Infernal" },
        { id = 16583,         name = "Demonic Figurine", short = "Figurine" },
    },
}

local function GetCountColor(count, lowThreshold, warnThreshold)
    if count <= lowThreshold then
        return "FF4444"
    elseif count <= warnThreshold then
        return "FFD100"
    else
        return "55DD55"
    end
end

local function CollectTrackedItems()
    local tracked = {}
    local ammoEntry = nil

    -- 1. Equipped Ammo Slot (Classic Era slot 0)
    if GetInventoryItemID and GetInventoryItemCount then
        local ok, ammoItemID = pcall(GetInventoryItemID, "player", AMMO_SLOT_ID)
        if ok and ammoItemID then
            local okCount, ammoCount = pcall(GetInventoryItemCount, "player", AMMO_SLOT_ID)
            ammoCount = (okCount and tonumber(ammoCount)) or 0
            local itemName = ns.API.GetItemInfo(ammoItemID) or "Ammo"
            ammoEntry = {
                id = ammoItemID,
                name = itemName,
                short = "Ammo",
                count = ammoCount,
                isAmmo = true,
            }
            if ammoCount > 0 then
                tracked[#tracked + 1] = ammoEntry
            end
        end
    end

    -- 2. Class Reagents & Warlock Soul Shards
    local _, classFile = UnitClass("player")
    local reagents = classFile and CLASS_REAGENTS[classFile]
    local seenIDs = {}

    if reagents then
        for _, item in ipairs(reagents) do
            local count = ns.API.GetItemCount(item.id, false, false)
            if count > 0 then
                seenIDs[item.id] = true
                local liveName = ns.API.GetItemInfo(item.id)
                tracked[#tracked + 1] = {
                    id = item.id,
                    name = liveName or item.name,
                    short = item.short,
                    count = count,
                    isSoulShard = (item.id == SOUL_SHARD_ID),
                }
            end
        end
    end

    -- Also catch Soul Shards if carried on any character
    if not seenIDs[SOUL_SHARD_ID] then
        local shardCount = ns.API.GetItemCount(SOUL_SHARD_ID, false, false)
        if shardCount > 0 then
            tracked[#tracked + 1] = {
                id = SOUL_SHARD_ID,
                name = ns.API.GetItemInfo(SOUL_SHARD_ID) or "Soul Shard",
                short = "Shards",
                count = shardCount,
                isSoulShard = true,
            }
        end
    end

    return tracked, ammoEntry
end

ns:RegisterModule({
    id = "ammo",
    label = "Ammo & Reagents",
    defaultSide = "CENTER",
    defaultOrder = 20,
    defaultEnabled = true,
    events = {
        "BAG_UPDATE_DELAYED",
        "PLAYER_EQUIPMENT_CHANGED",
        "UNIT_INVENTORY_CHANGED",
        "PLAYER_ENTERING_WORLD",
    },

    OnEvent = function(self, event, unit)
        if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then
            return
        end
        self:Refresh()
    end,

    OnUpdate = function()
        local tracked = CollectTrackedItems()
        if #tracked == 0 then
            return nil, true
        end

        local primary = tracked[1]
        local hex
        if primary.isAmmo then
            hex = GetCountColor(primary.count, 50, 200)
        elseif primary.isSoulShard then
            hex = GetCountColor(primary.count, 3, 8)
        else
            hex = GetCountColor(primary.count, 2, 5)
        end

        local text = primary.short .. ": " .. ns.ColorText(ns.FormatNumber(primary.count), hex)
        if #tracked > 1 then
            local extra = tracked[2]
            text = text .. ns.ColorText(string.format(" | %s: %d", extra.short, extra.count), "C0C0C0")
        end
        return text, false
    end,

    OnTooltip = function(_, tooltip)
        local tracked = CollectTrackedItems()
        tooltip:AddLine("Ammo & Class Reagents", 1, 0.82, 0)
        tooltip:AddLine(" ")

        if #tracked == 0 then
            tooltip:AddLine("No tracked ammo or class reagents carried.", 0.7, 0.7, 0.7)
            return
        end

        for _, item in ipairs(tracked) do
            local label = item.isAmmo and (item.name .. " (Equipped)") or item.name
            local hex
            if item.isAmmo then
                hex = GetCountColor(item.count, 50, 200)
            elseif item.isSoulShard then
                hex = GetCountColor(item.count, 3, 8)
            else
                hex = GetCountColor(item.count, 2, 5)
            end
            tooltip:AddDoubleLine(label, ns.ColorText(ns.FormatNumber(item.count), hex), 0.9, 0.9, 0.9, 1, 1, 1)
        end
    end,
})
