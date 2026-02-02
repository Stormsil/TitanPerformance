--[[
    ============================================================================
    Core/LevelLogic.lua - Чистые функции для работы со статистикой уровней
    ============================================================================
    
    Модуль содержит чистые функции для создания, обновления и анализа
    статистики прокачки уровней. Все функции не имеют побочных эффектов
    и возвращают новые таблицы вместо изменения существующих.
    
    Зависимости:
    - CopyTable (глобальная функция WoW API для копирования таблиц)
    ============================================================================
]]

local LevelLogic = {}

-- ============================================================================
-- СОЗДАНИЕ СТАТИСТИКИ УРОВНЯ
-- ============================================================================

--- Создает новую структуру статистики уровня
--- @param level number номер уровня
--- @param data table|nil таблица с начальными данными
--- @return table структура статистики уровня
function LevelLogic.CreateLevelStats(level, data)
    data = data or {}
    return {
        level = level,
        duration = data.duration or 0,
        xpGained = data.xpGained or 0,
        mobsKilled = data.mobsKilled or 0,
        questsCompleted = data.questsCompleted or 0,
        deaths = data.deaths or 0,
        stuckCount = data.stuckCount or 0,
        zones = data.zones or {},
    }
end

-- ============================================================================
-- ОБНОВЛЕНИЕ СТАТИСТИКИ
-- ============================================================================

--- Объединяет статистику зон из двух таблиц
--- @param existing table существующая статистика зон
--- @param delta table добавляемая статистика зон
--- @return table объединенная статистика зон
function LevelLogic.MergeZones(existing, delta)
    local zones = CopyTable(existing or {})
    for zoneId, time in pairs(delta or {}) do
        zones[zoneId] = (zones[zoneId] or 0) + time
    end
    return zones
end

--- Обновляет статистику уровня, добавляя дельту к существующим значениям
--- @param existing table существующая статистика уровня
--- @param delta table таблица с изменениями
--- @return table новая статистика уровня
function LevelLogic.UpdateLevelStats(existing, delta)
    delta = delta or {}
    return {
        level = existing.level,
        duration = existing.duration + (delta.duration or 0),
        xpGained = existing.xpGained + (delta.xpGained or 0),
        mobsKilled = existing.mobsKilled + (delta.mobsKilled or 0),
        questsCompleted = existing.questsCompleted + (delta.questsCompleted or 0),
        deaths = existing.deaths + (delta.deaths or 0),
        stuckCount = existing.stuckCount + (delta.stuckCount or 0),
        zones = LevelLogic.MergeZones(existing.zones, delta.zones or {}),
    }
end

--- Добавляет время, проведенное в зоне, к статистике уровня
--- @param levelStats table статистика уровня
--- @param zoneId string|number идентификатор зоны
--- @param time number время в секундах
--- @return table обновленная таблица зон
function LevelLogic.AddZoneTime(levelStats, zoneId, time)
    local zones = CopyTable(levelStats.zones)
    zones[zoneId] = (zones[zoneId] or 0) + time
    return zones
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_LevelLogic = LevelLogic

-- ============================================================================
-- РАСЧЕТ МЕТРИК
-- ============================================================================

--- Рассчитывает XPH (XP per Hour) для уровня
--- @param levelStats table статистика уровня
--- @return number XPH (опыт в час)
function LevelLogic.CalculateLevelXPH(levelStats)
    if not levelStats or levelStats.duration == 0 then
        return 0
    end
    return math.floor(levelStats.xpGained / (levelStats.duration / 3600))
end

--- Рассчитывает KPM (Kills per Minute) для уровня
--- @param levelStats table статистика уровня
--- @return number KPM (убийств в минуту)
function LevelLogic.CalculateLevelKPM(levelStats)
    if not levelStats or levelStats.duration == 0 then
        return 0
    end
    return math.floor((levelStats.mobsKilled / levelStats.duration) * 60 * 10) / 10
end

--- Рассчитывает среднее время на квест
--- @param levelStats table статистика уровня
--- @return number среднее время в секундах
function LevelLogic.CalculateAvgQuestTime(levelStats)
    if not levelStats or levelStats.questsCompleted == 0 then
        return 0
    end
    return math.floor(levelStats.duration / levelStats.questsCompleted)
end

-- ============================================================================
-- АНАЛИЗ И СОРТИРОВКА
-- ============================================================================

--- Получает отсортированный список уровней из таблицы статистики
--- @param levelStatsTable table таблица со статистикой по уровням
--- @return table отсортированный массив номеров уровней
function LevelLogic.GetSortedLevels(levelStatsTable)
    local levels = {}
    for level, _ in pairs(levelStatsTable or {}) do
        table.insert(levels, tonumber(level))
    end
    table.sort(levels)
    return levels
end

--- Получает топ зон по времени для конкретного уровня
--- @param levelStats table статистика уровня
--- @param limit number|nil максимальное количество зон (по умолчанию 5)
--- @return table отсортированный массив {zoneId, time}
function LevelLogic.GetTopZonesByTime(levelStats, limit)
    limit = limit or 5
    if not levelStats or not levelStats.zones then
        return {}
    end
    
    local zones = {}
    for zoneId, time in pairs(levelStats.zones) do
        table.insert(zones, { zoneId = zoneId, time = time })
    end
    
    table.sort(zones, function(a, b) return a.time > b.time end)
    
    local result = {}
    for i = 1, math.min(limit, #zones) do
        result[i] = zones[i]
    end
    return result
end

--- Получает общую статистику по всем уровням
--- @param levelStatsTable table таблица со статистикой по уровням
--- @return table суммарная статистика
function LevelLogic.GetTotalStats(levelStatsTable)
    local total = {
        duration = 0,
        xpGained = 0,
        mobsKilled = 0,
        questsCompleted = 0,
        deaths = 0,
        stuckCount = 0,
    }
    
    for _, stats in pairs(levelStatsTable or {}) do
        total.duration = total.duration + (stats.duration or 0)
        total.xpGained = total.xpGained + (stats.xpGained or 0)
        total.mobsKilled = total.mobsKilled + (stats.mobsKilled or 0)
        total.questsCompleted = total.questsCompleted + (stats.questsCompleted or 0)
        total.deaths = total.deaths + (stats.deaths or 0)
        total.stuckCount = total.stuckCount + (stats.stuckCount or 0)
    end
    
    return total
end

return LevelLogic
