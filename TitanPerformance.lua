
---@diagnostic disable: duplicate-set-field

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

local TITAN_PERFORMANCE_ID = "Performance"
local TITAN_BUTTON = "TitanPanel" .. TITAN_PERFORMANCE_ID .. "Button"

local TITAN_PERF_FRAME_SHOW_TIME = 0.5
local updateTable = { TITAN_PERFORMANCE_ID, TITAN_PANEL_UPDATE_ALL }

local APP_MIN = 1
local APP_MAX = 40

-- Пороговые значения для FPS
local TITAN_FPS_THRESHOLD_TABLE = {
    Values = { 20, 30 },
    Colors = { RED_FONT_COLOR, NORMAL_FONT_COLOR, GREEN_FONT_COLOR },
}

-- Пороговые значения для задержки
local TITAN_LATENCY_THRESHOLD_TABLE = {
    Values = { 300, 600 },
    Colors = { GREEN_FONT_COLOR, NORMAL_FONT_COLOR, RED_FONT_COLOR },
}

-- Пороговые значения для памяти
local TITAN_MEMORY_RATE_THRESHOLD_TABLE = {
    Values = { 1, 2 },
    Colors = { GREEN_FONT_COLOR, NORMAL_FONT_COLOR, RED_FONT_COLOR },
}

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _G = getfenv(0)
local topAddOns
local memUsageSinceGC = {}
local counter = 1
local AceTimer = LibStub("AceTimer-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale(TITAN_ID, true)
local PerfTimer = {}
local PerfTimerRunning = false

local perf_stats = {}

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--[[
    Название: CalcAppNum
    Назначение: Расчет количества аддонов для мониторинга
    Параметры:
        - val: number - входное значение
    Возвращает: number - скорректированное значение
]]
local function CalcAppNum(val)
    local new_val = 1
    
    if val == nil or val < APP_MIN then
        -- оставить минимум по умолчанию
    else
        new_val = (APP_MAX + APP_MIN) - TitanUtils_Round(val)
    end
    
    return new_val
end

--[[
    Название: SafeCall
    Назначение: Безопасный вызов функции
]]
local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false
    end
    local success, result = pcall(func, ...)
    return success, result
end

-- ============================================================================
-- ОБНОВЛЕНИЕ СПИСКА АДДОНОВ
-- ============================================================================

local function Stats_UpdateAddonsList(self, watchingCPU)
    if watchingCPU then
        UpdateAddOnCPUUsage()
    else
        UpdateAddOnMemoryUsage()
    end
    
    local total = 0
    local showAddonRate = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowAddonIncRate")
    
    ---@diagnostic disable-next-line: deprecated, undefined-global
    local NumAddons = C_AddOns.GetNumAddOns or GetNumAddOns
    ---@diagnostic disable-next-line: deprecated, undefined-global
    local AddOnInfo = C_AddOns.GetAddOnInfo or GetAddOnInfo
    
    for i = 1, NumAddons() do
        local value = (watchingCPU and GetAddOnCPUUsage(i)) or GetAddOnMemoryUsage(i)
        total = total + value
        
        for j, addon in ipairs(topAddOns) do
            if value > addon.value then
                for k = counter, 1, -1 do
                    if k == j then
                        topAddOns[k].value = value
                        topAddOns[k].name = AddOnInfo(i)
                        break
                    elseif k ~= 1 then
                        topAddOns[k].value = topAddOns[k - 1].value
                        topAddOns[k].name = topAddOns[k - 1].name
                    end
                end
                break
            end
        end
    end
    
    return total
end

-- ============================================================================
-- TOOLTIP
-- ============================================================================

local function SetTooltip(self)
    local showFPS = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowFPS")
    local showLatency = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowLatency")
    local showWorldLatency = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowWorldLatency")
    local showMemory = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowMemory")
    local showAddonMemory = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowAddonMemory")
    
    -- Заголовок tooltip
    GameTooltip:SetText(L["TITAN_PERFORMANCE_TOOLTIP"], HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
    
    -- FPS tooltip
    if showFPS then
        local fpsText = format(L["TITAN_PANEL_PERFORMANCE_FPS_FORMAT"], perf_stats.fps)
        local avgFPSText = format(L["TITAN_PANEL_PERFORMANCE_FPS_FORMAT"], perf_stats.avgFPS)
        local minFPSText = format(L["TITAN_PANEL_PERFORMANCE_FPS_FORMAT"], perf_stats.minFPS)
        local maxFPSText = format(L["TITAN_PANEL_PERFORMANCE_FPS_FORMAT"], perf_stats.maxFPS)
        
        GameTooltip:AddLine("\n")
        GameTooltip:AddLine(TitanUtils_GetHighlightText(L["TITAN_PANEL_PERFORMANCE_FPS_TOOLTIP"]))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_FPS_TOOLTIP_CURRENT_FPS"], TitanUtils_GetHighlightText(fpsText))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_FPS_TOOLTIP_AVG_FPS"], TitanUtils_GetHighlightText(avgFPSText))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_FPS_TOOLTIP_MIN_FPS"], TitanUtils_GetHighlightText(minFPSText))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_FPS_TOOLTIP_MAX_FPS"], TitanUtils_GetHighlightText(maxFPSText))
    end
    
    -- Latency tooltip
    if showLatency or showWorldLatency then
        local latencyText = format(L["TITAN_PANEL_PERFORMANCE_LATENCY_FORMAT"], perf_stats.latencyHome)
        local latencyWorldText = format(L["TITAN_PANEL_PERFORMANCE_LATENCY_FORMAT"], perf_stats.latencyWorld)
        local bandwidthInText = format(L["TITAN_PANEL_PERFORMANCE_LATENCY_BANDWIDTH_FORMAT"], perf_stats.bandwidthIn)
        local bandwidthOutText = format(L["TITAN_PANEL_PERFORMANCE_LATENCY_BANDWIDTH_FORMAT"], perf_stats.bandwidthOut)
        
        GameTooltip:AddLine("\n")
        GameTooltip:AddLine(TitanUtils_GetHighlightText(L["TITAN_PANEL_PERFORMANCE_LATENCY_TOOLTIP"]))
        if showLatency then
            GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_LATENCY_TOOLTIP_LATENCY_HOME"], TitanUtils_GetHighlightText(latencyText))
        end
        if showWorldLatency then
            GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_LATENCY_TOOLTIP_LATENCY_WORLD"], TitanUtils_GetHighlightText(latencyWorldText))
        end
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_LATENCY_TOOLTIP_BANDWIDTH_IN"], TitanUtils_GetHighlightText(bandwidthInText))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_LATENCY_TOOLTIP_BANDWIDTH_OUT"], TitanUtils_GetHighlightText(bandwidthOutText))
    end
    
    -- Memory tooltip
    if showMemory then
        local memoryText = format(L["TITAN_PANEL_PERFORMANCE_MEMORY_FORMAT"], perf_stats.memory / 1024)
        local initialMemoryText = format(L["TITAN_PANEL_PERFORMANCE_MEMORY_FORMAT"], perf_stats.initialMemory / 1024)
        local sessionTime = time() - (perf_stats.startSessionTime or time())
        local rateRichText
        
        if sessionTime == 0 then
            rateRichText = TitanUtils_GetHighlightText("N/A")
        else
            local rate = (perf_stats.memory - perf_stats.initialMemory) / sessionTime
            local color = TitanUtils_GetThresholdColor(TITAN_MEMORY_RATE_THRESHOLD_TABLE, rate)
            rateRichText = TitanUtils_GetColoredText(format(L["TITAN_PANEL_PERFORMANCE_MEMORY_RATE_FORMAT"], rate), color)
        end
        
        GameTooltip:AddLine("\n")
        GameTooltip:AddLine(TitanUtils_GetHighlightText(L["TITAN_PANEL_PERFORMANCE_MEMORY_TOOLTIP"]))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_MEMORY_TOOLTIP_CURRENT_MEMORY"], TitanUtils_GetHighlightText(memoryText))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_MEMORY_TOOLTIP_INITIAL_MEMORY"], TitanUtils_GetHighlightText(initialMemoryText))
        GameTooltip:AddDoubleLine(L["TITAN_PANEL_PERFORMANCE_MEMORY_TOOLTIP_INCREASING_RATE"], rateRichText)
    end
    
    -- Addon memory tooltip
    if showAddonMemory == 1 then
        for _, i in pairs(topAddOns) do
            i.name = ''
            i.value = 0
        end
        
        ---@diagnostic disable-next-line: undefined-global
        local watchingCPU = GetCVar('scriptProfile') == '1' and not IsModifierKeyDown()
        local total = Stats_UpdateAddonsList(_G[TITAN_BUTTON], watchingCPU)
        
        if total > 0 then
            GameTooltip:AddLine(" ")
            
            if watchingCPU then
                GameTooltip:AddLine(TitanUtils_GetHexText(L["TITAN_PERFORMANCE_ADDON_CPU_USAGE_LABEL"], Titan_Global.colors.white))
            else
                GameTooltip:AddLine(TitanUtils_GetHexText(L["TITAN_PERFORMANCE_ADDON_MEM_USAGE_LABEL"], Titan_Global.colors.white))
            end
            
            -- Вывод списка аддонов
            for _, addon in ipairs(topAddOns) do
                if addon.name ~= '' then
                    local wow_addon = TitanUtils_GetHexText(addon.name, Titan_Global.colors.yellow)
                    local valueText
                    
                    if watchingCPU then
                        valueText = TitanUtils_GetHexText(format("%.3f", addon.value) .. L["TITAN_PANEL_MILLISECOND"], Titan_Global.colors.white)
                    else
                        local div = 1
                        local fmt = L["TITAN_PANEL_PERFORMANCE_MEMORY_FORMAT_KB"]
                        if addon.value > 1000 then
                            div = 1000
                            fmt = L["TITAN_PANEL_PERFORMANCE_MEMORY_FORMAT"]
                        end
                        valueText = TitanUtils_GetHexText(format(fmt, addon.value / div), Titan_Global.colors.white)
                    end
                    
                    GameTooltip:AddDoubleLine(wow_addon, valueText)
                end
            end
            
            -- Итого
            GameTooltip:AddLine(" ")
            if watchingCPU then
                GameTooltip:AddDoubleLine(LIGHTYELLOW_FONT_COLOR_CODE .. L["TITAN_PERFORMANCE_ADDON_TOTAL_CPU_USAGE_LABEL"],
                    format("%.3f", total) .. L["TITAN_PANEL_MILLISECOND"])
            else
                GameTooltip:AddDoubleLine(LIGHTYELLOW_FONT_COLOR_CODE .. L["TITAN_PERFORMANCE_ADDON_TOTAL_MEM_USAGE_LABEL"],
                    format(L["TITAN_PANEL_PERFORMANCE_MEMORY_FORMAT"], total / 1000))
            end
        end
    end
    
    GameTooltip:AddLine(TitanUtils_GetGreenText(L["TITAN_PERFORMANCE_TOOLTIP_HINT"]))
end

-- ============================================================================
-- ОБНОВЛЕНИЕ ДАННЫХ
-- ============================================================================

local function UpdateData()
    local showFPS = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowFPS")
    local showLatency = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowLatency")
    local showWorldLatency = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowWorldLatency")
    local showMemory = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowMemory")
    
    -- FPS Data
    if showFPS then
        perf_stats.fps = GetFramerate()
        perf_stats.fpsSampleCount = (perf_stats.fpsSampleCount or 0) + 1
        
        if perf_stats.fpsSampleCount == 1 then
            perf_stats.minFPS = perf_stats.fps
            perf_stats.maxFPS = perf_stats.fps
            perf_stats.avgFPS = perf_stats.fps
        else
            if perf_stats.fps < perf_stats.minFPS then
                perf_stats.minFPS = perf_stats.fps
            elseif perf_stats.fps > perf_stats.maxFPS then
                perf_stats.maxFPS = perf_stats.fps
            end
            perf_stats.avgFPS = (perf_stats.avgFPS * (perf_stats.fpsSampleCount - 1) + perf_stats.fps) / perf_stats.fpsSampleCount
        end
    end
    
    -- Latency Data
    if showLatency or showWorldLatency then
        perf_stats.bandwidthIn, perf_stats.bandwidthOut, perf_stats.latencyHome, perf_stats.latencyWorld = GetNetStats()
    end
    
    -- Memory data
    if showMemory then
        local previousMemory = perf_stats.memory
        perf_stats.memory, perf_stats.gcThreshold = gcinfo()
        
        if not perf_stats.startSessionTime then
            perf_stats.startSessionTime = time()
            perf_stats.initialMemory = perf_stats.memory
            
            ---@diagnostic disable-next-line: deprecated, undefined-global
            local NumAddons = C_AddOns.GetNumAddOns or GetNumAddOns
            ---@diagnostic disable-next-line: deprecated, undefined-global
            local AddOnInfo = C_AddOns.GetAddOnInfo or GetAddOnInfo
            
            for i = 1, NumAddons() do
                memUsageSinceGC[AddOnInfo(i)] = GetAddOnMemoryUsage(i)
            end
        elseif previousMemory and perf_stats.memory and previousMemory > perf_stats.memory then
            -- Сброс после garbage collection
            perf_stats.startSessionTime = time()
            perf_stats.initialMemory = perf_stats.memory
            
            for k in pairs(memUsageSinceGC) do
                memUsageSinceGC[k] = nil
            end
            
            ---@diagnostic disable-next-line: deprecated, undefined-global
            local NumAddons = C_AddOns.GetNumAddOns or GetNumAddOns
            ---@diagnostic disable-next-line: deprecated, undefined-global
            local AddOnInfo = C_AddOns.GetAddOnInfo or GetAddOnInfo
            
            for i = 1, NumAddons() do
                memUsageSinceGC[AddOnInfo(i)] = GetAddOnMemoryUsage(i)
            end
        end
    end
end

-- ============================================================================
-- ТЕКСТ КНОПКИ
-- ============================================================================

local function GetButtonText(id)
    local color, fpsRichText, latencyRichText, memoryRichText
    local showFPS = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowFPS")
    local showLatency = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowLatency")
    local showWorldLatency = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowWorldLatency")
    local showMemory = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowMemory")
    
    -- Обновление данных
    UpdateData()
    
    -- FPS text
    if showFPS then
        local fpsText = format(L["TITAN_PANEL_PERFORMANCE_FPS_FORMAT"], perf_stats.fps)
        if TitanGetVar(TITAN_PERFORMANCE_ID, "ShowColoredText") then
            color = TitanUtils_GetThresholdColor(TITAN_FPS_THRESHOLD_TABLE, perf_stats.fps)
            fpsRichText = TitanUtils_GetColoredText(fpsText, color)
        else
            fpsRichText = TitanUtils_GetHighlightText(fpsText)
        end
    end
    
    -- Latency text
    latencyRichText = ""
    if showLatency then
        local latencyText = format(L["TITAN_PANEL_PERFORMANCE_LATENCY_FORMAT"], perf_stats.latencyHome)
        if TitanGetVar(TITAN_PERFORMANCE_ID, "ShowColoredText") then
            color = TitanUtils_GetThresholdColor(TITAN_LATENCY_THRESHOLD_TABLE, perf_stats.latencyHome)
            latencyRichText = TitanUtils_GetColoredText(latencyText, color)
        else
            latencyRichText = TitanUtils_GetHighlightText(latencyText)
        end
    end
    
    if showWorldLatency then
        local latencyWorldText = format(L["TITAN_PANEL_PERFORMANCE_LATENCY_FORMAT"], perf_stats.latencyWorld)
        if showLatency then
            latencyRichText = latencyRichText .. "/"
        end
        if TitanGetVar(TITAN_PERFORMANCE_ID, "ShowColoredText") then
            color = TitanUtils_GetThresholdColor(TITAN_LATENCY_THRESHOLD_TABLE, perf_stats.latencyWorld)
            latencyRichText = latencyRichText .. TitanUtils_GetColoredText(latencyWorldText, color)
        else
            latencyRichText = latencyRichText .. TitanUtils_GetHighlightText(latencyWorldText)
        end
    end
    
    -- Memory text
    if showMemory then
        local memoryText = format(L["TITAN_PANEL_PERFORMANCE_MEMORY_FORMAT"], perf_stats.memory / 1024)
        memoryRichText = TitanUtils_GetHighlightText(memoryText)
    end
    
    -- Формирование результата
    if showFPS then
        if showLatency or showWorldLatency then
            if showMemory then
                return L["TITAN_PANEL_PERFORMANCE_FPS_BUTTON_LABEL"], fpsRichText,
                       L["TITAN_PANEL_PERFORMANCE_LATENCY_BUTTON_LABEL"], latencyRichText,
                       L["TITAN_PANEL_PERFORMANCE_MEMORY_BUTTON_LABEL"], memoryRichText
            else
                return L["TITAN_PANEL_PERFORMANCE_FPS_BUTTON_LABEL"], fpsRichText,
                       L["TITAN_PANEL_PERFORMANCE_LATENCY_BUTTON_LABEL"], latencyRichText
            end
        else
            if showMemory then
                return L["TITAN_PANEL_PERFORMANCE_FPS_BUTTON_LABEL"], fpsRichText,
                       L["TITAN_PANEL_PERFORMANCE_MEMORY_BUTTON_LABEL"], memoryRichText
            else
                return L["TITAN_PANEL_PERFORMANCE_FPS_BUTTON_LABEL"], fpsRichText
            end
        end
    else
        if showLatency or showWorldLatency then
            if showMemory then
                return L["TITAN_PANEL_PERFORMANCE_LATENCY_BUTTON_LABEL"], latencyRichText,
                       L["TITAN_PANEL_PERFORMANCE_MEMORY_BUTTON_LABEL"], memoryRichText
            else
                return L["TITAN_PANEL_PERFORMANCE_LATENCY_BUTTON_LABEL"], latencyRichText
            end
        else
            if showMemory then
                return L["TITAN_PANEL_PERFORMANCE_MEMORY_BUTTON_LABEL"], memoryRichText
            else
                return "", ""
            end
        end
    end
end

-- ============================================================================
-- МЕНЮ
-- ============================================================================

local function CreateMenu()
    local info
    
    -- Level 3
    if TitanPanelRightClickMenu_GetDropdownLevel() == 3 and TitanPanelRightClickMenu_GetDropdMenuValue() == "AddonControlFrame" then
        TitanPanelPerfControlFrame:Show()
        return
    end
    
    -- Level 2
    if TitanPanelRightClickMenu_GetDropdownLevel() == 2 then
        if TitanPanelRightClickMenu_GetDropdMenuValue() == "Options" then
            TitanPanelRightClickMenu_AddTitle(L["TITAN_PANEL_OPTIONS"], TitanPanelRightClickMenu_GetDropdownLevel())
            
            -- Show FPS
            local temptable = { TITAN_PERFORMANCE_ID, "ShowFPS" }
            info = {}
            info.text = L["TITAN_PERFORMANCE_MENU_SHOW_FPS"]
            info.value = temptable
            info.func = function() TitanPanelRightClickMenu_ToggleVar(temptable) end
            info.checked = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowFPS")
            info.keepShownOnClick = 1
            TitanPanelRightClickMenu_AddButton(info, TitanPanelRightClickMenu_GetDropdownLevel())
            
            -- Show Latency
            temptable = { TITAN_PERFORMANCE_ID, "ShowLatency" }
            info = {}
            info.text = L["TITAN_PERFORMANCE_MENU_SHOW_LATENCY"]
            info.value = temptable
            info.func = function() TitanPanelRightClickMenu_ToggleVar(temptable) end
            info.checked = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowLatency")
            info.keepShownOnClick = 1
            TitanPanelRightClickMenu_AddButton(info, TitanPanelRightClickMenu_GetDropdownLevel())
            
            -- Show World Latency
            temptable = { TITAN_PERFORMANCE_ID, "ShowWorldLatency" }
            info = {}
            info.text = L["TITAN_PERFORMANCE_MENU_SHOW_LATENCY_WORLD"]
            info.value = temptable
            info.func = function() TitanPanelRightClickMenu_ToggleVar(temptable) end
            info.checked = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowWorldLatency")
            info.keepShownOnClick = 1
            TitanPanelRightClickMenu_AddButton(info, TitanPanelRightClickMenu_GetDropdownLevel())
            
            -- Show Memory
            temptable = { TITAN_PERFORMANCE_ID, "ShowMemory" }
            info = {}
            info.text = L["TITAN_PERFORMANCE_MENU_SHOW_MEMORY"]
            info.value = temptable
            info.func = function() TitanPanelRightClickMenu_ToggleVar(temptable) end
            info.checked = TitanGetVar(TITAN_PERFORMANCE_ID, "ShowMemory")
            info.keepShownOnClick = 1
            TitanPanelRightClickMenu_AddButton(info, TitanPanelRightClickMenu_GetDropdownLevel())
        end
        
        return
    end
    
    -- Level 1
    TitanPanelRightClickMenu_AddTitle(TitanPlugins[TITAN_PERFORMANCE_ID].menuText)
    
    info = {}
    info.notCheckable = true
    info.text = L["TITAN_PANEL_OPTIONS"]
    info.value = "Options"
    info.hasArrow = 1
    TitanPanelRightClickMenu_AddButton(info, TitanPanelRightClickMenu_GetDropdownLevel())
    
    TitanPanelRightClickMenu_AddControlVars(TITAN_PERFORMANCE_ID)
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

local function Init()
    topAddOns = {}
    
    ---@diagnostic disable-next-line: deprecated, undefined-global
    local NumAddons = C_AddOns.GetNumAddOns or GetNumAddOns
    ---@diagnostic disable-next-line: deprecated, undefined-global
    local IsAddOnLoaded = C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    
    local count = NumAddons()
    local ActiveAddons = 0
    local NumOfAddons = TitanGetVar(TITAN_PERFORMANCE_ID, "NumOfAddons")
    
    if NumOfAddons == nil then
        NumOfAddons = 5
        TitanSetVar(TITAN_PERFORMANCE_ID, "NumOfAddons", 5)
    end
    
    for i = 1, count do
        if IsAddOnLoaded(i) then
            ActiveAddons = ActiveAddons + 1
        end
    end
    
    if ActiveAddons < NumOfAddons then
        counter = ActiveAddons
    else
        counter = NumOfAddons
    end
    
    for i = 1, counter do
        topAddOns[i] = { name = '', value = 0 }
    end
    
    perf_stats.fpsSampleCount = 0
end

local function OnLoad(self)
    local notes = "Adds FPS (Frames Per Second) and Garbage collection information to Titan Panel.\n"
    
    self.registry = {
        id = TITAN_PERFORMANCE_ID,
        category = "Built-ins",
        version = TITAN_VERSION,
        menuText = L["TITAN_PERFORMANCE_MENU_TEXT"],
        menuTextFunction = CreateMenu,
        buttonTextFunction = GetButtonText,
        tooltipCustomFunction = SetTooltip,
        icon = "Interface\\AddOns\\TitanPerformance\\TitanPerformance",
        iconWidth = 16,
        notes = notes,
        controlVariables = {
            ShowIcon = true,
            ShowLabelText = true,
            ShowRegularText = false,
            ShowColoredText = true,
            DisplayOnRightSide = true,
        },
        savedVariables = {
            ShowFPS = 1,
            ShowLatency = 1,
            ShowWorldLatency = 1,
            ShowMemory = 1,
            ShowAddonMemory = false,
            ShowAddonIncRate = false,
            NumOfAddons = 5,
            AddonMemoryType = 1,
            ShowIcon = 1,
            ShowLabelText = false,
            ShowColoredText = 1,
            DisplayOnRightSide = false,
        }
    }
    
    Init()
end

local function OnShow()
    if not PerfTimerRunning then
        PerfTimer = AceTimer:ScheduleRepeatingTimer(function()
            TitanPanelPluginHandle_OnUpdate(updateTable)
        end, 1.5)
        PerfTimerRunning = true
    end
end

local function OnHide()
    AceTimer:CancelTimer(PerfTimer)
    PerfTimerRunning = false
end

local function OnClick(self, button)
    if button == "LeftButton" then
        collectgarbage('collect')
    end
end

-- ============================================================================
-- СОЗДАНИЕ ФРЕЙМОВ
-- ============================================================================

local function Create_Frames()
    if _G[TITAN_BUTTON] then
        return
    end
    
    -- Контейнер
    local f = CreateFrame("Frame", nil, UIParent)
    
    -- Кнопка плагина
    local window = CreateFrame("Button", TITAN_BUTTON, f, "TitanPanelComboTemplate")
    window:SetFrameStrata("FULLSCREEN")
    
    OnLoad(window)
    
    window:SetScript("OnShow", function(self)
        OnShow()
        TitanPanelButton_OnShow(self)
    end)
    
    window:SetScript("OnHide", function(self)
        OnHide()
    end)
    
    window:SetScript("OnEvent", function(self, event, ...)
        -- Нет событий для обработки
    end)
    
    window:SetScript("OnClick", function(self, button)
        OnClick(self, button)
        TitanPanelButton_OnClick(self, button)
    end)
end

if TITAN_ID then
    Create_Frames()
end
