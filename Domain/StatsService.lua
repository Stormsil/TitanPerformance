--[[
    ============================================================================
    Domain/StatsService.lua - Сервис статистики
    ============================================================================
    
    Сервис для получения и агрегации статистики.
    ============================================================================
]]

local MetricsCalculator = _G.TitanPerformanceV7_Core_MetricsCalculator
local Formatters = _G.TitanPerformanceV7_Core_Formatters
local Constants = _G.TitanPerformanceV7_Core_Constants

local StatsService = {}
StatsService.__index = StatsService

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function StatsService.New(deps)
    local self = setmetatable({}, StatsService)
    
    self.db = deps.database
    self.time = deps.time
    self.logger = deps.logger
    
    return self
end

-- ============================================================================
-- СЕССИЯ
-- ============================================================================

--- Получает сводку текущей сессии
--- @return table|nil сводка
function StatsService:GetSessionSummary()
    local session = self.db:GetCurrentSession()
    if not session then
        return nil
    end
    
    local currentTime = self.time:GetTimestamp()
    local duration = session.totalTime + (currentTime - session.loginTime)
    
    return {
        stage = session.stage,
        status = session.status,
        duration = duration,
        durationFormatted = Formatters.FormatDuration(duration),
        
        xp = session.gainedXP,
        xph = MetricsCalculator.CalculateXPH(session.gainedXP, duration),
        
        gold = session.gainedGold,
        lootValue = session.lootedValue,
        totalGold = session.gainedGold + session.lootedValue,
        gph = MetricsCalculator.CalculateGPH(session.gainedGold + session.lootedValue, duration),
        
        mobs = session.mobsKilled,
        mph = MetricsCalculator.CalculateMPH(session.mobsKilled, duration),
        
        quests = session.questsCompleted,
        deaths = session.deaths,
        stuck = session.stuckCount,
        
        zonesVisited = self:CountZones(session.zones),
    }
end

-- ============================================================================
-- ДНЕВНАЯ СТАТИСТИКА
-- ============================================================================

--- Получает дневную статистику
--- @param dateKey string|nil дата (сегодня если не указана)
--- @return table|nil статистика
function StatsService:GetDailyStats(dateKey)
    dateKey = dateKey or self.time:GetDate()
    
    return self.db:GetOrCreateDaily(dateKey)
end

--- Получает сводку за период
--- @param days number количество дней
--- @return table сводка
function StatsService:GetDailySummary(days)
    days = days or 7
    
    local charData = self.db:GetCharData()
    if not charData or not charData.daily then
        return self:CreateEmptyDailySummary()
    end
    
    local aggregated = MetricsCalculator.AggregateDailyData(charData.daily, days)
    
    return {
        days = aggregated.days,
        totalTime = aggregated.totalTime,
        totalTimeFormatted = Formatters.FormatDuration(aggregated.totalTime),
        totalXP = aggregated.totalXP,
        totalGold = aggregated.totalGold,
        totalMobs = aggregated.totalMobs,
        totalQuests = aggregated.totalQuests,
        totalDeaths = aggregated.totalDeaths,
        avgXpPerDay = math.floor(aggregated.totalXP / math.max(1, aggregated.days)),
        avgGoldPerDay = math.floor(aggregated.totalGold / math.max(1, aggregated.days)),
    }
end

function StatsService:CreateEmptyDailySummary()
    return {
        days = 0,
        totalTime = 0,
        totalTimeFormatted = "0s",
        totalXP = 0,
        totalGold = 0,
        totalMobs = 0,
        totalQuests = 0,
        totalDeaths = 0,
        avgXpPerDay = 0,
        avgGoldPerDay = 0,
    }
end

-- ============================================================================
-- СТАДИИ
-- ============================================================================

--- Получает статистику по стадии
--- @param stage string стадия
--- @return table|nil статистика
function StatsService:GetStageStats(stage)
    return self.db:GetStageStats(stage)
end

--- Получает сводку по всем стадиям
--- @return table сводка
function StatsService:GetAllStagesSummary()
    local summary = {}
    
    for _, stage in ipairs(Constants.STAGE_LIST) do
        local stats = self.db:GetStageStats(stage)
        if stats then
            summary[stage] = {
                name = Constants.STAGES[stage].name,
                totalTime = stats.totalTime,
                totalTimeFormatted = Formatters.FormatDuration(stats.totalTime),
                totalSessions = stats.sessionCount,
                totalDeaths = stats.totalDeaths,
                totalMobs = stats.totalMobs,
                totalQuests = stats.totalQuests,
                totalXP = stats.totalXP,
                totalGold = stats.totalGold,
                avgXpPerHour = stats.avgXpPerHour,
                avgGPH = stats.avgGPH,
            }
        end
    end
    
    return summary
end

-- ============================================================================
-- ЗОНЫ
-- ============================================================================

--- Получает топ зон
--- @param metric string метрика ("time", "mobs", "gold", "xp")
--- @param limit number количество
--- @return table массив зон
function StatsService:GetTopZones(metric, limit)
    metric = metric or "time"
    limit = limit or 5
    
    local charData = self.db:GetCharData()
    if not charData or not charData.zones then
        return {}
    end
    
    return MetricsCalculator.GetTopZones(charData.zones, metric, limit)
end

--- Получает статистику по зоне
--- @param zoneId number|string ID зоны
--- @return table|nil статистика
function StatsService:GetZoneStats(zoneId)
    local charData = self.db:GetCharData()
    if not charData or not charData.zones then
        return nil
    end
    
    return charData.zones[zoneId]
end

-- ============================================================================
-- СОБЫТИЯ
-- ============================================================================

--- Получает недавние события
--- @param limit number лимит
--- @param eventType string|nil тип события
--- @return table массив событий
function StatsService:GetRecentEvents(limit, eventType)
    return self.db:GetEvents(limit or 10, eventType)
end

-- ============================================================================
-- УРОВНИ
-- ============================================================================

--- Получает прогресс по уровням
--- @return table статистика по уровням
function StatsService:GetLevelProgress()
    local charData = self.db:GetCharData()
    if not charData then
        return {}
    end
    
    local levelStats = charData.statsByStage and charData.statsByStage.LEVELING
    if not levelStats then
        return {}
    end
    
    local result = {}
    for level, time in pairs(levelStats.levelTime or {}) do
        table.insert(result, {
            level = tonumber(level),
            time = time,
            timeFormatted = Formatters.FormatDuration(time),
        })
    end
    
    -- Сортируем по уровню
    table.sort(result, function(a, b)
        return a.level < b.level
    end)
    
    return result
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

function StatsService:CountZones(zones)
    if not zones then
        return 0
    end
    
    local count = 0
    for _ in pairs(zones) do
        count = count + 1
    end
    return count
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
-- ============================================================================

--- Получает детальную статистику по конкретному уровню
--- @param level number уровень
--- @return table|nil статистика уровня
function StatsService:GetDetailedLevelStats(level)
    if not self.db then
        return nil
    end
    
    local charData = self.db:GetCharData()
    if not charData or not charData.character then
        return nil
    end
    
    local levelStats = self.db:GetLevelStats(level)
    if not levelStats then
        return nil
    end
    
    -- Используем LevelLogic для расчетов
    local LevelLogic = require("Core.LevelLogic")
    
    return {
        level = level,
        duration = levelStats.duration,
        durationFormatted = Formatters.FormatDuration(levelStats.duration),
        xpGained = levelStats.xpGained,
        xph = LevelLogic.CalculateLevelXPH(levelStats),
        mobsKilled = levelStats.mobsKilled,
        kpm = LevelLogic.CalculateLevelKPM(levelStats),
        questsCompleted = levelStats.questsCompleted,
        deaths = levelStats.deaths,
        stuckCount = levelStats.stuckCount,
        zones = levelStats.zones,
        topZones = LevelLogic.GetTopZonesByTime(levelStats, 5),
    }
end

--- Получает статистику по всем уровням
--- @return table массив статистики по уровням
function StatsService:GetAllLevelsStats()
    if not self.db then
        return {}
    end
    
    local allStats = self.db:GetAllLevelStats()
    
    local result = {}
    for level, stats in pairs(allStats) do
        table.insert(result, self:GetDetailedLevelStats(tonumber(level)))
    end
    
    -- Сортируем по уровню
    table.sort(result, function(a, b) return a.level < b.level end)
    
    return result
end

--- Получает общую статистику по всем уровням
--- @return table общая статистика
function StatsService:GetLevelsSummary()
    if not self.db then
        return {}
    end
    
    local LevelLogic = require("Core.LevelLogic")
    local allStats = self.db:GetAllLevelStats()
    return LevelLogic.GetTotalStats(allStats)
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО ЗОНАМ
-- ============================================================================

--- Получает детальную статистику по зоне
--- @param zoneId number|string ID зоны
--- @return table|nil статистика зоны
function StatsService:GetDetailedZoneStats(zoneId)
    if not self.db then
        return nil
    end
    
    local zoneStats = self.db:GetDetailedZoneStats(zoneId)
    if not zoneStats then
        return nil
    end
    
    local ZoneLogic = require("Core.ZoneLogic")
    
    return {
        zoneId = zoneId,
        name = zoneStats.name,
        time = zoneStats.time,
        timeFormatted = Formatters.FormatDuration(zoneStats.time),
        deaths = zoneStats.deaths,
        stuck = zoneStats.stuck,
        mobsKilled = zoneStats.mobsKilled,
        quests = zoneStats.quests,
        goldGained = zoneStats.goldGained,
        goldFormatted = Formatters.FormatGold(zoneStats.goldGained),
        xpGained = zoneStats.xpGained,
        xph = ZoneLogic.CalculateZoneXPH(zoneStats),
        gph = ZoneLogic.CalculateZoneGPH(zoneStats),
        kpm = ZoneLogic.CalculateZoneKPM(zoneStats),
        subZones = zoneStats.subZones,
    }
end

--- Получает топ зон по метрике
--- @param metric string метрика ("time", "deaths", "mobs", "gold", "xp")
--- @param limit number количество
--- @return table массив топ зон
function StatsService:GetTopZonesByMetric(metric, limit)
    if not self.db then
        return {}
    end
    
    local ZoneLogic = require("Core.ZoneLogic")
    local charData = self.db:GetCharData()
    
    if not charData or not charData.character or not charData.character.zoneStats then
        return {}
    end
    
    return ZoneLogic.GetTopZones(charData.character.zoneStats, metric, limit)
end

--- Получает самую опасную зону
--- @return table|nil зона с наибольшим количеством смертей
function StatsService:GetMostDangerousZone()
    if not self.db then
        return nil
    end
    
    local ZoneLogic = require("Core.ZoneLogic")
    local charData = self.db:GetCharData()
    
    if not charData or not charData.character or not charData.character.zoneStats then
        return nil
    end
    
    return ZoneLogic.GetMostDangerousZone(charData.character.zoneStats)
end

--- Получает самую прибыльную зону
--- @return table|nil зона с наибольшим золотом
function StatsService:GetMostProfitableZone()
    if not self.db then
        return nil
    end
    
    local ZoneLogic = require("Core.ZoneLogic")
    local charData = self.db:GetCharData()
    
    if not charData or not charData.character or not charData.character.zoneStats then
        return nil
    end
    
    return ZoneLogic.GetMostProfitableZone(charData.character.zoneStats)
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

--- Получает почасовую статистику за день
--- @param dateKey string|nil дата (сегодня если не указана)
--- @return table массив почасовой статистики
function StatsService:GetHourlyStats(dateKey)
    if not self.db or not self.time then
        return {}
    end
    
    dateKey = dateKey or self.time:GetDate()
    
    local HourlyLogic = require("Core.HourlyLogic")
    local hourlyData = self.db:GetHourlyStatsForDay(dateKey)
    
    local result = {}
    for hour = 0, 23 do
        if hourlyData[hour] and hourlyData[hour].time > 0 then
            local stats = hourlyData[hour]
            table.insert(result, {
                hour = hour,
                time = stats.time,
                timeFormatted = Formatters.FormatDuration(stats.time),
                level = stats.level,
                xp = stats.xp,
                xph = HourlyLogic.CalculateHourlyXPH(stats),
                gold = stats.gold,
                gph = HourlyLogic.CalculateHourlyGPH(stats),
                mobs = stats.mobs,
                kpm = HourlyLogic.CalculateHourlyKPM(stats),
                deaths = stats.deaths,
                stuck = stats.stuck,
                stage = stats.stage,
                hadLevelUp = stats.hadLevelUp,
                levelUpTo = stats.levelUpTo,
                efficiency = HourlyLogic.CalculateHourlyEfficiency(stats),
            })
        end
    end
    
    return result
end

--- Получает топ часов по метрике
--- @param metric string метрика ("xp", "gold", "mobs")
--- @param limit number количество
--- @return table массив топ часов
function StatsService:GetTopHours(metric, limit)
    if not self.db or not self.time then
        return {}
    end
    
    local HourlyLogic = require("Core.HourlyLogic")
    local dateKey = self.time:GetDate()
    local hourlyData = self.db:GetHourlyStatsForDay(dateKey)
    
    return HourlyLogic.GetTopHours(hourlyData, metric, limit)
end

--- Получает самый продуктивный час
--- @param metric string метрика ("xp", "gold", "mobs")
--- @return table|nil самый продуктивный час
function StatsService:GetMostProductiveHour(metric)
    if not self.db or not self.time then
        return nil
    end
    
    local HourlyLogic = require("Core.HourlyLogic")
    local dateKey = self.time:GetDate()
    local hourlyData = self.db:GetHourlyStatsForDay(dateKey)
    
    return HourlyLogic.GetMostProductiveHour(hourlyData, metric)
end

-- ============================================================================
-- ПРОГРЕСС ПРОФЕССИЙ
-- ============================================================================

--- Получает прогресс профессии
--- @param professionName string название профессии
--- @return table|nil прогресс профессии
function StatsService:GetProfessionProgress(professionName)
    if not self.db then
        return nil
    end
    
    local progress = self.db:GetProfessionProgress(professionName)
    if not progress then
        return nil
    end
    
    local ProfessionLogic = require("Core.ProfessionLogic")
    local milestones = ProfessionLogic.GetSortedMilestones(progress)
    
    return {
        name = professionName,
        currentSkill = progress.currentSkill,
        maxSkill = progress.maxSkill,
        progressPercent = ProfessionLogic.CalculateProgressPercent(progress),
        milestones = milestones,
        firstMilestone = milestones[1],
        lastMilestone = milestones[#milestones],
        isMaxed = ProfessionLogic.IsMaxSkill(progress),
    }
end

--- Получает все профессии
--- @return table массив профессий
function StatsService:GetAllProfessions()
    if not self.db then
        return {}
    end
    
    local ProfessionLogic = require("Core.ProfessionLogic")
    local allProfs = self.db:GetAllProfessions()
    
    local result = {}
    for name, progress in pairs(allProfs) do
        table.insert(result, self:GetProfessionProgress(name))
    end
    
    -- Сортируем по прогрессу
    return ProfessionLogic.GetSortedByProgress(allProfs)
end

--- Получает профессии близкие к повышению
--- @param threshold number порог в процентах (по умолчанию 90)
--- @return table массив профессий
function StatsService:GetProfessionsNearLevelUp(threshold)
    if not self.db then
        return {}
    end
    
    local ProfessionLogic = require("Core.ProfessionLogic")
    local allProfs = self.db:GetAllProfessions()
    
    return ProfessionLogic.GetNearLevelUp(allProfs, threshold)
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Получает детальную статистику по стадии
--- @param stage string стадия
--- @return table|nil детальная статистика
function StatsService:GetDetailedStageStats(stage)
    if not self.db then
        return nil
    end
    
    local detailed = self.db:GetDetailedStageStats(stage)
    if not detailed then
        return nil
    end
    
    return {
        stage = stage,
        deathsByLevel = detailed.deathsByLevel or {},
        stuckByLevel = detailed.stuckByLevel or {},
        deathsByZone = detailed.deathsByZone or {},
        stuckByZone = detailed.stuckByZone or {},
        mobsByZone = detailed.mobsByZone or {},
        questsByZone = detailed.questsByZone or {},
        xpByZone = detailed.xpByZone or {},
        goldByZone = detailed.goldByZone or {},
    }
end

--- Получает статистику по уровням для стадии
--- @param stage string стадия
--- @return table статистика по уровням
function StatsService:GetStageLevelStats(stage)
    local detailed = self:GetDetailedStageStats(stage)
    if not detailed then
        return {}
    end
    
    local result = {}
    for level, deaths in pairs(detailed.deathsByLevel or {}) do
        result[level] = {
            level = tonumber(level),
            deaths = deaths,
            stuck = detailed.stuckByLevel[level] or 0,
        }
    end
    
    return result
end

--- Получает статистику по зонам для стадии
--- @param stage string стадия
--- @return table статистика по зонам
function StatsService:GetStageZoneStats(stage)
    local detailed = self:GetDetailedStageStats(stage)
    if not detailed then
        return {}
    end
    
    local result = {}
    for zoneId, mobs in pairs(detailed.mobsByZone or {}) do
        result[zoneId] = {
            zoneId = zoneId,
            mobs = mobs,
            deaths = detailed.deathsByZone[zoneId] or 0,
            stuck = detailed.stuckByZone[zoneId] or 0,
            quests = detailed.questsByZone[zoneId] or 0,
            xp = detailed.xpByZone[zoneId] or 0,
            gold = detailed.goldByZone[zoneId] or 0,
        }
    end
    
    return result
end

-- ============================================================================
-- /PLAYED ВРЕМЯ
-- ============================================================================

--- Получает /played время
--- @return table|nil played время
function StatsService:GetPlayedTime()
    if not self.db then
        return nil
    end
    
    local played = self.db:GetPlayedTime()
    if not played then
        return nil
    end
    
    return {
        total = played.total,
        totalFormatted = Formatters.FormatDuration(played.total),
        level = played.level,
        levelFormatted = Formatters.FormatDuration(played.level),
        lastChecked = played.lastChecked,
    }
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Domain_StatsService = StatsService

return StatsService
