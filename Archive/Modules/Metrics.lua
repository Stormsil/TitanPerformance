--[[
    Название модуля: Metrics
    Назначение: Расчет и форматирование игровых метрик
    Зависимости: Database, Session, StageManager
    
    Основные функции:
    - GetItemPrice: Получение цены предмета
    - CalculateLootValue: Расчет стоимости добычи
    - CalculateGPH: Расчет золота в час
    - CalculateXPH: Расчет опыта в час
    - CalculateMPH: Расчет мобов в час
    - FormatDuration: Форматирование времени
    - FormatGold: Форматирование золота
    - FormatNumber: Форматирование чисел
    - GetSessionSummary: Получение сводки сессии
    - GetDailySummary: Получение дневной сводки
    - GetStageSummary: Получение сводки стадии
    - GetCharacterSummary: Получение сводки персонажа
    - GetRecentEvents: Получение недавних событий
    - GetTopZones: Получение топ зон
    - GetTopLevels: Получение топ уровней
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Коэффициенты конвертации валюты
local COPPER_PER_SILVER = 100
local COPPER_PER_GOLD = 10000
local SILVER_PER_GOLD = 100

-- Секунд в часе
local SECONDS_PER_HOUR = 3600

-- Пороги для форматирования чисел
local NUMBER_THRESHOLD_K = 1000
local NUMBER_THRESHOLD_M = 1000000

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.Metrics = {}

-- Локальные ссылки на функции
local floor = math.floor
local strmatch = string.match
local tonumber = tonumber
local date = date
local GetItemInfo = GetItemInfo or C_Item.GetItemInfo

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--[[
    Название: SafeCall
    Назначение: Безопасный вызов функции с обработкой ошибок
    Параметры:
        - func: function - функция для вызова
        - ...: any - аргументы функции
    Возвращает: boolean, any - успешность выполнения и результат
]]
local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false
    end
    local success, result = pcall(func, ...)
    return success, result
end

-- ============================================================================
-- РАБОТА С ЦЕНАМИ ПРЕДМЕТОВ
-- ============================================================================

--[[
    Название: addon.Metrics.GetItemPrice
    Назначение: Получение цены предмета (TSM > Vendor)
    Параметры:
        - itemLink: string - ссылка на предмет
    Возвращает: number - цена в меди
    Примечания: Использует TSM API если доступен, иначе цену торговца
]]
function addon.Metrics:GetItemPrice(itemLink)
    if not itemLink then
        return 0
    end
    
    local success, itemID = SafeCall(function()
        return tonumber(strmatch(itemLink, "item:(%d+):"))
    end)
    
    if not success or not itemID then
        return 0
    end
    
    local success2, _, _, _, _, _, _, _, _, _, vendorPrice = SafeCall(GetItemInfo, itemLink)
    local price = 0
    
    -- Попытка получить цену из TSM
    if TSM_API and TSM_API.GetCustomPriceValue then
        local success3, tsmPrice = SafeCall(TSM_API.GetCustomPriceValue, "DBMinBuyout", "i:" .. itemID)
        if success3 and tsmPrice and tsmPrice > 0 then
            price = tsmPrice
        else
            local success4, tsmPrice2 = SafeCall(TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. itemID)
            if success4 and tsmPrice2 then
                price = tsmPrice2
            end
        end
    end
    
    -- Fallback на цену торговца
    if price == 0 then
        price = vendorPrice or 0
    end
    
    return price
end

--[[
    Название: addon.Metrics.CalculateLootValue
    Назначение: Расчет стоимости добычи
    Параметры:
        - itemLink: string - ссылка на предмет
        - count: number - количество
    Возвращает: number - стоимость в меди
]]
function addon.Metrics:CalculateLootValue(itemLink, count)
    count = count or 1
    local price = self:GetItemPrice(itemLink)
    return floor(price * count)
end

-- ============================================================================
-- РАСЧЕТ МЕТРИК
-- ============================================================================

--[[
    Название: addon.Metrics.CalculateGPH
    Назначение: Расчет золота в час
    Параметры:
        - copper: number - количество меди
        - duration: number - длительность в секундах
    Возвращает: number - GPH (золото в час)
]]
function addon.Metrics:CalculateGPH(copper, duration)
    if not duration or duration == 0 then
        return 0
    end
    
    local gold = copper / COPPER_PER_GOLD
    return floor(gold / (duration / SECONDS_PER_HOUR))
end

--[[
    Название: addon.Metrics.CalculateXPH
    Назначение: Расчет опыта в час
    Параметры:
        - xp: number - количество опыта
        - duration: number - длительность в секундах
    Возвращает: number - XPH (опыт в час)
]]
function addon.Metrics:CalculateXPH(xp, duration)
    if not duration or duration == 0 then
        return 0
    end
    
    return floor(xp / (duration / SECONDS_PER_HOUR))
end

--[[
    Название: addon.Metrics.CalculateMPH
    Назначение: Расчет мобов в час
    Параметры:
        - mobs: number - количество мобов
        - duration: number - длительность в секундах
    Возвращает: number - MPH (мобы в час)
]]
function addon.Metrics:CalculateMPH(mobs, duration)
    if not duration or duration == 0 then
        return 0
    end
    
    return floor(mobs / (duration / SECONDS_PER_HOUR))
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ
-- ============================================================================

--[[
    Название: addon.Metrics.FormatDuration
    Назначение: Форматирование длительности
    Параметры:
        - seconds: number - время в секундах
    Возвращает: string - отформатированное время
]]
function addon.Metrics:FormatDuration(seconds)
    if not seconds then
        return "0m"
    end
    
    seconds = floor(tonumber(seconds) or 0)
    
    local hours = floor(seconds / SECONDS_PER_HOUR)
    local mins = floor((seconds % SECONDS_PER_HOUR) / 60)
    
    if hours > 0 then
        return hours .. "h " .. mins .. "m"
    else
        return mins .. "m"
    end
end

--[[
    Название: addon.Metrics.FormatGold
    Назначение: Форматирование золота
    Параметры:
        - copper: number - количество меди
    Возвращает: string - отформатированное золото (золото + серебро)
]]
function addon.Metrics:FormatGold(copper)
    if not copper then
        return "0g"
    end
    
    local gold = floor(copper / COPPER_PER_GOLD)
    local silver = floor((copper % COPPER_PER_GOLD) / COPPER_PER_SILVER)
    
    if gold > 0 then
        return gold .. "g " .. silver .. "s"
    else
        return silver .. "s"
    end
end

--[[
    Название: addon.Metrics.FormatNumber
    Назначение: Форматирование больших чисел
    Параметры:
        - num: number - число для форматирования
    Возвращает: string - отформатированное число
    Примечания: Использует K для тысяч, M для миллионов
]]
function addon.Metrics:FormatNumber(num)
    if not num then
        return "0"
    end
    
    if num >= NUMBER_THRESHOLD_M then
        return floor(num / NUMBER_THRESHOLD_M * 10) / 10 .. "M"
    elseif num >= NUMBER_THRESHOLD_K then
        return floor(num / NUMBER_THRESHOLD_K * 10) / 10 .. "K"
    else
        return tostring(num)
    end
end

-- ============================================================================
-- СВОДКИ ДАННЫХ
-- ============================================================================

--[[
    Название: addon.Metrics.GetSessionSummary
    Назначение: Получение сводки текущей сессии
    Возвращает: table или nil - данные сводки
]]
function addon.Metrics:GetSessionSummary()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return nil
    end
    
    local duration = 0
    if addon.Session and addon.Session.GetDuration then
        local success, result = SafeCall(addon.Session.GetDuration, addon.Session)
        duration = success and result or 0
    end
    
    local totalGold = session.gainedGold + session.lootedValue
    
    return {
        stage = session.stage,
        duration = duration,
        durationFormatted = self:FormatDuration(duration),
        
        xp = session.gainedXP,
        xph = self:CalculateXPH(session.gainedXP, duration),
        
        gold = totalGold,
        gainedGold = session.gainedGold,
        lootedValue = session.lootedValue,
        gph = self:CalculateGPH(totalGold, duration),
        
        mobs = session.mobsKilled,
        mph = self:CalculateMPH(session.mobsKilled, duration),
        
        quests = session.questsCompleted,
        deaths = session.deaths,
        stuck = session.stuckCount,
    }
end

--[[
    Название: addon.Metrics.GetDailySummary
    Назначение: Получение дневной сводки
    Параметры:
        - dateKey: string - ключ даты (YYYY-MM-DD)
    Возвращает: table или nil - данные сводки
]]
function addon.Metrics:GetDailySummary(dateKey)
    dateKey = dateKey or date("%Y-%m-%d")
    
    local daily = addon.Database:GetOrCreateDaily(dateKey)
    if not daily then
        return nil
    end
    
    return {
        date = dateKey,
        time = daily.totalTime,
        timeFormatted = self:FormatDuration(daily.totalTime),
        
        xp = daily.xpGained,
        xph = self:CalculateXPH(daily.xpGained, daily.totalTime),
        
        gold = daily.goldGained,
        gph = self:CalculateGPH(daily.goldGained, daily.totalTime),
        
        mobs = daily.mobsKilled,
        mph = self:CalculateMPH(daily.mobsKilled, daily.totalTime),
        
        quests = daily.questsCompleted,
        deaths = daily.deaths,
        stuck = daily.stuckCount,
    }
end

--[[
    Название: addon.Metrics.GetStageSummary
    Назначение: Получение сводки стадии
    Параметры:
        - stage: string - ID стадии
    Возвращает: table или nil - данные сводки
]]
function addon.Metrics:GetStageSummary(stage)
    stage = stage or (addon.StageManager and addon.StageManager.GetCurrentStage and addon.StageManager:GetCurrentStage()) or "LEVELING"
    
    local charData = addon.Database:GetCharData()
    if not charData or not charData.statsByStage or not charData.statsByStage[stage] then
        return nil
    end
    
    local stats = charData.statsByStage[stage]
    
    return {
        stage = stage,
        time = stats.totalTime,
        timeFormatted = self:FormatDuration(stats.totalTime),
        
        deaths = stats.totalDeaths,
        mobs = stats.totalMobs,
        quests = stats.totalQuests,
        stuck = stats.totalStuck,
        
        -- Leveling specific
        xp = stats.totalXP,
        xph = stats.avgXpPerHour,
        levelTime = stats.levelTime,
        deathsByLevel = stats.deathsByLevel,
        stuckByLevel = stats.stuckByLevel,
        deathsByZone = stats.deathsByZone,
        stuckByZone = stats.stuckByZone,
        
        -- Farming specific
        gold = stats.totalGold,
        gph = stats.avgGPH,
        bestGPH = stats.bestGPH,
        worstGPH = stats.worstGPH,
        gphByZone = stats.gphByZone,
        
        -- Professions specific
        professions = stats.professions,
    }
end

--[[
    Название: addon.Metrics.GetCharacterSummary
    Назначение: Получение сводки персонажа
    Возвращает: table или nil - данные сводки
]]
function addon.Metrics:GetCharacterSummary()
    local charData = addon.Database:GetCharData()
    if not charData then
        return nil
    end
    
    local char = charData.character
    
    return {
        firstSeen = char.firstSeen,
        totalPlayTime = char.totalPlayTime,
        totalPlayTimeFormatted = self:FormatDuration(char.totalPlayTime),
        
        playedTotal = char.played.total,
        playedLevel = char.played.level,
        
        levelProgress = char.levelProgress,
        professionProgress = char.professionProgress,
        zoneStats = char.zoneStats,
        levelStats = char.levelStats,
    }
end

-- ============================================================================
-- ТОПЫ И СПИСКИ
-- ============================================================================

--[[
    Название: addon.Metrics.GetTopZones
    Назначение: Получение топ зон по метрике
    Параметры:
        - metric: string - метрика для сортировки
        - limit: number - количество результатов
    Возвращает: table - массив зон
]]
function addon.Metrics:GetTopZones(metric, limit)
    limit = limit or 5
    metric = metric or "time"
    
    local charData = addon.Database:GetCharData()
    if not charData then
        return {}
    end
    
    local zones = {}
    for zoneID, stats in pairs(charData.character.zoneStats or {}) do
        table.insert(zones, {
            id = zoneID,
            value = stats[metric] or 0,
            stats = stats,
        })
    end
    
    -- Сортировка по убыванию
    table.sort(zones, function(a, b)
        return a.value > b.value
    end)
    
    -- Возврат топ N
    local result = {}
    for i = 1, math.min(limit, #zones) do
        table.insert(result, zones[i])
    end
    
    return result
end

--[[
    Название: addon.Metrics.GetTopLevels
    Назначение: Получение топ уровней по метрике
    Параметры:
        - metric: string - метрика для сортировки
        - limit: number - количество результатов
    Возвращает: table - массив уровней
]]
function addon.Metrics:GetTopLevels(metric, limit)
    limit = limit or 5
    metric = metric or "duration"
    
    local charData = addon.Database:GetCharData()
    if not charData then
        return {}
    end
    
    local levels = {}
    for level, stats in pairs(charData.character.levelProgress or {}) do
        table.insert(levels, {
            level = level,
            value = stats[metric] or 0,
            stats = stats,
        })
    end
    
    -- Сортировка по уровню
    table.sort(levels, function(a, b)
        return a.level < b.level
    end)
    
    -- Возврат топ N
    local result = {}
    for i = 1, math.min(limit, #levels) do
        table.insert(result, levels[i])
    end
    
    return result
end

--[[
    Название: addon.Metrics.GetRecentEvents
    Назначение: Получение недавних событий
    Параметры:
        - limit: number - количество событий
        - eventType: string - фильтр по типу (опционально)
    Возвращает: table - массив событий
]]
function addon.Metrics:GetRecentEvents(limit, eventType)
    limit = limit or 10
    
    local charData = addon.Database:GetCharData()
    if not charData or not charData.events then
        return {}
    end
    
    local events = {}
    local count = 0
    
    -- Итерация в обратном порядке для получения последних
    for i = #charData.events, 1, -1 do
        local event = charData.events[i]
        
        -- Фильтрация по типу если указан
        if not eventType or event.type == eventType then
            table.insert(events, event)
            count = count + 1
            
            if count >= limit then
                break
            end
        end
    end
    
    return events
end

--[[
    Название: addon.Metrics.GetHourlyActivity
    Назначение: Получение почасовой активности
    Параметры:
        - dateKey: string - ключ даты
    Возвращает: table - данные по часам
]]
function addon.Metrics:GetHourlyActivity(dateKey)
    dateKey = dateKey or date("%Y-%m-%d")
    
    local daily = addon.Database:GetOrCreateDaily(dateKey)
    if not daily then
        return {}
    end
    
    return daily.hourly or {}
end
