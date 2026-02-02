--[[
    ============================================================================
    Core/ZoneLogic.lua - Чистые функции для работы со статистикой зон
    ============================================================================
    
    Модуль содержит чистые функции для создания, обновления и анализа
    статистики по зонам и подзонам. Все функции не имеют побочных эффектов
    и возвращают новые таблицы вместо изменения существующих.
    
    Зависимости:
    - CopyTable (глобальная функция WoW API для копирования таблиц)
    ============================================================================
]]

local ZoneLogic = {}

-- ============================================================================
-- СОЗДАНИЕ СТАТИСТИКИ ЗОНЫ
-- ============================================================================

--- Создает новую структуру статистики зоны
--- @param zoneId string|number идентификатор зоны
--- @param zoneName string|nil название зоны
--- @return table структура статистики зоны
function ZoneLogic.CreateZoneStats(zoneId, zoneName)
    return {
        zoneId = zoneId,
        name = zoneName or "Unknown",
        time = 0,
        deaths = 0,
        stuck = 0,
        mobsKilled = 0,
        quests = 0,
        goldGained = 0,
        xpGained = 0,
        subZones = {},
    }
end

-- ============================================================================
-- РАБОТА С ПОДЗОНАМИ
-- ============================================================================

--- Объединяет статистику подзон из двух таблиц
--- @param existing table существующая статистика подзон
--- @param delta table добавляемая статистика подзон
--- @return table объединенная статистика подзон
function ZoneLogic.MergeSubZones(existing, delta)
    local subZones = CopyTable(existing or {})
    for subZoneName, stats in pairs(delta or {}) do
        if not subZones[subZoneName] then
            subZones[subZoneName] = {
                time = 0,
                deaths = 0,
                mobsKilled = 0,
            }
        end
        subZones[subZoneName].time = subZones[subZoneName].time + (stats.time or 0)
        subZones[subZoneName].deaths = subZones[subZoneName].deaths + (stats.deaths or 0)
        subZones[subZoneName].mobsKilled = subZones[subZoneName].mobsKilled + (stats.mobsKilled or 0)
    end
    return subZones
end

--- Создает структуру статистики подзоны
--- @param subZoneName string название подзоны
--- @param data table|nil начальные данные
--- @return table структура статистики подзоны
function ZoneLogic.CreateSubZoneStats(subZoneName, data)
    data = data or {}
    return {
        name = subZoneName,
        time = data.time or 0,
        deaths = data.deaths or 0,
        mobsKilled = data.mobsKilled or 0,
    }
end

-- ============================================================================
-- ОБНОВЛЕНИЕ СТАТИСТИКИ
-- ============================================================================

--- Обновляет статистику зоны, добавляя дельту к существующим значениям
--- @param existing table существующая статистика зоны
--- @param delta table таблица с изменениями
--- @return table новая статистика зоны
function ZoneLogic.UpdateZoneStats(existing, delta)
    delta = delta or {}
    return {
        zoneId = existing.zoneId,
        name = existing.name,
        time = existing.time + (delta.time or 0),
        deaths = existing.deaths + (delta.deaths or 0),
        stuck = existing.stuck + (delta.stuck or 0),
        mobsKilled = existing.mobsKilled + (delta.mobsKilled or 0),
        quests = existing.quests + (delta.quests or 0),
        goldGained = existing.goldGained + (delta.goldGained or 0),
        xpGained = existing.xpGained + (delta.xpGained or 0),
        subZones = ZoneLogic.MergeSubZones(existing.subZones, delta.subZones or {}),
    }
end

--- Обновляет статистику подзоны внутри зоны
--- @param zoneStats table статистика зоны
--- @param subZoneName string название подзоны
--- @param delta table таблица с изменениями
--- @return table обновленная таблица подзон
function ZoneLogic.UpdateSubZoneStats(zoneStats, subZoneName, delta)
    delta = delta or {}
    local subZones = CopyTable(zoneStats.subZones)
    
    if not subZones[subZoneName] then
        subZones[subZoneName] = {
            time = 0,
            deaths = 0,
            mobsKilled = 0,
        }
    end
    
    subZones[subZoneName].time = subZones[subZoneName].time + (delta.time or 0)
    subZones[subZoneName].deaths = subZones[subZoneName].deaths + (delta.deaths or 0)
    subZones[subZoneName].mobsKilled = subZones[subZoneName].mobsKilled + (delta.mobsKilled or 0)
    
    return subZones
end

-- ============================================================================
-- РАСЧЕТ МЕТРИК
-- ============================================================================

--- Рассчитывает XPH (XP per Hour) для зоны
--- @param zoneStats table статистика зоны
--- @return number XPH (опыт в час)
function ZoneLogic.CalculateZoneXPH(zoneStats)
    if not zoneStats or zoneStats.time == 0 then
        return 0
    end
    return math.floor(zoneStats.xpGained / (zoneStats.time / 3600))
end

--- Рассчитывает GPH (Gold per Hour) для зоны
--- @param zoneStats table статистика зоны
--- @return number GPH (золото в час)
function ZoneLogic.CalculateZoneGPH(zoneStats)
    if not zoneStats or zoneStats.time == 0 then
        return 0
    end
    return math.floor(zoneStats.goldGained / (zoneStats.time / 3600))
end

--- Рассчитывает KPM (Kills per Minute) для зоны
--- @param zoneStats table статистика зоны
--- @return number KPM (убийств в минуту)
function ZoneLogic.CalculateZoneKPM(zoneStats)
    if not zoneStats or zoneStats.time == 0 then
        return 0
    end
    return math.floor((zoneStats.mobsKilled / zoneStats.time) * 60 * 10) / 10
end

--- Рассчитывает смертей в час для зоны
--- @param zoneStats table статистика зоны
--- @return number смертей в час
function ZoneLogic.CalculateZoneDeathsPerHour(zoneStats)
    if not zoneStats or zoneStats.time == 0 then
        return 0
    end
    return math.floor((zoneStats.deaths / zoneStats.time) * 3600 * 10) / 10
end

-- ============================================================================
-- АНАЛИЗ И СОРТИРОВКА
-- ============================================================================

--- Получает топ зон по указанной метрике
--- @param zoneStatsTable table таблица со статистикой зон
--- @param metric string метрика для сортировки: "time", "deaths", "mobs", "gold", "xp"
--- @param limit number|nil максимальное количество зон (по умолчанию 10)
--- @return table отсортированный массив {zoneId, value, stats}
function ZoneLogic.GetTopZones(zoneStatsTable, metric, limit)
    limit = limit or 10
    metric = metric or "time"
    
    if not zoneStatsTable then
        return {}
    end
    
    local metricMap = {
        time = "time",
        deaths = "deaths",
        mobs = "mobsKilled",
        gold = "goldGained",
        xp = "xpGained",
    }
    
    local field = metricMap[metric]
    if not field then
        return {}
    end
    
    local zones = {}
    for zoneId, stats in pairs(zoneStatsTable) do
        table.insert(zones, {
            zoneId = zoneId,
            value = stats[field] or 0,
            stats = stats,
        })
    end
    
    table.sort(zones, function(a, b) return a.value > b.value end)
    
    local result = {}
    for i = 1, math.min(limit, #zones) do
        result[i] = zones[i]
    end
    return result
end

--- Получает топ подзон для конкретной зоны
--- @param zoneStats table статистика зоны
--- @param metric string метрика для сортировки: "time", "deaths", "mobs"
--- @param limit number|nil максимальное количество подзон (по умолчанию 5)
--- @return table отсортированный массив {name, value, stats}
function ZoneLogic.GetTopSubZones(zoneStats, metric, limit)
    limit = limit or 5
    metric = metric or "time"
    
    if not zoneStats or not zoneStats.subZones then
        return {}
    end
    
    local metricMap = {
        time = "time",
        deaths = "deaths",
        mobs = "mobsKilled",
    }
    
    local field = metricMap[metric]
    if not field then
        return {}
    end
    
    local subZones = {}
    for name, stats in pairs(zoneStats.subZones) do
        table.insert(subZones, {
            name = name,
            value = stats[field] or 0,
            stats = stats,
        })
    end
    
    table.sort(subZones, function(a, b) return a.value > b.value end)
    
    local result = {}
    for i = 1, math.min(limit, #subZones) do
        result[i] = subZones[i]
    end
    return result
end

--- Получает общую статистику по всем зонам
--- @param zoneStatsTable table таблица со статистикой зон
--- @return table суммарная статистика
function ZoneLogic.GetTotalStats(zoneStatsTable)
    local total = {
        time = 0,
        deaths = 0,
        stuck = 0,
        mobsKilled = 0,
        quests = 0,
        goldGained = 0,
        xpGained = 0,
    }
    
    for _, stats in pairs(zoneStatsTable or {}) do
        total.time = total.time + (stats.time or 0)
        total.deaths = total.deaths + (stats.deaths or 0)
        total.stuck = total.stuck + (stats.stuck or 0)
        total.mobsKilled = total.mobsKilled + (stats.mobsKilled or 0)
        total.quests = total.quests + (stats.quests or 0)
        total.goldGained = total.goldGained + (stats.goldGained or 0)
        total.xpGained = total.xpGained + (stats.xpGained or 0)
    end
    
    return total
end

--- Находит самую опасную зону (по количеству смертей)
--- @param zoneStatsTable table таблица со статистикой зон
--- @return table|nil {zoneId, deaths, stats} или nil
function ZoneLogic.GetMostDangerousZone(zoneStatsTable)
    local top = ZoneLogic.GetTopZones(zoneStatsTable, "deaths", 1)
    if #top > 0 then
        return {
            zoneId = top[1].zoneId,
            deaths = top[1].value,
            stats = top[1].stats,
        }
    end
    return nil
end

--- Находит самую прибыльную зону (по золоту в час)
--- @param zoneStatsTable table таблица со статистикой зон
--- @return table|nil {zoneId, gph, stats} или nil
function ZoneLogic.GetMostProfitableZone(zoneStatsTable)
    if not zoneStatsTable then
        return nil
    end
    
    local bestZone = nil
    local bestGPH = 0
    
    for zoneId, stats in pairs(zoneStatsTable) do
        local gph = ZoneLogic.CalculateZoneGPH(stats)
        if gph > bestGPH then
            bestGPH = gph
            bestZone = {
                zoneId = zoneId,
                gph = gph,
                stats = stats,
            }
        end
    end
    
    return bestZone
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_ZoneLogic = ZoneLogic

return ZoneLogic
