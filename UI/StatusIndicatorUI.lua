--[[
    ============================================================================
    UI/StatusIndicatorUI.lua - UI индикатора статуса
    ============================================================================
    
    Визуальный индикатор состояния бота.
    ============================================================================
]]

local Constants = _G.TitanPerformanceV7_Core_Constants

local StatusIndicatorUI = {}
StatusIndicatorUI.__index = StatusIndicatorUI

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function StatusIndicatorUI.New(deps)
    local self = setmetatable({}, StatusIndicatorUI)
    
    self.stuckService = deps.stuckService
    self.logger = deps.logger
    
    self.frame = nil
    self.light = nil
    self.isVisible = true
    
    return self
end

-- ============================================================================
-- ДИАГНОСТИКА
-- ============================================================================

local function LogDiagnostics(self)
    -- Безопасная проверка logger
    local logger = self.logger
    if not logger then
        print("StatusIndicatorUI Diagnostic: logger is nil!")
        return
    end
    
    logger:Info("=== DIAGNOSTIC STATUS ===")
    logger:Info("Constants available: " .. tostring(Constants ~= nil))
    logger:Info("stuckService available: " .. tostring(self.stuckService ~= nil))
    logger:Info("frame created: " .. tostring(self.frame ~= nil))
    logger:Info("light texture: " .. tostring(self.light ~= nil))
    logger:Info("isVisible: " .. tostring(self.isVisible))
    
    if self.stuckService then
        local status = self.stuckService:GetCurrentStatus()
        logger:Info("stuckService status: " .. tostring(status ~= nil))
    end
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function StatusIndicatorUI:Init()
    if self.logger then
        self.logger:Info("StatusIndicatorUI initializing")
    end
    
    -- DIAGNOSTIC: Log initial state
    LogDiagnostics(self)
    
    self:CreateFrame()
    
    -- DIAGNOSTIC: Log after frame creation
    if self.logger then
        self.logger:Info("Frame created, checking visibility...")
        self.logger:Info("frame: " .. tostring(self.frame))
        self.logger:Info("light: " .. tostring(self.light))
    end
    
    self:StartUpdateTimer()
    
    -- DIAGNOSTIC: Log final state
    if self.logger then
        self.logger:Info("StatusIndicatorUI initialization complete")
        self.logger:Info("isVisible: " .. tostring(self.isVisible))
        if self.frame then
            self.logger:Info("frame:IsShown() = " .. tostring(self.frame:IsShown()))
        end
    end
    
    return true
end

function StatusIndicatorUI:Shutdown()
    if self.frame then
        self.frame:Hide()
    end
end

-- ============================================================================
-- СОЗДАНИЕ UI
-- ============================================================================

function StatusIndicatorUI:CreateFrame()
    -- Создаем фрейм индикатора
    self.frame = CreateFrame("Frame", "TitanPerfStatusIndicator", UIParent)
    self.frame:SetSize(Constants.UI.STATUS_INDICATOR.SIZE, Constants.UI.STATUS_INDICATOR.SIZE)
    self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 5, -30)
    self.frame:SetFrameStrata("HIGH")
    self.frame:EnableMouse(true)
    self.frame:SetMovable(true)
    self.frame:RegisterForDrag("LeftButton")
    self.frame:SetScript("OnDragStart", self.frame.StartMoving)
    self.frame:SetScript("OnDragStop", self.frame.StopMovingOrSizing)
    
    -- Круглый индикатор - используем встроенную текстуру WoW
    self.light = self.frame:CreateTexture(nil, "BACKGROUND")
    self.light:SetSize(Constants.UI.STATUS_INDICATOR.LIGHT_SIZE, Constants.UI.STATUS_INDICATOR.LIGHT_SIZE)
    self.light:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
    
    -- Используем встроенную текстуру - зеленый кружок
    self.light:SetTexture("Interface\Minimap\TrackButton")
    
    -- Fallback если текстура не загрузилась
    if not self.light:GetTexture() then
        self.light:SetTexture("Interface\TargetingFrame\UI-RaidTargetingIcon_8")
    end
    
    -- DIAGNOSTIC: Log texture status
    if self.logger then
        self.logger:Info("Texture set: " .. tostring(self.light:GetTexture()))
    end
    
    -- Убедимся что фрейм показан
    self.frame:Show()
    self.isVisible = true
    
    -- Обработчик правого клика
    local selfRef = self
    self.frame:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            selfRef:ToggleVisibility()
        end
    end)
    
    -- Tooltip
    self.frame:SetScript("OnEnter", function()
        selfRef:ShowTooltip()
    end)
    
    self.frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    
    -- Начальное состояние
    self:SetColor(Constants.COLORS.STATUS.CYAN)
end

-- ============================================================================
-- ОБНОВЛЕНИЕ
-- ============================================================================

function StatusIndicatorUI:StartUpdateTimer()
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(0.5, function()
            self:Update()
        end)
    end
end

function StatusIndicatorUI:Update()
    if not self.frame or not self.isVisible then
        return
    end
    
    if not self.stuckService then
        return
    end
    
    local color = self.stuckService:GetStatusColor()
    self:SetColor(color)
end

function StatusIndicatorUI:SetColor(color)
    if self.light then
        self.light:SetVertexColor(color.r, color.g, color.b)
    end
end

-- ============================================================================
-- TOOLTIP
-- ============================================================================

function StatusIndicatorUI:ShowTooltip()
    if not self.frame then
        return
    end
    
    GameTooltip:SetOwner(self.frame, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("TitanPerformance V7", 1, 1, 1)
    GameTooltip:AddLine(" ")
    
    local status = self.stuckService and self.stuckService:GetCurrentStatus()
    if status then
        if status.isStuck then
            GameTooltip:AddLine("Status: STUCK!", 1, 0, 0)
            GameTooltip:AddLine("Type: " .. (status.stuckType or "Unknown"), 1, 0.5, 0)
        elseif status.isGhost then
            GameTooltip:AddLine("Status: GHOST", 1, 0.5, 0)
        elseif status.isDead then
            GameTooltip:AddLine("Status: DEAD", 1, 0.5, 0)
        else
            GameTooltip:AddLine("Status: OK", 0, 0.7, 1)
        end
        
        GameTooltip:AddLine(" ")
    end
    
    GameTooltip:AddLine("Cyan: Everything OK", 0, 0.7, 1)
    GameTooltip:AddLine("Orange: Dead or Ghost", 1, 0.5, 0)
    GameTooltip:AddLine("Red: Character Stuck", 1, 0, 0)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Left-click: Drag to move", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Right-click: Hide", 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

-- ============================================================================
-- УПРАВЛЕНИЕ ВИДИМОСТЬЮ
-- ============================================================================

function StatusIndicatorUI:Show()
    if self.frame then
        self.frame:Show()
        self.isVisible = true
    end
end

function StatusIndicatorUI:Hide()
    if self.frame then
        self.frame:Hide()
        self.isVisible = false
    end
end

function StatusIndicatorUI:ToggleVisibility()
    if self.isVisible then
        self:Hide()
        if self.logger then
            self.logger:Info("Status indicator hidden")
        end
    else
        self:Show()
        if self.logger then
            self.logger:Info("Status indicator shown")
        end
    end
end

function StatusIndicatorUI:IsVisible()
    return self.isVisible
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_UI_StatusIndicatorUI = StatusIndicatorUI

return StatusIndicatorUI
