--[[
    ============================================================================
    Core/StuckDetector.lua - Чистые функции для детекции застревания
    ============================================================================
    
    Алгоритмы обнаружения застревания без побочных эффектов.
    Можно тестировать без WoW, передавая координаты и время.
    
    ============================================================================
]]

local StuckDetector = {}

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

StuckDetector.THRESHOLDS = {
    -- Вариант A: Движется, но не продвигается
    A = {
        TIME = 20,           -- секунд
        PROGRESS_DISTANCE = 0.016,  -- минимальное движение
    },
    -- Вариант B: Стоит на месте
    B = {
        TIME = 300,          -- секунд (5 минут)
    },
}

-- ============================================================================
-- СОСТОЯНИЕ ДЕТЕКТОРА
-- ============================================================================

--- Создает начальное состояние детектора
--- @return table состояние
function StuckDetector.CreateState()
    return {
        -- Вариант A: Anchor-based
        anchorX = 0,
        anchorY = 0,
        timerA = 0,
        isStuckA = false,
        
        -- Вариант B: Stationary
        lastPosX = 0,
        lastPosY = 0,
        timerB = 0,
        isStuckB = false,
        isStationary = false,
        
        -- Общее
        isStuck = false,
        lastCheckTime = 0,
    }
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_StuckDetector = StuckDetector

-- ============================================================================
-- АЛГОРИТМ A: ДВИЖЕТСЯ, НО НЕ ПРОДВИГАЕТСЯ
-- ============================================================================

--- Обновляет состояние детектора A
--- @param state table текущее состояние
--- @param posX number текущая X координата
--- @param posY number текущая Y координата
--- @param speed number текущая скорость
--- @param deltaTime number время с последнего обновления
--- @return table новое состояние
function StuckDetector.UpdateVariantA(state, posX, posY, speed, deltaTime)
    state = state or StuckDetector.CreateState()
    
    local newState = StuckDetector.CopyState(state)
    
    -- Если движемся - обновляем anchor
    if speed > 0 then
        -- Проверяем отошли ли достаточно далеко от anchor
        local dist = StuckDetector.CalculateDistance(posX, posY, newState.anchorX, newState.anchorY)
        
        if dist >= StuckDetector.THRESHOLDS.A.PROGRESS_DISTANCE then
            -- Достаточно продвинулись - сбрасываем таймер
            newState.anchorX = posX
            newState.anchorY = posY
            newState.timerA = 0
            newState.isStuckA = false
        else
            -- Движемся, но не продвигаемся - увеличиваем таймер
            newState.timerA = newState.timerA + deltaTime
            newState.isStuckA = newState.timerA >= StuckDetector.THRESHOLDS.A.TIME
        end
    else
        -- Не движемся - сбрасываем таймер A
        newState.timerA = 0
        newState.isStuckA = false
    end
    
    return newState
end

-- ============================================================================
-- АЛГОРИТМ B: СТОИТ НА МЕСТЕ
-- ============================================================================

--- Обновляет состояние детектора B
--- @param state table текущее состояние
--- @param posX number текущая X координата
--- @param posY number текущая Y координата
--- @param speed number текущая скорость
--- @param deltaTime number время с последнего обновления
--- @return table новое состояние
function StuckDetector.UpdateVariantB(state, posX, posY, speed, deltaTime)
    state = state or StuckDetector.CreateState()
    
    local newState = StuckDetector.CopyState(state)
    
    -- Проверяем, изменилась ли позиция
    local posChanged = (posX ~= newState.lastPosX) or (posY ~= newState.lastPosY)
    
    if speed == 0 and not posChanged then
        -- Стоим на месте
        if not newState.isStationary then
            -- Только что остановились - запоминаем позицию
            newState.isStationary = true
        end
        
        -- Увеличиваем таймер
        newState.timerB = newState.timerB + deltaTime
        newState.isStuckB = newState.timerB >= StuckDetector.THRESHOLDS.B.TIME
    else
        -- Движемся или позиция изменилась
        newState.isStationary = false
        newState.timerB = 0
        newState.isStuckB = false
        newState.lastPosX = posX
        newState.lastPosY = posY
    end
    
    return newState
end

-- ============================================================================
-- ОБЩИЙ АЛГОРИТМ
-- ============================================================================

--- Обновляет детектор полностью (оба варианта)
--- @param state table текущее состояние
--- @param posX number текущая X координата
--- @param posY number текущая Y координата
--- @param speed number текущая скорость
--- @param currentTime number текущее время
--- @return table результат {newState, isStuck, stuckType}
function StuckDetector.Update(state, posX, posY, speed, currentTime)
    state = state or StuckDetector.CreateState()
    
    -- Рассчитываем delta time
    local deltaTime = currentTime - state.lastCheckTime
    if deltaTime < 0 then
        deltaTime = 0
    end
    
    -- Обновляем оба варианта
    local newState = StuckDetector.UpdateVariantA(state, posX, posY, speed, deltaTime)
    newState = StuckDetector.UpdateVariantB(newState, posX, posY, speed, deltaTime)
    
    newState.lastCheckTime = currentTime
    
    -- Определяем общее состояние
    newState.isStuck = newState.isStuckA or newState.isStuckB
    
    local stuckType = nil
    if newState.isStuckA then
        stuckType = "A"
    elseif newState.isStuckB then
        stuckType = "B"
    end
    
    return {
        newState = newState,
        isStuck = newState.isStuck,
        stuckType = stuckType,
        timerA = newState.timerA,
        timerB = newState.timerB,
    }
end

--- Проверяет, застрял ли персонаж
--- @param state table состояние детектора
--- @return boolean true если застрял
function StuckDetector.IsStuck(state)
    return state and state.isStuck or false
end

--- Получает тип застревания
--- @param state table состояние детектора
--- @return string|nil "A", "B" или nil
function StuckDetector.GetStuckType(state)
    if not state then
        return nil
    end
    
    if state.isStuckA then
        return "A"
    elseif state.isStuckB then
        return "B"
    end
    
    return nil
end

--- Получает время до срабатывания детекции
--- @param state table состояние детектора
--- @return table {variantA, variantB} оставшееся время для каждого варианта
function StuckDetector.GetTimeUntilStuck(state)
    if not state then
        return { variantA = nil, variantB = nil }
    end
    
    local timeA = nil
    if not state.isStuckA then
        timeA = math.max(0, StuckDetector.THRESHOLDS.A.TIME - state.timerA)
    end
    
    local timeB = nil
    if not state.isStuckB then
        timeB = math.max(0, StuckDetector.THRESHOLDS.B.TIME - state.timerB)
    end
    
    return {
        variantA = timeA,
        variantB = timeB,
    }
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--- Рассчитывает расстояние между двумя точками
--- @param x1 number X1
--- @param y1 number Y1
--- @param x2 number X2
--- @param y2 number Y2
--- @return number расстояние
function StuckDetector.CalculateDistance(x1, y1, x2, y2)
    local dx = (x2 or 0) - (x1 or 0)
    local dy = (y2 or 0) - (y1 or 0)
    return math.sqrt(dx * dx + dy * dy)
end

--- Создает копию состояния
--- @param state table исходное состояние
--- @return table копия
function StuckDetector.CopyState(state)
    if not state then
        return StuckDetector.CreateState()
    end
    
    return {
        anchorX = state.anchorX,
        anchorY = state.anchorY,
        timerA = state.timerA,
        isStuckA = state.isStuckA,
        lastPosX = state.lastPosX,
        lastPosY = state.lastPosY,
        timerB = state.timerB,
        isStuckB = state.isStuckB,
        isStationary = state.isStationary,
        isStuck = state.isStuck,
        lastCheckTime = state.lastCheckTime,
    }
end

--- Сбрасывает состояние детектора
--- @return table сброшенное состояние
function StuckDetector.Reset()
    return StuckDetector.CreateState()
end

--- Сбрасывает только флаг застревания (после обработки)
--- @param state table текущее состояние
--- @return table обновленное состояние
function StuckDetector.ClearStuckFlag(state)
    local newState = StuckDetector.CopyState(state)
    newState.isStuck = false
    newState.isStuckA = false
    newState.isStuckB = false
    newState.timerA = 0
    newState.timerB = 0
    return newState
end

-- ============================================================================
-- КОНФИГУРАЦИЯ
-- ============================================================================

--- Устанавливает пороги для варианта A
--- @param time number время в секундах
--- @param distance number минимальное расстояние
function StuckDetector.SetThresholdsA(time, distance)
    StuckDetector.THRESHOLDS.A.TIME = time or StuckDetector.THRESHOLDS.A.TIME
    StuckDetector.THRESHOLDS.A.PROGRESS_DISTANCE = distance or StuckDetector.THRESHOLDS.A.PROGRESS_DISTANCE
end

--- Устанавливает порог для варианта B
--- @param time number время в секундах
function StuckDetector.SetThresholdsB(time)
    StuckDetector.THRESHOLDS.B.TIME = time or StuckDetector.THRESHOLDS.B.TIME
end

--- Получает текущие пороги
--- @return table текущие пороги
function StuckDetector.GetThresholds()
    return {
        A = {
            time = StuckDetector.THRESHOLDS.A.TIME,
            distance = StuckDetector.THRESHOLDS.A.PROGRESS_DISTANCE,
        },
        B = {
            time = StuckDetector.THRESHOLDS.B.TIME,
        },
    }
end

return StuckDetector
