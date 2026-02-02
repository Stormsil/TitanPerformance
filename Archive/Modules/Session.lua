--[[
    Название модуля: Session
    Назначение: Управление игровыми сессиями, отслеживание прогресса и статистики
    Зависимости: Database, DailyArchive
    
    Основные функции:
    - Init: Инициализация или возобновление сессии
    - Update: Обновление данных сессии
    - Pause: Приостановка сессии при выходе
    - AddMobKill: Добавление убийства моба
    - AddQuest: Добавление выполненного квеста
    - AddDeath: Добавление смерти
    - AddStuck: Добавление события "застрял"
    - AddLootValue: Добавление стоимости добычи
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Интервал обновления сессии (в секундах)
local UPDATE_INTERVAL = 5

-- Минимальное значение для отслеживания золота
local MIN_GOLD_TRACKING = 0

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.Session = {}

-- Локальные ссылки на функции WoW API
local time = time
local date = date
local floor = math.floor
local UnitLevel = UnitLevel
local UnitXP = UnitXP
local UnitXPMax = UnitXPMax
local GetMoney = GetMoney
local C_Map = C_Map
local C_Timer = C_Timer

-- Локальные переменные модуля
local updateTimer = nil
local lastValidGold = 0
local inTradingWindow = false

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

--[[
    Название: GetPlayerMapID
    Назначение: Получение ID текущей карты
    Возвращает: number - ID карты или 0
]]
local function GetPlayerMapID()
    if C_Map and C_Map.GetBestMapForUnit then
        local success, result = SafeCall(C_Map.GetBestMapForUnit, "player")
        return success and result or 0
    end
    return 0
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ СЕССИИ
-- ============================================================================

--[[
    Название: addon.Session.Init
    Назначение: Инициализация или возобновление игровой сессии
    Возвращает: table - объект сессии
    Примечания: Создает новую сессию или возобновляет существующую
]]
function addon.Session:Init()
    local session = addon.Database:GetCurrentSession()
    
    if not session then
        -- Создание новой сессии
        session = addon.Database:CreateNewSession()
        addon.Database:SaveCurrentSession(session)
        print("TitanPerf: New session started (" .. session.stage .. ")")
    else
        -- Возобновление существующей сессии
        session.status = "active"
        session.loginTime = time()
        
        -- Проверка смены даты
        local today = date("%Y-%m-%d")
        if session.currentDate ~= today then
            -- Архивация старой сессии и создание новой
            if addon.DailyArchive then
                SafeCall(addon.DailyArchive.ArchiveSession, addon.DailyArchive, session)
            end
            session = addon.Database:CreateNewSession()
            addon.Database:SaveCurrentSession(session)
            print("TitanPerf: New day - new session started")
        else
            print("TitanPerf: Session resumed (" .. session.stage .. ")")
        end
    end
    
    -- Инициализация полей отслеживания XP (для миграции существующих сессий)
    session.totalXP = session.totalXP or 0
    session.hourlyXPBaseline = session.hourlyXPBaseline or 0
    session.lastRecordedXP = session.lastRecordedXP or (session.startXP or UnitXP("player"))
    
    -- Инициализация отслеживания золота
    lastValidGold = GetMoney()
    inTradingWindow = false
    
    -- Запуск таймера обновления
    self:StartUpdateTimer()
    
    return session
end

--[[
    Название: addon.Session.StartUpdateTimer
    Назначение: Запуск таймера периодического обновления
]]
function addon.Session:StartUpdateTimer()
    if updateTimer then
        updateTimer:Cancel()
    end
    
    updateTimer = C_Timer.NewTicker(UPDATE_INTERVAL, function()
        SafeCall(self.Update, self)
    end)
end

--[[
    Название: addon.Session.StopUpdateTimer
    Назначение: Остановка таймера обновления
]]
function addon.Session:StopUpdateTimer()
    if updateTimer then
        updateTimer:Cancel()
        updateTimer = nil
    end
end

-- ============================================================================
-- ОТСЛЕЖИВАНИЕ ЗОЛОТА
-- ============================================================================

--[[
    Название: addon.Session.IsGoldTrackingPaused
    Назначение: Проверка, следует ли приостановить отслеживание золота
    Возвращает: boolean - true если отслеживание приостановлено
    Примечания: Проверяет открытые торговые окна
]]
function addon.Session:IsGoldTrackingPaused()
    if addon.EventTracker and addon.EventTracker.IsValidForGoldTracking then
        local success, result = SafeCall(addon.EventTracker.IsValidForGoldTracking, addon.EventTracker)
        return success and not result
    end
    return false
end

--[[
    Название: addon.Session.UpdateGoldTracking
    Назначение: Обновление отслеживания золота с учетом торговых окон
    Примечания: Игнорирует изменения золота при открытых торговых окнах
]]
function addon.Session:UpdateGoldTracking()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local currentGold = GetMoney()
    local isTrading = self:IsGoldTrackingPaused()
    
    if isTrading then
        -- Торговое окно открыто - не обновляем значения
        inTradingWindow = true
        return
    end
    
    -- Если только что закрыли торговое окно, обновляем базовое значение
    if inTradingWindow then
        inTradingWindow = false
        lastValidGold = currentGold
        session.startGold = currentGold
        return
    end
    
    -- Обычное отслеживание золота
    local goldDiff = currentGold - (lastValidGold or session.startGold)
    
    -- Обработка депозита в банк (отрицательная разница)
    if goldDiff < 0 then
        -- Золото положено в банк или потрачено у торговца
        session.startGold = currentGold
        lastValidGold = currentGold
    else
        -- Положительное изменение - обновляем отслеживание
        lastValidGold = currentGold
    end
    
    -- Расчет полученного золота (никогда не отрицательный)
    local totalDiff = currentGold - session.startGold
    session.gainedGold = math.max(MIN_GOLD_TRACKING, totalDiff)
end

-- ============================================================================
-- ОБНОВЛЕНИЕ СЕССИИ
-- ============================================================================

--[[
    Название: addon.Session.Update
    Назначение: Основное обновление данных сессии
    Примечания: Вызывается периодически таймером
]]
function addon.Session:Update()
    local session = addon.Database:GetCurrentSession()
    if not session or session.status ~= "active" then
        return
    end
    
    local currentXP = UnitXP("player")
    local currentLevel = UnitLevel("player")
    
    -- Инициализация полей отслеживания XP
    session.totalXP = session.totalXP or 0
    session.hourlyXPBaseline = session.hourlyXPBaseline or 0
    session.lastRecordedXP = session.lastRecordedXP or (session.startXP or 0)
    
    -- Обнаружение повышения уровня
    if currentLevel > session.startLevel then
        self:ArchiveXPBeforeLevelUp()
        self:HandleLevelUp(currentLevel)
        return
    end
    
    -- Расчет дельты XP с момента последнего обновления
    local xpDelta = currentXP - session.lastRecordedXP
    
    -- Обновление общего XP
    if xpDelta > 0 then
        session.totalXP = session.totalXP + xpDelta
        self:UpdateHourlyXP(xpDelta)
    end
    
    -- Обновление последнего записанного XP
    session.lastRecordedXP = currentXP
    
    -- Обновление полученного XP для текущего уровня
    session.gainedXP = currentXP - session.startXP
    
    -- Обновление отслеживания золота
    self:UpdateGoldTracking()
    
    -- Расчет длительности сессии
    local now = time()
    local currentSessionTime = now - session.loginTime
    session.totalTime = session.totalTime + currentSessionTime
    session.loginTime = now
    
    -- Обновление зоны
    self:UpdateZoneTracking()
    
    -- Обновление почасовой статистики
    self:UpdateHourlyStats()
    
    -- Обновление общего времени игры персонажа
    local charData = addon.Database:GetCharData()
    if charData then
        charData.character.totalPlayTime = charData.character.totalPlayTime + UPDATE_INTERVAL
    end
    
    -- Сохранение сессии
    addon.Database:SaveCurrentSession(session)
end

--[[
    Название: addon.Session.UpdateZoneTracking
    Назначение: Обновление отслеживания зоны
]]
function addon.Session:UpdateZoneTracking()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local currentZone = GetPlayerMapID()
    if currentZone ~= session.currentZone then
        -- Смена зоны - обновляем статистику
        local now = time()
        local timeInZone = now - session.zoneEnterTime
        
        SafeCall(addon.Database.UpdateZoneStats, addon.Database, session.currentZone, { time = timeInZone })
        
        -- Переключение на новую зону
        session.currentZone = currentZone
        session.zoneEnterTime = now
    end
end

-- ============================================================================
-- ОБРАБОТКА ПОВЫШЕНИЯ УРОВНЯ
-- ============================================================================

--[[
    Название: addon.Session.ArchiveXPBeforeLevelUp
    Назначение: Архивация XP перед повышением уровня
    Примечания: Предотвращает потерю XP при сбросе
]]
function addon.Session:ArchiveXPBeforeLevelUp()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    local currentLevel = UnitLevel("player")
    local previousLevel = session.startLevel
    
    -- Создание записи для текущего часа если отсутствует
    if not daily.hourly[currentHour] then
        daily.hourly[currentHour] = {
            time = 0,
            deaths = 0,
            xp = 0,
            gold = 0,
            mobs = 0,
            quests = 0,
            stuck = 0,
            level = previousLevel,
            stage = session.stage or "LEVELING",
            professions = {},
            gph = 0,
        }
    end
    
    -- Расчет оставшегося XP до максимума для текущего уровня
    local maxXP = UnitXPMax("player")
    local xpToMax = maxXP - session.lastRecordedXP
    
    -- Добавление оставшегося XP в почасовую запись перед сбросом
    if xpToMax > 0 then
        daily.hourly[currentHour].xp = (daily.hourly[currentHour].xp or 0) + xpToMax
    end
    
    -- Отметка часа как имеющего переход уровня
    daily.hourly[currentHour].hadLevelUp = true
    daily.hourly[currentHour].levelUpFrom = previousLevel
    daily.hourly[currentHour].levelUpTo = currentLevel
end

--[[
    Название: addon.Session.HandleLevelUp
    Назначение: Обработка повышения уровня
    Параметры:
        - newLevel: number - новый уровень персонажа
]]
function addon.Session:HandleLevelUp(newLevel)
    local session = addon.Database:GetCurrentSession()
    local charData = addon.Database:GetCharData()
    if not session or not charData then
        return
    end
    
    local oldLevel = session.startLevel
    local now = time()
    
    -- Запись прогресса для предыдущего уровня
    charData.character.levelProgress[oldLevel] = {
        duration = session.totalTime,
        xpGained = session.gainedXP,
        mobsKilled = session.mobsKilled,
        questsCompleted = session.questsCompleted,
        deaths = session.deaths,
        stuckCount = session.stuckCount,
        zones = {},
    }
    
    -- Обновление статистики по уровням
    charData.character.levelStats.mobs[oldLevel] = session.mobsKilled
    charData.character.levelStats.quests[oldLevel] = session.questsCompleted
    
    -- Обновление статистики стадии
    local stageStats = charData.statsByStage[session.stage]
    if stageStats then
        stageStats.levelTime[oldLevel] = session.totalTime
        stageStats.totalXP = (stageStats.totalXP or 0) + session.gainedXP
    end
    
    -- Добавление события
    SafeCall(addon.Database.AddEvent, addon.Database, "levelup", { from = oldLevel, to = newLevel })
    
    -- Сброс сессии для нового уровня
    session.startLevel = newLevel
    session.startXP = UnitXP("player")
    session.lastRecordedXP = session.startXP
    session.totalTime = 0
    session.gainedXP = 0
    session.mobsKilled = 0
    session.questsCompleted = 0
    session.deaths = 0
    session.stuckCount = 0
    
    print("TitanPerf: Level up! " .. oldLevel .. " -> " .. newLevel)
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

--[[
    Название: addon.Session.UpdateHourlyStats
    Назначение: Обновление почасовой статистики
]]
function addon.Session:UpdateHourlyStats()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    local currentStage = session.stage or "LEVELING"
    local currentLevel = UnitLevel("player")
    
    if not daily.hourly[currentHour] then
        daily.hourly[currentHour] = {
            time = 0,
            deaths = 0,
            xp = 0,
            gold = 0,
            mobs = 0,
            quests = 0,
            stuck = 0,
            level = currentLevel,
            stage = currentStage,
            professions = {},
            gph = 0,
            xph = 0,
        }
    end
    
    -- Обновление стадии и уровня
    daily.hourly[currentHour].stage = currentStage
    daily.hourly[currentHour].level = currentLevel
    
    -- Расчет GPH и XPH для текущего часа
    local hourData = daily.hourly[currentHour]
    if hourData.time > 0 then
        hourData.gph = floor((hourData.gold or 0) / (hourData.time / 3600))
        hourData.xph = floor((hourData.xp or 0) / (hourData.time / 3600))
    end
    
    daily.hourly[currentHour].time = daily.hourly[currentHour].time + UPDATE_INTERVAL
end

--[[
    Название: addon.Session.UpdateHourlyXP
    Назначение: Обновление почасового XP
    Параметры:
        - xpAmount: number - количество полученного XP
]]
function addon.Session:UpdateHourlyXP(xpAmount)
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    if daily.hourly[currentHour] then
        daily.hourly[currentHour].xp = (daily.hourly[currentHour].xp or 0) + xpAmount
    end
end

--[[
    Название: addon.Session.UpdateHourlyGold
    Назначение: Обновление почасового золота
    Параметры:
        - goldAmount: number - количество полученного золота (в меди)
]]
function addon.Session:UpdateHourlyGold(goldAmount)
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    -- Не отслеживаем золото из торговых окон
    if self:IsGoldTrackingPaused() then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    if daily.hourly[currentHour] then
        daily.hourly[currentHour].gold = (daily.hourly[currentHour].gold or 0) + goldAmount
    end
end

--[[
    Название: addon.Session.UpdateHourlyDeath
    Назначение: Обновление почасовых смертей
]]
function addon.Session:UpdateHourlyDeath()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    if daily.hourly[currentHour] then
        daily.hourly[currentHour].deaths = (daily.hourly[currentHour].deaths or 0) + 1
    end
end

--[[
    Название: addon.Session.UpdateHourlyQuest
    Назначение: Обновление почасовых квестов
]]
function addon.Session:UpdateHourlyQuest()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    if daily.hourly[currentHour] then
        daily.hourly[currentHour].quests = (daily.hourly[currentHour].quests or 0) + 1
    end
end

--[[
    Название: addon.Session.UpdateHourlyStuck
    Назначение: Обновление почасовых событий "застрял"
]]
function addon.Session:UpdateHourlyStuck()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    if daily.hourly[currentHour] then
        daily.hourly[currentHour].stuck = (daily.hourly[currentHour].stuck or 0) + 1
    end
end

--[[
    Название: addon.Session.UpdateHourlyMob
    Назначение: Обновление почасовых убийств мобов
]]
function addon.Session:UpdateHourlyMob()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if not daily then
        return
    end
    
    local currentHour = tonumber(date("%H"))
    if daily.hourly[currentHour] then
        daily.hourly[currentHour].mobs = (daily.hourly[currentHour].mobs or 0) + 1
    end
end

-- ============================================================================
-- УПРАВЛЕНИЕ СЕССИЕЙ
-- ============================================================================

--[[
    Название: addon.Session.Pause
    Назначение: Приостановка сессии при выходе
]]
function addon.Session:Pause()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    -- Финальное обновление
    self:Update()
    
    -- Обновление времени в зоне
    local now = time()
    local timeInZone = now - session.zoneEnterTime
    SafeCall(addon.Database.UpdateZoneStats, addon.Database, session.currentZone, { time = timeInZone })
    
    session.status = "paused"
    addon.Database:SaveCurrentSession(session)
    
    self:StopUpdateTimer()
    
    print("TitanPerf: Session paused")
end

--[[
    Название: addon.Session.Resume
    Назначение: Возобновление сессии при входе
    Возвращает: table - объект сессии
]]
function addon.Session:Resume()
    return self:Init()
end

--[[
    Название: addon.Session.GetDuration
    Назначение: Получение длительности сессии
    Возвращает: number - длительность в секундах
]]
function addon.Session:GetDuration()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return 0
    end
    
    local currentSessionTime = time() - session.loginTime
    return session.totalTime + currentSessionTime
end

--[[
    Название: addon.Session.GetGPH
    Назначение: Получение золота в час для сессии
    Возвращает: number - GPH (золото в час)
]]
function addon.Session:GetGPH()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return 0
    end
    
    local duration = self:GetDuration()
    if duration == 0 then
        return 0
    end
    
    local totalGold = session.gainedGold + session.lootedValue
    return floor(totalGold / (duration / 3600))
end

-- ============================================================================
-- ДОБАВЛЕНИЕ СОБЫТИЙ
-- ============================================================================

--[[
    Название: addon.Session.AddMobKill
    Назначение: Добавление убийства моба
    Параметры:
        - mobName: string - имя убитого моба
]]
function addon.Session:AddMobKill(mobName)
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    session.mobsKilled = session.mobsKilled + 1
    
    -- Отслеживание убитых мобов по имени
    if not session.killedMobs then
        session.killedMobs = {}
    end
    if mobName then
        session.killedMobs[mobName] = (session.killedMobs[mobName] or 0) + 1
    end
    
    addon.Database:SaveCurrentSession(session)
    
    -- Обновление дневной статистики
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if daily then
        daily.mobsKilled = daily.mobsKilled + 1
    end
    
    -- Обновление статистики по уровням
    local charData = addon.Database:GetCharData()
    if charData then
        local level = UnitLevel("player")
        charData.character.levelStats.mobs[level] = (charData.character.levelStats.mobs[level] or 0) + 1
    end
    
    -- Обновление статистики по зонам
    local mapID = GetPlayerMapID()
    SafeCall(addon.Database.UpdateZoneStats, addon.Database, mapID, { mobsKilled = 1 })
    
    -- Обновление почасовой статистики
    self:UpdateHourlyMob()
end

--[[
    Название: addon.Session.AddQuest
    Назначение: Добавление выполненного квеста
]]
function addon.Session:AddQuest()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    session.questsCompleted = session.questsCompleted + 1
    addon.Database:SaveCurrentSession(session)
    
    -- Обновление дневной статистики
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if daily then
        daily.questsCompleted = daily.questsCompleted + 1
    end
    
    -- Обновление статистики по уровням
    local charData = addon.Database:GetCharData()
    if charData then
        local level = UnitLevel("player")
        charData.character.levelStats.quests[level] = (charData.character.levelStats.quests[level] or 0) + 1
    end
    
    -- Обновление почасовой статистики
    self:UpdateHourlyQuest()
    
    -- Добавление события
    SafeCall(addon.Database.AddEvent, addon.Database, "quest", { id = 0 })
end

--[[
    Название: addon.Session.AddDeath
    Назначение: Добавление смерти
    Параметры:
        - deathInfo: table - информация о смерти { type, name }
]]
function addon.Session:AddDeath(deathInfo)
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    session.deaths = session.deaths + 1
    addon.Database:SaveCurrentSession(session)
    
    local level = UnitLevel("player")
    local mapID = GetPlayerMapID()
    
    -- Значения по умолчанию
    deathInfo = deathInfo or { type = "unknown", name = "Unknown" }
    
    -- Обновление дневной статистики
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if daily then
        daily.deaths = daily.deaths + 1
    end
    
    -- Обновление статистики по уровням
    local charData = addon.Database:GetCharData()
    if charData then
        charData.character.levelStats.deaths[level] = (charData.character.levelStats.deaths[level] or 0) + 1
    end
    
    -- Обновление статистики по зонам
    SafeCall(addon.Database.UpdateZoneStats, addon.Database, mapID, { deaths = 1 })
    
    -- Обновление статистики стадии
    if charData then
        local stageStats = charData.statsByStage[session.stage]
        if stageStats then
            stageStats.totalDeaths = stageStats.totalDeaths + 1
            stageStats.deathsByLevel[level] = (stageStats.deathsByLevel[level] or 0) + 1
            stageStats.deathsByZone[mapID] = (stageStats.deathsByZone[mapID] or 0) + 1
        end
    end
    
    -- Обновление почасовой статистики
    self:UpdateHourlyDeath()
    
    -- Добавление события
    SafeCall(addon.Database.AddEvent, addon.Database, "death", {
        killerType = deathInfo.type,
        killerName = deathInfo.name,
    })
end

--[[
    Название: addon.Session.AddStuck
    Назначение: Добавление события "застрял"
    Параметры:
        - duration: number - длительность застревания в секундах
]]
function addon.Session:AddStuck(duration)
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    session.stuckCount = session.stuckCount + 1
    addon.Database:SaveCurrentSession(session)
    
    local level = UnitLevel("player")
    local mapID = GetPlayerMapID()
    
    -- Обновление дневной статистики
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if daily then
        daily.stuckCount = daily.stuckCount + 1
    end
    
    -- Обновление статистики по уровням
    local charData = addon.Database:GetCharData()
    if charData then
        charData.character.levelStats.stuck[level] = (charData.character.levelStats.stuck[level] or 0) + 1
    end
    
    -- Обновление статистики по зонам
    SafeCall(addon.Database.UpdateZoneStats, addon.Database, mapID, { stuck = 1 })
    
    -- Обновление статистики стадии
    if charData then
        local stageStats = charData.statsByStage[session.stage]
        if stageStats then
            stageStats.totalStuck = stageStats.totalStuck + 1
            stageStats.stuckByLevel[level] = (stageStats.stuckByLevel[level] or 0) + 1
            stageStats.stuckByZone[mapID] = (stageStats.stuckByZone[mapID] or 0) + 1
        end
    end
    
    -- Обновление почасовой статистики
    self:UpdateHourlyStuck()
    
    -- Добавление события
    SafeCall(addon.Database.AddEvent, addon.Database, "stuck", { duration = duration or 15 })
end

--[[
    Название: addon.Session.AddLootValue
    Назначение: Добавление стоимости добычи
    Параметры:
        - value: number - стоимость в меди
    Примечания: Не отслеживает если открыто торговое окно
]]
function addon.Session:AddLootValue(value)
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    -- Не отслеживаем стоимость добычи при открытых торговых окнах
    if self:IsGoldTrackingPaused() then
        return
    end
    
    -- Значение в меди
    session.lootedValue = session.lootedValue + value
    addon.Database:SaveCurrentSession(session)
    
    -- Обновление дневной статистики
    local daily = addon.Database:GetOrCreateDaily(session.currentDate)
    if daily then
        daily.goldGained = daily.goldGained + value
    end
    
    -- Обновление почасового золота
    self:UpdateHourlyGold(value)
end
