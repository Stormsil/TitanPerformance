--[[
    ============================================================================
    Core/HourlyLogic.lua - Чистые функции для почасовой статистики
    ============================================================================
    
    Модуль содержит чистые функции для создания, обновления и анализа
    почасовой статистики (0-23 часа). Все функции не имеют побочных эффектов
    и возвращают новые таблицы вместо изменения существующих.
    
    Зависимости:
    - CopyTable (глобальная функция WoW API для копирования таблиц)
    ============================================================================
]]

local HourlyLogic = {}

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

--- Стадии игрового процесса
HourlyLogic.STAGES = {
    LEVELING = "LEVELING",
    DUNGEON = "DUNGEON",
    RAID = "RAID",
    PVP = "PVP",
    IDLE = "IDLE",
    TRAVEL = "TRAVEL",
}

-- ============================================================================
-- СОЗДАНИЕ ПОЧАСОВОЙ СТАТИСТИКИ
-- ============================================================================

--- Создает новую структуру почасовой статистики
--- @param hour number час (0-23)
--- @param data table|nil таблица с начальными данными
--- @return table структура почасовой статистики
function HourlyLogic.CreateHourlyStats(hour, data)
    data = data or {}
    return {
        hour = hour,
        time = data.time or 0,
        level = data.level or 0,
        xp = data.xp or 0,
        gold = data.gold or 0,
        mobs = data.mobs or 0,
        deaths = data.deaths or 0,
        stuck = data.stuck or 0,
        stage = data.stage or HourlyLogic.STAGES.LEVELING,
        hadLevelUp = data.hadLevelUp or false,
        levelUpTo = data.levelUpTo or nil,
    }
end

-- ============================================================================
-- ОБНОВЛЕНИЕ СТАТИСТИКИ
-- ============================================================================

--- Обновляет почасовую статистику, добавляя дельту к существующим значениям
--- @param existing table существующая почасовая статистика
--- @param delta table таблица с изменениями
--- @return table новая почасовая статистика
function HourlyLogic.UpdateHourlyStats(existing, delta)
    delta = delta or {}
    return {
        hour = existing.hour,
        time = existing.time + (delta.time or 0),
        level = delta.level or existing.level,
        xp = existing.xp + (delta.xp or 0),
        gold = existing.gold + (delta.gold or 0),
        mobs = existing.mobs + (delta.mobs or 0),
        deaths = existing.deaths + (delta.deaths or 0),
        stuck = existing.stuck + (delta.stuck or 0),
        stage = delta.stage or existing.stage,
        hadLevelUp = existing.hadLevelUp or delta.hadLevelUp,
        levelUpTo = delta.levelUpTo or existing.levelUpTo,
    }
end

--- Отмечает повышение уровня в часовой статистике
--- @param hourlyStats table почасовая статистика
--- @param newLevel number новый уровень
--- @return table обновленная статистика
function HourlyLogic.MarkLevelUp(hourlyStats, newLevel)
    return {
        hour = hourlyStats.hour,
        time = hourlyStats.time,
        level = newLevel,
        xp = hourlyStats.xp,
        gold = hourlyStats.gold,
        mobs = hourlyStats.mobs,
        deaths = hourlyStats.deaths,
        stuck = hourlyStats.stuck,
        stage = hourlyStats.stage,
        hadLevelUp = true,
        levelUpTo = newLevel,
    }
end

--- Изменяет стадию в часовой статистике
--- @param hourlyStats table почасовая статистика
--- @param newStage string новая стадия (из HourlyLogic.STAGES)
--- @return table обновленная статистика
function HourlyLogic.ChangeStage(hourlyStats, newStage)
    return {
        hour = hourlyStats.hour,
        time = hourlyStats.time,
        level = hourlyStats.level,
        xp = hourlyStats.xp,
        gold = hourlyStats.gold,
        mobs = hourlyStats.mobs,
        deaths = hourlyStats.deaths,
        stuck = hourlyStats.stuck,
        stage = newStage,
        hadLevelUp = hourlyStats.hadLevelUp,
        levelUpTo = hourlyStats.levelUpTo,
    }
end

-- ============================================================================
-- РАСЧЕТ МЕТРИК
-- ============================================================================

--- Рассчитывает XPH (XP per Hour) для часа
--- @param hourlyStats table почасовая статистика
--- @return number XPH (опыт в час)
function HourlyLogic.CalculateHourlyXPH(hourlyStats)
    if not hourlyStats or hourlyStats.time == 0 then
        return 0
    end
    return math.floor(hourlyStats.xp / (hourlyStats.time / 3600))
end

--- Рассчитывает GPH (Gold per Hour) для часа
--- @param hourlyStats table почасовая статистика
--- @return number GPH (золото в час)
function HourlyLogic.CalculateHourlyGPH(hourlyStats)
    if not hourlyStats or hourlyStats.time == 0 then
        return 0
    end
    return math.floor(hourlyStats.gold / (hourlyStats.time / 3600))
end

--- Рассчитывает KPM (Kills per Minute) для часа
--- @param hourlyStats table почасовая статистика
--- @return number KPM (убийств в минуту)
function HourlyLogic.CalculateHourlyKPM(hourlyStats)
    if not hourlyStats or hourlyStats.time == 0 then
        return 0
    end
    return math.floor((hourlyStats.mobs / hourlyStats.time) * 60 * 10) / 10
end

--- Рассчитывает смертей в час
--- @param hourlyStats table почасовая статистика
--- @return number смертей в час
function HourlyLogic.CalculateHourlyDeathsPerHour(hourlyStats)
    if not hourlyStats or hourlyStats.time == 0 then
        return 0
    end
    return math.floor((hourlyStats.deaths / hourlyStats.time) * 3600 * 10) / 10
end

--- Рассчитывает эффективность часа (XP + Gold комбинированно)
--- @param hourlyStats table почасовая статистика
--- @return number эффективность (условные единицы)
function HourlyLogic.CalculateHourlyEfficiency(hourlyStats)
    if not hourlyStats or hourlyStats.time == 0 then
        return 0
    end
    local xph = HourlyLogic.CalculateHourlyXPH(hourlyStats)
    local gph = HourlyLogic.CalculateHourlyGPH(hourlyStats)
    -- Золото имеет меньший вес, чем опыт
    return math.floor(xph + (gph * 0.1))
end

-- ============================================================================
-- АНАЛИЗ И СОРТИРОВКА
-- ============================================================================

--- Получает список активных часов (где time > 0)
--- @param hourlyStatsTable table таблица с почасовой статистикой
--- @return table массив номеров активных часов
function HourlyLogic.GetActiveHours(hourlyStatsTable)
    local active = {}
    for hour = 0, 23 do
        if hourlyStatsTable and hourlyStatsTable[hour] and hourlyStatsTable[hour].time > 0 then
            table.insert(active, hour)
        end
    end
    return active
end

--- Получает часы с повышением уровня
--- @param hourlyStatsTable table таблица с почасовой статистикой
--- @return table массив {hour, levelUpTo}
function HourlyLogic.GetLevelUpHours(hourlyStatsTable)
    local levelUps = {}
    for hour = 0, 23 do
        local stats = hourlyStatsTable and hourlyStatsTable[hour]
        if stats and stats.hadLevelUp then
            table.insert(levelUps, {
                hour = hour,
                levelUpTo = stats.levelUpTo,
            })
        end
    end
    return levelUps
end

--- Получает топ часов по указанной метрике
--- @param hourlyStatsTable table таблица с почасовой статистикой
--- @param metric string метрика: "xp", "gold", "mobs", "deaths", "efficiency"
--- @param limit number|nil максимальное количество часов (по умолчанию 5)
--- @return table отсортированный массив {hour, value, stats}
function HourlyLogic.GetTopHours(hourlyStatsTable, metric, limit)
    limit = limit or 5
    metric = metric or "xp"
    
    if not hourlyStatsTable then
        return {}
    end
    
    local hours = {}
    for hour = 0, 23 do
        local stats = hourlyStatsTable[hour]
        if stats and stats.time > 0 then
            local value = 0
            if metric == "xp" then
                value = HourlyLogic.CalculateHourlyXPH(stats)
            elseif metric == "gold" then
                value = HourlyLogic.CalculateHourlyGPH(stats)
            elseif metric == "mobs" then
                value = HourlyLogic.CalculateHourlyKPM(stats)
            elseif metric == "deaths" then
                value = stats.deaths
            elseif metric == "efficiency" then
                value = HourlyLogic.CalculateHourlyEfficiency(stats)
            else
                value = stats[metric] or 0
            end
            
            table.insert(hours, {
                hour = hour,
                value = value,
                stats = stats,
            })
        end
    end
    
    table.sort(hours, function(a, b) return a.value > b.value end)
    
    local result = {}
    for i = 1, math.min(limit, #hours) do
        result[i] = hours[i]
    end
    return result
end

--- Получает статистику по стадиям
--- @param hourlyStatsTable table таблица с почасовой статистикой
--- @return table статистика по каждой стадии {stage = time}
function HourlyLogic.GetStageStats(hourlyStatsTable)
    local stageStats = {}
    
    for _, stage in pairs(HourlyLogic.STAGES) do
        stageStats[stage] = 0
    end
    
    for hour = 0, 23 do
        local stats = hourlyStatsTable and hourlyStatsTable[hour]
        if stats and stats.time > 0 then
            local stage = stats.stage or HourlyLogic.STAGES.LEVELING
            stageStats[stage] = (stageStats[stage] or 0) + stats.time
        end
    end
    
    return stageStats
end

--- Получает общую статистику за все часы
--- @param hourlyStatsTable table таблица с почасовой статистикой
--- @return table суммарная статистика
function HourlyLogic.GetTotalStats(hourlyStatsTable)
    local total = {
        time = 0,
        xp = 0,
        gold = 0,
        mobs = 0,
        deaths = 0,
        stuck = 0,
        levelUps = 0,
    }
    
    for hour = 0, 23 do
        local stats = hourlyStatsTable and hourlyStatsTable[hour]
        if stats then
            total.time = total.time + (stats.time or 0)
            total.xp = total.xp + (stats.xp or 0)
            total.gold = total.gold + (stats.gold or 0)
            total.mobs = total.mobs + (stats.mobs or 0)
            total.deaths = total.deaths + (stats.deaths or 0)
            total.stuck = total.stuck + (stats.stuck or 0)
            if stats.hadLevelUp then
                total.levelUps = total.levelUps + 1
            end
        end
    end
    
    return total
end

--- Находит самый продуктивный час
--- @param hourlyStatsTable table таблица с почасовой статистикой
--- @param metric string|nil метрика (по умолчанию "xp")
--- @return table|nil {hour, value, stats} или nil
function HourlyLogic.GetMostProductiveHour(hourlyStatsTable, metric)
    metric = metric or "xp"
    local top = HourlyLogic.GetTopHours(hourlyStatsTable, metric, 1)
    if #top > 0 then
        return top[1]
    end
    return nil
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_HourlyLogic = HourlyLogic

return HourlyLogic
