
local function GetRGParentCategory()
    local parentName = "RG's Simple Suite"
    if _G.RGSimpleSuiteOptionsCategory then
        return _G.RGSimpleSuiteOptionsCategory
    end
    if Settings and Settings.GetCategory then
        local ok, existing = pcall(Settings.GetCategory, parentName)
        if ok and existing then
            _G.RGSimpleSuiteOptionsCategory = existing
            return existing
        end
    end
    if Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, parent = pcall(Settings.RegisterVerticalLayoutCategory, parentName)
        if ok and parent then
            Settings.RegisterAddOnCategory(parent)
            _G.RGSimpleSuiteOptionsCategory = parent
            return parent
        end
    end
    return nil
end

local _, ns = ...

local Options = {}
ns.Options = Options

Options.panel = nil
Options.category = nil
Options.controls = {}
Options.pruneList = {}
Options.pruneIndex = 1

local NEXT_SIDE = {
    LEFT = "CENTER",
    CENTER = "RIGHT",
    RIGHT = "LEFT",
}

local SIDE_LABELS = {
    LEFT = "Left",
    CENTER = "Center",
    RIGHT = "Right",
}

--------------------------------------------------------------------------------
-- Pure Self-Contained UI Widget Helpers (Classic Era + Retail Safe)
--------------------------------------------------------------------------------

local function CreateCheckbox(parent, x, y, labelText, onChange)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb:SetSize(24, 24)

    local label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    label:SetText(labelText)
    cb.label = label

    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if onChange then
            onChange(checked)
        end
    end)

    return cb
end

local function CreateSlider(parent, x, y, width, labelText, minVal, maxVal, step, formatFn, onChange)
    local container = CreateFrame("Frame", nil, parent)
    container:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    container:SetSize(width, 44)

    local label = container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    label:SetText(labelText)

    local valueText = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -1)

    local slider = CreateFrame("Slider", nil, container)
    slider:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -18)
    slider:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -18)
    slider:SetHeight(16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then
        slider:SetObeyStepOnDrag(true)
    end

    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", slider, "LEFT", 0, 0)
    track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
    track:SetHeight(4)
    track:SetColorTexture(0.22, 0.25, 0.30, 0.9)

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(12, 16)
    thumb:SetColorTexture(0.45, 0.72, 0.95, 1)
    slider:SetThumbTexture(thumb)

    slider.updating = false

    slider:SetScript("OnValueChanged", function(self, rawVal)
        local snapped = math.floor((rawVal / step) + 0.5) * step
        if snapped < minVal then
            snapped = minVal
        elseif snapped > maxVal then
            snapped = maxVal
        end
        valueText:SetText(formatFn and formatFn(snapped) or tostring(snapped))
        if not self.updating and onChange then
            onChange(snapped)
        end
    end)

    function container:SetValue(val)
        slider.updating = true
        slider:SetValue(val)
        valueText:SetText(formatFn and formatFn(val) or tostring(val))
        slider.updating = false
    end

    return container
end

local function CreateActionButton(parent, x, y, width, height, text, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    btn:SetSize(width, height)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn
end

--------------------------------------------------------------------------------
-- Alt Prune Selector Helpers
--------------------------------------------------------------------------------

local function RebuildPruneList()
    local list = {}
    local alts = ns:GetAltSnapshots(false)
    for _, alt in ipairs(alts) do
        if not alt.isCurrent then
            list[#list + 1] = alt
        end
    end
    Options.pruneList = list
    if Options.pruneIndex > #list then
        Options.pruneIndex = 1
    end
end

local function UpdatePruneControls()
    RebuildPruneList()
    local selBtn = Options.controls.pruneSelectBtn
    local delBtn = Options.controls.pruneDeleteBtn
    if not selBtn or not delBtn then
        return
    end

    if #Options.pruneList == 0 then
        selBtn:SetText("No other alts tracked")
        selBtn:Disable()
        delBtn:Disable()
    else
        local alt = Options.pruneList[Options.pruneIndex] or Options.pruneList[1]
        selBtn:SetText(string.format("%s - %s (Lv %d)", alt.name, alt.realm, alt.data.level or 0))
        selBtn:Enable()
        delBtn:Enable()
    end
end

--------------------------------------------------------------------------------
-- Options Panel Construction
--------------------------------------------------------------------------------

function Options:Refresh()
    if not ns.db or not Options.panel then
        return
    end

    local c = Options.controls
    if c.heightSlider then
        c.heightSlider:SetValue(ns.db.height or 24)
    end
    if c.alphaSlider then
        c.alphaSlider:SetValue(math.floor(((ns.db.alpha or 0.78) * 100) + 0.5))
    end
    if c.fontSlider then
        c.fontSlider:SetValue(ns.db.fontSize or 12)
    end
    if c.adjustUICheck then
        c.adjustUICheck:SetChecked(ns.db.adjustUI == true)
    end
    if c.clock24hCheck then
        c.clock24hCheck:SetChecked(ns.db.clock24h == true)
    end
    if c.clockServerCheck then
        c.clockServerCheck:SetChecked(ns.db.clockServer == true)
    end
    if c.realmOnlyCheck then
        c.realmOnlyCheck:SetChecked(ns.db.showAltRealmOnly ~= false)
    end

    if c.moduleRows then
        for id, row in pairs(c.moduleRows) do
            local mod = ns.modules[id]
            local cfg = mod and mod:GetConfig()
            if cfg then
                row.check:SetChecked(cfg.enabled ~= false)
                row.sideBtn:SetText(SIDE_LABELS[cfg.side] or "Left")
                row.orderText:SetText(tostring(cfg.order or 50))
            end
        end
    end

    UpdatePruneControls()
end

function Options:Init(db)
    if Options.panel then
        return
    end

    local panel = CreateFrame("Frame", "WoWInfoBarOptionsPanel", UIParent)
    panel.name = "RG's Simple Info Bar"
    Options.panel = panel

    -- ScrollFrame so content always fits cleanly
    local scrollFrame = CreateFrame("ScrollFrame", "WoWInfoBarOptionsScroll", panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -12)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -32, 12)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(560, 760)
    scrollFrame:SetScrollChild(content)

    local title = content:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -4)
    title:SetText("RG's Simple Info Bar  v" .. ns.VERSION)

    local subtitle = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    subtitle:SetText("Modular top-of-screen telemetry bar for WoW Classic Forever. Use /wib help for commands.")

    -- Section 1: Bar Appearance & General
    local secBar = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    secBar:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -50)
    secBar:SetText("Bar & Clock Settings")

    local c = Options.controls

    c.heightSlider = CreateSlider(content, 8, -74, 170, "Bar Height", 18, 36, 1,
        function(v) return v .. " px" end,
        function(v)
            ns.db.height = v
            ns.Bar:ApplySettings()
        end)

    c.alphaSlider = CreateSlider(content, 198, -74, 170, "Background Opacity", 0, 100, 5,
        function(v) return v .. "%" end,
        function(v)
            ns.db.alpha = v / 100
            ns.Bar:ApplySettings()
        end)

    c.fontSlider = CreateSlider(content, 388, -74, 150, "Font Size", 9, 18, 1,
        function(v) return v .. " pt" end,
        function(v)
            ns.db.fontSize = v
            ns.Bar:ApplySettings()
        end)

    c.adjustUICheck = CreateCheckbox(content, 6, -126, "Adjust Top UI Frames (combat-safe)", function(checked)
        ns.db.adjustUI = checked
        ns.Bar:ApplyUIAdjustment()
    end)

    c.realmOnlyCheck = CreateCheckbox(content, 286, -126, "Show Current Realm Alts Only", function(checked)
        ns.db.showAltRealmOnly = checked
        ns:RefreshAllModules()
    end)

    c.clock24hCheck = CreateCheckbox(content, 6, -154, "24-Hour Clock Format", function(checked)
        ns.db.clock24h = checked
        ns:RefreshAllModules()
    end)

    c.clockServerCheck = CreateCheckbox(content, 286, -154, "Show Server Time on Bar", function(checked)
        ns.db.clockServer = checked
        ns:RefreshAllModules()
    end)

    -- Section 2: Modules
    local secMod = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    secMod:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -196)
    secMod:SetText("Modules  (Enable, Zone, and Order)")

    c.moduleRows = {}
    local y = -220

    local sortedIds = {}
    for _, id in ipairs(ns.moduleOrder) do
        sortedIds[#sortedIds + 1] = id
    end
    table.sort(sortedIds, function(a, b)
        local ma = ns.modules[a]
        local mb = ns.modules[b]
        return (ma and ma.label or a) < (mb and mb.label or b)
    end)

    for _, id in ipairs(sortedIds) do
        local mod = ns.modules[id]
        if mod then
            local check = CreateCheckbox(content, 6, y, mod.label or mod.id, function(checked)
                local cfg = mod:GetConfig()
                if cfg then
                    cfg.enabled = checked
                    if checked then
                        mod:Refresh()
                    else
                        ns.Bar:UpdateModuleButton(mod)
                    end
                    ns.Bar:Layout()
                end
            end)

            local sideBtn = CreateActionButton(content, 240, y - 1, 76, 22, "Left", function()
                local cfg = mod:GetConfig()
                if cfg then
                    cfg.side = NEXT_SIDE[cfg.side] or "LEFT"
                    ns.Bar:Layout()
                    Options:Refresh()
                end
            end)

            local decBtn = CreateActionButton(content, 330, y - 1, 24, 22, "-", function()
                local cfg = mod:GetConfig()
                if cfg then
                    cfg.order = math.max(1, (cfg.order or 50) - 5)
                    ns.Bar:Layout()
                    Options:Refresh()
                end
            end)

            local orderText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            orderText:SetPoint("LEFT", decBtn, "RIGHT", 4, 0)
            orderText:SetWidth(30)
            orderText:SetJustifyH("CENTER")
            orderText:SetText("50")

            local incBtn = CreateActionButton(content, 392, y - 1, 24, 22, "+", function()
                local cfg = mod:GetConfig()
                if cfg then
                    cfg.order = (cfg.order or 50) + 5
                    ns.Bar:Layout()
                    Options:Refresh()
                end
            end)

            c.moduleRows[id] = {
                check = check,
                sideBtn = sideBtn,
                orderText = orderText,
                decBtn = decBtn,
                incBtn = incBtn,
            }

            y = y - 28
        end
    end

    -- Section 3: Session & Alt Management
    y = y - 12
    local secUtil = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    secUtil:SetPoint("TOPLEFT", content, "TOPLEFT", 4, y)
    secUtil:SetText("Session & Alt Data")
    y = y - 26

    CreateActionButton(content, 8, y, 140, 24, "Reset Session", function()
        ns:ResetSession()
        ns.Print("Session counters reset.")
    end)

    y = y - 34
    local pruneLabel = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pruneLabel:SetPoint("TOPLEFT", content, "TOPLEFT", 8, y + 14)
    pruneLabel:SetText("Prune Tracked Alt (click selector to cycle):")

    c.pruneSelectBtn = CreateActionButton(content, 8, y - 4, 260, 24, "No other alts tracked", function()
        if #Options.pruneList > 0 then
            Options.pruneIndex = (Options.pruneIndex % #Options.pruneList) + 1
            UpdatePruneControls()
        end
    end)

    c.pruneDeleteBtn = CreateActionButton(content, 276, y - 4, 110, 24, "Delete Alt", function()
        local alt = Options.pruneList[Options.pruneIndex]
        if alt then
            if ns:PruneAlt(alt.realm, alt.name) then
                ns.Print(string.format("Removed alt snapshot: %s - %s", alt.name, alt.realm))
                UpdatePruneControls()
            end
        end
    end)

    content:SetHeight(math.abs(y) + 60)

    panel:SetScript("OnShow", function()
        Options:Refresh()
    end)

    -- Register with modern Settings API (Retail & Classic 1.15.x) or legacy InterfaceOptions
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local rgParent = GetRGParentCategory()
        local category = (rgParent and Settings.RegisterCanvasLayoutSubcategory) and Settings.RegisterCanvasLayoutSubcategory(rgParent, panel, "Simple Info Bar") or Settings.RegisterCanvasLayoutCategory(panel, "RG's Simple Info Bar")
        if not rgParent then
            Settings.RegisterAddOnCategory(category)
        end
        Options.category = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end

    Options:Refresh()
end

function Options:Open()
    if Settings and Settings.OpenToCategory and Options.category then
        Settings.OpenToCategory(Options.category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory and Options.panel then
        InterfaceOptionsFrame_OpenToCategory(Options.panel)
        InterfaceOptionsFrame_OpenToCategory(Options.panel)
    else
        ns.Print("Unable to open Options panel on this client.")
    end
end

--------------------------------------------------------------------------------
-- Slash Commands (/wib and /wowinfobar)
--------------------------------------------------------------------------------

local function PrintHelp()
    ns.Print("Commands (/wib or /wowinfobar):")
    ns.Print("  /wib                - Open Options panel")
    ns.Print("  /wib options        - Open Options panel")
    ns.Print("  /wib show | hide    - Show or hide the info bar")
    ns.Print("  /wib toggle <id>    - Toggle a module by ID")
    ns.Print("  /wib reset-session  - Reset session gold/XP/honor/timer")
    ns.Print("  /wib alts           - List tracked alts in chat")
    ns.Print("  /wib help           - Show this help message")
end

local function PrintAltsSummary()
    if ns.CaptureAltSnapshot then
        ns:CaptureAltSnapshot("SLASH_ALTS")
    elseif ns.SyncCurrentMoney then
        ns:SyncCurrentMoney("SLASH_ALTS")
    end
    local realmOnly = (ns.db == nil) or (ns.db.showAltRealmOnly ~= false)
    local alts = ns:GetAltSnapshots(realmOnly)
    if #alts == 0 then
        ns.Print("No tracked characters recorded yet.")
        return
    end
    ns.Print(string.format("Tracked characters (%d):", #alts))
    for _, alt in ipairs(alts) do
        local d = alt.data
        local nameColored = ns.ColorText(alt.name, ns.GetClassColorHex(d.classFile))
        local tag = alt.isCurrent and " (current)" or ""
        local profParts = {}
        if type(d.professions) == "table" then
            for _, p in ipairs(d.professions) do
                profParts[#profParts + 1] = string.format("%s %d/%d", p.name, p.rank or 0, p.maxRank or 0)
            end
        end
        local profStr = (#profParts > 0) and (" | " .. table.concat(profParts, ", ")) or ""
        ns.Print(string.format("  %s%s - Lv %d - %s - %s%s",
            nameColored,
            tag,
            d.level or 0,
            d.zone or "Unknown",
            ns.FormatMoney(d.money or 0),
            profStr))
    end
end

local function HandleSlashCommand(msg)
    if not ns.db then
        return
    end
    local trimmed = (msg or ""):match("^%s*(.-)%s*$")
    local cmd, arg = trimmed:match("^(%S+)%s*(.-)$")
    cmd = cmd and cmd:lower() or ""
    arg = arg and arg:match("^%s*(.-)%s*$") or ""

    if cmd == "" or cmd == "options" or cmd == "config" then
        Options:Open()
    elseif cmd == "help" or cmd == "?" then
        PrintHelp()
    elseif cmd == "show" then
        ns.db.enabled = true
        ns.Bar:ApplySettings()
        ns:RefreshAllModules()
        ns.Print("Info bar shown.")
    elseif cmd == "hide" then
        ns.db.enabled = false
        ns.Bar:ApplySettings()
        ns.Print("Info bar hidden.")
    elseif cmd == "toggle" then
        local targetId = arg:lower()
        local mod = ns.modules[targetId]
        if not mod then
            local ids = {}
            for _, id in ipairs(ns.moduleOrder) do
                ids[#ids + 1] = id
            end
            table.sort(ids)
            ns.Print("Unknown module '" .. arg .. "'. Available: " .. table.concat(ids, ", "))
            return
        end
        local cfg = mod:GetConfig()
        if cfg then
            cfg.enabled = not (cfg.enabled ~= false)
            if cfg.enabled then
                mod:Refresh()
                ns.Print("Enabled module: " .. (mod.label or mod.id))
            else
                ns.Bar:UpdateModuleButton(mod)
                ns.Print("Disabled module: " .. (mod.label or mod.id))
            end
            ns.Bar:Layout()
            Options:Refresh()
        end
    elseif cmd == "reset-session" or cmd == "reset" then
        ns:ResetSession()
        ns.Print("Session counters reset.")
    elseif cmd == "alts" then
        PrintAltsSummary()
    else
        ns.Print("Unknown command '" .. cmd .. "'. Type /wib help for usage.")
    end
end

SLASH_WOWINFOBAR1 = "/wib"
SLASH_WOWINFOBAR2 = "/wowinfobar"
SlashCmdList["WOWINFOBAR"] = HandleSlashCommand
