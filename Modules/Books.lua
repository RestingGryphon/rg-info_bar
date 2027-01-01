local _, ns = ...

local popupFrame = nil
local popupButtons = {}

local function GetAPI()
    local api = _G.RGLibraryBooksAPI
    if type(api) == "table" and type(api.GetSummary) == "function" then
        return api
    end
    return nil
end

local function HidePopup()
    if popupFrame then
        popupFrame:Hide()
    end
end

local function ShowZoneMenu(anchor, api, summary)
    if not popupFrame then
        local tmpl = BackdropTemplateMixin and "BackdropTemplate" or nil
        popupFrame = CreateFrame("Frame", "RGInfoBarBooksPopup", UIParent, tmpl)
        popupFrame:SetFrameStrata("DIALOG")
        popupFrame:EnableMouse(true)
        if popupFrame.SetBackdrop then
            popupFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
            popupFrame:SetBackdropColor(0.06, 0.07, 0.10, 0.96)
            popupFrame:SetBackdropBorderColor(0.45, 0.52, 0.65, 0.95)
        end
        popupFrame:Hide()
    end

    if popupFrame:IsShown() then
        popupFrame:Hide()
        return
    end

    local items = {}
    local zm = summary.zoneMissing or {}
    for i = 1, #zm do
        local e = zm[i]
        local b = e.book
        local x = (e.useAlt and b.altX) or b.x
        local y = (e.useAlt and b.altY) or b.y
        items[#items + 1] = {
            label = string.format("%s (%.1f, %.1f)", b.title, x or 0, y or 0),
            r = 1.0, g = 0.86, b = 0.30,
            fn = function()
                api.SetWaypoint(b, e.useAlt)
                HidePopup()
            end,
        }
    end
    items[#items + 1] = {
        label = "Waypoint to Librarian (Turn-in)",
        r = 0.45, g = 0.85, b = 1.0,
        fn = function()
            api.OpenTurnIn()
            HidePopup()
        end,
    }
    items[#items + 1] = {
        label = "Open Full Checklist",
        r = 0.85, g = 0.88, b = 0.92,
        fn = function()
            api.ToggleWindow()
            HidePopup()
        end,
    }

    local maxW = 240
    for i = 1, #items do
        local btn = popupButtons[i]
        if not btn then
            btn = CreateFrame("Button", nil, popupFrame)
            btn:SetHeight(18)
            local hl = btn:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints(btn)
            hl:SetTexture("Interface\\Buttons\\WHITE8x8")
            hl:SetVertexColor(0.25, 0.35, 0.50, 0.45)
            local fs = btn:CreateFontString(nil, "OVERLAY")
            fs:SetFont("Fonts\\FRIZQT__.TTF", 11, "")
            fs:SetPoint("LEFT", btn, "LEFT", 8, 0)
            fs:SetJustifyH("LEFT")
            btn.text = fs
            popupButtons[i] = btn
        end
        local it = items[i]
        btn.text:SetTextColor(it.r, it.g, it.b, 1)
        btn.text:SetText(it.label)
        local w = (btn.text:GetStringWidth() or 200) + 20
        if w > maxW then maxW = w end
        btn:SetScript("OnClick", it.fn)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", popupFrame, "TOPLEFT", 2, -4 - ((i - 1) * 19))
        btn:Show()
    end
    for i = 1, #items do
        popupButtons[i]:SetWidth(maxW)
    end
    for i = #items + 1, #popupButtons do
        popupButtons[i]:Hide()
    end

    popupFrame:SetSize(maxW + 4, (#items * 19) + 8)
    popupFrame:ClearAllPoints()
    popupFrame:SetPoint("TOPLEFT", anchor or UIParent, "BOTTOMLEFT", 0, -2)
    popupFrame:Show()
end

ns:RegisterModule({
    id = "books",
    label = "Books",
    defaultSide = "CENTER",
    defaultOrder = 25,
    defaultEnabled = true,
    updateInterval = 2.0,
    events = {
        "PLAYER_ENTERING_WORLD",
        "QUEST_TURNED_IN",
        "BAG_UPDATE_DELAYED",
        "ZONE_CHANGED_NEW_AREA",
    },

    OnEvent = function(self)
        self:Refresh()
    end,

    OnUpdate = function()
        local api = GetAPI()
        if not api then
            return ns.ColorText("Books: --", "888888")
        end
        local ok, s = pcall(api.GetSummary)
        if not ok or type(s) ~= "table" then
            return "Books: " .. ns.ColorText("...", "99AABB")
        end
        local base = string.format("%d/%d", s.collected or 0, s.total or 0)
        local here = s.zoneMissing and #s.zoneMissing or 0
        if here > 0 then
            return "Books: " .. ns.ColorText(base, "FFD24D") .. " " .. ns.ColorText(string.format("(%d here)", here), "55EE77")
        end
        return "Books: " .. ns.ColorText(base, "CCDDEE")
    end,

    OnClick = function(self, button)
        local api = GetAPI()
        if not api then return false end
        if button == "RightButton" then
            HidePopup()
            api.ToggleWindow()
            return true
        end
        local ok, s = pcall(api.GetSummary)
        if ok and type(s) == "table" and s.zoneMissing and #s.zoneMissing > 0 then
            ShowZoneMenu(self.frame or self, api, s)
        else
            HidePopup()
            api.ToggleWindow()
        end
        return true
    end,

    OnTooltip = function(_, tooltip)
        tooltip:AddLine("RG's Simple Library Books", 1.0, 0.82, 0.25)
        local api = GetAPI()
        if not api then
            tooltip:AddLine("Addon not loaded.", 0.7, 0.7, 0.7)
            return
        end
        local ok, s = pcall(api.GetSummary)
        if not ok or type(s) ~= "table" then return end
        tooltip:AddDoubleLine("Collected", string.format("%d / %d", s.collected or 0, s.total or 0), 0.8, 0.8, 0.8, 1.0, 0.85, 0.25)
        if (s.inBags or 0) > 0 then
            tooltip:AddDoubleLine("In bags (turn in!)", tostring(s.inBags), 0.8, 0.8, 0.8, 0.35, 0.95, 0.45)
        end
        local zm = s.zoneMissing or {}
        if #zm > 0 then
            tooltip:AddLine(" ")
            tooltip:AddLine("Missing in " .. (s.zoneName or "this zone") .. ":", 0.35, 0.95, 0.50)
            for i = 1, #zm do
                local e = zm[i]
                tooltip:AddLine("  - " .. e.book.title, 0.95, 0.95, 0.95)
            end
            tooltip:AddLine(" ")
            tooltip:AddLine("Left-click: Pick a book for /way", 0.7, 0.7, 0.7)
        else
            tooltip:AddLine(" ")
            tooltip:AddLine("Left-click: Toggle Checklist", 0.7, 0.7, 0.7)
        end
        tooltip:AddLine("Right-click: Toggle Checklist", 0.7, 0.7, 0.7)
    end,
})

