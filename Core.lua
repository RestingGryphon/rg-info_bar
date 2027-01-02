local ADDON_NAME, ns = ...

ns.ADDON_NAME = ADDON_NAME
ns.VERSION = "0.1.0"

--------------------------------------------------------------------------------
-- Defaults & SavedVariables Helpers
--------------------------------------------------------------------------------

ns.DEFAULTS = {
    enabled = true,
    height = 24,
    alpha = 0.78,
    fontSize = 12,
    adjustUI = true,
    clock24h = false,
    clockServer = false,
    showAltRealmOnly = true,
    modules = {},
    alts = {},
}

local function DeepCopy(src)
    if type(src) ~= "table" then
        return src
    end
    local copy = {}
    for k, v in pairs(src) do
        copy[k] = DeepCopy(v)
    end
    return copy
end

local function DeepMergeDefaults(target, defaults)
    if type(target) ~= "table" then
        return DeepCopy(defaults)
    end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = DeepCopy(v)
            else
                DeepMergeDefaults(target[k], v)
            end
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

ns.DeepMergeDefaults = DeepMergeDefaults

--------------------------------------------------------------------------------
-- Multi-Flavor Compatibility Layer (Classic Era 1.15.x primary + Retail safe)
--------------------------------------------------------------------------------

local API = {}
ns.API = API

function API.GetContainerNumSlots(bagID)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bagID) or 0
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bagID) or 0
    end
    return 0
end

function API.GetContainerNumFreeSlots(bagID)
    if C_Container and C_Container.GetContainerNumFreeSlots then
        return C_Container.GetContainerNumFreeSlots(bagID)
    elseif GetContainerNumFreeSlots then
        return GetContainerNumFreeSlots(bagID)
    end
    return 0, 0
end

function API.GetContainerItemLink(bagID, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bagID, slot)
    elseif GetContainerItemLink then
        return GetContainerItemLink(bagID, slot)
    end
    return nil
end

function API.GetContainerItemID(bagID, slot)
    if C_Container and C_Container.GetContainerItemID then
        return C_Container.GetContainerItemID(bagID, slot)
    elseif GetContainerItemID then
        return GetContainerItemID(bagID, slot)
    end
    return nil
end

function API.GetBagName(bagID)
    if bagID == 0 then
        return "Backpack"
    end
    if C_Container and C_Container.GetBagName then
        return C_Container.GetBagName(bagID)
    elseif GetBagName then
        return GetBagName(bagID)
    end
    return nil
end

function API.GetItemCount(item, includeBank, includeCharges)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(item, includeBank, includeCharges) or 0
    elseif GetItemCount then
        return GetItemCount(item, includeBank, includeCharges) or 0
    end
    return 0
end

function API.GetItemCooldown(itemID)
    if C_Container and C_Container.GetItemCooldown then
        return C_Container.GetItemCooldown(itemID)
    elseif C_Item and C_Item.GetItemCooldown then
        return C_Item.GetItemCooldown(itemID)
    elseif GetItemCooldown then
        return GetItemCooldown(itemID)
    end
    return 0, 0, 0
end

function API.GetItemInfo(item)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(item)
    elseif GetItemInfo then
        return GetItemInfo(item)
    end
    return nil
end

function API.GetCVar(name)
    if C_CVar and C_CVar.GetCVar then
        return C_CVar.GetCVar(name)
    elseif GetCVar then
        return GetCVar(name)
    end
    return nil
end

function API.SetCVar(name, value)
    if C_CVar and C_CVar.SetCVar then
        return C_CVar.SetCVar(name, value)
    elseif SetCVar then
        return SetCVar(name, value)
    end
    return false
end

function API.GetNumAddOns()
    if C_AddOns and C_AddOns.GetNumAddOns then
        return C_AddOns.GetNumAddOns()
    elseif GetNumAddOns then
        return GetNumAddOns()
    end
    return 0
end

function API.GetAddOnInfo(index)
    if C_AddOns and C_AddOns.GetAddOnInfo then
        return C_AddOns.GetAddOnInfo(index)
    elseif GetAddOnInfo then
        return GetAddOnInfo(index)
    end
    return nil
end

function API.GetPlayerMapPosition()
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then
        return nil, nil, nil
    end
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID then
        return nil, nil, nil
    end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos or not pos.GetXY then
        return nil, nil, mapID
    end
    local x, y = pos:GetXY()
    if not x or not y or (x == 0 and y == 0) then
        return nil, nil, mapID
    end
    return x, y, mapID
end

function API.GetMaxPlayerLevel()
    if GetMaxPlayerLevel then
        local maxLvl = GetMaxPlayerLevel()
        if maxLvl and maxLvl > 0 then
            return maxLvl
        end
    end
    if MAX_PLAYER_LEVEL and MAX_PLAYER_LEVEL > 0 then
        return MAX_PLAYER_LEVEL
    end
    return 60
end

function API.GetBagCounts()
    local numBags = NUM_BAG_SLOTS or 4
    local freeNormal = 0
    local totalNormal = 0
    local details = {}

    for bagID = 0, numBags do
        local total = API.GetContainerNumSlots(bagID)
        local free, bagType = API.GetContainerNumFreeSlots(bagID)
        free = free or 0
        bagType = bagType or 0
        local isSpecial = (bagID ~= 0) and (bagType ~= 0)
        local name = API.GetBagName(bagID)

        if total > 0 and not isSpecial then
            freeNormal = freeNormal + free
            totalNormal = totalNormal + total
        end

        details[#details + 1] = {
            bagID = bagID,
            name = name,
            free = free,
            total = total,
            bagType = bagType,
            isSpecial = isSpecial,
        }
    end

    return freeNormal, totalNormal, details
end

local CLASSIC_PROFESSION_NAMES = {
    ["Alchemy"] = true,
    ["Blacksmithing"] = true,
    ["Enchanting"] = true,
    ["Engineering"] = true,
    ["Herbalism"] = true,
    ["Leatherworking"] = true,
    ["Mining"] = true,
    ["Skinning"] = true,
    ["Tailoring"] = true,
    ["Cooking"] = true,
    ["First Aid"] = true,
    ["Fishing"] = true,
}

function API.GetProfessionsList()
    local list = {}
    local seen = {}

    -- Classic Era primary path: GetNumSkillLines / GetSkillLineInfo
    if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
        local numSkills = GetNumSkillLines() or 0
        local inProfHeader = false
        for i = 1, numSkills do
            local skillName, isHeader, _, skillRank, _, _, skillMaxRank = GetSkillLineInfo(i)
            if skillName then
                if isHeader then
                    if skillName == "Professions"
                        or skillName == "Secondary Skills"
                        or (TRADE_SKILLS and skillName == TRADE_SKILLS)
                        or (SECONDARY_SKILLS and skillName == SECONDARY_SKILLS)
                    then
                        inProfHeader = true
                    else
                        inProfHeader = false
                    end
                else
                    if (inProfHeader or CLASSIC_PROFESSION_NAMES[skillName]) and not seen[skillName] then
                        seen[skillName] = true
                        list[#list + 1] = {
                            name = skillName,
                            rank = skillRank or 0,
                            maxRank = skillMaxRank or 0,
                        }
                    end
                end
            end
        end
    end

    -- Fallback path (Retail / modern clients with GetProfessions)
    if #list == 0 and type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local indices = { GetProfessions() }
        for _, profIdx in ipairs(indices) do
            if profIdx then
                local name, _, skillLevel, maxSkillLevel = GetProfessionInfo(profIdx)
                if name and not seen[name] then
                    seen[name] = true
                    list[#list + 1] = {
                        name = name,
                        rank = skillLevel or 0,
                        maxRank = maxSkillLevel or 0,
                    }
                end
            end
        end
    end

    return list
end

--------------------------------------------------------------------------------
-- Formatting & Color Helpers
--------------------------------------------------------------------------------

local FALLBACK_CLASS_COLORS = {
    WARRIOR = "C79C6E",
    PALADIN = "F58CBA",
    HUNTER  = "ABD473",
    ROGUE   = "FFF569",
    PRIEST  = "FFFFFF",
    SHAMAN  = "0070DE",
    MAGE    = "69CCF0",
    WARLOCK = "9482C9",
    DRUID   = "FF7D0A",
    DEATHKNIGHT = "C41F3B",
    MONK    = "00FF96",
    DEMONHUNTER = "A330C9",
    EVOKER  = "33937F",
}

function ns.GetClassColorHex(classFile)
    if not classFile then
        return "FFFFFF"
    end
    local colorTable = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local c = colorTable and colorTable[classFile]
    if c then
        if c.colorStr and #c.colorStr == 8 then
            return c.colorStr:sub(3)
        end
        return string.format("%02X%02X%02X",
            math.floor((c.r or 1) * 255 + 0.5),
            math.floor((c.g or 1) * 255 + 0.5),
            math.floor((c.b or 1) * 255 + 0.5))
    end
    return FALLBACK_CLASS_COLORS[classFile] or "FFFFFF"
end

function ns.ColorText(text, hexColor)
    if text == nil then
        return ""
    end
    if not hexColor or hexColor == "" then
        return tostring(text)
    end
    return "|cff" .. hexColor .. tostring(text) .. "|r"
end

function ns.FormatNumber(num)
    if type(num) ~= "number" then
        return tostring(num or 0)
    end
    local neg = num < 0
    local absNum = math.abs(num)
    local intPart = math.floor(absNum)
    local fracPart = absNum - intPart
    local s = tostring(intPart)
    local formatted = s
    while true do
        local nextStr, k = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
        formatted = nextStr
        if k == 0 then
            break
        end
    end
    if fracPart > 0.0001 then
        local fracStr = string.format("%.1f", fracPart):sub(2)
        formatted = formatted .. fracStr
    end
    return neg and ("-" .. formatted) or formatted
end

function ns.FormatMoney(copper, showSign, compact)
    copper = math.floor((tonumber(copper) or 0) + 0.5)
    local isNeg = copper < 0
    local absVal = math.abs(copper)

    local gold = math.floor(absVal / 10000)
    local silver = math.floor((absVal % 10000) / 100)
    local cop = absVal % 100

    local parts = {}
    if gold > 0 then
        parts[#parts + 1] = ns.FormatNumber(gold) .. ns.ColorText("g", "FFD700")
    end
    if silver > 0 or (gold > 0 and not compact) then
        parts[#parts + 1] = tostring(silver) .. ns.ColorText("s", "C7C7CF")
    end
    if (not compact) or (gold == 0 and silver == 0) or (cop > 0 and gold == 0) then
        parts[#parts + 1] = tostring(cop) .. ns.ColorText("c", "EDA55F")
    end

    local body = table.concat(parts, " ")
    if isNeg then
        return ns.ColorText("-", "FF5555") .. body
    elseif showSign and copper > 0 then
        return ns.ColorText("+", "55FF55") .. body
    end
    return body
end

function ns.FormatDuration(seconds, short)
    seconds = math.floor(tonumber(seconds) or 0)
    if seconds < 0 then
        seconds = 0
    end
    local days = math.floor(seconds / 86400)
    local hours = math.floor((seconds % 86400) / 3600)
    local mins = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60

    if days > 0 then
        return string.format("%dd %dh", days, hours)
    elseif hours > 0 then
        if short then
            return string.format("%dh %dm", hours, mins)
        end
        return string.format("%dh %02dm", hours, mins)
    elseif mins > 0 then
        if short then
            return string.format("%dm", mins)
        end
        return string.format("%dm %02ds", mins, secs)
    else
        return string.format("%ds", secs)
    end
end

function ns.FormatRelativeTime(timestamp)
    if not timestamp or timestamp <= 0 then
        return "Unknown"
    end
    local diff = (time() or 0) - timestamp
    if diff < 60 then
        return "Just now"
    elseif diff < 3600 then
        return string.format("%dm ago", math.floor(diff / 60))
    elseif diff < 86400 then
        return string.format("%dh ago", math.floor(diff / 3600))
    else
        return string.format("%dd ago", math.floor(diff / 86400))
    end
end

function ns.Print(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(ns.ColorText("[RG's Simple Info Bar]", "69CCF0") .. " " .. tostring(msg))
    end
end

--------------------------------------------------------------------------------
-- Session Tracking
--------------------------------------------------------------------------------

ns.session = {
    startTime = GetTime and GetTime() or 0,
    startMoney = 0,
    moneyBaselineReady = false,
    sessionXP = 0,
    sessionHKs = 0,
    sessionHonor = 0,
    totalPlayed = nil,
    levelPlayed = nil,
    playedUpdatedAt = nil,
    initialized = false,
}

ns.playerState = {
    inWorld = false,
    isLoggingOut = false,
    moneyConfirmed = false,
    lastRealm = nil,
    lastSavedRealm = nil,
    lastChar = nil,
    enterGen = 0,
}

function ns:InitSession()
    if ns.session.initialized then
        return
    end
    ns.session.initialized = true
    ns.session.startTime = GetTime and GetTime() or 0
    local currentMoney = GetMoney and GetMoney() or 0
    ns.session.startMoney = currentMoney
    ns.session.moneyBaselineReady = (currentMoney > 0)
    ns.session.sessionXP = 0
    ns.session.sessionHKs = 0
    ns.session.sessionHonor = 0
end

function ns:ResetSession()
    ns.session.startTime = GetTime and GetTime() or 0
    local currentMoney = GetMoney and GetMoney() or 0
    ns.session.startMoney = currentMoney
    ns.session.moneyBaselineReady = true
    ns.session.sessionXP = 0
    ns.session.sessionHKs = 0
    ns.session.sessionHonor = 0
    ns.session.initialized = true

    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod and mod.def and mod.def.OnResetSession then
            mod.def.OnResetSession(mod)
        end
    end

    ns:RefreshAllModules()
end

--------------------------------------------------------------------------------
-- Module Registry & Plugin API
--------------------------------------------------------------------------------

ns.modules = {}
ns.moduleOrder = {}
local eventToModules = {}
local driverFrame = CreateFrame("Frame", "WoWInfoBarDriverFrame", UIParent)

local function SafeRegisterEvent(frame, eventName)
    if not frame or not eventName then
        return false
    end
    local ok = pcall(frame.RegisterEvent, frame, eventName)
    return ok
end

local function EnsureModuleDBConfig(def)
    if not ns.db then
        return nil
    end
    if type(ns.db.modules) ~= "table" then
        ns.db.modules = {}
    end
    local cfg = ns.db.modules[def.id]
    if type(cfg) ~= "table" then
        cfg = {
            enabled = (def.defaultEnabled ~= false),
            side = def.defaultSide or "LEFT",
            order = def.defaultOrder or 50,
        }
        ns.db.modules[def.id] = cfg
    else
        if cfg.enabled == nil then
            cfg.enabled = (def.defaultEnabled ~= false)
        end
        if cfg.side ~= "LEFT" and cfg.side ~= "CENTER" and cfg.side ~= "RIGHT" then
            cfg.side = def.defaultSide or "LEFT"
        end
        if type(cfg.order) ~= "number" then
            cfg.order = def.defaultOrder or 50
        end
    end
    return cfg
end

local ModuleProto = {}
ModuleProto.__index = ModuleProto

function ModuleProto:GetConfig()
    return ns.db and ns.db.modules and ns.db.modules[self.id]
end

function ModuleProto:IsEnabled()
    local cfg = self:GetConfig()
    if cfg then
        return cfg.enabled ~= false
    end
    return self.def.defaultEnabled ~= false
end

function ModuleProto:SetText(text)
    self._textSetThisCall = true
    if text == nil or text == "" then
        self.text = nil
        self.hidden = true
    else
        self.text = tostring(text)
        if self._explicitHidden == nil then
            self.hidden = false
        end
    end
    if ns.Bar and ns.Bar.UpdateModuleButton then
        ns.Bar:UpdateModuleButton(self)
    end
end

function ModuleProto:SetHidden(flag)
    self._textSetThisCall = true
    self._explicitHidden = flag and true or false
    self.hidden = self._explicitHidden
    if ns.Bar and ns.Bar.UpdateModuleButton then
        ns.Bar:UpdateModuleButton(self)
    end
end

function ModuleProto:RunUpdate(elapsed)
    if not self:IsEnabled() then
        return
    end
    if self.def.OnUpdate then
        self._textSetThisCall = false
        self._explicitHidden = nil
        local text, hidden = self.def.OnUpdate(self, elapsed or 0)
        if text ~= nil or hidden ~= nil or not self._textSetThisCall then
            self.text = (text ~= nil and text ~= "") and tostring(text) or nil
            self.hidden = (hidden == true) or (self.text == nil)
            if ns.Bar and ns.Bar.UpdateModuleButton then
                ns.Bar:UpdateModuleButton(self)
            end
        end
    end
end

function ModuleProto:Refresh()
    self:RunUpdate(0)
end

function ns:RegisterModule(def)
    if type(def) ~= "table" or type(def.id) ~= "string" or def.id == "" then
        return nil
    end

    local mod = setmetatable({
        id = def.id,
        label = def.label or def.id,
        def = def,
        text = nil,
        hidden = false,
        elapsed = 0,
        button = nil,
        _initialized = false,
    }, ModuleProto)

    ns.modules[def.id] = mod
    ns.moduleOrder[#ns.moduleOrder + 1] = def.id

    if type(def.events) == "table" then
        for _, ev in ipairs(def.events) do
            if not eventToModules[ev] then
                eventToModules[ev] = {}
                SafeRegisterEvent(driverFrame, ev)
            end
            eventToModules[ev][#eventToModules[ev] + 1] = mod
        end
    end

    if ns.db then
        EnsureModuleDBConfig(def)
        if def.OnInit and not mod._initialized then
            mod._initialized = true
            def.OnInit(mod, ns.db)
        end
        if ns.Bar and ns.Bar.EnsureModuleButton then
            ns.Bar:EnsureModuleButton(mod)
            mod:Refresh()
            ns.Bar:Layout()
        end
    end

    return mod
end

function ns:RefreshAllModules()
    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod then
            if mod:IsEnabled() then
                mod:Refresh()
            elseif ns.Bar and ns.Bar.UpdateModuleButton then
                ns.Bar:UpdateModuleButton(mod)
            end
        end
    end
    if ns.Bar and ns.Bar.Layout then
        ns.Bar:Layout()
    end
end

--------------------------------------------------------------------------------
-- Centralized Alt Snapshot Collector
--------------------------------------------------------------------------------

local FALLBACK_REALM = "Default"
local FALLBACK_REALM_KEYS = {
    [""] = true,
    ["Unknown"] = true,
    ["Default"] = true,
}

local function TrimString(val)
    if type(val) ~= "string" then
        return nil
    end
    return val:match("^%s*(.-)%s*$")
end

local function IsValidEntityName(val)
    local trimmed = TrimString(val)
    if not trimmed or trimmed == "" or trimmed == "Unknown" then
        return false
    end
    if UNKNOWNOBJECT and trimmed == UNKNOWNOBJECT then
        return false
    end
    if UNKNOWNBEING and trimmed == UNKNOWNBEING then
        return false
    end
    return true
end

local function IsRealRealmName(val)
    if not IsValidEntityName(val) then
        return false
    end
    local trimmed = TrimString(val)
    if trimmed == FALLBACK_REALM then
        return false
    end
    return true
end

local function TryRealmCandidate(val)
    if IsRealRealmName(val) then
        return TrimString(val)
    end
    return nil
end

local function ResolveRealRealm()
    -- 1. Primary API: GetRealmName()
    if GetRealmName then
        local ok, realm = pcall(GetRealmName)
        if ok then
            local valid = TryRealmCandidate(realm)
            if valid then
                return valid
            end
        end
    end

    -- 2. Normalized realm API: GetNormalizedRealmName()
    if GetNormalizedRealmName then
        local ok, norm = pcall(GetNormalizedRealmName)
        if ok then
            local valid = TryRealmCandidate(norm)
            if valid then
                return valid
            end
        end
    end

    -- 2b. WoW Classic Forever: GetRealmName()/GetNormalizedRealmName() are intentionally
    -- blanked ("" to hide shard names), and UnitFullName() returns the character's surname!
    -- Detect the Forever ruleset via C_GameRules.IsGameRuleActive instead.
    local rule = Enum and Enum.GameRule
    local isActive = C_GameRules and C_GameRules.IsGameRuleActive
    if rule and type(isActive) == "function" then
        local function CheckRule(r)
            if not r then return false end
            local ok, active = pcall(isActive, r)
            return ok and active == true
        end
        if CheckRule(rule.HardcoreRuleset) then return "Hardcore" end
        local isRP = CheckRule(rule.RPRuleset)
        local isPvP = CheckRule(rule.PvPRuleset)
        if isRP and isPvP then return "RP-PvP" end
        if isRP then return "RP" end
        if isPvP then return "PvP" end
        return "Normal"
    end

    -- 3. UnitFullName("player") second return value (non-Forever realms only)
    if UnitFullName then
        local ok, _, fullRealm = pcall(UnitFullName, "player")
        if ok then
            local valid = TryRealmCandidate(fullRealm)
            if valid then
                return valid
            end
        end
    end

    -- 4. CVar fallback: realmName
    if API and API.GetCVar then
        local ok, cvarRealm = pcall(API.GetCVar, "realmName")
        if ok then
            local valid = TryRealmCandidate(cvarRealm)
            if valid then
                return valid
            end
        end
    end

    return nil
end

function ns:GetCurrentRealm()
    local realRealm = ResolveRealRealm()
    if realRealm then
        ns.playerState.lastRealm = realRealm
        return realRealm
    end
    if IsRealRealmName(ns.playerState.lastRealm) then
        return ns.playerState.lastRealm
    end
    return FALLBACK_REALM
end

function ns:GetCurrentChar()
    if UnitName then
        local ok, charName = pcall(UnitName, "player")
        if ok and IsValidEntityName(charName) then
            charName = TrimString(charName)
            ns.playerState.lastChar = charName
            return charName
        end
    end
    if UnitFullName then
        local ok, charName = pcall(UnitFullName, "player")
        if ok and IsValidEntityName(charName) then
            charName = TrimString(charName)
            ns.playerState.lastChar = charName
            return charName
        end
    end
    if IsValidEntityName(ns.playerState.lastChar) then
        return ns.playerState.lastChar
    end
    return "Unknown"
end

local function MergeAltEntry(dst, src)
    if type(dst) ~= "table" or type(src) ~= "table" then
        return
    end
    for k, v in pairs(src) do
        if dst[k] == nil then
            dst[k] = v
        elseif k == "money" and (dst.money or 0) == 0 and type(v) == "number" and v > 0 then
            dst.money = v
        elseif k == "professions" and type(dst.professions) == "table" and #dst.professions == 0 and type(v) == "table" and #v > 0 then
            dst.professions = v
        elseif k == "lastSeen" and type(v) == "number" and v > (dst.lastSeen or 0) then
            dst.lastSeen = v
        end
    end
end

local function MigrateFallbackAltEntry(targetRealm, charName)
    if not ns.db or type(ns.db.alts) ~= "table" then
        return
    end
    local targetIsReal = IsRealRealmName(targetRealm)
    local normTarget = targetIsReal and targetRealm:lower():gsub("[%s%-']", "") or nil

    local sources = {}
    for realmKey, chars in pairs(ns.db.alts) do
        if realmKey ~= targetRealm and type(chars) == "table" and type(chars[charName]) == "table" then
            if FALLBACK_REALM_KEYS[realmKey] then
                if targetIsReal or realmKey ~= FALLBACK_REALM then
                    sources[#sources + 1] = realmKey
                end
            elseif targetIsReal and ns.playerState.lastSavedRealm == realmKey and type(realmKey) == "string" then
                local normKey = realmKey:lower():gsub("[%s%-']", "")
                if normKey == normTarget then
                    sources[#sources + 1] = realmKey
                end
            end
        end
    end

    if #sources == 0 then
        return
    end

    if type(ns.db.alts[targetRealm]) ~= "table" then
        ns.db.alts[targetRealm] = {}
    end
    local dst = ns.db.alts[targetRealm][charName]
    if type(dst) ~= "table" then
        dst = {}
        ns.db.alts[targetRealm][charName] = dst
    end

    for _, srcRealm in ipairs(sources) do
        local srcTable = ns.db.alts[srcRealm]
        if type(srcTable) == "table" and type(srcTable[charName]) == "table" then
            MergeAltEntry(dst, srcTable[charName])
            srcTable[charName] = nil
            if next(srcTable) == nil then
                ns.db.alts[srcRealm] = nil
            end
        end
    end
end

local function EnsureCurrentAltEntry()
    if not ns.db then
        return nil
    end
    local realm = ns:GetCurrentRealm()
    local charName = ns:GetCurrentChar()
    if type(realm) ~= "string" or realm == "" then
        realm = FALLBACK_REALM
    end
    if not IsValidEntityName(charName) then
        return nil
    end

    if type(ns.db.alts) ~= "table" then
        ns.db.alts = {}
    end

    MigrateFallbackAltEntry(realm, charName)

    if type(ns.db.alts[realm]) ~= "table" then
        ns.db.alts[realm] = {}
    end

    local entry = ns.db.alts[realm][charName]
    if type(entry) ~= "table" then
        entry = {}
        ns.db.alts[realm][charName] = entry
    end
    ns.playerState.lastSavedRealm = realm
    return entry
end

function ns:SyncCurrentMoney(event)
    if not ns.db or not GetMoney then
        return
    end
    if ns.playerState.isLoggingOut or event == "PLAYER_LOGOUT" or event == "PLAYER_LEAVING_WORLD" then
        return
    end
    if not ns.playerState.inWorld and event ~= "PLAYER_LOGIN" and event ~= "PLAYER_MONEY" then
        return
    end

    local entry = EnsureCurrentAltEntry()
    if not entry then
        return
    end

    local money = GetMoney()
    if type(money) ~= "number" or money < 0 then
        return
    end

    local isAuthoritativeZero = (event == "PLAYER_MONEY" and ns.playerState.inWorld)
    if money > 0 then
        ns.playerState.moneyConfirmed = true
        entry.money = money
    elseif isAuthoritativeZero then
        ns.playerState.moneyConfirmed = true
        entry.money = 0
    elseif entry.money == nil then
        entry.money = 0
    end
end

function ns:TouchCurrentAltLastSeen()
    if not ns.db or type(ns.db.alts) ~= "table" then
        return
    end
    local realm = ns.playerState.lastRealm or ns.playerState.lastSavedRealm
    local charName = ns.playerState.lastChar
    if type(realm) ~= "string" or realm == "" or not IsValidEntityName(charName) then
        return
    end
    local realmTable = ns.db.alts[realm]
    if type(realmTable) ~= "table" then
        return
    end
    local entry = realmTable[charName]
    if type(entry) ~= "table" then
        return
    end
    entry.lastSeen = time and time() or entry.lastSeen or 0
end

function ns:CaptureAltSnapshot(event)
    if not ns.db then
        return
    end
    if ns.playerState.isLoggingOut or event == "PLAYER_LOGOUT" or event == "PLAYER_LEAVING_WORLD" then
        return
    end
    if not ns.playerState.inWorld and event ~= "PLAYER_LOGIN" and event ~= "PLAYER_MONEY" then
        return
    end

    local entry = EnsureCurrentAltEntry()
    if not entry then
        return
    end

    local _, classFile = UnitClass("player")
    if classFile then
        entry.classFile = classFile
    end

    local level = UnitLevel and UnitLevel("player")
    if level and level > 0 then
        entry.level = level
    end

    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
    if zone ~= "" then
        entry.zone = zone
        entry.subzone = (GetSubZoneText and GetSubZoneText()) or ""
    elseif not entry.zone then
        entry.zone = ""
        entry.subzone = entry.subzone or ""
    end

    ns:SyncCurrentMoney(event)

    local bagFree, bagTotal = API.GetBagCounts()
    if bagTotal > 0 or entry.bagTotal == nil then
        entry.bagFree = bagFree
        entry.bagTotal = bagTotal
    end

    if UnitXP and UnitXPMax then
        local xp = UnitXP("player") or 0
        local xpMax = UnitXPMax("player") or 0
        if xpMax > 0 then
            entry.xp = xp
            entry.xpMax = xpMax
        elseif entry.xp == nil then
            entry.xp = 0
            entry.xpMax = 0
        end
    end

    if GetXPExhaustion then
        local rested = GetXPExhaustion()
        if rested ~= nil then
            entry.restedXP = rested
        elseif ns.playerState.inWorld and ((entry.xpMax and entry.xpMax > 0) or event == "UPDATE_EXHAUSTION" or event == "PLAYER_XP_UPDATE") then
            entry.restedXP = 0
        elseif entry.restedXP == nil then
            entry.restedXP = 0
        end
    else
        entry.restedXP = entry.restedXP or 0
    end

    local bindLoc = GetBindLocation and GetBindLocation()
    if bindLoc and bindLoc ~= "" then
        entry.hearthstone = bindLoc
    elseif not entry.hearthstone then
        entry.hearthstone = ""
    end

    local profs = API.GetProfessionsList()
    if #profs > 0 or entry.professions == nil or (event == "SKILL_LINES_CHANGED" and type(GetNumSkillLines) == "function" and (GetNumSkillLines() or 0) > 0) then
        entry.professions = profs
    end

    entry.lastSeen = time and time() or 0
end

function ns:GetAltSnapshots(realmOnly)
    local results = {}
    if not ns.db or type(ns.db.alts) ~= "table" then
        return results
    end
    local currentRealm = ns:GetCurrentRealm()
    local currentChar = ns:GetCurrentChar()

    local function NormRealm(r)
        if type(r) ~= "string" then return "" end
        return r:lower():gsub("[%s%-']", "")
    end
    local curNorm = NormRealm(currentRealm)
    local isFallback = (currentRealm == FALLBACK_REALM or curNorm == "")
    local RULESET_NAMES = { RP = true, PvP = true, ["RP-PvP"] = true, Hardcore = true, Normal = true }

    -- Deduplicate by character name so migrated WoW Forever surname buckets (e.g. Gryphon/Shot)
    -- never double-count gold once the character has been saved under a ruleset (e.g. RP).
    local bestByName = {}
    local staleKeys = {}
    for realm, chars in pairs(ns.db.alts) do
        if (not realmOnly) or isFallback or (realm == currentRealm) or (curNorm ~= "" and NormRealm(realm) == curNorm) then
            if type(chars) == "table" then
                for charName, data in pairs(chars) do
                    if type(data) == "table" then
                        local cand = {
                            realm = realm,
                            name = charName,
                            isCurrent = (realm == currentRealm and charName == currentChar),
                            data = data,
                        }
                        local prev = bestByName[charName]
                        if not prev then
                            bestByName[charName] = cand
                        else
                            local candIsRule = RULESET_NAMES[cand.realm] == true
                            local prevIsRule = RULESET_NAMES[prev.realm] == true
                            local takeCand = false
                            if cand.isCurrent ~= prev.isCurrent then
                                takeCand = cand.isCurrent
                            elseif candIsRule ~= prevIsRule then
                                takeCand = candIsRule
                            else
                                takeCand = (cand.data.lastSeen or 0) > (prev.data.lastSeen or 0)
                            end
                            if takeCand then
                                if prevIsRule ~= candIsRule then staleKeys[#staleKeys + 1] = { r = prev.realm, n = prev.name } end
                                bestByName[charName] = cand
                            else
                                if prevIsRule ~= candIsRule then staleKeys[#staleKeys + 1] = { r = cand.realm, n = cand.name } end
                            end
                        end
                    end
                end
            end
        end
    end

    -- Clean out superseded surname entries from SavedVariables automatically.
    for i = 1, #staleKeys do
        local sk = staleKeys[i]
        if type(ns.db.alts[sk.r]) == "table" then
            ns.db.alts[sk.r][sk.n] = nil
            if next(ns.db.alts[sk.r]) == nil then ns.db.alts[sk.r] = nil end
        end
    end

    for _, entry in pairs(bestByName) do
        results[#results + 1] = entry
    end

    -- Group cleanly by realm first (current realm on top), then current char, level, name.
    table.sort(results, function(a, b)
        if a.realm ~= b.realm then
            if a.realm == currentRealm then return true end
            if b.realm == currentRealm then return false end
            return a.realm < b.realm
        end
        if a.isCurrent ~= b.isCurrent then
            return a.isCurrent
        end
        local lvlA = a.data.level or 0
        local lvlB = b.data.level or 0
        if lvlA ~= lvlB then
            return lvlA > lvlB
        end
        return a.name < b.name
    end)

    return results
end

function ns:PruneAlt(realm, charName)
    if not ns.db or type(ns.db.alts) ~= "table" then
        return false
    end
    if type(ns.db.alts[realm]) ~= "table" or ns.db.alts[realm][charName] == nil then
        return false
    end
    if realm == ns:GetCurrentRealm() and charName == ns:GetCurrentChar() then
        return false
    end
    ns.db.alts[realm][charName] = nil
    if next(ns.db.alts[realm]) == nil then
        ns.db.alts[realm] = nil
    end
    ns:RefreshAllModules()
    return true
end

--------------------------------------------------------------------------------
-- Core Lifecycle & Event Dispatch
--------------------------------------------------------------------------------

local ALT_SNAPSHOT_EVENTS = {
    PLAYER_ENTERING_WORLD = true,
    PLAYER_MONEY = true,
    BAG_UPDATE_DELAYED = true,
    PLAYER_XP_UPDATE = true,
    UPDATE_EXHAUSTION = true,
    SKILL_LINES_CHANGED = true,
    ZONE_CHANGED_NEW_AREA = true,
    ZONE_CHANGED = true,
    PLAYER_LEVEL_UP = true,
    HEARTHSTONE_BOUND = true,
}

local CORE_EVENTS = {
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_LEAVING_WORLD",
    "PLAYER_MONEY",
    "BAG_UPDATE_DELAYED",
    "PLAYER_XP_UPDATE",
    "UPDATE_EXHAUSTION",
    "SKILL_LINES_CHANGED",
    "ZONE_CHANGED_NEW_AREA",
    "ZONE_CHANGED",
    "PLAYER_LOGOUT",
    "PLAYER_LEVEL_UP",
    "HEARTHSTONE_BOUND",
    "PLAYER_REGEN_ENABLED",
    "TIME_PLAYED_MSG",
}

for _, ev in ipairs(CORE_EVENTS) do
    SafeRegisterEvent(driverFrame, ev)
end

driverFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local loadedAddon = ...
        if loadedAddon ~= ADDON_NAME then
            return
        end

        WoWInfoBarDB = DeepMergeDefaults(WoWInfoBarDB, ns.DEFAULTS)
        ns.db = WoWInfoBarDB
        if type(ns.db.alts) == "table" then
            for realm, chars in pairs(ns.db.alts) do
                if type(chars) == "table" then
                    chars[""] = nil
                    if next(chars) == nil then
                        ns.db.alts[realm] = nil
                    end
                end
            end
        end

        for _, id in ipairs(ns.moduleOrder) do
            local mod = ns.modules[id]
            if mod then
                EnsureModuleDBConfig(mod.def)
            end
        end

        if ns.Bar and ns.Bar.Init then
            ns.Bar:Init(ns.db)
        end

        for _, id in ipairs(ns.moduleOrder) do
            local mod = ns.modules[id]
            if mod and mod.def.OnInit and not mod._initialized then
                mod._initialized = true
                mod.def.OnInit(mod, ns.db)
            end
        end

        if ns.Options and ns.Options.Init then
            ns.Options:Init(ns.db)
        end

        -- Handle dynamic late-loading if the player is already logged in
        if IsLoggedIn and IsLoggedIn() then
            ns.playerState.inWorld = true
            ns.playerState.isLoggingOut = false
            ns:InitSession()
            ns:CaptureAltSnapshot("ADDON_LOADED")
            if ns.Bar and ns.Bar.ApplySettings then
                ns.Bar:ApplySettings()
            end
            ns:RefreshAllModules()
        end

        return
    end

    if event == "PLAYER_LEAVING_WORLD" then
        ns.playerState.inWorld = false
        return
    elseif event == "PLAYER_LOGOUT" then
        -- Do NOT query live player APIs (GetMoney, UnitXP, etc.) during logout:
        -- Classic teardown returns 0/nil and would overwrite saved alt balances.
        ns.playerState.inWorld = false
        ns.playerState.isLoggingOut = true
        ns:TouchCurrentAltLastSeen()
        return
    elseif event == "PLAYER_LOGIN" then
        ns.playerState.isLoggingOut = false
        ns:InitSession()
        ns:CaptureAltSnapshot(event)
        if ns.Bar and ns.Bar.ApplySettings then
            ns.Bar:ApplySettings()
        end
        ns:RefreshAllModules()
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.playerState.inWorld = true
        ns.playerState.isLoggingOut = false
        ns:InitSession()
        if not ns.session.moneyBaselineReady then
            local currentMoney = GetMoney and GetMoney() or 0
            if currentMoney > 0 then
                ns.session.startMoney = currentMoney
            end
            ns.session.moneyBaselineReady = true
        end
    elseif event == "PLAYER_MONEY" then
        if not ns.playerState.inWorld and not ns.session.moneyBaselineReady then
            local currentMoney = GetMoney and GetMoney() or 0
            if currentMoney > 0 then
                ns.session.startMoney = currentMoney
            end
        end
        ns.session.moneyBaselineReady = true
    elseif event == "TIME_PLAYED_MSG" then
        local totalPlayed, levelPlayed = ...
        ns.session.totalPlayed = totalPlayed
        ns.session.levelPlayed = levelPlayed
        ns.session.playedUpdatedAt = GetTime and GetTime() or 0
    elseif event == "PLAYER_REGEN_ENABLED" then
        if ns.Bar and ns.Bar.OnCombatEnd then
            ns.Bar:OnCombatEnd()
        end
    end

    if ALT_SNAPSHOT_EVENTS[event] then
        ns:CaptureAltSnapshot(event)
    end

    local listeners = eventToModules[event]
    if listeners then
        for _, mod in ipairs(listeners) do
            if mod:IsEnabled() and mod.def.OnEvent then
                mod.def.OnEvent(mod, event, ...)
            end
        end
    end

    if event == "PLAYER_ENTERING_WORLD" then
        if ns.Bar and ns.Bar.ApplyUIAdjustment then
            ns.Bar:ApplyUIAdjustment()
        end
        ns:RefreshAllModules()

        -- Delayed post-login sync in case server money/inventory data settles after PLAYER_ENTERING_WORLD
        if C_Timer and C_Timer.After then
            ns.playerState.enterGen = (ns.playerState.enterGen or 0) + 1
            local gen = ns.playerState.enterGen
            local function DelayedWorldSync()
                if ns.playerState.enterGen ~= gen or not ns.playerState.inWorld or ns.playerState.isLoggingOut then
                    return
                end
                ns:CaptureAltSnapshot("DELAYED_WORLD_SYNC")
                if ns.modules.gold and ns.modules.gold:IsEnabled() then
                    ns.modules.gold:Refresh()
                end
                if ns.modules.alts and ns.modules.alts:IsEnabled() then
                    ns.modules.alts:Refresh()
                end
            end
            C_Timer.After(1, DelayedWorldSync)
            C_Timer.After(3, DelayedWorldSync)
        end
    end
end)

driverFrame:SetScript("OnUpdate", function(_, elapsed)
    if not ns.db or not ns.db.enabled then
        return
    end
    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod and mod:IsEnabled() and mod.def.interval and mod.def.interval > 0 and mod.def.OnUpdate then
            mod.elapsed = (mod.elapsed or 0) + elapsed
            if mod.elapsed >= mod.def.interval then
                local dt = mod.elapsed
                mod.elapsed = 0
                mod:RunUpdate(dt)
            end
        end
    end
end)
