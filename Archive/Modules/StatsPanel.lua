--[[
    Название модуля: StatsPanel
    Назначение: UI панель статистики с вкладками
    Зависимости: Database, Metrics, StageManager, DailyArchive
    
    Основные функции:
    - Init: Инициализация панели
    - CreatePanel: Создание основного окна
    - CreateTabs: Создание вкладок
    - CreateContent: Создание контента
    - SwitchTab: Переключение вкладки
    - UpdateContent: Обновление контента
    - GetGeneralContent: Получение контента общей вкладки
    - GetLevelsContent: Получение контента уровней
    - GetZonesContent: Получение контента зон
    - GetDailyContent: Получение контента дневной статистики
    - GetEventsContent: Получение контента событий
    - Show/Hide/Toggle: Управление видимостью
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Размеры панели
local PANEL_WIDTH = 500
local PANEL_HEIGHT = 400

-- Интервал обновления (в секундах)
local UPDATE_INTERVAL = 5

-- Цвета
local COLOR_GREEN = "|cff00ff00"
local COLOR_RED = "|cffff0000"
local COLOR_YELLOW = "|cffffff00"
local COLOR_MAGENTA = "|cffff00ff"
local COLOR_GRAY = "|cff888888"
local COLOR_RESET = "|r"

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.StatsPanel = {}

-- Локальные ссылки на функции
local date = date
local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring
local type = type
local next = next
local math = math
local table = table
local string = string

-- UI элементы
local Panel = nil
local Tabs = {}
local CurrentTab = "general"
local UpdateTimer = nil

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--[[
    Название: SafeCall
    Назначение: Безопасный вызов функции с обработкой ошибок
]]
local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false
    end
    local success, result = pcall(func, ...)
    return success, result
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function addon.StatsPanel:Init()
    self:CreatePanel()
    self:CreateTabs()
    self:CreateContent()
end

function addon.StatsPanel:CreatePanel()
    Panel = CreateFrame("Frame", "TitanPerfStatsPanel", UIParent, "BasicFrameTemplateWithInset")
    Panel:SetSize(PANEL_WIDTH, PANEL_HEIGHT)
    Panel:SetPoint("CENTER")
    Panel:SetMovable(true)
    Panel:EnableMouse(true)
    Panel:RegisterForDrag("LeftButton")
    Panel:SetScript("OnDragStart", Panel.StartMoving)
    Panel:SetScript("OnDragStop", Panel.StopMovingOrSizing)
    Panel:SetFrameStrata("HIGH")
    
    Panel.TitleBg:SetHeight(30)
    Panel.title = Panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    Panel.title:SetPoint("TOP", Panel.TitleBg, "TOP", 0, -8)
    Panel.title:SetText("TitanPerformance V7 - Statistics")
    
    Panel:Hide()
end

function addon.StatsPanel:CreateTabs()
    local tabNames = {
        { id = "general", text = "General" },
        { id = "levels", text = "Levels" },
        { id = "zones", text = "Zones" },
        { id = "daily", text = "Daily" },
        { id = "events", text = "Events" },
    }
    
    local tabWidth = 80
    local tabHeight = 25
    local startX = 10
    local startY = -35
    
    for i, tabInfo in ipairs(tabNames) do
        local tab = CreateFrame("Button", nil, Panel)
        tab:SetSize(tabWidth, tabHeight)
        tab:SetPoint("TOPLEFT", Panel, "TOPLEFT", startX + (i - 1) * (tabWidth + 5), startY)
        
        tab:SetNormalFontObject("GameFontNormal")
        tab:SetHighlightFontObject("GameFontHighlight")
        tab:SetText(tabInfo.text)
        
        tab.bg = tab:CreateTexture(nil, "BACKGROUND")
        tab.bg:SetAllPoints(tab)
        tab.bg:SetColorTexture(0.2, 0.2, 0.2, 0.8)
        
        tab:SetScript("OnClick", function()
            SafeCall(self.SwitchTab, self, tabInfo.id)
        end)
        
        Tabs[tabInfo.id] = tab
    end
end

function addon.StatsPanel:CreateContent()
    Panel.Content = CreateFrame("Frame", nil, Panel)
    Panel.Content:SetSize(PANEL_WIDTH - 20, PANEL_HEIGHT - 80)
    Panel.Content:SetPoint("TOPLEFT", Panel, "TOPLEFT", 10, -70)
    
    Panel.ScrollFrame = CreateFrame("ScrollFrame", nil, Panel.Content, "UIPanelScrollFrameTemplate")
    Panel.ScrollFrame:SetPoint("TOPLEFT", Panel.Content, "TOPLEFT", 0, 0)
    Panel.ScrollFrame:SetPoint("BOTTOMRIGHT", Panel.Content, "BOTTOMRIGHT", -25, 0)
    
    Panel.ScrollChild = CreateFrame("Frame")
    Panel.ScrollChild:SetSize(PANEL_WIDTH - 50, 300)
    Panel.ScrollFrame:SetScrollChild(Panel.ScrollChild)
    
    Panel.Text = Panel.ScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    Panel.Text:SetPoint("TOPLEFT", Panel.ScrollChild, "TOPLEFT", 5, -5)
    Panel.Text:SetJustifyH("LEFT")
    Panel.Text:SetSpacing(2)
end

-- ============================================================================
-- УПРАВЛЕНИЕ ВКЛАДКАМИ
-- ============================================================================

function addon.StatsPanel:SwitchTab(tabId)
    CurrentTab = tabId
    
    for id, tab in pairs(Tabs) do
        if id == tabId then
            tab.bg:SetColorTexture(0.3, 0.5, 0.8, 0.8)
        else
            tab.bg:SetColorTexture(0.2, 0.2, 0.2, 0.8)
        end
    end
    
    SafeCall(self.UpdateContent, self)
end

function addon.StatsPanel:UpdateContent()
    if not Panel or not Panel:IsShown() then
        return
    end
    
    local text = ""
    
    if CurrentTab == "general" then
        text = self:GetGeneralContent()
    elseif CurrentTab == "levels" then
        text = self:GetLevelsContent()
    elseif CurrentTab == "zones" then
        text = self:GetZonesContent()
    elseif CurrentTab == "daily" then
        text = self:GetDailyContent()
    elseif CurrentTab == "events" then
        text = self:GetEventsContent()
    end
    
    Panel.Text:SetText(text)
    
    local height = Panel.Text:GetStringHeight() + 20
    Panel.ScrollChild:SetHeight(math.max(height, 300))
end

-- ============================================================================
-- КОНТЕНТ ВКЛАДОК
-- ============================================================================

function addon.StatsPanel:GetGeneralContent()
    if not addon.Metrics then
        return "Metrics module not available"
    end
    
    local success, summary = SafeCall(addon.Metrics.GetSessionSummary, addon.Metrics)
    if not success or not summary then
        return "No session data available"
    end
    
    local success2, charSummary = SafeCall(addon.Metrics.GetCharacterSummary, addon.Metrics)
    local success3, stageInfo = SafeCall(addon.StageManager.GetStageInfo, addon.StageManager)
    
    local success4, stageStats = SafeCall(addon.Metrics.GetStageSummary, addon.Metrics, summary.stage)
    
    -- Список убитых мобов
    local killedMobsText = ""
    local session = addon.Database:GetCurrentSession()
    if session and session.killedMobs and next(session.killedMobs) then
        killedMobsText = "\n" .. COLOR_GREEN .. "=== Killed Mobs ===" .. COLOR_RESET .. "\n"
        for mobName, count in pairs(session.killedMobs) do
            killedMobsText = killedMobsText .. string.format("  %s: %d\n", mobName, count)
        end
    end
    
    -- Информация о профессиях
    local profsText = ""
    if addon.StageManager and addon.StageManager.GetProfessionsInfo then
        local success, profs = SafeCall(addon.StageManager.GetProfessionsInfo, addon.StageManager)
        if success and profs and #profs > 0 then
            profsText = "\n" .. COLOR_GREEN .. "=== Professions ===" .. COLOR_RESET .. "\n"
            for _, prof in ipairs(profs) do
                profsText = profsText .. string.format("  %s: %d/%d%s\n",
                    prof.name, prof.rank, prof.maxRank, prof.isMaxed and " (MAX)" or "")
            end
        end
    end
    
    return string.format(
        COLOR_GREEN .. "=== Current Session ===" .. COLOR_RESET .. "\n" ..
        "Stage: %s\n" ..
        "Duration: %s\n" ..
        "\n" ..
        COLOR_GREEN .. "=== Progress ===" .. COLOR_RESET .. "\n" ..
        "XP: %s (%s/h)\n" ..
        "Gold: %s (%s/h)\n" ..
        "  - Cash: %s\n" ..
        "  - Loot: %s\n" ..
        "Mobs: %s (%s/h)\n" ..
        "Quests: %s\n" ..
        "\n" ..
        COLOR_GREEN .. "=== Stats ===" .. COLOR_RESET .. "\n" ..
        "Deaths: %s\n" ..
        "Stuck: %s\n" ..
        "\n" ..
        COLOR_GREEN .. "=== Character ===" .. COLOR_RESET .. "\n" ..
        "Total Play Time: %s\n" ..
        "/played: %s\n" ..
        "First Seen: %s" ..
        "%s" .. -- killed mobs
        "%s",   -- professions
        summary.stage,
        summary.durationFormatted,
        addon.Metrics:FormatNumber(summary.xp), addon.Metrics:FormatNumber(summary.xph),
        addon.Metrics:FormatGold(summary.gold), addon.Metrics:FormatNumber(summary.gph),
        addon.Metrics:FormatGold(summary.gainedGold),
        addon.Metrics:FormatGold(summary.lootedValue),
        addon.Metrics:FormatNumber(summary.mobs), addon.Metrics:FormatNumber(summary.mph),
        summary.quests,
        summary.deaths,
        summary.stuck,
        (charSummary and charSummary.totalPlayTimeFormatted) or "0h",
        (charSummary and addon.Metrics:FormatDuration(charSummary.playedTotal)) or "0h",
        (charSummary and date("%Y-%m-%d", charSummary.firstSeen)) or "Unknown",
        killedMobsText,
        profsText
    )
end

function addon.StatsPanel:GetLevelsContent()
    local charData = addon.Database:GetCharData()
    if not charData then
        return "No data available"
    end
    
    local text = COLOR_GREEN .. "=== Level Progress ===" .. COLOR_RESET .. "\n\n"
    
    -- Сортировка уровней
    local levels = {}
    for level, data in pairs(charData.character.levelProgress or {}) do
        table.insert(levels, { level = level, data = data })
    end
    table.sort(levels, function(a, b) return a.level < b.level end)
    
    for _, entry in ipairs(levels) do
        local level = entry.level
        local data = entry.data
        local xph = addon.Metrics:CalculateXPH(data.xpGained or 0, data.duration or 0)
        text = text .. string.format(
            "Level %d: %s, %s XP (%s/h), %d mobs, %d deaths, %d stuck\n",
            level,
            addon.Metrics:FormatDuration(data.duration),
            addon.Metrics:FormatNumber(data.xpGained),
            addon.Metrics:FormatNumber(xph),
            data.mobsKilled or 0,
            data.deaths or 0,
            data.stuckCount or 0
        )
    end
    
    -- Статистика текущего уровня
    local currentLevel = UnitLevel("player")
    local levelStats = charData.character.levelStats
    text = text .. "\n" .. COLOR_GREEN .. "=== Current Level Stats ===" .. COLOR_RESET .. "\n"
    text = text .. string.format("Deaths at %d: %d\n", currentLevel, (levelStats.deaths and levelStats.deaths[currentLevel]) or 0)
    text = text .. string.format("Stuck at %d: %d\n", currentLevel, (levelStats.stuck and levelStats.stuck[currentLevel]) or 0)
    text = text .. string.format("Mobs at %d: %d\n", currentLevel, (levelStats.mobs and levelStats.mobs[currentLevel]) or 0)
    text = text .. string.format("Quests at %d: %d\n", currentLevel, (levelStats.quests and levelStats.quests[currentLevel]) or 0)
    
    -- Сводка по стадии LEVELING
    local stageStats = charData.statsByStage.LEVELING
    if stageStats and stageStats.totalTime > 0 then
        text = text .. "\n" .. COLOR_GREEN .. "=== Leveling Summary ===" .. COLOR_RESET .. "\n"
        text = text .. string.format("Total Time: %s\n", addon.Metrics:FormatDuration(stageStats.totalTime))
        text = text .. string.format("Total XP: %s\n", addon.Metrics:FormatNumber(stageStats.totalXP or 0))
        text = text .. string.format("Avg XP/h: %s\n", addon.Metrics:FormatNumber(stageStats.avgXpPerHour or 0))
        text = text .. string.format("Total Deaths: %d\n", stageStats.totalDeaths)
        text = text .. string.format("Total Stuck: %d\n", stageStats.totalStuck)
        text = text .. string.format("Total Mobs: %d\n", stageStats.totalMobs)
        text = text .. string.format("Total Quests: %d\n", stageStats.totalQuests)
        
        -- Среднее время на уровень
        local levelCount = 0
        local totalLevelTime = 0
        for level, levelTime in pairs(stageStats.levelTime or {}) do
            levelCount = levelCount + 1
            totalLevelTime = totalLevelTime + levelTime
        end
        if levelCount > 0 then
            local avgTimePerLevel = totalLevelTime / levelCount
            text = text .. string.format("Avg Time per Level: %s\n", addon.Metrics:FormatDuration(avgTimePerLevel))
        end
    end
    
    return text
end

function addon.StatsPanel:GetZoneName(mapID, zoneData)
    if not mapID or mapID == 0 then
        return "Unknown"
    end
    
    -- Проверка сохраненного имени
    if zoneData and zoneData.name and zoneData.name ~= "" then
        return zoneData.name
    end
    
    -- Попытка получить из C_Map API
    if C_Map and C_Map.GetMapInfo then
        local success, mapInfo = SafeCall(C_Map.GetMapInfo, mapID)
        if success and mapInfo and mapInfo.name and mapInfo.name ~= "" then
            return mapInfo.name
        end
    end
    
    -- Fallback на GetZoneText
    if GetZoneText then
        local success, zoneText = SafeCall(GetZoneText)
        if success and zoneText and zoneText ~= "" then
            return zoneText
        end
    end
    
    return "Zone " .. tostring(mapID)
end

function addon.StatsPanel:GetZonesContent()
    local charData = addon.Database:GetCharData()
    if not charData then
        return "No data available"
    end
    
    local text = COLOR_GREEN .. "=== Zone Statistics ===" .. COLOR_RESET .. "\n\n"
    
    -- Сортировка зон по времени
    local zones = {}
    for zoneID, data in pairs(charData.character.zoneStats or {}) do
        table.insert(zones, { id = zoneID, data = data })
    end
    table.sort(zones, function(a, b) return (a.data.time or 0) > (b.data.time or 0) end)
    
    for _, entry in ipairs(zones) do
        local zoneID = entry.id
        local data = entry.data
        local zoneName = self:GetZoneName(zoneID, data)
        text = text .. string.format(
            "%s: %s, %d deaths, %d stuck, %d mobs, %s\n",
            zoneName,
            addon.Metrics:FormatDuration(data.time),
            data.deaths or 0,
            data.stuck or 0,
            data.mobsKilled or 0,
            addon.Metrics:FormatGold(data.goldGained or 0)
        )
        
        -- Подзоны если есть
        if data.subZones and next(data.subZones) then
            text = text .. "  " .. COLOR_GRAY .. "Sub-zones:" .. COLOR_RESET .. "\n"
            for subZoneName, subData in pairs(data.subZones) do
                text = text .. string.format("    - %s: %s, %d deaths, %d mobs\n",
                    subZoneName,
                    addon.Metrics:FormatDuration(subData.time or 0),
                    subData.deaths or 0,
                    subData.mobsKilled or 0
                )
            end
        end
    end
    
    -- Топ зон по времени
    text = text .. "\n" .. COLOR_GREEN .. "=== Top 5 Zones by Time ===" .. COLOR_RESET .. "\n"
    local topZones = addon.Metrics:GetTopZones("time", 5)
    for i, zone in ipairs(topZones) do
        local zoneName = self:GetZoneName(zone.id, zone.stats)
        text = text .. string.format("%d. %s: %s\n", i, zoneName, addon.Metrics:FormatDuration(zone.value))
    end
    
    -- Топ опасных зон
    text = text .. "\n" .. COLOR_GREEN .. "=== Top 5 Dangerous Zones ===" .. COLOR_RESET .. "\n"
    local dangerZones = addon.Metrics:GetTopZones("deaths", 5)
    for i, zone in ipairs(dangerZones) do
        if zone.value > 0 then
            local zoneName = self:GetZoneName(zone.id, zone.stats)
            text = text .. string.format("%d. %s: %d deaths\n", i, zoneName, zone.value)
        end
    end
    
    return text
end

function addon.StatsPanel:GetDailyContent()
    local charData = addon.Database:GetCharData()
    if not charData then
        return "No data available"
    end
    
    local text = COLOR_GREEN .. "=== Daily Statistics (Last 7 Days) ===" .. COLOR_RESET .. "\n\n"
    
    -- Получение последних 7 дней
    local stats = addon.DailyArchive:GetStatsForRange(7)
    
    -- Сортировка по дате
    local dates = {}
    for dateKey, _ in pairs(stats) do
        table.insert(dates, dateKey)
    end
    table.sort(dates)
    
    for _, dateKey in ipairs(dates) do
        local daily = stats[dateKey]
        local xph = addon.Metrics:CalculateXPH(daily.xpGained or 0, daily.totalTime or 0)
        local gph = addon.Metrics:CalculateGPH(daily.goldGained or 0, daily.totalTime or 0)
        local mph = addon.Metrics:CalculateMPH(daily.mobsKilled or 0, daily.totalTime or 0)
        text = text .. string.format(
            "%s: %s, %s XP (%s/h), %s (%s/h), %d mobs (%s/h), %d deaths, %d stuck\n",
            dateKey,
            addon.Metrics:FormatDuration(daily.totalTime),
            addon.Metrics:FormatNumber(daily.xpGained),
            addon.Metrics:FormatNumber(xph),
            addon.Metrics:FormatGold(daily.goldGained or 0),
            addon.Metrics:FormatNumber(gph),
            daily.mobsKilled,
            addon.Metrics:FormatNumber(mph),
            daily.deaths,
            daily.stuckCount or 0
        )
    end
    
    -- Итоги за период
    local totalStats = addon.DailyArchive:GetTotalForRange(7)
    if totalStats.time > 0 then
        text = text .. "\n" .. COLOR_GREEN .. "=== 7 Days Total ===" .. COLOR_RESET .. "\n"
        text = text .. string.format("Time: %s\n", addon.Metrics:FormatDuration(totalStats.time))
        text = text .. string.format("XP: %s\n", addon.Metrics:FormatNumber(totalStats.xp))
        text = text .. string.format("Gold: %s\n", addon.Metrics:FormatGold(totalStats.gold))
        text = text .. string.format("Mobs: %d\n", totalStats.mobs)
        text = text .. string.format("Quests: %d\n", totalStats.quests)
        text = text .. string.format("Deaths: %d\n", totalStats.deaths)
        text = text .. string.format("Stuck: %d\n", totalStats.stuck)
        
        local avgGPH = addon.Metrics:CalculateGPH(totalStats.gold, totalStats.time)
        text = text .. string.format("Avg GPH: %s\n", addon.Metrics:FormatNumber(avgGPH))
    end
    
    -- Статистика стадии FARMING
    local farmingStats = charData.statsByStage.FARMING
    if farmingStats and farmingStats.totalTime > 0 then
        text = text .. "\n" .. COLOR_GREEN .. "=== Farming Summary ===" .. COLOR_RESET .. "\n"
        text = text .. string.format("Total Time: %s\n", addon.Metrics:FormatDuration(farmingStats.totalTime))
        text = text .. string.format("Total Gold: %s\n", addon.Metrics:FormatGold(farmingStats.totalGold))
        text = text .. string.format("Avg GPH: %s\n", addon.Metrics:FormatNumber(farmingStats.avgGPH or 0))
        text = text .. string.format("Best GPH: %s\n", addon.Metrics:FormatNumber(farmingStats.bestGPH or 0))
        text = text .. string.format("Worst GPH: %s\n", addon.Metrics:FormatNumber(farmingStats.worstGPH or 0))
    end
    
    -- Почасовые тренды
    local today = date("%Y-%m-%d")
    local todayData = charData.daily[today]
    if todayData and todayData.hourly and next(todayData.hourly) then
        text = text .. "\n" .. COLOR_GREEN .. "=== Today's Hourly Trends ===" .. COLOR_RESET .. "\n"
        text = text .. "Hour | Time | Level | XP | XPH | Gold | Mobs | Deaths | Stuck | Stage\n"
        for hour = 0, 23 do
            local hourData = todayData.hourly[hour]
            if hourData and hourData.time > 0 then
                local xph = 0
                if hourData.time > 0 and (hourData.xp or 0) > 0 then
                    xph = math.floor((hourData.xp or 0) / (hourData.time / 3600))
                end
                
                local levelDisplay = tostring(hourData.level or "?")
                if hourData.hadLevelUp then
                    levelDisplay = levelDisplay .. COLOR_MAGENTA .. "->" .. (hourData.levelUpTo or "?") .. COLOR_RESET
                end
                
                text = text .. string.format("%02d:00 | %s | %s | %s | %s | %s | %d | %d | %d | %s\n",
                    hour,
                    addon.Metrics:FormatDuration(hourData.time),
                    levelDisplay,
                    addon.Metrics:FormatNumber(hourData.xp or 0),
                    addon.Metrics:FormatNumber(xph),
                    addon.Metrics:FormatGold(hourData.gold or 0),
                    hourData.mobs or 0,
                    hourData.deaths or 0,
                    hourData.stuck or 0,
                    hourData.stage or "?"
                )
            end
        end
    end
    
    return text
end

function addon.StatsPanel:GetEventsContent()
    if not addon.Metrics then
        return "Metrics module not available"
    end
    
    local events = addon.Metrics:GetRecentEvents(20)
    if #events == 0 then
        return "No events recorded"
    end
    
    local text = COLOR_GREEN .. "=== Recent Events ===" .. COLOR_RESET .. "\n\n"
    
    local eventIcons = {
        death = COLOR_RED .. "[DEATH]" .. COLOR_RESET,
        levelup = COLOR_GREEN .. "[LEVEL UP]" .. COLOR_RESET,
        prof = "|cff00ffff[PROF]" .. COLOR_RESET,
        stuck = "|cffffaa00[STUCK]" .. COLOR_RESET,
        quest = "|cffaa00ff[QUEST]" .. COLOR_RESET,
    }
    
    -- Группировка по датам
    local currentDate = ""
    for _, event in ipairs(events) do
        local eventDate = date("%Y-%m-%d", event.ts)
        if eventDate ~= currentDate then
            currentDate = eventDate
            text = text .. "\n" .. COLOR_GREEN .. "=== " .. currentDate .. " ===" .. COLOR_RESET .. "\n"
        end
        
        local icon = eventIcons[event.type] or "[EVENT]"
        local timeStr = date("%H:%M:%S", event.ts)
        
        text = text .. string.format("%s %s [%s] - L%d, %s",
            timeStr, icon, event.stage or "?", event.lvl or 0, event.zoneName or ("Zone " .. (event.zone or 0)))
        
        if event.type == "levelup" then
            text = text .. string.format(" (%d -> %d)", event.from or 0, event.to or 0)
        elseif event.type == "prof" then
            text = text .. string.format(" %s: %d", event.name or "?", event.rank or 0)
        elseif event.type == "stuck" then
            text = text .. string.format(" (%ds)", event.duration or 0)
        elseif event.type == "death" then
            if event.killerType == "player" then
                text = text .. string.format(" " .. COLOR_RED .. "[PvP]" .. COLOR_RESET .. " by %s", event.killerName or "Unknown")
            elseif event.killerType == "mob" then
                text = text .. string.format(" by %s", event.killerName or "Unknown")
            elseif event.killerType == "environment" then
                text = text .. " " .. COLOR_YELLOW .. "[Env]" .. COLOR_RESET
            end
        end
        
        text = text .. "\n"
    end
    
    return text
end

-- ============================================================================
-- УПРАВЛЕНИЕ ВИДИМОСТЬЮ
-- ============================================================================

function addon.StatsPanel:Show()
    if not Panel then
        self:Init()
    end
    
    Panel:Show()
    SafeCall(self.SwitchTab, self, CurrentTab)
    self:StartUpdateTimer()
end

function addon.StatsPanel:Hide()
    if Panel then
        Panel:Hide()
    end
    self:StopUpdateTimer()
end

function addon.StatsPanel:Toggle()
    if Panel and Panel:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

-- ============================================================================
-- ТАЙМЕРЫ
-- ============================================================================

function addon.StatsPanel:StartUpdateTimer()
    if UpdateTimer then
        UpdateTimer:Cancel()
    end
    
    UpdateTimer = C_Timer.NewTicker(UPDATE_INTERVAL, function()
        SafeCall(self.UpdateContent, self)
    end)
end

function addon.StatsPanel:StopUpdateTimer()
    if UpdateTimer then
        UpdateTimer:Cancel()
        UpdateTimer = nil
    end
end
