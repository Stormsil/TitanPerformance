--[[
    ============================================================================
    Core/MetricsCalculator.lua - Чистые функции для расчета метрик
    ============================================================================
    
    Этот модуль содержит ТОЛЬКО чистые функции - без побочных эффектов,
    без обращений к WoW API, без глобального состояния.
    
    Каждая функция:
    - Получает входные данные через параметры
    - Возвращает результат
    - Не изменяет внешнее состояние
    - Не зависит от внешнего состояния
    
    Может быть протестирован без запуска WoW!
    ============================================================================
]]

local MetricsCalculator = {}

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

local COPPER_PER_GOLD = 10000
local SECONDS_PER_HOUR = 3600

-- ============================================================================
-- РАСЧЕТ МЕТРИК "В ЧАС"
-- ============================================================================

--- Рассчитывает золото в час (GPH)
--- @param copper number полученное золото в меди
--- @param durationSeconds number длительность в секундах
--- @return number GPH (золото в час)
function MetricsCalculator.CalculateGPH(copper, durationSeconds)
    if not durationSeconds or durationSeconds <= 0 then
        return 0
    end
    
    local gold = (copper or 0) / COPPER_PER_GOLD
    local hours = durationSeconds / SECONDS_PER_HOUR
    
    return math.floor(gold / hours)
end

--- Рассчитывает опыт в час (XPH)
--- @param xp number полученный опыт
--- @param durationSeconds number длительность в секундах
--- @return number XPH (опыт в час)
function MetricsCalculator.CalculateXPH(xp, durationSeconds)
    if not durationSeconds or durationSeconds <= 0 then
        return 0
    end
    
    local hours = durationSeconds / SECONDS_PER_HOUR
    
    return math.floor((xp or 0) / hours)
end

--- Рассчитывает мобов в час (MPH)
--- @param mobs number количество убитых мобов
--- @param durationSeconds number длительность в секундах
--- @return number MPH (мобы в час)
function MetricsCalculator.CalculateMPH(mobs, durationSeconds)
    if not durationSeconds or durationSeconds <= 0 then
        return 0
    end
    
    local hours = durationSeconds / SECONDS_PER_HOUR
    
    return math.floor((mobs or 0) / hours)
end

--- Рассчитывает квесты в час (QPH)
--- @param quests number количество выполненных квестов
--- @param durationSeconds number длительность в секундах
--- @return number QPH (квесты в час)
function MetricsCalculator.CalculateQPH(quests, durationSeconds)
    if not durationSeconds or durationSeconds <= 0 then
        return 0
    end
    
    local hours = durationSeconds / SECONDS_PER_HOUR
    
    return math.floor((quests or 0) / hours)
end

-- ============================================================================
-- РАСЧЕТ СТОИМОСТИ ДОБЫЧИ
-- ============================================================================

--- Рассчитывает стоимость добычи
--- @param itemPrice number цена предмета в меди
--- @param count number количество
--- @return number общая стоимость в меди
function MetricsCalculator.CalculateLootValue(itemPrice, count)
    return math.floor((itemPrice or 0) * (count or 1))
end

--- Рассчитывает изменение золота с учетом торговых окон
--- @param startGold number начальное золото
--- @param currentGold number текущее золото
--- @param tradingWindows table массив периодов торговли {startGold, endGold}
--- @return table результат {gained, rawDelta, tradingAdjustment}
function MetricsCalculator.CalculateGoldChange(startGold, currentGold, tradingWindows)
    startGold = startGold or 0
    currentGold = currentGold or 0
    tradingWindows = tradingWindows or {}
    
    -- Рассчитываем общую корректировку от торговли
    local tradingAdjustment = 0
    for _, window in ipairs(tradingWindows) do
        if window and window.delta then
            tradingAdjustment = tradingAdjustment + window.delta
        end
    end
    
    -- Чистое изменение золота
    local rawDelta = currentGold - startGold
    local gained = rawDelta - tradingAdjustment
    
    return {
        gained = gained,
        rawDelta = rawDelta,
        tradingAdjustment = tradingAdjustment,
    }
end

-- ============================================================================
-- РАСЧЕТ ВРЕМЕНИ
-- ============================================================================

--- Рассчитывает общее время сессии
--- @param startTime number timestamp начала
--- @param totalTime number накопленное время (сек)
--- @param currentTime number текущий timestamp
--- @return number общее время в секундах
function MetricsCalculator.CalculateTotalTime(startTime, totalTime, currentTime)
    startTime = startTime or currentTime
    totalTime = totalTime or 0
    currentTime = currentTime or startTime
    
    local currentSession = currentTime - startTime
    return totalTime + currentSession
end

--- Рассчитывает эффективное время (исключая AFK)
--- @param totalTime number общее время
--- @param afkTime number время AFK
--- @return number эффективное время
function MetricsCalculator.CalculateEffectiveTime(totalTime, afkTime)
    return math.max(0, (totalTime or 0) - (afkTime or 0))
end

-- ============================================================================
-- РАСЧЕТ ПРОГРЕССА
-- ============================================================================

--- Рассчитывает прогресс уровня в процентах
--- @param currentXP number текущий XP
--- @param maxXP number максимальный XP для уровня
--- @return number процент (0-100)
function MetricsCalculator.CalculateLevelProgress(currentXP, maxXP)
    if not maxXP or maxXP <= 0 then
        return 0
    end
    
    return math.floor(((currentXP or 0) / maxXP) * 100)
end

--- Рассчитывает XP до следующего уровня
--- @param currentXP number текущий XP
--- @param maxXP number максимальный XP для уровня
--- @return number оставшийся XP
function MetricsCalculator.CalculateXPToLevel(currentXP, maxXP)
    return math.max(0, (maxXP or 0) - (currentXP or 0))
end

--- Рассчитывает ETA (Estimated Time of Arrival) до следующего уровня
--- @param xpRemaining number оставшийся XP
--- @param xph number опыт в час
--- @return number|nil время в секундах или nil если невозможно рассчитать
function MetricsCalculator.CalculateLevelETA(xpRemaining, xph)
    if not xph or xph <= 0 then
        return nil
    end
    
    local hours = xpRemaining / xph
    return math.floor(hours * SECONDS_PER_HOUR)
end

-- ============================================================================
-- РАСЧЕТ ЭФФЕКТИВНОСТИ
-- ============================================================================

--- Рассчитывает эффективность фарма (золото за моба)
--- @param totalGold number общее золото
--- @param mobsKilled number убито мобов
--- @return number золото за моба
function MetricsCalculator.CalculateGoldPerMob(totalGold, mobsKilled)
    if not mobsKilled or mobsKilled <= 0 then
        return 0
    end
    
    return math.floor((totalGold or 0) / mobsKilled)
end

--- Рассчитывает эффективность XP (XP за моба)
--- @param totalXP number общий XP
--- @param mobsKilled number убито мобов
--- @return number XP за моба
function MetricsCalculator.CalculateXPPerMob(totalXP, mobsKilled)
    if not mobsKilled or mobsKilled <= 0 then
        return 0
    end
    
    return math.floor((totalXP or 0) / mobsKilled)
end

--- Рассчитывает соотношение смертей к времени
--- @param deaths number количество смертей
--- @param durationSeconds number длительность в секундах
--- @return number смертей в час
function MetricsCalculator.CalculateDeathsPerHour(deaths, durationSeconds)
    if not durationSeconds or durationSeconds <= 0 then
        return 0
    end
    
    local hours = durationSeconds / SECONDS_PER_HOUR
    return (deaths or 0) / hours
end

-- ============================================================================
-- СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Рассчитывает средние значения для стадии
--- @param sessions table массив сессий
--- @return table средние значения
function MetricsCalculator.CalculateStageAverages(sessions)
    if not sessions or #sessions == 0 then
        return {
            avgTime = 0,
            avgGold = 0,
            avgXP = 0,
            avgMobs = 0,
            avgDeaths = 0,
        }
    end
    
    local totalTime = 0
    local totalGold = 0
    local totalXP = 0
    local totalMobs = 0
    local totalDeaths = 0
    
    for _, session in ipairs(sessions) do
        totalTime = totalTime + (session.totalTime or 0)
        totalGold = totalGold + (session.gainedGold or 0) + (session.lootedValue or 0)
        totalXP = totalXP + (session.gainedXP or 0)
        totalMobs = totalMobs + (session.mobsKilled or 0)
        totalDeaths = totalDeaths + (session.deaths or 0)
    end
    
    local count = #sessions
    
    return {
        avgTime = math.floor(totalTime / count),
        avgGold = math.floor(totalGold / count),
        avgXP = math.floor(totalXP / count),
        avgMobs = math.floor(totalMobs / count),
        avgDeaths = totalDeaths / count,
        totalTime = totalTime,
        totalGold = totalGold,
        totalXP = totalXP,
        totalMobs = totalMobs,
        totalDeaths = totalDeaths,
    }
end

-- ============================================================================
-- АГРЕГАЦИЯ ДАННЫХ
-- ============================================================================

--- Агрегирует данные по дням
--- @param dailyData table таблица с дневными данными {dateKey = data}
--- @param days number количество дней для агрегации
--- @return table агрегированные данные
function MetricsCalculator.AggregateDailyData(dailyData, days)
    if not dailyData then
        return {
            totalTime = 0,
            totalXP = 0,
            totalGold = 0,
            totalMobs = 0,
            totalQuests = 0,
            totalDeaths = 0,
            days = 0,
        }
    end
    
    local result = {
        totalTime = 0,
        totalXP = 0,
        totalGold = 0,
        totalMobs = 0,
        totalQuests = 0,
        totalDeaths = 0,
        days = 0,
    }
    
    local count = 0
    for dateKey, data in pairs(dailyData) do
        if count >= days then break end
        
        result.totalTime = result.totalTime + (data.totalTime or 0)
        result.totalXP = result.totalXP + (data.xpGained or 0)
        result.totalGold = result.totalGold + (data.goldGained or 0)
        result.totalMobs = result.totalMobs + (data.mobsKilled or 0)
        result.totalQuests = result.totalQuests + (data.questsCompleted or 0)
        result.totalDeaths = result.totalDeaths + (data.deaths or 0)
        result.days = result.days + 1
        
        count = count + 1
    end
    
    return result
end

--- Находит топ зон по метрике
--- @param zoneStats table статистика по зонам {zoneId = data}
--- @param metric string метрика для сортировки ("time", "mobs", "gold", "xp")
--- @param limit number количество результатов
--- @return table отсортированный массив {zoneId, value}
function MetricsCalculator.GetTopZones(zoneStats, metric, limit)
    if not zoneStats then
        return {}
    end
    
    limit = limit or 5
    metric = metric or "time"
    
    local zones = {}
    for zoneId, data in pairs(zoneStats) do
        table.insert(zones, {
            zoneId = zoneId,
            value = data[metric] or 0,
            data = data,
        })
    end
    
    -- Сортировка по убыванию
    table.sort(zones, function(a, b)
        return a.value > b.value
    end)
    
    -- Ограничение количества
    local result = {}
    for i = 1, math.min(limit, #zones) do
        result[i] = zones[i]
    end
    
    return result
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_MetricsCalculator = MetricsCalculator

return MetricsCalculator
