--[[
    ============================================================================
    Core/StageLogic.lua - Чистые функции для работы со стадиями
    ============================================================================
    
    Бизнес-логика управления стадиями игры без побочных эффектов.
    ============================================================================
]]

local Constants = _G.TitanPerformanceV7_Core_Constants
local StageLogic = {}

-- ============================================================================
-- ОПРЕДЕЛЕНИЕ СТАДИЙ
-- ============================================================================

--- Проверяет, является ли стадия валидной
--- @param stage string идентификатор стадии
--- @return boolean true если валидна
function StageLogic.IsValidStage(stage)
    return Constants.STAGES[stage] ~= nil
end

--- Получает список всех стадий
--- @return table массив идентификаторов стадий
function StageLogic.GetAllStages()
    return Constants.STAGE_LIST
end

--- Получает информацию о стадии
--- @param stage string идентификатор стадии
--- @return table|nil информация о стадии
function StageLogic.GetStageInfo(stage)
    return Constants.STAGES[stage]
end

--- Проверяет, отслеживается ли стадия
--- @param stage string идентификатор стадии
--- @return boolean true если отслеживается
function StageLogic.IsTracked(stage)
    local info = Constants.STAGES[stage]
    return info and info.track or false
end

--- Получает список метрик для стадии
--- @param stage string идентификатор стадии
--- @return table массив метрик
function StageLogic.GetMetrics(stage)
    local info = Constants.STAGES[stage]
    return info and info.metrics or {}
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_StageLogic = StageLogic

-- ============================================================================
-- АВТО-ПЕРЕКЛЮЧЕНИЕ СТАДИЙ
-- ============================================================================

--- Определяет, нужно ли переключать стадию
--- @param currentStage string текущая стадия
--- @param playerLevel number уровень игрока
--- @param maxLevel number максимальный уровень
--- @param professions table информация о профессиях {name = rank}
--- @param autoStageEnabled boolean включено ли авто-переключение
--- @return table результат {shouldSwitch, newStage, reason}
function StageLogic.CheckAutoSwitch(currentStage, playerLevel, maxLevel, professions, autoStageEnabled)
    -- Если авто-переключение выключено - ничего не делаем
    if not autoStageEnabled then
        return {
            shouldSwitch = false,
            newStage = currentStage,
            reason = "Auto-switch disabled",
        }
    end
    
    -- LEVELING -> PROFESSIONS
    if currentStage == "LEVELING" then
        if playerLevel >= maxLevel then
            return {
                shouldSwitch = true,
                newStage = "PROFESSIONS",
                reason = "Max level reached",
            }
        end
    end
    
    -- PROFESSIONS -> FARMING
    if currentStage == "PROFESSIONS" then
        if StageLogic.AreAllProfessionsMaxed(professions, maxLevel) then
            return {
                shouldSwitch = true,
                newStage = "FARMING",
                reason = "All professions maxed",
            }
        end
    end
    
    -- FARMING остается FARMING
    -- IDLE остается IDLE
    
    return {
        shouldSwitch = false,
        newStage = currentStage,
        reason = "No switch needed",
    }
end

--- Проверяет, все ли профессии на максимуме
--- @param professions table {name = rank}
--- @param maxLevel number максимальный уровень (для определения макс. скилла)
--- @return boolean true если все на максимуме
function StageLogic.AreAllProfessionsMaxed(professions, maxLevel)
    if not professions then
        return true  -- Нет профессий = считаем что "все" максимизированы
    end
    
    -- Определяем максимальный скилл для текущей версии игры
    local maxSkill = StageLogic.GetMaxProfessionSkill(maxLevel)
    
    local count = 0
    for name, rank in pairs(professions) do
        if Constants.IsMainProfession(name) then
            count = count + 1
            if rank < maxSkill then
                return false
            end
        end
    end
    
    -- Если есть хотя бы одна профессия и все на максимуме
    return count > 0
end

--- Определяет максимальный скилл профессии для уровня игрока
--- @param playerLevel number уровень игрока
--- @return number максимальный скилл
function StageLogic.GetMaxProfessionSkill(playerLevel)
    -- Упрощенная логика - можно расширить
    if playerLevel >= 80 then
        return Constants.PROFESSIONS.MAX_SKILL.TWW or 300
    elseif playerLevel >= 70 then
        return Constants.PROFESSIONS.MAX_SKILL.DRAGONFLIGHT or 100
    elseif playerLevel >= 60 then
        return Constants.PROFESSIONS.MAX_SKILL.SHADOWLANDS or 150
    elseif playerLevel >= 50 then
        return Constants.PROFESSIONS.MAX_SKILL.BFA or 175
    elseif playerLevel >= 40 then
        return Constants.PROFESSIONS.MAX_SKILL.LEGION or 800
    else
        return Constants.PROFESSIONS.MAX_SKILL.CLASSIC or 300
    end
end

-- ============================================================================
-- ПЕРЕКЛЮЧЕНИЕ СТАДИЙ
-- ============================================================================

--- Создает результат переключения стадии
--- @param fromStage string исходная стадия
--- @param toStage string целевая стадия
--- @param force boolean принудительное переключение
--- @return table результат {success, message, archiveRequired}
function StageLogic.CreateStageTransition(fromStage, toStage, force)
    -- Проверяем валидность стадий
    if not StageLogic.IsValidStage(toStage) then
        return {
            success = false,
            message = "Invalid target stage: " .. tostring(toStage),
            archiveRequired = false,
        }
    end
    
    -- Если та же стадия и не force
    if fromStage == toStage and not force then
        return {
            success = false,
            message = "Already in stage: " .. toStage,
            archiveRequired = false,
        }
    end
    
    return {
        success = true,
        message = string.format("Stage transition: %s -> %s", fromStage or "none", toStage),
        archiveRequired = fromStage ~= nil,  -- Архивация нужна если была предыдущая стадия
        fromStage = fromStage,
        toStage = toStage,
    }
end

--- Проверяет, можно ли переключиться на стадию
--- @param targetStage string целевая стадия
--- @param playerLevel number уровень игрока
--- @param maxLevel number максимальный уровень
--- @return table результат {allowed, reason}
function StageLogic.CanSwitchToStage(targetStage, playerLevel, maxLevel)
    if not StageLogic.IsValidStage(targetStage) then
        return {
            allowed = false,
            reason = "Invalid stage",
        }
    end
    
    -- LEVELING доступен всегда
    if targetStage == "LEVELING" then
        return {
            allowed = true,
            reason = "Always allowed",
        }
    end
    
    -- PROFESSIONS доступен с максимального уровня
    if targetStage == "PROFESSIONS" then
        if playerLevel >= maxLevel then
            return {
                allowed = true,
                reason = "Max level reached",
            }
        else
            return {
                allowed = false,
                reason = "Requires max level",
            }
        end
    end
    
    -- FARMING доступен с максимального уровня
    if targetStage == "FARMING" then
        if playerLevel >= maxLevel then
            return {
                allowed = true,
                reason = "Max level reached",
            }
        else
            return {
                allowed = false,
                reason = "Requires max level",
            }
        end
    end
    
    -- IDLE доступен всегда
    if targetStage == "IDLE" then
        return {
            allowed = true,
            reason = "Always allowed",
        }
    end
    
    return {
        allowed = false,
        reason = "Unknown stage",
    }
end

-- ============================================================================
-- СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Создает пустую статистику стадии
--- @param stage string идентификатор стадии
--- @return table объект статистики
function StageLogic.CreateEmptyStats(stage)
    return {
        stage = stage,
        totalTime = 0,
        totalDeaths = 0,
        totalMobs = 0,
        totalQuests = 0,
        totalStuck = 0,
        totalXP = 0,
        totalGold = 0,
        sessionCount = 0,
        levelTime = {},
        avgXpPerHour = 0,
        avgGPH = 0,
    }
end

--- Обновляет статистику стадии данными сессии
--- @param stats table текущая статистика
--- @param session table данные сессии
--- @return table обновленная статистика
function StageLogic.UpdateStats(stats, session)
    if not stats or not session then
        return stats
    end
    
    local newStats = {}
    for k, v in pairs(stats) do
        newStats[k] = v
    end
    
    -- Обновляем базовые метрики
    newStats.totalTime = newStats.totalTime + (session.totalTime or 0)
    newStats.totalDeaths = newStats.totalDeaths + (session.deaths or 0)
    newStats.totalMobs = newStats.totalMobs + (session.mobsKilled or 0)
    newStats.totalQuests = newStats.totalQuests + (session.questsCompleted or 0)
    newStats.totalStuck = newStats.totalStuck + (session.stuckCount or 0)
    newStats.totalXP = newStats.totalXP + (session.gainedXP or 0)
    newStats.totalGold = newStats.totalGold + (session.gainedGold or 0) + (session.lootedValue or 0)
    newStats.sessionCount = newStats.sessionCount + 1
    
    -- Обновляем время для уровня (только для LEVELING)
    if session.stage == "LEVELING" and session.startLevel then
        newStats.levelTime[session.startLevel] = (newStats.levelTime[session.startLevel] or 0) + (session.totalTime or 0)
    end
    
    -- Пересчитываем средние значения
    if newStats.totalTime > 0 then
        local hours = newStats.totalTime / Constants.GAME.SECONDS_PER_HOUR
        if session.stage == "LEVELING" then
            newStats.avgXpPerHour = math.floor(newStats.totalXP / hours)
        elseif session.stage == "FARMING" then
            newStats.avgGPH = math.floor(newStats.totalGold / hours)
        end
    end
    
    return newStats
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--- Получает рекомендуемую стадию для игрока
--- @param playerLevel number уровень игрока
--- @param maxLevel number максимальный уровень
--- @param professions table информация о профессиях
--- @return string рекомендуемая стадия
function StageLogic.GetRecommendedStage(playerLevel, maxLevel, professions)
    if playerLevel < maxLevel then
        return "LEVELING"
    end
    
    if not StageLogic.AreAllProfessionsMaxed(professions, maxLevel) then
        return "PROFESSIONS"
    end
    
    return "FARMING"
end

--- Сравнивает две стадии (для сортировки)
--- @param stageA string первая стадия
--- @param stageB string вторая стадия
--- @return boolean true если stageA < stageB
function StageLogic.CompareStages(stageA, stageB)
    local order = {
        IDLE = 1,
        LEVELING = 2,
        PROFESSIONS = 3,
        FARMING = 4,
    }
    
    return (order[stageA] or 99) < (order[stageB] or 99)
end

return StageLogic
