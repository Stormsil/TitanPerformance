--[[
    ============================================================================
    Domain/StageService.lua - Сервис управления стадиями
    ============================================================================
    
    Сервис координирует работу со стадиями игры.
    ============================================================================
]]

local StageLogic = _G.TitanPerformanceV7_Core_StageLogic
local Constants = _G.TitanPerformanceV7_Core_Constants

local StageService = {}
StageService.__index = StageService

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function StageService.New(deps)
    local self = setmetatable({}, StageService)
    
    self.db = deps.database
    self.wowApi = deps.wowApi
    self.eventBus = deps.eventBus
    self.logger = deps.logger
    self.sessionService = deps.sessionService
    
    self.autoDetectTimer = nil
    
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function StageService:Init()
    if self.logger then
        self.logger:Info("StageService initializing")
    end
    
    -- Запускаем авто-определение если включено
    if self.db:GetConfig("autoStage", true) then
        self:StartAutoDetection()
    end
    
    return true
end

function StageService:Shutdown()
    self:StopAutoDetection()
end

-- ============================================================================
-- УПРАВЛЕНИЕ СТАДИЯМИ
-- ============================================================================

--- Получает текущую стадию
--- @return string текущая стадия
function StageService:GetCurrentStage()
    return self.db:GetConfig("currentStage", "LEVELING")
end

--- Устанавливает стадию
--- @param newStage string новая стадия
--- @param force boolean принудительная смена
--- @return boolean успешность
function StageService:SetStage(newStage, force)
    local currentStage = self:GetCurrentStage()
    
    -- Проверяем возможность переключения
    local playerLevel = self.wowApi:GetUnitLevel("player")
    local maxLevel = self.wowApi:GetMaxPlayerLevel()
    
    local canSwitch = StageLogic.CanSwitchToStage(newStage, playerLevel, maxLevel)
    if not canSwitch.allowed and not force then
        if self.logger then
            self.logger:Warn("Cannot switch stage", { reason = canSwitch.reason })
        end
        return false
    end
    
    -- Создаем переход
    local transition = StageLogic.CreateStageTransition(currentStage, newStage, force)
    if not transition.success then
        if self.logger then
            self.logger:Info("Stage transition skipped", { message = transition.message })
        end
        return false
    end
    
    -- Архивируем текущую сессию и создаем новую
    if self.sessionService then
        self.sessionService:SwitchStage(newStage)
    end
    
    -- Обновляем конфигурацию
    self.db:SetConfig("currentStage", newStage)
    
    if self.logger then
        self.logger:Info("Stage changed", { from = currentStage, to = newStage })
    end
    
    -- Публикуем событие
    if self.eventBus then
        self.eventBus:Publish("STAGE_CHANGED", {
            fromStage = currentStage,
            toStage = newStage,
            reason = transition.reason,
        })
    end
    
    return true
end

--- Устанавливает режим авто-переключения
--- @param enabled boolean включить/выключить
function StageService:SetAutoStage(enabled)
    self.db:SetConfig("autoStage", enabled)
    
    if enabled then
        self:StartAutoDetection()
    else
        self:StopAutoDetection()
    end
    
    if self.logger then
        self.logger:Info("Auto-stage " .. (enabled and "enabled" or "disabled"))
    end
end

--- Проверяет, включено ли авто-переключение
--- @return boolean true если включено
function StageService:IsAutoStageEnabled()
    return self.db:GetConfig("autoStage", true)
end

-- ============================================================================
-- АВТО-ОПРЕДЕЛЕНИЕ
-- ============================================================================

--- Запускает авто-определение
function StageService:StartAutoDetection()
    self:StopAutoDetection()
    
    if not self:IsAutoStageEnabled() then
        return
    end
    
    if C_Timer and C_Timer.NewTicker then
        self.autoDetectTimer = C_Timer.NewTicker(Constants.INTERVALS.AUTO_DETECT, function()
            self:CheckAutoSwitch()
        end)
    end
    
    if self.logger then
        self.logger:Debug("Auto-detection started")
    end
end

--- Останавливает авто-определение
function StageService:StopAutoDetection()
    if self.autoDetectTimer then
        self.autoDetectTimer:Cancel()
        self.autoDetectTimer = nil
    end
    
    if self.logger then
        self.logger:Debug("Auto-detection stopped")
    end
end

--- Проверяет необходимость авто-переключения
--- @return boolean true если было выполнено переключение
function StageService:CheckAutoSwitch()
    if not self:IsAutoStageEnabled() then
        return false
    end
    
    local currentStage = self:GetCurrentStage()
    local playerLevel = self.wowApi:GetUnitLevel("player")
    local maxLevel = self.wowApi:GetMaxPlayerLevel()
    local professions = self:GetCurrentProfessions()
    
    local result = StageLogic.CheckAutoSwitch(
        currentStage,
        playerLevel,
        maxLevel,
        professions,
        true  -- autoStageEnabled уже проверили выше
    )
    
    if result.shouldSwitch then
        if self.logger then
            self.logger:Info("Auto-switching stage", { 
                from = currentStage, 
                to = result.newStage,
                reason = result.reason,
            })
        end
        
        return self:SetStage(result.newStage)
    end
    
    return false
end

-- ============================================================================
-- ПРОФЕССИИ
-- ============================================================================

--- Получает текущие профессии
--- @return table {name = rank}
function StageService:GetCurrentProfessions()
    local professions = {}
    local prof1, prof2 = self.wowApi:GetProfessions()
    
    if prof1 then
        local name, _, rank = self.wowApi:GetProfessionInfo(prof1)
        if name then
            professions[name] = rank
        end
    end
    
    if prof2 then
        local name, _, rank = self.wowApi:GetProfessionInfo(prof2)
        if name then
            professions[name] = rank
        end
    end
    
    return professions
end

--- Проверяет, все ли профессии на максимуме
--- @return boolean true если все на максимуме
function StageService:AreAllProfessionsMaxed()
    local professions = self:GetCurrentProfessions()
    local maxLevel = self.wowApi:GetMaxPlayerLevel()
    return StageLogic.AreAllProfessionsMaxed(professions, maxLevel)
end

--- Обрабатывает повышение профессии
--- @param professionName string название профессии
--- @param newRank number новый ранг
function StageService:HandleProfessionSkillUp(professionName, newRank)
    if not Constants.IsMainProfession(professionName) then
        return
    end
    
    if self.logger then
        self.logger:Info("Profession skill up", { profession = professionName, rank = newRank })
    end
    
    -- Проверяем авто-переключение после повышения профессии
    if self:IsAutoStageEnabled() then
        self:CheckAutoSwitch()
    end
end

-- ============================================================================
-- СТАТИСТИКА
-- ============================================================================

--- Получает статистику стадии
--- @param stage string стадия
--- @return table|nil статистика
function StageService:GetStageStats(stage)
    return self.db:GetStageStats(stage)
end

--- Получает сводку по всем стадиям
--- @return table сводка
function StageService:GetAllStagesSummary()
    local summary = {}
    
    for _, stage in ipairs(Constants.STAGE_LIST) do
        local stats = self.db:GetStageStats(stage)
        if stats then
            summary[stage] = {
                totalTime = stats.totalTime,
                totalSessions = stats.sessionCount,
                totalDeaths = stats.totalDeaths,
                totalMobs = stats.totalMobs,
                avgXpPerHour = stats.avgXpPerHour,
                avgGPH = stats.avgGPH,
            }
        end
    end
    
    return summary
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Domain_StageService = StageService

-- ============================================================================
-- ИНФОРМАЦИЯ
-- ============================================================================

--- Выводит текущий статус
function StageService:PrintStatus()
    local currentStage = self:GetCurrentStage()
    local autoEnabled = self:IsAutoStageEnabled()
    local stageInfo = StageLogic.GetStageInfo(currentStage)
    
    print("=== Stage Status ===")
    print("Current: " .. (stageInfo and stageInfo.name or currentStage))
    print("Auto-switch: " .. (autoEnabled and "Enabled" or "Disabled"))
    
    local playerLevel = self.wowApi:GetUnitLevel("player")
    local maxLevel = self.wowApi:GetMaxPlayerLevel()
    print("Level: " .. playerLevel .. "/" .. maxLevel)
    
    if currentStage == "PROFESSIONS" then
        local professions = self:GetCurrentProfessions()
        print("Professions:")
        for name, rank in pairs(professions) do
            local maxSkill = StageLogic.GetMaxProfessionSkill(maxLevel)
            print("  " .. name .. ": " .. rank .. "/" .. maxSkill)
        end
    end
    
    print("===================")
end

-- ============================================================================
-- АРХИВАЦИЯ С ДЕТАЛЬНОЙ СТАТИСТИКОЙ
-- ============================================================================

--- Архивирует текущую сессию с детальной статистикой
function StageService:ArchiveSessionWithDetails()
    if not self.sessionService then
        if self.logger then
            self.logger:Warn("Cannot archive - sessionService not available")
        end
        return
    end
    
    -- Получаем текущую сессию
    local session = self.db:GetCurrentSession()
    if not session then
        if self.logger then
            self.logger:Warn("Cannot archive - no current session")
        end
        return
    end
    
    local currentStage = self:GetCurrentStage()
    local currentTime = self.time:GetTimestamp()
    
    -- Архивируем базовую сессию
    self.sessionService:ArchiveSession(session)
    
    -- Обновляем детальную статистику стадии
    if session.deaths and session.deaths > 0 then
        local playerLevel = self.wowApi:GetUnitLevel("player")
        self.db:UpdateDetailedStageStats(currentStage, "deathsByLevel", playerLevel, session.deaths)
    end
    
    if session.mobsKilled and session.mobsKilled > 0 then
        local zoneId = session.currentZone
        if zoneId then
            self.db:UpdateDetailedStageStats(currentStage, "mobsByZone", zoneId, session.mobsKilled)
        end
    end
    
    if self.logger then
        self.logger:Info("Session archived with details", { stage = currentStage })
    end
end

return StageService
