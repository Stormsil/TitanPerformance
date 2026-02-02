--[[
    Название модуля: SlashCommands
    Назначение: Обработка слэш-команд аддона
    Зависимости: StageManager, Metrics, StatsPanel, StatusIndicator, DailyArchive, Database
    
    Основные функции:
    - Init: Инициализация команд
    - HandleCommand: Главный обработчик команд
    - HandleStageCommand: Обработка команды stage
    - HandleStatusCommand: Обработка команды status
    - HandleDailyCommand: Обработка команды daily
    - HandleEventsCommand: Обработка команды events
    - HandleLevelsCommand: Обработка команды levels
    - HandleZonesCommand: Обработка команды zones
    - HandleStuckCommand: Обработка команды stuck
    - HandlePlayedCommand: Обработка команды played
    - HandleResetCommand: Обработка команды reset
    - PrintHelp: Вывод справки
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Префикс команды
local SLASH_CMD = "/tp"

-- Допустимые стадии
local VALID_STAGES = {
    ["leveling"] = "LEVELING",
    ["professions"] = "PROFESSIONS",
    ["farming"] = "FARMING",
    ["idle"] = "IDLE",
}

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.SlashCommands = {}

-- Локальные ссылки на функции
local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring
local type = type
local string = string
local table = table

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

--[[
    Название: ParseArgs
    Назначение: Парсинг аргументов команды
    Параметры:
        - msg: string - строка команды
    Возвращает: table - массив аргументов
]]
local function ParseArgs(msg)
    local args = {}
    if msg then
        for arg in msg:gmatch("%S+") do
            table.insert(args, arg:lower())
        end
    end
    return args
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function addon.SlashCommands:Init()
    -- Регистрация слэш-команды
    SLASH_TITANPERF1 = SLASH_CMD
    SlashCmdList["TITANPERF"] = function(msg)
        SafeCall(self.HandleCommand, self, msg)
    end
end

-- ============================================================================
-- ОБРАБОТКА КОМАНД
-- ============================================================================

function addon.SlashCommands:HandleCommand(msg)
    local args = ParseArgs(msg)
    local cmd = args[1] or "status"
    
    -- Маршрутизация команд
    local commandHandlers = {
        ["stage"] = function() self:HandleStageCommand(args[2]) end,
        ["status"] = function() self:HandleStatusCommand() end,
        ["stats"] = function()
            if addon.StatsPanel and addon.StatsPanel.Toggle then
                addon.StatsPanel:Toggle()
            end
        end,
        ["daily"] = function() self:HandleDailyCommand() end,
        ["events"] = function() self:HandleEventsCommand(args[2]) end,
        ["levels"] = function() self:HandleLevelsCommand() end,
        ["zones"] = function() self:HandleZonesCommand() end,
        ["stuck"] = function() self:HandleStuckCommand() end,
        ["played"] = function() self:HandlePlayedCommand() end,
        ["indicator"] = function()
            if addon.StatusIndicator and addon.StatusIndicator.ToggleVisibility then
                addon.StatusIndicator:ToggleVisibility()
            end
        end,
        ["reset"] = function() self:HandleResetCommand(args[2]) end,
        ["help"] = function() self:PrintHelp() end,
        ["?"] = function() self:PrintHelp() end,
    }
    
    local handler = commandHandlers[cmd]
    if handler then
        handler()
    else
        print("TitanPerf: Unknown command. Type /tp help for available commands.")
    end
end

-- ============================================================================
-- КОНКРЕТНЫЕ КОМАНДЫ
-- ============================================================================

function addon.SlashCommands:HandleStageCommand(stage)
    if not stage then
        -- Показать текущую стадию
        if addon.StageManager and addon.StageManager.PrintStatus then
            addon.StageManager:PrintStatus()
        end
        return
    end
    
    if stage == "auto" then
        if addon.StageManager and addon.StageManager.SetAutoStage then
            addon.StageManager:SetAutoStage(true)
        end
    elseif stage == "manual" then
        if addon.StageManager and addon.StageManager.SetAutoStage then
            addon.StageManager:SetAutoStage(false)
        end
    elseif VALID_STAGES[stage] then
        if addon.StageManager and addon.StageManager.SetStage then
            addon.StageManager:SetAutoStage(false)
            addon.StageManager:SetStage(VALID_STAGES[stage])
        end
    else
        print("TitanPerf: Invalid stage. Use: leveling, professions, farming, idle, auto, manual")
    end
end

function addon.SlashCommands:HandleStatusCommand()
    if not addon.Metrics or not addon.Metrics.GetSessionSummary then
        print("TitanPerf: Metrics module not available")
        return
    end
    
    local success, summary = SafeCall(addon.Metrics.GetSessionSummary, addon.Metrics)
    if not success or not summary then
        print("TitanPerf: No session data available")
        return
    end
    
    print("=== TitanPerformance V7 Status ===")
    print(string.format("Stage: %s (%s)", summary.stage, summary.durationFormatted))
    print(string.format("XP: %s (%s/h)", addon.Metrics:FormatNumber(summary.xp), addon.Metrics:FormatNumber(summary.xph)))
    print(string.format("Gold: %sg (%s/h)", addon.Metrics:FormatNumber(summary.gold), addon.Metrics:FormatNumber(summary.gph)))
    print(string.format("Mobs: %s (%s/h)", addon.Metrics:FormatNumber(summary.mobs), addon.Metrics:FormatNumber(summary.mph)))
    print(string.format("Quests: %s | Deaths: %s | Stuck: %s", summary.quests, summary.deaths, summary.stuck))
    print("===================================")
end

function addon.SlashCommands:HandleDailyCommand()
    if addon.DailyArchive and addon.DailyArchive.PrintDailySummary then
        addon.DailyArchive:PrintDailySummary()
    end
end

function addon.SlashCommands:HandleEventsCommand(limit)
    limit = tonumber(limit) or 10
    
    if not addon.Metrics or not addon.Metrics.GetRecentEvents then
        print("TitanPerf: Metrics module not available")
        return
    end
    
    local success, events = SafeCall(addon.Metrics.GetRecentEvents, addon.Metrics, limit)
    if not success or not events or #events == 0 then
        print("TitanPerf: No events recorded")
        return
    end
    
    print("=== Recent Events ===")
    for _, event in ipairs(events) do
        local timeStr = date("%H:%M:%S", event.ts)
        local zoneDisplay = event.zoneName or ("Zone " .. (event.zone or 0))
        local stageDisplay = event.stage or "?"
        local extraInfo = ""
        
        if event.type == "death" then
            if event.killerType == "player" then
                extraInfo = " [PvP by " .. (event.killerName or "?") .. "]"
            elseif event.killerType == "mob" then
                extraInfo = " [by " .. (event.killerName or "?") .. "]"
            elseif event.killerType == "environment" then
                extraInfo = " [Environment]"
            end
        end
        
        print(string.format("%s - %s [%s] (L%d, %s)%s",
            timeStr, event.type:upper(), stageDisplay, event.lvl or 0, zoneDisplay, extraInfo))
    end
    print("=====================")
end

function addon.SlashCommands:HandleLevelsCommand()
    local charData = addon.Database:GetCharData()
    if not charData then
        print("TitanPerf: No data available")
        return
    end
    
    print("=== Level Progress ===")
    
    -- Сортировка уровней
    local levels = {}
    for level, data in pairs(charData.character.levelProgress or {}) do
        table.insert(levels, { level = level, data = data })
    end
    table.sort(levels, function(a, b) return a.level < b.level end)
    
    for _, entry in ipairs(levels) do
        print(string.format("Level %d: %s, %s XP, %d deaths, %d stuck",
            entry.level,
            addon.Metrics:FormatDuration(entry.data.duration),
            addon.Metrics:FormatNumber(entry.data.xpGained),
            entry.data.deaths or 0,
            entry.data.stuckCount or 0
        ))
    end
    
    print("=====================")
end

function addon.SlashCommands:HandleZonesCommand()
    local charData = addon.Database:GetCharData()
    if not charData then
        print("TitanPerf: No data available")
        return
    end
    
    print("=== Zone Statistics ===")
    
    -- Сортировка зон по времени
    local zones = {}
    for zoneID, data in pairs(charData.character.zoneStats or {}) do
        table.insert(zones, { id = zoneID, data = data })
    end
    table.sort(zones, function(a, b) return (a.data.time or 0) > (b.data.time or 0) end)
    
    for _, entry in ipairs(zones) do
        local zoneName = entry.data.name or ("Zone " .. entry.id)
        print(string.format("%s: %s, %d deaths, %d stuck",
            zoneName,
            addon.Metrics:FormatDuration(entry.data.time),
            entry.data.deaths or 0,
            entry.data.stuck or 0
        ))
    end
    
    print("======================")
end

function addon.SlashCommands:HandleStuckCommand()
    local charData = addon.Database:GetCharData()
    if not charData then
        print("TitanPerf: No data available")
        return
    end
    
    local stats = charData.statsByStage
    local currentStage = addon.StageManager:GetCurrentStage()
    
    print("=== Stuck Statistics ===")
    print(string.format("Current Stage (%s): %d stuck", currentStage, (stats[currentStage] and stats[currentStage].totalStuck) or 0))
    
    -- Застревания по уровням
    print("\nBy Level:")
    if stats[currentStage] and stats[currentStage].stuckByLevel then
        for level, count in pairs(stats[currentStage].stuckByLevel) do
            print(string.format("  Level %d: %d", level, count))
        end
    end
    
    -- Застревания по зонам
    print("\nBy Zone:")
    if stats[currentStage] and stats[currentStage].stuckByZone then
        for zoneID, count in pairs(stats[currentStage].stuckByZone) do
            print(string.format("  Zone %d: %d", zoneID, count))
        end
    end
    
    print("========================")
end

function addon.SlashCommands:HandlePlayedCommand()
    local charData = addon.Database:GetCharData()
    if not charData then
        print("TitanPerf: No data available")
        return
    end
    
    local played = charData.character.played
    
    print("=== Played Time ===")
    print(string.format("Total: %s", addon.Metrics:FormatDuration(played.total)))
    print(string.format("This Level: %s", addon.Metrics:FormatDuration(played.level)))
    print(string.format("Addon Tracked: %s", addon.Metrics:FormatDuration(charData.character.totalPlayTime)))
    print(string.format("Last Checked: %s", date("%Y-%m-%d %H:%M", played.lastChecked)))
    print("===================")
end

function addon.SlashCommands:HandleResetCommand(confirm)
    if confirm == "confirm" then
        -- Сброс данных
        local charData = addon.Database:GetCharData()
        if charData then
            -- Сохранение только базовой структуры
            local charKey = addon.charKey
            TitanPerfDB[charKey] = nil
            addon.Database:Init()
            print("TitanPerf: All data has been reset!")
        end
    else
        print("TitanPerf: WARNING - This will reset all data!")
        print("TitanPerf: Use '/tp reset confirm' to confirm.")
    end
end

function addon.SlashCommands:PrintHelp()
    print("=== TitanPerformance V7 Commands ===")
    print("/tp stage [leveling|professions|farming|idle|auto|manual] - Set or show stage")
    print("/tp status - Show current session status")
    print("/tp stats - Open statistics panel")
    print("/tp daily - Show today's statistics")
    print("/tp events [N] - Show last N events (default: 10)")
    print("/tp levels - Show level progress")
    print("/tp zones - Show zone statistics")
    print("/tp stuck - Show stuck statistics")
    print("/tp played - Show played time")
    print("/tp indicator - Toggle status indicator")
    print("/tp reset confirm - Reset all data")
    print("/tp help - Show this help")
    print("=====================================")
end
