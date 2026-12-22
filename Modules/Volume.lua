local _, ns = ...

local function GetVolumePct(cvarName)
    local val = tonumber(ns.API.GetCVar(cvarName)) or 0
    if val < 0 then
        val = 0
    elseif val > 1 then
        val = 1
    end
    return math.floor(val * 100 + 0.5)
end

local function IsSoundEnabled()
    local val = ns.API.GetCVar("Sound_EnableAllSound")
    return val ~= "0"
end

ns:RegisterModule({
    id = "volume",
    label = "Volume",
    defaultSide = "RIGHT",
    defaultOrder = 30,
    defaultEnabled = true,
    events = { "CVAR_UPDATE", "PLAYER_ENTERING_WORLD" },
    interval = 2.0,

    OnEvent = function(self, event, cvarName)
        if event == "CVAR_UPDATE" and type(cvarName) == "string" and not string.find(string.lower(cvarName), "sound", 1, true) then
            return
        end
        self:Refresh()
    end,

    OnUpdate = function()
        if not IsSoundEnabled() then
            return "Vol: " .. ns.ColorText("Muted", "FF5555")
        end
        local master = GetVolumePct("Sound_MasterVolume")
        local hex = (master == 0) and "AAAAAA" or "E0E0E0"
        return "Vol: " .. ns.ColorText(master .. "%", hex)
    end,

    OnTooltip = function(_, tooltip)
        local enabled = IsSoundEnabled()
        local master = GetVolumePct("Sound_MasterVolume")
        local sfx = GetVolumePct("Sound_SFXVolume")
        local music = GetVolumePct("Sound_MusicVolume")
        local ambience = GetVolumePct("Sound_AmbienceVolume")

        tooltip:AddLine("Audio Volume", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Sound Status", enabled and ns.ColorText("Enabled", "55DD55") or ns.ColorText("Muted", "FF5555"), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Master Volume", master .. "%", 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Sound Effects (SFX)", sfx .. "%", 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)
        tooltip:AddDoubleLine("Music", music .. "%", 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)
        tooltip:AddDoubleLine("Ambience", ambience .. "%", 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)

        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Toggle Mute", 0.6, 0.8, 1)
        tooltip:AddLine("Scroll wheel: Adjust Master Volume (5% steps)", 0.6, 0.8, 1)
    end,

    OnClick = function(self, button)
        if button ~= "LeftButton" then
            return false
        end
        local nextState = IsSoundEnabled() and "0" or "1"
        ns.API.SetCVar("Sound_EnableAllSound", nextState)
        self:Refresh()
        return true
    end,

    OnMouseWheel = function(self, delta)
        local current = tonumber(ns.API.GetCVar("Sound_MasterVolume")) or 0
        local step = (delta > 0) and 0.05 or -0.05
        local nextVal = math.floor(((current + step) * 20) + 0.5) / 20
        if nextVal < 0 then
            nextVal = 0
        elseif nextVal > 1 then
            nextVal = 1
        end
        ns.API.SetCVar("Sound_MasterVolume", string.format("%.2f", nextVal))
        self:Refresh()
    end,
})
