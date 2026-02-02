--[[
    ============================================================================
    Domain/StuckService.lua - Сервис детекции застревания
    ============================================================================
    
    Сервис отслеживает положение игрока и определяет застревание.
    ============================================================================
]]

local StuckDetector = _G.TitanPerformanceV7_Core_StuckDetector
local Constants = _G.TitanPerformanceV7_Core_Constants

local StuckService = {}
StuckService.__index = StuckService

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function StuckService.New(deps)
    local self = setmetatable({}, StuckService)
    
    self.wowApi = deps.wowApi
    self.sessionService = deps.sessionService
    self.eventBus = deps.eventBus
    self.logger = deps.logger
    
    self.state = StuckDetector.CreateState()
    self.checkTimer = nil
    self.reportTimer = nil
    
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function StuckService:Init()
    if self.logger then
        self.logger:Info("StuckService initializing")
    end
    
    self:StartTimers()
    
    return true
end

function StuckService:Shutdown()
    self:StopTimers()
end

-- ============================================================================
-- ТАЙМЕРЫ
-- ============================================================================

function StuckService:StartTimers()
    self:StopTimers()
    
    -- Таймер проверки застревания
    if C_Timer and C_Timer.NewTicker then
        self.checkTimer = C_Timer.NewTicker(Constants.INTERVALS.STUCK_CHECK, function()
            self:CheckStuck()
        end)
        
        -- Таймер отчетов о статусе
        self.reportTimer = C_Timer.NewTicker(Constants.INTERVALS.STATUS_REPORT, function()
            self:ReportStatus()
        end)
    end
end

function StuckService:StopTimers()
    if self.checkTimer then
        self.checkTimer:Cancel()
        self.checkTimer = nil
    end
    
    if self.reportTimer then
        self.reportTimer:Cancel()
        self.reportTimer = nil
    end
end

-- ============================================================================
-- ПРОВЕРКА ЗАСТРЕВАНИЯ
-- ============================================================================

function StuckService:CheckStuck()
    -- Получаем текущую позицию
    local mapId = self.wowApi:GetBestMapForUnit("player")
    if not mapId then
        return
    end
    
    local pos = self.wowApi:GetPlayerMapPosition(mapId, "player")
    if not pos then
        return
    end
    
    local posX, posY = pos:GetXY()
    posX = posX or 0
    posY = posY or 0
    
    -- Получаем скорость
    local speed = self.wowApi:GetUnitSpeed("player")
    
    -- Получаем текущее время
    local currentTime = self.wowApi:GetTime()
    
    -- Обновляем детектор
    local result = StuckDetector.Update(self.state, posX, posY, speed, currentTime)
    
    self.state = result.newState
    
    -- Проверяем, застрял ли
    if result.isStuck and not StuckDetector.IsStuck(self.state) then
        -- Это новое застревание
        self:HandleStuckDetected(result.stuckType)
    end
end

function StuckService:HandleStuckDetected(stuckType)
    if self.logger then
        self.logger:Warn("Character stuck detected!", { type = stuckType })
    end
    
    -- Добавляем в сессию
    if self.sessionService then
        self.sessionService:AddStuck(stuckType)
    end
    
    -- Публикуем событие
    if self.eventBus then
        self.eventBus:Publish("STUCK_DETECTED", {
            stuckType = stuckType,
            position = {
                x = self.state.lastPosX,
                y = self.state.lastPosY,
            },
        })
    end
end

-- ============================================================================
-- ОТЧЕТЫ О СТАТУСЕ
-- ============================================================================

function StuckService:ReportStatus()
    if not self.logger then
        return
    end
    
    local status = self:GetCurrentStatus()
    
    -- Логируем только если есть что сообщить
    if status.isDead then
        self.logger:Info("Status: Dead or Ghost")
    elseif StuckDetector.IsStuck(self.state) then
        self.logger:Warn("Status: STUCK!")
    else
        self.logger:Debug("Status: Normal")
    end
end

-- ============================================================================
-- ПОЛУЧЕНИЕ СТАТУСА
-- ============================================================================

function StuckService:GetCurrentStatus()
    local isDead = self.wowApi:IsUnitDeadOrGhost("player")
    local isGhost = self.wowApi:IsUnitGhost("player")
    local isStuck = StuckDetector.IsStuck(self.state)
    local stuckType = StuckDetector.GetStuckType(self.state)
    local timeUntil = StuckDetector.GetTimeUntilStuck(self.state)
    
    return {
        isDead = isDead,
        isGhost = isGhost,
        isStuck = isStuck,
        stuckType = stuckType,
        timeUntilStuckA = timeUntil.variantA,
        timeUntilStuckB = timeUntil.variantB,
    }
end

--- Получает цвет статуса для индикатора
--- @return table {r, g, b}
function StuckService:GetStatusColor()
    local status = self:GetCurrentStatus()
    
    if status.isDead or status.isGhost then
        return Constants.COLORS.STATUS.ORANGE
    elseif status.isStuck then
        return Constants.COLORS.STATUS.RED
    else
        return Constants.COLORS.STATUS.CYAN
    end
end

--- Получает текстовое описание статуса
--- @return string описание
function StuckService:GetStatusText()
    local status = self:GetCurrentStatus()
    
    if status.isStuck then
        return "STUCK (" .. (status.stuckType or "?") .. ")"
    elseif status.isGhost then
        return "GHOST"
    elseif status.isDead then
        return "DEAD"
    else
        return "OK"
    end
end

-- ============================================================================
-- СБРОС
-- ============================================================================

function StuckService:Reset()
    self.state = StuckDetector.Reset()
    
    if self.logger then
        self.logger:Info("Stuck detector reset")
    end
end

function StuckService:ClearStuckFlag()
    self.state = StuckDetector.ClearStuckFlag(self.state)
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Domain_StuckService = StuckService

return StuckService
