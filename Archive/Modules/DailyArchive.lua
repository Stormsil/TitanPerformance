--[[
    Название модуля: DailyArchive
    Назначение: Архивация данных по дням и управление историей
    Зависимости: Database, Metrics
    
    Основные функции:
    - ArchiveSession: Архивация сессии в дневную статистику
    - UpdateStageStats: Обновление статистики стадии
    - CheckDateChange: Проверка смены даты
    - GetStatsForRange: Получение статистики за период
    - GetTotalForRange: Получение суммарной статистики за период
    - CleanOldData: Очистка старых данных
    - PrintDailySummary: Вывод дневной сводки
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Секунд в сутках
local SECONDS_PER_DAY = 86400

-- Дней для хранения по умолчанию
local DEFAULT_KEEP_DAYS = 60

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.DailyArchive = {}

-- Локальные ссылки на функции
local time = time
local date = date
local floor = math.floor
local UnitLevel = UnitLevel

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
-- АРХИВАЦИЯ СЕССИЙ
-- ============================================================================

--[[
    Название: addon.DailyArchive.ArchiveSession
    Назначение: Архивация сессии в дневную статистику
    Параметры:
        - session: table - объект сессии для архивации
    Примечания: Обновляет дневную статистику и статистику стадии
]]
function addon.DailyArchive:ArchiveSession(session)
    if not session then
        return
    end
    
    local dateKey = session.currentDate or date("%Y-%m-%d")
    local daily = addon.Database:GetOrCreateDaily(dateKey)
    if not daily then
        return
    end
    
    local charData = addon.Database:GetCharData()
    
    -- Обновление общего времени
    daily.totalTime = daily.totalTime + session.totalTime
    
    -- Обновление стадии
    daily.stage = session.stage
    
    -- Обновление метрик
    daily.xpGained = daily.xpGained + session.gainedXP
    daily.goldGained = daily.goldGained + session.gainedGold + session.lootedValue
    daily.mobsKilled = daily.mobsKilled + session.mobsKilled
    daily.questsCompleted = daily.questsCompleted + session.questsCompleted
    daily.deaths = daily.deaths + session.deaths
    daily.stuckCount = daily.stuckCount + session.stuckCount
    
    -- Обновление прогресса по уровням
    local currentLevel = UnitLevel("player")
    local startLevel = session.startLevel
    
    -- Запись для каждого уровня в диапазоне
    for lvl = startLevel, currentLevel do
        if not daily.levelProgress[lvl] then
            daily.levelProgress[lvl] = {
                time = 0,
                xpGained = 0,
                deaths = 0,
                stuck = 0,
                mobs = 0,
                quests = 0,
                zones = {},
            }
        end
        
        local lvlProgress = daily.levelProgress[lvl]
        
        -- Для начального уровня записываем всю статистику
        if lvl == startLevel then
            lvlProgress.time = lvlProgress.time + session.totalTime
            lvlProgress.xpGained = lvlProgress.xpGained + session.gainedXP
            lvlProgress.deaths = lvlProgress.deaths + session.deaths
            lvlProgress.stuck = lvlProgress.stuck + session.stuckCount
            lvlProgress.mobs = lvlProgress.mobs + session.mobsKilled
            lvlProgress.quests = lvlProgress.quests + session.questsCompleted
        end
    end
    
    -- Обновление статистики стадии
    self:UpdateStageStats(session)
    
    print("TitanPerf: Session archived to " .. dateKey)
end

--[[
    Название: addon.DailyArchive.UpdateStageStats
    Назначение: Обновление статистики стадии
    Параметры:
        - session: table - объект сессии
]]
function addon.DailyArchive:UpdateStageStats(session)
    if not session then
        return
    end
    
    local charData = addon.Database:GetCharData()
    if not charData then
        return
    end
    
    local stageStats = charData.statsByStage[session.stage]
    if not stageStats then
        return
    end
    
    -- Обновление общей статистики
    stageStats.totalTime = stageStats.totalTime + session.totalTime
    stageStats.totalDeaths = stageStats.totalDeaths + session.deaths
    stageStats.totalMobs = stageStats.totalMobs + session.mobsKilled
    stageStats.totalQuests = stageStats.totalQuests + session.questsCompleted
    stageStats.totalStuck = stageStats.totalStuck + session.stuckCount
    
    -- Обновление статистики по уровням
    local currentLevel = UnitLevel("player")
    local startLevel = session.startLevel
    
    -- Запись времени для начального уровня
    if session.stage == "LEVELING" then
        stageStats.levelTime[startLevel] = (stageStats.levelTime[startLevel] or 0) + session.totalTime
    end
    
    -- Расчет средних значений
    if stageStats.totalTime > 0 then
        if session.stage == "LEVELING" then
            stageStats.avgXpPerHour = floor((stageStats.totalXP or 0) / (stageStats.totalTime / 3600))
        elseif session.stage == "FARMING" then
            stageStats.avgGPH = floor((stageStats.totalGold or 0) / (stageStats.totalTime / 3600))
        end
    end
end

-- ============================================================================
-- УПРАВЛЕНИЕ ДАТАМИ
-- ============================================================================

--[[
    Название: addon.DailyArchive.CheckDateChange
    Назначение: Проверка смены даты и архивация при необходимости
    Возвращает: boolean - была ли выполнена архивация
]]
function addon.DailyArchive:CheckDateChange()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return false
    end
    
    local today = date("%Y-%m-%d")
    if session.currentDate ~= today then
        -- Смена даты - архивация и создание новой сессии
        self:ArchiveSession(session)
        
        local newSession = addon.Database:CreateNewSession()
        addon.Database:SaveCurrentSession(newSession)
        
        print("TitanPerf: New day detected - new session started")
        return true
    end
    
    return false
end

-- ============================================================================
-- СТАТИСТИКА ЗА ПЕРИОД
-- ============================================================================

--[[
    Название: addon.DailyArchive.GetStatsForRange
    Назначение: Получение статистики за период
    Параметры:
        - days: number - количество дней
    Возвращает: table - статистика по дням
]]
function addon.DailyArchive:GetStatsForRange(days)
    local charData = addon.Database:GetCharData()
    if not charData or not charData.daily then
        return {}
    end
    
    local result = {}
    local now = time()
    
    for i = 0, days - 1 do
        local dateKey = date("%Y-%m-%d", now - (i * SECONDS_PER_DAY))
        if charData.daily[dateKey] then
            result[dateKey] = charData.daily[dateKey]
        end
    end
    
    return result
end

--[[
    Название: addon.DailyArchive.GetTotalForRange
    Назначение: Получение суммарной статистики за период
    Параметры:
        - days: number - количество дней
    Возвращает: table - суммарная статистика
]]
function addon.DailyArchive:GetTotalForRange(days)
    local stats = self:GetStatsForRange(days)
    
    local total = {
        time = 0,
        xp = 0,
        gold = 0,
        mobs = 0,
        quests = 0,
        deaths = 0,
        stuck = 0,
    }
    
    for _, daily in pairs(stats) do
        total.time = total.time + daily.totalTime
        total.xp = total.xp + daily.xpGained
        total.gold = total.gold + daily.goldGained
        total.mobs = total.mobs + daily.mobsKilled
        total.quests = total.quests + daily.questsCompleted
        total.deaths = total.deaths + daily.deaths
        total.stuck = total.stuck + daily.stuckCount
    end
    
    return total
end

-- ============================================================================
-- ОЧИСТКА ДАННЫХ
-- ============================================================================

--[[
    Название: addon.DailyArchive.CleanOldData
    Назначение: Очистка старых данных
    Параметры:
        - keepDays: number - количество дней для хранения
    Примечания: Удаляет данные старше указанного количества дней
]]
function addon.DailyArchive:CleanOldData(keepDays)
    keepDays = keepDays or DEFAULT_KEEP_DAYS
    
    local charData = addon.Database:GetCharData()
    if not charData or not charData.daily then
        return
    end
    
    local now = time()
    local cutoff = now - (keepDays * SECONDS_PER_DAY)
    local cutoffDate = date("%Y-%m-%d", cutoff)
    
    local removed = 0
    for dateKey, _ in pairs(charData.daily) do
        if dateKey < cutoffDate then
            charData.daily[dateKey] = nil
            removed = removed + 1
        end
    end
    
    if removed > 0 then
        print("TitanPerf: Cleaned " .. removed .. " old daily entries")
    end
end

-- ============================================================================
-- ВЫВОД ИНФОРМАЦИИ
-- ============================================================================

--[[
    Название: addon.DailyArchive.PrintDailySummary
    Назначение: Вывод дневной сводки в чат
    Параметры:
        - dateKey: string - ключ даты (опционально)
]]
function addon.DailyArchive:PrintDailySummary(dateKey)
    dateKey = dateKey or date("%Y-%m-%d")
    
    local daily = addon.Database:GetOrCreateDaily(dateKey)
    if not daily then
        return
    end
    
    -- Форматирование времени
    local hours = floor(daily.totalTime / 3600)
    local mins = floor((daily.totalTime % 3600) / 60)
    
    -- Конвертация золота из меди
    local gold = floor(daily.goldGained / COPPER_PER_GOLD)
    
    print("=== Daily Summary: " .. dateKey .. " ===")
    print("Stage: " .. tostring(daily.stage))
    print("Time: " .. hours .. "h " .. mins .. "m")
    print("XP: " .. daily.xpGained)
    print("Gold: " .. gold .. "g")
    print("Mobs: " .. daily.mobsKilled)
    print("Quests: " .. daily.questsCompleted)
    print("Deaths: " .. daily.deaths)
    print("Stuck: " .. daily.stuckCount)
    print("========================")
end
