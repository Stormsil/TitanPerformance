--[[
    ============================================================================
    Core/SessionLogic.lua - Чистые функции для работы с сессиями
    ============================================================================
    
    Бизнес-логика управления сессиями без побочных эффектов.
    Все функции чистые - результат зависит только от входных данных.
    
    ============================================================================
]]

local SessionLogic = {}

-- ============================================================================
-- СОЗДАНИЕ СЕССИЙ
-- ============================================================================

--- Создает новую сессию с начальными значениями
--- @param stage string стадия сессии
--- @param currentTime number текущий timestamp
--- @param playerData table данные игрока {level, xp, gold, professions}
--- @return table объект сессии
function SessionLogic.CreateNewSession(stage, currentTime, playerData)
    playerData = playerData or {}
    
    return {
        -- Идентификация
        stage = stage or "LEVELING",
        status = "active",
        
        -- Время
        startTime = currentTime,
        loginTime = currentTime,
        totalTime = 0,
        currentDate = date("%Y-%m-%d", currentTime),
        
        -- Уровень и XP
        startLevel = playerData.level or 1,
        startXP = playerData.xp or 0,
        gainedXP = 0,
        totalXP = 0,
        hourlyXPBaseline = 0,
        lastRecordedXP = playerData.xp or 0,
        
        -- Золото
        startGold = playerData.gold or 0,
        gainedGold = 0,
        lootedValue = 0,
        tradingWindows = {},
        
        -- Статистика
        mobsKilled = 0,
        questsCompleted = 0,
        deaths = 0,
        stuckCount = 0,
        
        -- Зоны
        zones = {},
        currentZone = nil,
        
        -- Профессии
        startProfessions = playerData.professions or {},
        professionPoints = {},
    }
end

--- Возобновляет существующую сессию
--- @param session table существующая сессия
--- @param currentTime number текущий timestamp
--- @return table обновленная сессия
function SessionLogic.ResumeSession(session, currentTime)
    if not session then
        return nil
    end
    
    -- Создаем копию чтобы не мутировать оригинал
    local resumed = SessionLogic.CopySession(session)
    
    resumed.status = "active"
    resumed.loginTime = currentTime
    
    return resumed
end

--- Приостанавливает сессию
--- @param session table активная сессия
--- @param currentTime number текущий timestamp
--- @return table приостановленная сессия
function SessionLogic.PauseSession(session, currentTime)
    if not session then
        return nil
    end
    
    local paused = SessionLogic.CopySession(session)
    
    -- Обновляем общее время
    local sessionDuration = currentTime - paused.loginTime
    paused.totalTime = paused.totalTime + sessionDuration
    paused.status = "paused"
    
    return paused
end

-- ============================================================================
-- ОБНОВЛЕНИЕ СЕССИИ
-- ============================================================================

--- Обновляет XP в сессии
--- @param session table сессия
--- @param currentXP number текущий XP
--- @param maxXP number максимальный XP для уровня
--- @return table результат {newSession, gained, leveledUp}
function SessionLogic.UpdateXP(session, currentXP, maxXP)
    if not session then
        return { success = false, error = "No session" }
    end
    
    currentXP = currentXP or 0
    local previousXP = session.lastRecordedXP or session.startXP or 0
    local gained = currentXP - previousXP
    
    -- Проверяем повышение уровня (XP уменьшился)
    local leveledUp = currentXP < previousXP
    
    local newSession = SessionLogic.CopySession(session)
    newSession.lastRecordedXP = currentXP
    
    if gained > 0 then
        newSession.gainedXP = newSession.gainedXP + gained
        newSession.totalXP = newSession.totalXP + gained
    end
    
    return {
        success = true,
        newSession = newSession,
        gained = gained,
        leveledUp = leveledUp,
    }
end

--- Обновляет золото в сессии
--- @param session table сессия
--- @param currentGold number текущее золото
--- @param isTrading boolean находимся ли в торговле
--- @return table результат {newSession, gained, tradingWindow}
function SessionLogic.UpdateGold(session, currentGold, isTrading)
    if not session then
        return { success = false, error = "No session" }
    end
    
    currentGold = currentGold or 0
    local newSession = SessionLogic.CopySession(session)
    
    -- Если в торговле - записываем окно
    if isTrading then
        local lastWindow = newSession.tradingWindows[#newSession.tradingWindows]
        if not lastWindow or lastWindow.endGold then
            -- Начинаем новое окно
            table.insert(newSession.tradingWindows, {
                startGold = currentGold,
                endGold = nil,
                delta = 0,
            })
        end
        
        return {
            success = true,
            newSession = newSession,
            gained = newSession.gainedGold,
            inTrading = true,
        }
    end
    
    -- Закрываем открытое торговое окно если есть
    local lastWindow = newSession.tradingWindows[#newSession.tradingWindows]
    if lastWindow and not lastWindow.endGold then
        lastWindow.endGold = currentGold
        lastWindow.delta = lastWindow.endGold - lastWindow.startGold
    end
    
    -- Рассчитываем чистое изменение золота
    local rawDelta = currentGold - session.startGold
    local tradingDelta = 0
    for _, window in ipairs(newSession.tradingWindows) do
        if window.delta then
            tradingDelta = tradingDelta + window.delta
        end
    end
    
    newSession.gainedGold = rawDelta - tradingDelta
    
    return {
        success = true,
        newSession = newSession,
        gained = newSession.gainedGold,
        inTrading = false,
    }
end

--- Добавляет убийство моба
--- @param session table сессия
--- @param mobName string имя моба (опционально)
--- @param zoneId number|string ID зоны (опционально)
--- @return table новая сессия
function SessionLogic.AddMobKill(session, mobName, zoneId)
    if not session then
        return nil
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.mobsKilled = newSession.mobsKilled + 1
    
    -- Обновляем статистику по зоне
    if zoneId then
        newSession.zones[zoneId] = newSession.zones[zoneId] or { mobs = 0, time = 0 }
        newSession.zones[zoneId].mobs = newSession.zones[zoneId].mobs + 1
    end
    
    return newSession
end

--- Добавляет выполненный квест
--- @param session table сессия
--- @param questId number|string ID квеста (опционально)
--- @param xpReward number награда XP (опционально)
--- @param goldReward number награда золота (опционально)
--- @return table новая сессия
function SessionLogic.AddQuest(session, questId, xpReward, goldReward)
    if not session then
        return nil
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.questsCompleted = newSession.questsCompleted + 1
    
    -- XP от квеста записывается отдельно если указан
    if xpReward and xpReward > 0 then
        newSession.gainedXP = newSession.gainedXP + xpReward
        newSession.totalXP = newSession.totalXP + xpReward
    end
    
    return newSession
end

--- Добавляет смерть
--- @param session table сессия
--- @param killer string имя убийцы (опционально)
--- @param zoneId number|string ID зоны (опционально)
--- @return table новая сессия
function SessionLogic.AddDeath(session, killer, zoneId)
    if not session then
        return nil
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.deaths = newSession.deaths + 1
    
    return newSession
end

--- Добавляет событие "застрял"
--- @param session table сессия
--- @param stuckType string тип застревания ("A" или "B")
--- @param duration number длительность в секундах
--- @return table новая сессия
function SessionLogic.AddStuck(session, stuckType, duration)
    if not session then
        return nil
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.stuckCount = newSession.stuckCount + 1
    
    return newSession
end

--- Добавляет стоимость добычи
--- @param session table сессия
--- @param value number стоимость в меди
--- @return table новая сессия
function SessionLogic.AddLootValue(session, value)
    if not session then
        return nil
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.lootedValue = newSession.lootedValue + (value or 0)
    
    return newSession
end

--- Обновляет текущую зону
--- @param session table сессия
--- @param zoneId number|string ID зоны
--- @param zoneName string название зоны
--- @return table новая сессия
function SessionLogic.UpdateZone(session, zoneId, zoneName)
    if not session then
        return nil
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.currentZone = zoneId
    
    -- Инициализируем статистику зоны если нужно
    if zoneId then
        newSession.zones[zoneId] = newSession.zones[zoneId] or {
            name = zoneName,
            mobs = 0,
            time = 0,
        }
    end
    
    return newSession
end

--- Обновляет время в зоне
--- @param session table сессия
--- @param zoneId number|string ID зоны
--- @param timeSpent number время в секундах
--- @return table новая сессия
function SessionLogic.AddZoneTime(session, zoneId, timeSpent)
    if not session or not zoneId then
        return session
    end
    
    local newSession = SessionLogic.CopySession(session)
    newSession.zones[zoneId] = newSession.zones[zoneId] or { mobs = 0, time = 0 }
    newSession.zones[zoneId].time = newSession.zones[zoneId].time + (timeSpent or 0)
    
    return newSession
end

-- ============================================================================
-- ПРОВЕРКИ И ВАЛИДАЦИЯ
-- ============================================================================

--- Проверяет, нужна ли архивация (смена дня)
--- @param session table сессия
--- @param currentDate string текущая дата "YYYY-MM-DD"
--- @return boolean true если нужна архивация
function SessionLogic.ShouldArchive(session, currentDate)
    if not session then
        return false
    end
    
    return session.currentDate ~= currentDate
end

--- Проверяет, активна ли сессия
--- @param session table сессия
--- @return boolean true если активна
function SessionLogic.IsActive(session)
    return session and session.status == "active"
end

--- Проверяет, приостановлена ли сессия
--- @param session table сессия
--- @return boolean true если приостановлена
function SessionLogic.IsPaused(session)
    return session and session.status == "paused"
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--- Создает глубокую копию сессии
--- @param session table исходная сессия
--- @return table копия сессии
function SessionLogic.CopySession(session)
    if not session then
        return nil
    end
    
    local copy = {}
    
    for key, value in pairs(session) do
        if type(value) == "table" then
            copy[key] = {}
            for k, v in pairs(value) do
                if type(v) == "table" then
                    copy[key][k] = {}
                    for kk, vv in pairs(v) do
                        copy[key][k][kk] = vv
                    end
                else
                    copy[key][k] = v
                end
            end
        else
            copy[key] = value
        end
    end
    
    return copy
end

--- Получает сводку сессии
--- @param session table сессия
--- @param currentTime number текущий timestamp
--- @return table сводка
function SessionLogic.GetSummary(session, currentTime)
    if not session then
        return nil
    end
    
    local duration = session.totalTime
    if session.status == "active" then
        duration = duration + (currentTime - session.loginTime)
    end
    
    return {
        stage = session.stage,
        status = session.status,
        duration = duration,
        startLevel = session.startLevel,
        gainedXP = session.gainedXP,
        gainedGold = session.gainedGold,
        lootedValue = session.lootedValue,
        mobsKilled = session.mobsKilled,
        questsCompleted = session.questsCompleted,
        deaths = session.deaths,
        stuckCount = session.stuckCount,
        zonesVisited = SessionLogic.CountZones(session),
    }
end

--- Подсчитывает количество посещенных зон
--- @param session table сессия
--- @return number количество зон
function SessionLogic.CountZones(session)
    if not session or not session.zones then
        return 0
    end
    
    local count = 0
    for _ in pairs(session.zones) do
        count = count + 1
    end
    
    return count
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_SessionLogic = SessionLogic

return SessionLogic
