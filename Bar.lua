local _, ns = ...

local unpack = unpack or table.unpack

local Bar = {}
ns.Bar = Bar

local MODULE_PADDING_X = 8
local MODULE_GAP = 6
local EDGE_PADDING = 8

local MANAGED_TOP_FRAMES = {
    "MinimapCluster",
    "BuffFrame",
    "TemporaryEnchantFrame",
    "PlayerFrame",
    "TargetFrame",
}

Bar.frame = nil
Bar.bgTexture = nil
Bar.borderTexture = nil
Bar.separators = {}
Bar.originalPoints = {}
Bar.adjustedFrames = {}
Bar.pendingUIAdjust = false
Bar.contextMenu = nil
Bar.contextCatcher = nil
Bar.hoveredMod = nil

--------------------------------------------------------------------------------
-- Tooltip Positioning Helper
--------------------------------------------------------------------------------

local function AnchorTooltipToButton(btn)
    GameTooltip:SetOwner(btn, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local screenWidth = UIParent and UIParent:GetWidth() or 1024
    local centerX = btn:GetCenter() or 0
    if centerX > (screenWidth * 0.5) then
        GameTooltip:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", 0, -4)
    else
        GameTooltip:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -4)
    end
end

function Bar:RefreshHoveredTooltip()
    local mod = Bar.hoveredMod
    if not mod or not mod.button or not GameTooltip:IsShown() then
        return
    end
    if mod.def and mod.def.OnTooltip then
        AnchorTooltipToButton(mod.button)
        mod.def.OnTooltip(mod, GameTooltip)
        GameTooltip:Show()
    end
end

--------------------------------------------------------------------------------
-- Quick Context Menu (Self-Contained, Zero Dropdown Taint)
--------------------------------------------------------------------------------

local function HideContextMenu()
    if Bar.contextMenu then
        Bar.contextMenu:Hide()
    end
    if Bar.contextCatcher then
        Bar.contextCatcher:Hide()
    end
end

local function AcquireMenuRow(menu, index)
    local row = menu.rows[index]
    if row then
        return row
    end

    local btn = CreateFrame("Button", nil, menu)
    btn:SetHeight(20)

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(0.35, 0.55, 0.85, 0.28)

    local checkFS = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    checkFS:SetPoint("LEFT", btn, "LEFT", 4, 0)
    checkFS:SetWidth(16)
    checkFS:SetJustifyH("CENTER")
    btn.checkFS = checkFS

    local labelFS = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    labelFS:SetPoint("LEFT", checkFS, "RIGHT", 4, 0)
    labelFS:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
    labelFS:SetJustifyH("LEFT")
    btn.labelFS = labelFS

    menu.rows[index] = btn
    return btn
end

local function ConfigureMenuRow(menu, index, yOffset, text, checked, onClick)
    local btn = AcquireMenuRow(menu, index)
    btn:ClearAllPoints()
    btn:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, yOffset)
    btn:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -6, yOffset)

    if checked == true then
        btn.checkFS:SetText(ns.ColorText("x", "55FF55"))
    elseif checked == false then
        btn.checkFS:SetText(ns.ColorText("-", "777777"))
    else
        btn.checkFS:SetText("")
    end

    btn.labelFS:SetText(text)
    btn:SetScript("OnClick", function()
        if onClick then
            onClick()
        end
    end)
    btn:Show()
    return btn
end

function Bar:ShowContextMenu()
    if not ns.db then
        return
    end

    if not Bar.contextCatcher then
        local catcher = CreateFrame("Button", "WoWInfoBarContextCatcher", UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("FULLSCREEN_DIALOG")
        catcher:SetFrameLevel(90)
        catcher:EnableMouse(true)
        catcher:RegisterForClicks("AnyUp")
        catcher:SetScript("OnClick", HideContextMenu)
        catcher:Hide()
        Bar.contextCatcher = catcher
    end

    if not Bar.contextMenu then
        local menu = CreateFrame("Frame", "WoWInfoBarContextMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetFrameLevel(100)
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)

        local bg = menu:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.06, 0.07, 0.10, 0.96)

        local borderTop = menu:CreateTexture(nil, "BORDER")
        borderTop:SetPoint("TOPLEFT", 0, 0)
        borderTop:SetPoint("TOPRIGHT", 0, 0)
        borderTop:SetHeight(1)
        borderTop:SetColorTexture(0.32, 0.36, 0.44, 1)

        local borderBottom = menu:CreateTexture(nil, "BORDER")
        borderBottom:SetPoint("BOTTOMLEFT", 0, 0)
        borderBottom:SetPoint("BOTTOMRIGHT", 0, 0)
        borderBottom:SetHeight(1)
        borderBottom:SetColorTexture(0.32, 0.36, 0.44, 1)

        local borderLeft = menu:CreateTexture(nil, "BORDER")
        borderLeft:SetPoint("TOPLEFT", 0, 0)
        borderLeft:SetPoint("BOTTOMLEFT", 0, 0)
        borderLeft:SetWidth(1)
        borderLeft:SetColorTexture(0.32, 0.36, 0.44, 1)

        local borderRight = menu:CreateTexture(nil, "BORDER")
        borderRight:SetPoint("TOPRIGHT", 0, 0)
        borderRight:SetPoint("BOTTOMRIGHT", 0, 0)
        borderRight:SetWidth(1)
        borderRight:SetColorTexture(0.32, 0.36, 0.44, 1)

        local header = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        header:SetPoint("TOPLEFT", menu, "TOPLEFT", 10, -8)
        header:SetText("RG's Simple Info Bar")
        menu.header = header

        local div = menu:CreateTexture(nil, "ARTWORK")
        div:SetHeight(1)
        div:SetColorTexture(0.28, 0.32, 0.38, 0.9)
        menu.divider = div

        menu.rows = {}
        menu:SetScript("OnHide", function()
            if Bar.contextCatcher then
                Bar.contextCatcher:Hide()
            end
        end)
        menu:Hide()
        Bar.contextMenu = menu

        if UISpecialFrames then
            UISpecialFrames[#UISpecialFrames + 1] = "WoWInfoBarContextMenu"
        end
    end

    local menu = Bar.contextMenu
    for _, row in ipairs(menu.rows) do
        row:Hide()
    end

    local y = -28
    local rowIdx = 0

    local sortedMods = {}
    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod then
            sortedMods[#sortedMods + 1] = mod
        end
    end
    table.sort(sortedMods, function(a, b)
        return (a.label or a.id) < (b.label or b.id)
    end)

    for _, mod in ipairs(sortedMods) do
        local cfg = mod:GetConfig()
        local isEnabled = cfg and (cfg.enabled ~= false)
        rowIdx = rowIdx + 1
        ConfigureMenuRow(menu, rowIdx, y, mod.label or mod.id, isEnabled, function()
            if cfg then
                cfg.enabled = not isEnabled
                if cfg.enabled then
                    mod:Refresh()
                else
                    Bar:UpdateModuleButton(mod)
                end
                Bar:Layout()
                if ns.Options and ns.Options.Refresh then
                    ns.Options:Refresh()
                end
            end
            Bar:ShowContextMenu()
        end)
        y = y - 20
    end

    y = y - 4
    menu.divider:ClearAllPoints()
    menu.divider:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, y)
    menu.divider:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -8, y)
    menu.divider:Show()
    y = y - 6

    rowIdx = rowIdx + 1
    ConfigureMenuRow(menu, rowIdx, y, "Options...", nil, function()
        HideContextMenu()
        if ns.Options and ns.Options.Open then
            ns.Options:Open()
        end
    end)
    y = y - 20

    rowIdx = rowIdx + 1
    ConfigureMenuRow(menu, rowIdx, y, "Reset Session", nil, function()
        HideContextMenu()
        ns:ResetSession()
        ns.Print("Session counters reset.")
    end)
    y = y - 20

    rowIdx = rowIdx + 1
    ConfigureMenuRow(menu, rowIdx, y, "Hide Bar", nil, function()
        HideContextMenu()
        ns.db.enabled = false
        Bar:ApplySettings()
        ns.Print("Bar hidden. Type /wib show to restore it.")
    end)
    y = y - 26

    menu:SetSize(190, math.abs(y) + 4)

    if not menu:IsShown() then
        local scale = UIParent and UIParent:GetEffectiveScale() or 1
        local cx, cy = GetCursorPosition()
        cx = (cx or 0) / scale
        cy = (cy or 0) / scale

        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx, cy)
    end

    Bar.contextCatcher:Show()
    menu:Show()
end

--------------------------------------------------------------------------------
-- Combat-Safe Blizzard Top Frame Nudging (adjustUI)
--------------------------------------------------------------------------------

local function IsDefaultTopAnchor(frame)
    if not frame or not frame.GetPoint then
        return false
    end
    if frame.IsUserPlaced and frame:IsUserPlaced() then
        return false
    end
    local point, relativeTo, relativePoint, xOfs, yOfs = frame:GetPoint(1)
    if not point then
        return false
    end
    if relativeTo ~= nil and relativeTo ~= UIParent then
        return false
    end
    if not string.find(point, "TOP", 1, true) then
        return false
    end
    if type(yOfs) ~= "number" or yOfs > 4 or yOfs < -60 then
        return false
    end
    return true, { point, relativeTo or UIParent, relativePoint or point, xOfs or 0, yOfs }
end

function Bar:ApplyUIAdjustment()
    if not ns.db then
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        Bar.pendingUIAdjust = true
        return
    end

    Bar.pendingUIAdjust = false
    local shouldOffset = (ns.db.enabled ~= false) and (ns.db.adjustUI == true)
    local offset = ns.db.height or 24

    for _, frameName in ipairs(MANAGED_TOP_FRAMES) do
        local frame = _G[frameName]
        if frame and frame.ClearAllPoints and frame.SetPoint then
            if shouldOffset then
                local orig = Bar.originalPoints[frameName]
                if not orig then
                    local ok, captured = IsDefaultTopAnchor(frame)
                    if ok and captured then
                        Bar.originalPoints[frameName] = captured
                        orig = captured
                    end
                end
                if orig and not (frame.IsUserPlaced and frame:IsUserPlaced()) then
                    local p, relTo, relP, xOfs, yOfs = unpack(orig)
                    local success = pcall(function()
                        frame:ClearAllPoints()
                        frame:SetPoint(p, relTo, relP, xOfs, yOfs - offset)
                    end)
                    if success then
                        Bar.adjustedFrames[frameName] = true
                    end
                end
            else
                if Bar.adjustedFrames[frameName] and Bar.originalPoints[frameName] then
                    if not (frame.IsUserPlaced and frame:IsUserPlaced()) then
                        local p, relTo, relP, xOfs, yOfs = unpack(Bar.originalPoints[frameName])
                        pcall(function()
                            frame:ClearAllPoints()
                            frame:SetPoint(p, relTo, relP, xOfs, yOfs)
                        end)
                    end
                    Bar.adjustedFrames[frameName] = nil
                end
            end
        end
    end
end

function Bar:OnCombatEnd()
    if Bar.pendingUIAdjust then
        Bar:ApplyUIAdjustment()
    end
end

--------------------------------------------------------------------------------
-- Bar Frame & Module Buttons
--------------------------------------------------------------------------------

function Bar:Init(db)
    if Bar.frame then
        return
    end

    local f = CreateFrame("Frame", "WoWInfoBarFrame", UIParent)
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
    f:SetHeight(db.height or 24)
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(10)
    f:EnableMouse(true)

    -- Auto-hide while WorldMapFrame is maximized so its Minimize/Close buttons stay clickable.
    local function SyncWithWorldMap()
        if not Bar.frame then return end
        local wm = _G.WorldMapFrame
        if wm and wm:IsShown() and wm.IsMaximized and wm:IsMaximized() then
            Bar.frame:Hide()
        elseif not (ns.db and ns.db.hidden) then
            Bar.frame:Show()
        end
    end
    local wm = _G.WorldMapFrame
    if wm and wm.HookScript then
        wm:HookScript("OnShow", SyncWithWorldMap)
        wm:HookScript("OnHide", SyncWithWorldMap)
        if wm.Maximize then hooksecurefunc(wm, "Maximize", SyncWithWorldMap) end
        if wm.Minimize then hooksecurefunc(wm, "Minimize", SyncWithWorldMap) end
        if wm.SynchronizeDisplayState then hooksecurefunc(wm, "SynchronizeDisplayState", SyncWithWorldMap) end
    end

    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.06, 0.08, db.alpha or 0.78)

    local border = f:CreateTexture(nil, "BORDER")
    border:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    border:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    border:SetHeight(1)
    border:SetColorTexture(0.28, 0.32, 0.38, 0.9)

    f:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            Bar:ShowContextMenu()
        end
    end)

    Bar.frame = f
    Bar.bgTexture = bg
    Bar.borderTexture = border

    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod then
            Bar:EnsureModuleButton(mod)
        end
    end

    Bar:ApplySettings()
end

function Bar:EnsureModuleButton(mod)
    if not Bar.frame or not mod then
        return nil
    end
    if mod.button then
        return mod.button
    end

    local btn = CreateFrame("Button", "WoWInfoBarBtn_" .. mod.id, Bar.frame)
    btn:SetHeight(ns.db and ns.db.height or 24)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:EnableMouseWheel(true)

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.14)

    local fs = btn:CreateFontString(nil, "OVERLAY")
    local fontSize = (ns.db and ns.db.fontSize) or 12
    local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    fs:SetFont(fontPath, fontSize, "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.85)
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetTextColor(0.92, 0.92, 0.92, 1)

    btn.text = fs
    btn.mod = mod

    btn:SetScript("OnEnter", function(self)
        Bar.hoveredMod = mod
        if mod.def and mod.def.OnTooltip then
            AnchorTooltipToButton(self)
            mod.def.OnTooltip(mod, GameTooltip)
            GameTooltip:Show()
        end
    end)

    btn:SetScript("OnLeave", function()
        if Bar.hoveredMod == mod then
            Bar.hoveredMod = nil
        end
        GameTooltip:Hide()
    end)

    btn:SetScript("OnClick", function(_, button)
        local handled = false
        if mod.def and mod.def.OnClick then
            handled = mod.def.OnClick(mod, button) == true
        end
        if button == "RightButton" and not handled then
            Bar:ShowContextMenu()
        elseif Bar.hoveredMod == mod and GameTooltip:IsShown() then
            Bar:RefreshHoveredTooltip()
        end
    end)

    btn:SetScript("OnMouseWheel", function(_, delta)
        if mod.def and mod.def.OnMouseWheel then
            mod.def.OnMouseWheel(mod, delta)
            if Bar.hoveredMod == mod and GameTooltip:IsShown() then
                Bar:RefreshHoveredTooltip()
            end
        end
    end)

    btn:Hide()
    mod.button = btn
    return btn
end

function Bar:UpdateModuleButton(mod)
    if not Bar.frame or not mod then
        return
    end
    local btn = Bar:EnsureModuleButton(mod)
    if not btn then
        return
    end

    local shouldShow = mod:IsEnabled() and (not mod.hidden) and (mod.text ~= nil) and (mod.text ~= "")
    local wasShown = btn:IsShown()
    local oldWidth = btn:GetWidth() or 0

    if not shouldShow then
        if wasShown then
            btn:Hide()
            Bar:Layout()
        end
        return
    end

    btn.text:SetText(mod.text)
    local textWidth = btn.text:GetStringWidth() or 0
    local newWidth = math.max(24, math.ceil(textWidth + MODULE_PADDING_X * 2))
    btn:SetWidth(newWidth)
    btn:SetHeight(ns.db and ns.db.height or 24)

    if (not wasShown) or math.abs(newWidth - oldWidth) >= 2 then
        btn:Show()
        Bar:Layout()
    end
end

local function GetSeparator(index)
    local sep = Bar.separators[index]
    if not sep then
        sep = Bar.frame:CreateTexture(nil, "ARTWORK")
        sep:SetWidth(1)
        sep:SetColorTexture(0.32, 0.36, 0.42, 0.45)
        Bar.separators[index] = sep
    end
    return sep
end

function Bar:Layout()
    if not Bar.frame or not ns.db then
        return
    end

    local height = ns.db.height or 24
    local sepHeight = math.max(8, height - 10)
    local zones = { LEFT = {}, CENTER = {}, RIGHT = {} }

    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod and mod.button then
            local cfg = mod:GetConfig()
            local visible = mod:IsEnabled() and (not mod.hidden) and (mod.text ~= nil) and (mod.text ~= "")
            if visible and cfg then
                local side = cfg.side
                if side ~= "LEFT" and side ~= "CENTER" and side ~= "RIGHT" then
                    side = "LEFT"
                end
                zones[side][#zones[side] + 1] = mod
                mod.button:SetHeight(height)
                local w = math.max(24, math.ceil((mod.button.text:GetStringWidth() or 0) + MODULE_PADDING_X * 2))
                mod.button:SetWidth(w)
                mod.button:Show()
            else
                mod.button:Hide()
            end
        end
    end

    local function SortZone(list)
        table.sort(list, function(a, b)
            local cfgA = a:GetConfig()
            local cfgB = b:GetConfig()
            local ordA = (cfgA and cfgA.order) or 50
            local ordB = (cfgB and cfgB.order) or 50
            if ordA ~= ordB then
                return ordA < ordB
            end
            return a.id < b.id
        end)
    end

    SortZone(zones.LEFT)
    SortZone(zones.CENTER)
    SortZone(zones.RIGHT)

    for _, sep in ipairs(Bar.separators) do
        sep:Hide()
    end
    local sepIdx = 0

    -- Left Zone
    local xLeft = EDGE_PADDING
    for i, mod in ipairs(zones.LEFT) do
        local btn = mod.button
        btn:ClearAllPoints()
        btn:SetPoint("LEFT", Bar.frame, "LEFT", xLeft, 0)
        xLeft = xLeft + btn:GetWidth()
        if i < #zones.LEFT then
            sepIdx = sepIdx + 1
            local sep = GetSeparator(sepIdx)
            sep:SetHeight(sepHeight)
            sep:ClearAllPoints()
            sep:SetPoint("LEFT", Bar.frame, "LEFT", xLeft + math.floor(MODULE_GAP * 0.5), 0)
            sep:Show()
            xLeft = xLeft + MODULE_GAP
        end
    end

    -- Right Zone
    local xRight = -EDGE_PADDING
    for i = #zones.RIGHT, 1, -1 do
        local mod = zones.RIGHT[i]
        local btn = mod.button
        btn:ClearAllPoints()
        btn:SetPoint("RIGHT", Bar.frame, "RIGHT", xRight, 0)
        xRight = xRight - btn:GetWidth()
        if i > 1 then
            sepIdx = sepIdx + 1
            local sep = GetSeparator(sepIdx)
            sep:SetHeight(sepHeight)
            sep:ClearAllPoints()
            sep:SetPoint("RIGHT", Bar.frame, "RIGHT", xRight - math.floor(MODULE_GAP * 0.5), 0)
            sep:Show()
            xRight = xRight - MODULE_GAP
        end
    end

    -- Center Zone
    local totalCenterWidth = 0
    for i, mod in ipairs(zones.CENTER) do
        totalCenterWidth = totalCenterWidth + mod.button:GetWidth()
        if i < #zones.CENTER then
            totalCenterWidth = totalCenterWidth + MODULE_GAP
        end
    end

    local xCenter = -math.floor(totalCenterWidth * 0.5)
    for i, mod in ipairs(zones.CENTER) do
        local btn = mod.button
        btn:ClearAllPoints()
        btn:SetPoint("LEFT", Bar.frame, "CENTER", xCenter, 0)
        xCenter = xCenter + btn:GetWidth()
        if i < #zones.CENTER then
            sepIdx = sepIdx + 1
            local sep = GetSeparator(sepIdx)
            sep:SetHeight(sepHeight)
            sep:ClearAllPoints()
            sep:SetPoint("LEFT", Bar.frame, "CENTER", xCenter + math.floor(MODULE_GAP * 0.5), 0)
            sep:Show()
            xCenter = xCenter + MODULE_GAP
        end
    end
end

function Bar:ApplySettings()
    if not Bar.frame or not ns.db then
        return
    end

    local height = ns.db.height or 24
    local alpha = ns.db.alpha
    if type(alpha) ~= "number" then
        alpha = 0.78
    end
    local fontSize = ns.db.fontSize or 12
    local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

    Bar.frame:SetHeight(height)
    Bar.bgTexture:SetColorTexture(0.05, 0.06, 0.08, alpha)

    for _, id in ipairs(ns.moduleOrder) do
        local mod = ns.modules[id]
        if mod and mod.button then
            mod.button:SetHeight(height)
            mod.button.text:SetFont(fontPath, fontSize, "")
        end
    end

    if ns.db.enabled ~= false then
        Bar.frame:Show()
    else
        Bar.frame:Hide()
        HideContextMenu()
    end

    Bar:ApplyUIAdjustment()
    Bar:Layout()
end
