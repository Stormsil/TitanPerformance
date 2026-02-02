--[[
    Название модуля: StageManager
    Назначение: Управление игровыми стадиями (Leveling, Professions, Farming)
    Зависимости: Database, DailyArchive
    
    Основные функции:
    - Init: Инициализация менеджера стадий
    - GetCurrentStage: Получение текущей стадии
    - SetStage: Установка стадии
    - CheckAutoSwitch: Автоматическое переключение стадий
    - AreAllProfessionsMaxed: Проверка максимума профессий
    - HandleProfessionSkillUp: Обработка повышения профессии
    - StartAutoDetection: Запуск авто-определения
    - StopAutoDetection: Остановка авто-определения
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Интервал проверки авто-переключения (в секундах)
local AUTO_DETECT_INTERVAL = 10

-- Максимальный уровень по умолчанию
local MAX_LEVEL_DEFAULT = 80

-- Определения стадий
local STAGES = {
    IDLE = {
        id = "IDLE",
        name = "Idle",
        track = false,
    },
    LEVELING = {
        id = "LEVELING",
        name = "Leveling",
        track = true,
        metrics = { "xp", "levels", "mobs", "deaths", "quests", "time", "stuck" },
    },
    PROFESSIONS = {
        id = "PROFESSIONS",
        name = "Professions",
        track = true,
        metrics = { "professionPoints", "time", "materials", "stuck" },
    },
    FARMING = {
        id = "FARMING",
        name = "Farming",
        track = true,
        metrics = { "gold", "lootValue", "gph", "mobs", "time", "stuck" },
    },
}

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.StageManager = {}

-- Локальные ссылки на функции WoW API
local UnitLevel = UnitLevel
local GetMaxPlayerLevel = GetMaxPlayerLevel or function() return MAX_LEVEL_DEFAULT end
local GetProfessions = GetProfessions
local GetProfessionInfo = GetProfessionInfo
local C_Timer = C_Timer
local time = time

-- Локальные переменные модуля
local autoDetectTimer = nil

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
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

--[[
    Название: addon.StageManager.Init
    Назначение: Инициализация менеджера стадий
]]
function addon.StageManager:Init()
    self:StartAutoDetection()
end

-- ============================================================================
-- УПРАВЛЕНИЕ СТАДИЯМИ
-- ============================================================================

--[[
    Название: addon.StageManager.GetCurrentStage
    Назначение: Получение текущей стадии
    Возвращает: string - ID текущей стадии
]]
function addon.StageManager:GetCurrentStage()
    local config = addon.Database:GetConfig()
    return config and config.currentStage or "LEVELING"
end

--[[
    Название: addon.StageManager.SetStage
    Назначение: Установка новой стадии
    Параметры:
        - newStage: string - ID новой стадии
        - force: boolean - принудительная смена даже если та же стадия
    Возвращает: boolean - успешность смены
]]
function addon.StageManager:SetStage(newStage, force)
    local currentStage = self:GetCurrentStage()
    
    if currentStage == newStage and not force then
        return false
    end
    
    -- Архивация текущей сессии
    local session = addon.Database:GetCurrentSession()
    if session and addon.DailyArchive then
        SafeCall(addon.DailyArchive.ArchiveSession, addon.DailyArchive, session)
    end
    
    -- Обновление конфигурации
    addon.Database:SetConfig("currentStage", newStage)
    
    -- Создание новой сессии
    local newSession = addon.Database:CreateNewSession()
    addon.Database:SaveCurrentSession(newSession)
    
    print("TitanPerf: Stage changed - " .. currentStage .. " -> " .. newStage)
    
    return true
end

--[[
    Название: addon.StageManager.CheckAutoSwitch
    Назначение: Проверка необходимости авто-переключения стадии
    Возвращает: boolean - было ли выполнено переключение
]]
function addon.StageManager:CheckAutoSwitch()
    local config = addon.Database:GetConfig()
    if not config or not config.autoStage then
        return false
    end
    
    local currentStage = self:GetCurrentStage()
    local playerLevel = UnitLevel("player")
    local maxLevel = GetMaxPlayerLevel()
    
    -- LEVELING -> PROFESSIONS
    if currentStage == "LEVELING" and playerLevel >= maxLevel then
        self:SetStage("PROFESSIONS")
        return true
    end
    
    -- PROFESSIONS -> FARMING
    if currentStage == "PROFESSIONS" then
        if self:AreAllProfessionsMaxed() then
            self:SetStage("FARMING")
            return true
        end
    end
    
    return false
end

-- ============================================================================
-- УПРАВЛЕНИЕ ПРОФЕССИЯМИ
-- ============================================================================

--[[
    Название: addon.StageManager.AreAllProfessionsMaxed
    Назначение: Проверка достижения максимума всеми профессиями
    Возвращает: boolean - true если все профессии на максимуме
]]
function addon.StageManager:AreAllProfessionsMaxed()
    if not GetProfessions then
        return true
    end
    
    local success, prof1, prof2 = SafeCall(GetProfessions)
    if not success then
        return true
    end
    
    local allMaxed = true
    
    -- Проверка первой профессии
    if prof1 and GetProfessionInfo then
        local success, _, _, rank, maxRank = SafeCall(GetProfessionInfo, prof1)
        if success and rank and maxRank and rank < maxRank then
            allMaxed = false
        end
    end
    
    -- Проверка второй профессии
    if prof2 and GetProfessionInfo then
        local success, _, _, rank, maxRank = SafeCall(GetProfessionInfo, prof2)
        if success and rank and maxRank and rank < maxRank then
            allMaxed = false
        end
    end
    
    return allMaxed
end

--[[
    Название: addon.StageManager.GetProfessionsInfo
    Назначение: Получение информации о профессиях
    Возвращает: table - массив с информацией о профессиях
]]
function addon.StageManager:GetProfessionsInfo()
    local profs = {}
    
    if not GetProfessions then
        return profs
    end
    
    local success, prof1, prof2 = SafeCall(GetProfessions)
    if not success then
        return profs
    end
    
    -- Обработка первой профессии
    if prof1 and GetProfessionInfo then
        local success, name, _, rank, maxRank = SafeCall(GetProfessionInfo, prof1)
        if success and name then
            table.insert(profs, {
                name = name,
                rank = rank or 0,
                maxRank = maxRank or 0,
                isMaxed = (rank or 0) >= (maxRank or 0),
            })
        end
    end
    
    -- Обработка второй профессии
    if prof2 and GetProfessionInfo then
        local success, name, _, rank, maxRank = SafeCall(GetProfessionInfo, prof2)
        if success and name then
            table.insert(profs, {
                name = name,
                rank = rank or 0,
                maxRank = maxRank or 0,
                isMaxed = (rank or 0) >= (maxRank or 0),
            })
        end
    end
    
    return profs
end

--[[
    Название: addon.StageManager.HandleProfessionSkillUp
    Назначение: Обработка повышения навыка профессии
    Параметры:
        - profName: string - название профессии
        - newRank: number - новый ранг
        - maxRank: number - максимальный ранг
]]
function addon.StageManager:HandleProfessionSkillUp(profName, newRank, maxRank)
    local currentStage = self:GetCurrentStage()
    local config = addon.Database:GetConfig()
    
    -- Запись прогресса
    local charData = addon.Database:GetCharData()
    if charData then
        if not charData.character.professionProgress[profName] then
            charData.character.professionProgress[profName] = {}
        end
        
        charData.character.professionProgress[profName][newRank] = {
            timestamp = time(),
            maxRank = maxRank,
        }
    end
    
    -- Если в стадии FARMING и изучена новая профессия - переключение на PROFESSIONS
    if currentStage == "FARMING" and config.autoStage then
        if newRank < maxRank then
            self:SetStage("PROFESSIONS")
        end
    end
    
    -- Если в стадии PROFESSIONS и все на максимуме - переключение на FARMING
    if currentStage == "PROFESSIONS" and config.autoStage then
        if self:AreAllProfessionsMaxed() then
            self:SetStage("FARMING")
        end
    end
end

-- ============================================================================
-- АВТО-ОПРЕДЕЛЕНИЕ
-- ============================================================================

--[[
    Название: addon.StageManager.StartAutoDetection
    Назначение: Запуск таймера авто-определения
]]
function addon.StageManager:StartAutoDetection()
    if autoDetectTimer then
        autoDetectTimer:Cancel()
    end
    
    autoDetectTimer = C_Timer.NewTicker(AUTO_DETECT_INTERVAL, function()
        SafeCall(self.CheckAutoSwitch, self)
    end)
end

--[[
    Название: addon.StageManager.StopAutoDetection
    Назначение: Остановка таймера авто-определения
]]
function addon.StageManager:StopAutoDetection()
    if autoDetectTimer then
        autoDetectTimer:Cancel()
        autoDetectTimer = nil
    end
end

--[[
    Название: addon.StageManager.SetAutoStage
    Назначение: Включение/выключение авто-переключения
    Параметры:
        - enabled: boolean - состояние авто-переключения
]]
function addon.StageManager:SetAutoStage(enabled)
    addon.Database:SetConfig("autoStage", enabled)
    
    if enabled then
        self:StartAutoDetection()
        print("TitanPerf: Auto stage enabled")
    else
        self:StopAutoDetection()
        print("TitanPerf: Auto stage disabled")
    end
end

-- ============================================================================
-- ИНФОРМАЦИЯ О СТАДИЯХ
-- ============================================================================

--[[
    Название: addon.StageManager.GetStageInfo
    Назначение: Получение информации о стадии
    Параметры:
        - stageId: string - ID стадии (опционально)
    Возвращает: table - информация о стадии
]]
function addon.StageManager:GetStageInfo(stageId)
    return STAGES[stageId or self:GetCurrentStage()]
end

--[[
    Название: addon.StageManager.GetAllStages
    Назначение: Получение всех стадий
    Возвращает: table - таблица всех стадий
]]
function addon.StageManager:GetAllStages()
    return STAGES
end

--[[
    Название: addon.StageManager.PrintStatus
    Назначение: Вывод статуса стадии в чат
]]
function addon.StageManager:PrintStatus()
    local currentStage = self:GetCurrentStage()
    local stageInfo = self:GetStageInfo(currentStage)
    local config = addon.Database:GetConfig()
    
    print("=== Stage Status ===")
    print("Current: " .. stageInfo.name .. " (" .. currentStage .. ")")
    print("Auto-switch: " .. (config.autoStage and "ON" or "OFF"))
    
    if currentStage == "LEVELING" then
        local playerLevel = UnitLevel("player")
        local maxLevel = GetMaxPlayerLevel()
        print("Level: " .. playerLevel .. "/" .. maxLevel)
    elseif currentStage == "PROFESSIONS" then
        local profs = self:GetProfessionsInfo()
        for _, prof in ipairs(profs) do
            print("  " .. prof.name .. ": " .. prof.rank .. "/" .. prof.maxRank .. (prof.isMaxed and " (MAX)" or ""))
        end
    end
    
    print("===================")
end
