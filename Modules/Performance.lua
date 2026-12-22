local _, ns = ...

local function GetFPSColor(fps)
    if fps < 25 then
        return "FF4444"
    elseif fps < 45 then
        return "FFD100"
    else
        return "55DD55"
    end
end

local function GetLatencyColor(ms)
    if ms >= 200 then
        return "FF4444"
    elseif ms >= 80 then
        return "FFD100"
    else
        return "55DD55"
    end
end

local function FormatMemoryKB(kb)
    if kb >= 1024 then
        return string.format("%.2f MB", kb / 1024)
    end
    return string.format("%.1f KB", kb)
end

ns:RegisterModule({
    id = "performance",
    label = "Performance",
    defaultSide = "RIGHT",
    defaultOrder = 20,
    defaultEnabled = true,
    interval = 1.0,

    OnUpdate = function()
        local fps = math.floor((GetFramerate and GetFramerate() or 0) + 0.5)
        local _, _, latencyHome, latencyWorld = 0, 0, 0, 0
        if GetNetStats then
            _, _, latencyHome, latencyWorld = GetNetStats()
        end
        latencyHome = latencyHome or 0
        latencyWorld = latencyWorld or 0

        local fpsText = ns.ColorText(fps .. " fps", GetFPSColor(fps))
        local homeText = ns.ColorText(tostring(latencyHome), GetLatencyColor(latencyHome))
        local worldText = ns.ColorText(tostring(latencyWorld), GetLatencyColor(latencyWorld))
        return fpsText .. "  " .. homeText .. ns.ColorText("/", "888888") .. worldText .. " ms"
    end,

    OnTooltip = function(_, tooltip)
        local fps = GetFramerate and GetFramerate() or 0
        local bwIn, bwOut, latencyHome, latencyWorld = 0, 0, 0, 0
        if GetNetStats then
            bwIn, bwOut, latencyHome, latencyWorld = GetNetStats()
        end
        bwIn = bwIn or 0
        bwOut = bwOut or 0
        latencyHome = latencyHome or 0
        latencyWorld = latencyWorld or 0

        tooltip:AddLine("Performance & Memory", 1, 0.82, 0)
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Framerate", ns.ColorText(string.format("%.1f fps", fps), GetFPSColor(fps)), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Home Latency", ns.ColorText(latencyHome .. " ms", GetLatencyColor(latencyHome)), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("World Latency", ns.ColorText(latencyWorld .. " ms", GetLatencyColor(latencyWorld)), 0.85, 0.85, 0.85, 1, 1, 1)
        tooltip:AddDoubleLine("Bandwidth In / Out", string.format("%.2f / %.2f KB/s", bwIn, bwOut), 0.85, 0.85, 0.85, 0.9, 0.9, 0.9)

        -- Only call UpdateAddOnMemoryUsage() when the tooltip is opened
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
            UpdateAddOnMemoryUsage()
            local numAddOns = ns.API.GetNumAddOns()
            local list = {}
            local totalKB = 0

            for i = 1, numAddOns do
                local mem = GetAddOnMemoryUsage(i) or 0
                if mem > 0 then
                    local name, title = ns.API.GetAddOnInfo(i)
                    totalKB = totalKB + mem
                    list[#list + 1] = {
                        name = title or name or ("AddOn " .. i),
                        mem = mem,
                    }
                end
            end

            table.sort(list, function(a, b)
                return a.mem > b.mem
            end)

            tooltip:AddLine(" ")
            tooltip:AddDoubleLine("Addon Memory (Top 12)", FormatMemoryKB(totalKB), 0.65, 0.82, 1, 1, 0.82, 0)

            local limit = math.min(12, #list)
            for i = 1, limit do
                local item = list[i]
                tooltip:AddDoubleLine(item.name, FormatMemoryKB(item.mem), 0.85, 0.85, 0.85, 0.95, 0.95, 0.95)
            end
        end

        tooltip:AddLine(" ")
        tooltip:AddLine("Left-click: Run Lua garbage collection", 0.6, 0.8, 1)
    end,

    OnClick = function(_, button)
        if button ~= "LeftButton" then
            return false
        end
        local beforeKB = collectgarbage("count") or 0
        collectgarbage("collect")
        local afterKB = collectgarbage("count") or 0
        local freedKB = math.max(0, beforeKB - afterKB)
        ns.Print(string.format("Garbage collected: freed %s (now %s).", FormatMemoryKB(freedKB), FormatMemoryKB(afterKB)))
        return true
    end,
})
