--[[
    ============================================================================
    UI/SlashCommandsUI.lua - Обработка slash-команд
    ============================================================================
    
    Регистрация и обработка команд чата.
    ============================================================================
]]

local Formatters = _G.TitanPerformanceV7_Core_Formatters

local SlashCommandsUI = {}
SlashCommandsUI.__index = SlashCommandsUI

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function SlashCommandsUI.New(deps)
    local self = setmetatable({}, SlashCommandsUI)
    
    self.stageService = deps.stageService
    self.sessionService = deps.sessionService
    self.statsService = deps.statsService
    self.statsPanelUI = deps.statsPanelUI
    self.statusIndicatorUI = deps.statusIndicatorUI
    self.logger = deps.logger
    
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function SlashCommandsUI:Init()
    if self.logger then
        self.logger:Info("SlashCommandsUI initializing")
    end
    
    self:RegisterCommands()
    
    return true
end

-- ============================================================================
-- РЕГИСТРАЦИЯ КОМАНД
-- ============================================================================

function SlashCommandsUI:RegisterCommands()
    SLASH_TITANPERF1 = "/tp"
    SLASH_TITANPERF2 = "/titanperf"
    
    local selfRef = self
    SlashCmdList["TITANPERF"] = function(msg)
        selfRef:HandleCommand(msg)
    end
end

-- ============================================================================
-- ОБРАБОТКА КОМАНД
-- ============================================================================

function SlashCommandsUI:HandleCommand(msg)
    local args = self:ParseArgs(msg)
    local cmd = args[1] or "status"
    
    local handlers = {
        ["stage"] = function() self:HandleStageCommand(args[2]) end,
        ["status"] = function() self:HandleStatusCommand() end,
        ["stats"] = function() self:HandleStatsCommand() end,
        ["daily"] = function() self:HandleDailyCommand() end,
        ["events"] = function() self:HandleEventsCommand(args[2]) end,
        ["levels"] = function() self:HandleLevelsCommand() end,
        ["zones"] = function() self:HandleZonesCommand() end,
        ["stuck"] = function() self:HandleStuckCommand() end,
        ["indicator"] = function() self:HandleIndicatorCommand() end,
        ["hourly"] = function() self:HandleHourlyCommand() end,
        ["professions"] = function() self:HandleProfessionsCommand() end,
        ["mobs"] = function() self:HandleMobsCommand() end,
        ["played"] = function() self:HandlePlayedCommand() end,
        ["reset"] = function() self:HandleResetCommand(args[2]) end,
        ["help"] = function() self:PrintHelp() end,
        ["?"] = function() self:PrintHelp() end,
    }
    
    local handler = handlers[cmd]
    if handler then
        local success, err = pcall(handler)
        if not success and self.logger then
            self.logger:Error("Command handler error", { cmd = cmd, error = err })
        end
    else
        print("TitanPerf: Unknown command. Type /tp help for available commands.")
    end
end

function SlashCommandsUI:ParseArgs(msg)
    local args = {}
    if msg then
        for arg in msg:gmatch("%S+") do
            table.insert(args, arg:lower())
        end
    end
    return args
end

-- ============================================================================
-- КОНКРЕТНЫЕ КОМАНДЫ
-- ============================================================================

function SlashCommandsUI:HandleStageCommand(arg)
    if not arg then
        -- Показать текущий статус
        if self.stageService then
            self.stageService:PrintStatus()
        end
        return
    end
    
    local validStages = {
        ["leveling"] = "LEVELING",
        ["professions"] = "PROFESSIONS",
        ["farming"] = "FARMING",
        ["idle"] = "IDLE",
    }
    
    if arg == "auto" then
        if self.stageService then
            self.stageService:SetAutoStage(true)
            print("TitanPerf: Auto-stage enabled")
        end
    elseif arg == "manual" then
        if self.stageService then
            self.stageService:SetAutoStage(false)
            print("TitanPerf: Auto-stage disabled")
        end
    elseif validStages[arg] then
        if self.stageService then
            local success = self.stageService:SetStage(validStages[arg])
            if success then
                print("TitanPerf: Stage changed to " .. validStages[arg])
            end
        end
    else
        print("TitanPerf: Invalid stage. Use: leveling, professions, farming, idle, auto, manual")
    end
end

function SlashCommandsUI:HandleStatusCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local summary = self.statsService:GetSessionSummary()
    if not summary then
        print("TitanPerf: No session data available")
        return
    end
    
    print("=== TitanPerformance V7 Status ===")
    print(string.format("Stage: %s (%s)", summary.stage, summary.durationFormatted))
    print(string.format("XP: %s (%s/h)", Formatters.FormatNumber(summary.xp), Formatters.FormatNumber(summary.xph)))
    print(string.format("Gold: %sg (%s/h)", Formatters.FormatNumber(summary.totalGold), Formatters.FormatNumber(summary.gph)))
    print(string.format("Mobs: %s (%s/h)", Formatters.FormatNumber(summary.mobs), Formatters.FormatNumber(summary.mph)))
    print(string.format("Quests: %s | Deaths: %s | Stuck: %s", summary.quests, summary.deaths, summary.stuck))
    print("===================================")
end

function SlashCommandsUI:HandleStatsCommand()
    if self.statsPanelUI then
        self.statsPanelUI:Toggle()
    else
        print("TitanPerf: Stats panel not available")
    end
end

function SlashCommandsUI:HandleDailyCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local summary = self.statsService:GetDailySummary(7)
    
    print("=== Daily Summary (Last 7 Days) ===")
    print(string.format("Days: %d", summary.days))
    print(string.format("Total Time: %s", summary.totalTimeFormatted))
    print(string.format("XP: %s", Formatters.FormatNumber(summary.totalXP)))
    print(string.format("Gold: %sg", Formatters.FormatNumber(summary.totalGold)))
    print(string.format("Mobs: %s", Formatters.FormatNumber(summary.totalMobs)))
    print(string.format("Deaths: %s", summary.totalDeaths))
    print("===================================")
end

function SlashCommandsUI:HandleEventsCommand(limit)
    limit = tonumber(limit) or 10
    
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local events = self.statsService:GetRecentEvents(limit)
    
    print("=== Recent Events ===")
    for _, event in ipairs(events) do
        local timeStr = Formatters.FormatTime(event.timestamp, "%H:%M:%S")
        print(timeStr .. " - " .. (event.type or "unknown"))
    end
    print("=====================")
end

function SlashCommandsUI:HandleLevelsCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local levels = self.statsService:GetLevelProgress()
    
    if #levels == 0 then
        print("TitanPerf: No level data available")
        return
    end
    
    print("=== Level Progress ===")
    for _, levelData in ipairs(levels) do
        print(string.format("Level %d: %s", levelData.level, levelData.timeFormatted))
    end
    print("======================")
end

function SlashCommandsUI:HandleZonesCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local zones = self.statsService:GetTopZones("time", 10)
    
    if #zones == 0 then
        print("TitanPerf: No zone data available")
        return
    end
    
    print("=== Top Zones ===")
    for i, zone in ipairs(zones) do
        local name = zone.data and zone.data.name or ("Zone " .. zone.zoneId)
        print(string.format("%d. %s - %s", i, name, Formatters.FormatDuration(zone.data.time or 0)))
    end
    print("=================")
end

function SlashCommandsUI:HandleStuckCommand()
    print("TitanPerf: Stuck detection is running automatically")
    print("Use /tp status to check current status")
end

function SlashCommandsUI:HandleIndicatorCommand()
    if self.statusIndicatorUI then
        self.statusIndicatorUI:ToggleVisibility()
    else
        print("TitanPerf: Status indicator not available")
    end
end

function SlashCommandsUI:HandleHourlyCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local hourlyStats = self.statsService:GetHourlyStats()
    
    if #hourlyStats == 0 then
        print("TitanPerf: No hourly data available")
        return
    end
    
    print("=== Hourly Statistics ===")
    print(string.format("%-6s %-10s %-8s %-10s %-10s %-10s %-8s",
        "Hour", "Time", "Level", "XP", "XPH", "Gold", "Mobs"))
    print(string.rep("-", 70))
    
    for _, hourData in ipairs(hourlyStats) do
        print(string.format("%-6d %-10s %-8s %-10s %-10s %-10s %-8s",
            hourData.hour,
            hourData.timeFormatted or "0s",
            tostring(hourData.level or "-"),
            Formatters.FormatNumber(hourData.xp or 0),
            Formatters.FormatNumber(hourData.xph or 0),
            Formatters.FormatNumber(hourData.gold or 0),
            Formatters.FormatNumber(hourData.mobs or 0)
        ))
    end
    
    -- Показываем топ часы
    print("")
    print("=== Top Hours ===")
    
    local topXPHours = self.statsService:GetTopHours("xp", 3)
    if #topXPHours > 0 then
        print("Top XP hours:")
        for i, hourData in ipairs(topXPHours) do
            print(string.format("  %d. Hour %02d:00 - %s XP/h",
                i, hourData.hour, Formatters.FormatNumber(hourData.xph or 0)))
        end
    end
    
    local topGoldHours = self.statsService:GetTopHours("gold", 3)
    if #topGoldHours > 0 then
        print("Top Gold hours:")
        for i, hourData in ipairs(topGoldHours) do
            print(string.format("  %d. Hour %02d:00 - %s g/h",
                i, hourData.hour, Formatters.FormatNumber(hourData.gph or 0)))
        end
    end
    
    print("=======================")
end

function SlashCommandsUI:HandleProfessionsCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local professions = self.statsService:GetAllProfessions()
    
    if #professions == 0 then
        print("TitanPerf: No profession data available")
        return
    end
    
    print("=== Profession Progress ===")
    
    for _, prof in ipairs(professions) do
        if prof then
            local percent = prof.progressPercent or 0
            local bar = self:CreateProgressBar(percent, 20)
            print(string.format("%-20s [%s] %s (%d/%d)",
                prof.name or "Unknown",
                bar,
                Formatters.FormatPercent(percent),
                prof.currentSkill or 0,
                prof.maxSkill or 0
            ))
        end
    end
    
    -- Показываем профессии близкие к повышению
    local nearLevelUp = self.statsService:GetProfessionsNearLevelUp(90)
    if #nearLevelUp > 0 then
        print("")
        print("=== Near Level Up (90%+) ===")
        for _, prof in ipairs(nearLevelUp) do
            if prof then
                print(string.format("  %s: %s (%d/%d)",
                    prof.name or "Unknown",
                    Formatters.FormatPercent(prof.progressPercent or 0),
                    prof.currentSkill or 0,
                    prof.maxSkill or 0
                ))
            end
        end
    end
    
    print("===========================")
end

function SlashCommandsUI:CreateProgressBar(percent, width)
    width = width or 20
    local filled = math.floor((percent / 100) * width)
    local empty = width - filled
    return string.rep("=", filled) .. string.rep("-", empty)
end

function SlashCommandsUI:HandleMobsCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    if not self.statsService.db then
        print("TitanPerf: Database not available")
        return
    end
    
    local session = self.statsService.db:GetCurrentSession()
    if not session or not session.killedMobs or not next(session.killedMobs) then
        print("TitanPerf: No mob data available for current session")
        return
    end
    
    print("=== Killed Mobs (Current Session) ===")
    
    -- Сортируем мобов по количеству убийств
    local mobs = {}
    for name, count in pairs(session.killedMobs) do
        table.insert(mobs, { name = name, count = count })
    end
    table.sort(mobs, function(a, b) return (a.count or 0) > (b.count or 0) end)
    
    local totalKills = 0
    for i, mob in ipairs(mobs) do
        print(string.format("  %-30s %s",
            mob.name or "Unknown",
            Formatters.FormatNumber(mob.count or 0)))
        totalKills = totalKills + (mob.count or 0)
    end
    
    print("")
    print(string.format("Total: %s mobs killed", Formatters.FormatNumber(totalKills)))
    print("=====================================")
end

function SlashCommandsUI:HandlePlayedCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local playedTime = self.statsService:GetPlayedTime()
    
    if not playedTime then
        print("TitanPerf: No played time data available")
        return
    end
    
    print("=== Played Time ===")
    print(string.format("Total:     %s", playedTime.totalFormatted or "Unknown"))
    print(string.format("This Level: %s", playedTime.levelFormatted or "Unknown"))
    print("===================")
end

function SlashCommandsUI:HandleResetCommand(confirm)
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    if not self.statsService.db then
        print("TitanPerf: Database not available")
        return
    end
    
    if confirm ~= "confirm" then
        print("TitanPerf: WARNING: This will reset ALL data!")
        print("Type '/tp reset confirm' to proceed with the reset.")
        return
    end
    
    local success = self.statsService.db:ResetAllData()
    if success then
        print("TitanPerf: All data has been reset successfully.")
    else
        print("TitanPerf: Failed to reset data.")
    end
end

function SlashCommandsUI:PrintHelp()
    print("=== TitanPerformance V7 Commands ===")
    print("/tp status        - Show current status")
    print("/tp stats         - Toggle statistics panel")
    print("/tp stage         - Show stage status")
    print("/tp stage [name]  - Change stage (leveling/professions/farming/idle)")
    print("/tp stage auto    - Enable auto-stage switching")
    print("/tp stage manual  - Disable auto-stage switching")
    print("/tp daily         - Show daily summary")
    print("/tp events [n]    - Show recent events (default 10)")
    print("/tp levels        - Show level progress")
    print("/tp zones         - Show top zones")
    print("/tp indicator     - Toggle status indicator")
    print("/tp hourly        - Show hourly statistics")
    print("/tp professions   - Show profession progress")
    print("/tp mobs          - Show killed mobs")
    print("/tp played        - Show /played time")
    print("/tp reset confirm - Reset all data")
    print("/tp help          - Show this help")
    print("====================================")
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_UI_SlashCommandsUI = SlashCommandsUI

return SlashCommandsUI
