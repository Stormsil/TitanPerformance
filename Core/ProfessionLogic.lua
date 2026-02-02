--[[
    ============================================================================
    Core/ProfessionLogic.lua - Чистые функции для прогресса профессий
    ============================================================================
    
    Модуль содержит чистые функции для создания, обновления и анализа
    прогресса профессий и их уровней. Все функции не имеют побочных эффектов
    и возвращают новые таблицы вместо изменения существующих.
    
    Зависимости:
    - CopyTable (глобальная функция WoW API для копирования таблиц)
    ============================================================================
]]

local ProfessionLogic = {}

-- ============================================================================
-- СОЗДАНИЕ ЗАПИСЕЙ
-- ============================================================================

--- Создает запись о достижении скилла
--- @param skill number значение скилла
--- @param maxRank number максимальный ранг (например, 75, 150, 225, 300)
--- @param timestamp number Unix timestamp
--- @return table запись о достижении
function ProfessionLogic.CreateSkillRecord(skill, maxRank, timestamp)
    return {
        skill = skill,
        maxRank = maxRank,
        timestamp = timestamp,
    }
end

--- Создает структуру прогресса профессии
--- @param name string название профессии
--- @param data table|nil начальные данные
--- @return table структура прогресса профессии
function ProfessionLogic.CreateProfessionProgress(name, data)
    data = data or {}
    return {
        name = name,
        milestones = data.milestones or {}, -- ключ: skill, значение: skillRecord
        currentSkill = data.currentSkill or 0,
        maxSkill = data.maxSkill or 0,
    }
end

-- ============================================================================
-- ОБНОВЛЕНИЕ ПРОГРЕССА
-- ============================================================================

--- Добавляет milestone к прогрессу профессии
--- @param progress table структура прогресса профессии
--- @param skill number значение скилла
--- @param maxRank number максимальный ранг
--- @param timestamp number Unix timestamp
--- @return table новая структура прогресса
function ProfessionLogic.AddMilestone(progress, skill, maxRank, timestamp)
    local milestones = CopyTable(progress.milestones)
    milestones[skill] = ProfessionLogic.CreateSkillRecord(skill, maxRank, timestamp)
    
    return {
        name = progress.name,
        milestones = milestones,
        currentSkill = skill,
        maxSkill = maxRank,
    }
end

--- Обновляет текущий скилл без добавления milestone
--- @param progress table структура прогресса профессии
--- @param skill number новое значение скилла
--- @param maxSkill number|nil новое максимальное значение (опционально)
--- @return table обновленная структура прогресса
function ProfessionLogic.UpdateCurrentSkill(progress, skill, maxSkill)
    return {
        name = progress.name,
        milestones = CopyTable(progress.milestones),
        currentSkill = skill,
        maxSkill = maxSkill or progress.maxSkill,
    }
end

--- Удаляет milestone из прогресса
--- @param progress table структура прогресса профессии
--- @param skill number значение скилла для удаления
--- @return table обновленная структура прогресса
function ProfessionLogic.RemoveMilestone(progress, skill)
    local milestones = CopyTable(progress.milestones)
    milestones[skill] = nil
    
    return {
        name = progress.name,
        milestones = milestones,
        currentSkill = progress.currentSkill,
        maxSkill = progress.maxSkill,
    }
end

-- ============================================================================
-- РАСЧЕТ МЕТРИК
-- ============================================================================

--- Рассчитывает прогресс в процентах
--- @param progress table структура прогресса профессии
--- @return number процент прогресса (0-100)
function ProfessionLogic.CalculateProgressPercent(progress)
    if not progress or progress.maxSkill == 0 then
        return 0
    end
    return math.floor((progress.currentSkill / progress.maxSkill) * 100)
end

--- Рассчитывает очки до следующего уровня мастерства
--- @param progress table структура прогресса профессии
--- @return number очков до следующего уровня
function ProfessionLogic.CalculatePointsToNextRank(progress)
    if not progress then
        return 0
    end
    
    local currentRank = progress.maxSkill
    local nextRank = 0
    
    -- Классические значения рангов профессий
    local ranks = {75, 150, 225, 300, 375, 450, 525, 600, 700, 800}
    
    for _, rank in ipairs(ranks) do
        if rank > currentRank then
            nextRank = rank
            break
        end
    end
    
    if nextRank == 0 then
        return 0 -- Максимальный уровень достигнут
    end
    
    return nextRank - progress.currentSkill
end

--- Рассчитывает средний прирост скилла в час
--- @param progress table структура прогресса профессии
--- @param startTime number начальное время (Unix timestamp)
--- @param endTime number конечное время (Unix timestamp)
--- @return number прирост скилла в час
function ProfessionLogic.CalculateSkillGainPerHour(progress, startTime, endTime)
    if not progress or not startTime or not endTime then
        return 0
    end
    
    local duration = endTime - startTime
    if duration == 0 then
        return 0
    end
    
    local firstMilestone = nil
    local lastMilestone = nil
    
    for skill, record in pairs(progress.milestones) do
        if not firstMilestone or record.timestamp < firstMilestone.timestamp then
            firstMilestone = record
        end
        if not lastMilestone or record.timestamp > lastMilestone.timestamp then
            lastMilestone = record
        end
    end
    
    if not firstMilestone or not lastMilestone then
        return 0
    end
    
    local skillGain = lastMilestone.skill - firstMilestone.skill
    local timeSpan = lastMilestone.timestamp - firstMilestone.timestamp
    
    if timeSpan == 0 then
        return 0
    end
    
    return math.floor((skillGain / timeSpan) * 3600 * 10) / 10
end

--- Рассчитывает время между milestones
--- @param progress table структура прогресса профессии
--- @return table массив {fromSkill, toSkill, duration}
function ProfessionLogic.CalculateTimeBetweenMilestones(progress)
    local sorted = ProfessionLogic.GetSortedMilestones(progress)
    local intervals = {}
    
    for i = 2, #sorted do
        local prev = sorted[i - 1]
        local curr = sorted[i]
        
        table.insert(intervals, {
            fromSkill = prev.skill,
            toSkill = curr.skill,
            duration = curr.timestamp - prev.timestamp,
        })
    end
    
    return intervals
end

-- ============================================================================
-- АНАЛИЗ И СОРТИРОВКА
-- ============================================================================

--- Получает отсортированный список milestones
--- @param progress table структура прогресса профессии
--- @return table отсортированный массив skillRecord
function ProfessionLogic.GetSortedMilestones(progress)
    local sorted = {}
    for skill, record in pairs(progress.milestones or {}) do
        table.insert(sorted, record)
    end
    table.sort(sorted, function(a, b) return a.skill < b.skill end)
    return sorted
end

--- Получает последний milestone
--- @param progress table структура прогресса профессии
--- @return table|nil последний skillRecord или nil
function ProfessionLogic.GetLastMilestone(progress)
    local sorted = ProfessionLogic.GetSortedMilestones(progress)
    if #sorted > 0 then
        return sorted[#sorted]
    end
    return nil
end

--- Получает первый milestone
--- @param progress table структура прогресса профессии
--- @return table|nil первый skillRecord или nil
function ProfessionLogic.GetFirstMilestone(progress)
    local sorted = ProfessionLogic.GetSortedMilestones(progress)
    if #sorted > 0 then
        return sorted[1]
    end
    return nil
end

--- Получает milestone для конкретного уровня скилла
--- @param progress table структура прогресса профессии
--- @param skill number значение скилла
--- @return table|nil skillRecord или nil
function ProfessionLogic.GetMilestoneAtSkill(progress, skill)
    if not progress or not progress.milestones then
        return nil
    end
    return progress.milestones[skill]
end

--- Получает все профессии, отсортированные по прогрессу
--- @param professionsTable table таблица профессий {name = progress}
--- @return table отсортированный массив {name, progress, percent}
function ProfessionLogic.GetSortedByProgress(professionsTable)
    local list = {}
    
    for name, progress in pairs(professionsTable or {}) do
        table.insert(list, {
            name = name,
            progress = progress,
            percent = ProfessionLogic.CalculateProgressPercent(progress),
        })
    end
    
    table.sort(list, function(a, b) return a.percent > b.percent end)
    return list
end

--- Получает профессии, близкие к повышению уровня
--- @param professionsTable table таблица профессий {name = progress}
--- @param threshold number|nil порог в процентах (по умолчанию 90)
--- @return table массив {name, progress, percent, pointsToNext}
function ProfessionLogic.GetNearLevelUp(professionsTable, threshold)
    threshold = threshold or 90
    local nearLevelUp = {}
    
    for name, progress in pairs(professionsTable or {}) do
        local percent = ProfessionLogic.CalculateProgressPercent(progress)
        if percent >= threshold then
            table.insert(nearLevelUp, {
                name = name,
                progress = progress,
                percent = percent,
                pointsToNext = ProfessionLogic.CalculatePointsToNextRank(progress),
            })
        end
    end
    
    table.sort(nearLevelUp, function(a, b) return a.percent > b.percent end)
    return nearLevelUp
end

--- Получает общую статистику по всем профессиям
--- @param professionsTable table таблица профессий {name = progress}
--- @return table общая статистика
function ProfessionLogic.GetTotalStats(professionsTable)
    local total = {
        count = 0,
        totalSkill = 0,
        totalMaxSkill = 0,
        totalMilestones = 0,
        averagePercent = 0,
        maxedProfessions = 0,
    }
    
    for name, progress in pairs(professionsTable or {}) do
        total.count = total.count + 1
        total.totalSkill = total.totalSkill + (progress.currentSkill or 0)
        total.totalMaxSkill = total.totalMaxSkill + (progress.maxSkill or 0)
        
        local milestones = 0
        for _ in pairs(progress.milestones or {}) do
            milestones = milestones + 1
        end
        total.totalMilestones = total.totalMilestones + milestones
        
        if progress.currentSkill >= progress.maxSkill and progress.maxSkill > 0 then
            total.maxedProfessions = total.maxedProfessions + 1
        end
    end
    
    if total.totalMaxSkill > 0 then
        total.averagePercent = math.floor((total.totalSkill / total.totalMaxSkill) * 100)
    end
    
    return total
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--- Проверяет, достигнута ли максимальная отметка скилла
--- @param progress table структура прогресса профессии
--- @return boolean true если скилл максимальный
function ProfessionLogic.IsMaxSkill(progress)
    if not progress or progress.maxSkill == 0 then
        return false
    end
    return progress.currentSkill >= progress.maxSkill
end

--- Проверяет, есть ли прогресс с момента создания
--- @param progress table структура прогресса профессии
--- @return boolean true если есть хотя бы один milestone
function ProfessionLogic.HasProgress(progress)
    if not progress or not progress.milestones then
        return false
    end
    for _ in pairs(progress.milestones) do
        return true
    end
    return false
end

--- Получает название ранга профессии по скиллу
--- @param skill number значение скилла
--- @param maxSkill number максимальный скилл для профессии
--- @return string название ранга
function ProfessionLogic.GetRankName(skill, maxSkill)
    if maxSkill >= 800 then
        -- Legion/BFA/Shadowlands/Dragonflight
        if skill >= 800 then return "Master"
        elseif skill >= 700 then return "Grand Master"
        elseif skill >= 600 then return "Illustrious"
        elseif skill >= 525 then return "Zen Master"
        elseif skill >= 450 then return "Grand Master"
        elseif skill >= 375 then return "Master"
        elseif skill >= 300 then return "Artisan"
        elseif skill >= 225 then return "Expert"
        elseif skill >= 150 then return "Journeyman"
        else return "Apprentice" end
    else
        -- Классика
        if skill >= 300 then return "Artisan"
        elseif skill >= 225 then return "Expert"
        elseif skill >= 150 then return "Journeyman"
        else return "Apprentice" end
    end
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_ProfessionLogic = ProfessionLogic

return ProfessionLogic
