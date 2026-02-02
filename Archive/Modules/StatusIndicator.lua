--[[
    Название модуля: StatusIndicator
    Назначение: Визуальный индикатор состояния бота
    Зависимости: EventTracker, Session
    
    Основные функции:
    - Init: Инициализация индикатора
    - CreateFrame: Создание фрейма индикатора
    - SetStatus: Установка отображаемого статуса
    - CheckStatus: Проверка текущего статуса игрока
    - CheckStuck: Двойной алгоритм обнаружения застревания
    - StartTimers: Запуск таймеров обновления
    - StopTimers: Остановка таймеров
    - ReportStatus: Отчет о статусе
    - ToggleVisibility: Переключение видимости
    - Shutdown: Завершение работы
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Интервалы обновления (в секундах)
local UPDATE_INTERVAL = 120        -- Интервал отчетов (2 минуты)
local STUCK_CHECK_INTERVAL = 1     -- Интервал проверки застревания

-- Пороги обнаружения застревания - Вариант A (движется, но не продвигается)
local STUCK_A_THRESHOLD_TIME = 20  -- 20 секунд
local STUCK_A_PROGRESS_DIST = 0.016 -- Дистанция прогресса

-- Пороги обнаружения застревания - Вариант B (стоит на месте)
local STUCK_B_THRESHOLD_TIME = 300 -- 5 минут (300 секунд)

-- Цвета статусов
local COLOR_CYAN = { r = 0, g = 0.7, b = 1 }      -- Нормальный (голубой)
local COLOR_ORANGE = { r = 1, g = 0.5, b = 0 }    -- Мертв/Призрак (оранжевый)
local COLOR_RED = { r = 1, g = 0, b = 0 }         -- Застрял (красный)

-- Размеры индикатора
local INDICATOR_SIZE = 32
local LIGHT_SIZE = 24

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.StatusIndicator = {}

-- Локальные ссылки на функции
local C_Map = C_Map
local C_Timer = C_Timer
local GetUnitSpeed = GetUnitSpeed
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitIsGhost = UnitIsGhost
local math = math
local sqrt = math.sqrt

-- UI элементы
local IndicatorFrame = nil
local StatusLight = nil

-- Состояние застревания - Вариант A
local AnchorX, AnchorY = 0, 0
local StuckTimerA = 0
local IsStuckA = false

-- Состояние застревания - Вариант B
local LastPosX, LastPosY = 0, 0
local StuckTimerB = 0
local IsStuckB = false
local IsStationary = false

-- Общее состояние
local IsStuck = false
local LastStuckState = false

-- Таймеры
local stuckTimerHandle = nil
local reportTimerHandle = nil

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--[[
    Название: SafeCall
    Назначение: Безопасный вызов функции с обработкой ошибок
]]
local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false
    end
    local success, result = pcall(func, ...)
    return success, result
end

--[[
    Название: GetPlayerPosition
    Назначение: Получение позиции игрока
    Возвращает: number, number - X, Y координаты
]]
local function GetPlayerPosition()
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then
        return 0, 0
    end
    
    local success, mapID = SafeCall(C_Map.GetBestMapForUnit, "player")
    if not success or not mapID then
        return 0, 0
    end
    
    local success2, pos = SafeCall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not success2 or not pos then
        return 0, 0
    end
    
    local x, y = pos:GetXY()
    return x or 0, y or 0
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function addon.StatusIndicator:Init()
    self:CreateFrame()
    self:StartTimers()
    print("TitanPerf: System Status Indicator initialized")
end

function addon.StatusIndicator:CreateFrame()
    -- Создание фрейма индикатора
    IndicatorFrame = CreateFrame("Frame", "TitanPerfStatusIndicator", UIParent)
    IndicatorFrame:SetSize(INDICATOR_SIZE, INDICATOR_SIZE)
    IndicatorFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 5, -30)
    IndicatorFrame:SetFrameStrata("HIGH")
    IndicatorFrame:EnableMouse(true)
    IndicatorFrame:SetMovable(true)
    IndicatorFrame:RegisterForDrag("LeftButton")
    IndicatorFrame:SetScript("OnDragStart", IndicatorFrame.StartMoving)
    IndicatorFrame:SetScript("OnDragStop", IndicatorFrame.StopMovingOrSizing)
    
    -- Круглый индикатор
    StatusLight = IndicatorFrame:CreateTexture(nil, "ARTWORK")
    StatusLight:SetSize(LIGHT_SIZE, LIGHT_SIZE)
    StatusLight:SetPoint("CENTER", IndicatorFrame, "CENTER", 0, 0)
    StatusLight:SetTexture("Interface\\AddOns\\TitanPerformance\\indicator_circle")
    
    -- Fallback текстура
    if not StatusLight:GetTexture() then
        StatusLight:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
    end
    
    -- Обработчик правого клика
    IndicatorFrame:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then
            SafeCall(self.ToggleVisibility, self)
        end
    end)
    
    -- Tooltip
    IndicatorFrame:SetScript("OnEnter", function()
        GameTooltip:SetOwner(IndicatorFrame, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("TitanPerformance V7", 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Cyan: Everything OK", 0, 0.7, 1)
        GameTooltip:AddLine("Orange: Dead or Ghost", 1, 0.5, 0)
        GameTooltip:AddLine("Red: Character Stuck", 1, 0, 0)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click: Drag to move", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Right-click: Hide", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    
    IndicatorFrame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    
    -- Начальное состояние
    self:SetStatus("normal")
    
    -- Инициализация таймеров
    AnchorX, AnchorY = 0, 0
    LastPosX, LastPosY = 0, 0
    StuckTimerA = 0
    StuckTimerB = 0
    IsStuckA = false
    IsStuckB = false
    IsStationary = false
    IsStuck = false
end

-- ============================================================================
-- УПРАВЛЕНИЕ СТАТУСОМ
-- ============================================================================

function addon.StatusIndicator:SetStatus(status)
    local color
    
    if status == "stuck" then
        color = COLOR_RED
    elseif status == "dead" or status == "ghost" then
        color = COLOR_ORANGE
    else
        color = COLOR_CYAN
    end
    
    StatusLight:SetVertexColor(color.r, color.g, color.b)
    
    -- Сохранение последнего состояния застревания
    if status == "stuck" then
        LastStuckState = true
    elseif status == "normal" then
        LastStuckState = false
    end
end

function addon.StatusIndicator:CheckStatus()
    -- Приоритет: Застрял > Мертв/Призрак > Нормальный
    
    if IsStuck then
        return "stuck"
    elseif SafeCall(UnitIsDeadOrGhost, "player") then
        local success, isGhost = SafeCall(UnitIsGhost, "player")
        if success and isGhost then
            return "ghost"
        else
            return "dead"
        end
    else
        return "normal"
    end
end

function addon.StatusIndicator:IsExcludedFromStuckDetection()
    -- Используем проверку из EventTracker если доступна
    if addon.EventTracker and addon.EventTracker.IsExcludedFromStuckDetection then
        local success, result = SafeCall(addon.EventTracker.IsExcludedFromStuckDetection, addon.EventTracker)
        return success and result
    end
    
    -- Fallback проверки
    local success, inCombat = SafeCall(UnitAffectingCombat, "player")
    if success and inCombat then
        return true
    end
    
    -- Проверка каста
    local success2, spellName = SafeCall(UnitCastingInfo, "player")
    if success2 and spellName then
        return true
    end
    
    local success3, channelName = SafeCall(UnitChannelInfo, "player")
    if success3 and channelName then
        return true
    end
    
    return false
end

-- ============================================================================
-- ОБНАРУЖЕНИЕ ЗАСТРЕВАНИЯ
-- ============================================================================

function addon.StatusIndicator:CheckStuck()
    local currentSpeed = GetUnitSpeed("player")
    local currentX, currentY = GetPlayerPosition()
    
    -- Инициализация позиций
    if AnchorX == 0 and AnchorY == 0 then
        AnchorX, AnchorY = currentX, currentY
        LastPosX, LastPosY = currentX, currentY
    end
    
    -- Проверка исключений
    local isExcluded = self:IsExcludedFromStuckDetection()
    
    if isExcluded then
        -- Сброс всех таймеров при исключении
        AnchorX, AnchorY = currentX, currentY
        LastPosX, LastPosY = currentX, currentY
        StuckTimerA = 0
        StuckTimerB = 0
        IsStuckA = false
        IsStuckB = false
        IsStationary = false
        IsStuck = false
        return false
    end
    
    -- Расчет дистанций
    local dx = currentX - AnchorX
    local dy = currentY - AnchorY
    local distFromAnchor = sqrt(dx * dx + dy * dy)
    
    local dxLast = currentX - LastPosX
    local dyLast = currentY - LastPosY
    local distFromLast = sqrt(dxLast * dxLast + dyLast * dyLast)
    
    -- ВАРИАНТ A: "Движется, но не продвигается"
    if currentSpeed > 0 then
        if distFromAnchor > STUCK_A_PROGRESS_DIST then
            -- Есть прогресс - сброс якоря
            AnchorX, AnchorY = currentX, currentY
            StuckTimerA = 0
            IsStuckA = false
        else
            -- Движется, но не продвигается
            StuckTimerA = StuckTimerA + STUCK_CHECK_INTERVAL
        end
    else
        -- Не движется - сброс варианта A
        AnchorX, AnchorY = currentX, currentY
        StuckTimerA = 0
        IsStuckA = false
    end
    
    -- Проверка порога варианта A
    if StuckTimerA >= STUCK_A_THRESHOLD_TIME and not IsStuckA then
        IsStuckA = true
        if addon.Session and addon.Session.AddStuck then
            SafeCall(addon.Session.AddStuck, addon.Session, STUCK_A_THRESHOLD_TIME)
        end
    end
    
    -- ВАРИАНТ B: "Стоит на месте"
    if distFromLast > 0.001 then
        -- Игрок двигался - обновляем позицию
        LastPosX, LastPosY = currentX, currentY
        StuckTimerB = 0
        IsStuckB = false
        IsStationary = false
    else
        -- Не двигался с последней позиции
        StuckTimerB = StuckTimerB + STUCK_CHECK_INTERVAL
        IsStationary = true
    end
    
    -- Проверка порога варианта B
    if StuckTimerB >= STUCK_B_THRESHOLD_TIME and not IsStuckB then
        IsStuckB = true
        if addon.Session and addon.Session.AddStuck then
            SafeCall(addon.Session.AddStuck, addon.Session, STUCK_B_THRESHOLD_TIME)
        end
    end
    
    -- Комбинированное состояние
    IsStuck = IsStuckA or IsStuckB
    
    return IsStuck
end

-- ============================================================================
-- ТАЙМЕРЫ
-- ============================================================================

function addon.StatusIndicator:StartTimers()
    -- Таймер проверки застревания (каждую секунду)
    if stuckTimerHandle then
        stuckTimerHandle:Cancel()
    end
    
    stuckTimerHandle = C_Timer.NewTicker(STUCK_CHECK_INTERVAL, function()
        SafeCall(self.CheckStuck, self)
        local status = SafeCall(self.CheckStatus, self)
        if status then
            SafeCall(self.SetStatus, self, status)
        end
    end)
    
    -- Таймер отчетов (каждые 2 минуты)
    if reportTimerHandle then
        reportTimerHandle:Cancel()
    end
    
    reportTimerHandle = C_Timer.NewTicker(UPDATE_INTERVAL, function()
        SafeCall(self.ReportStatus, self)
    end)
end

function addon.StatusIndicator:StopTimers()
    if stuckTimerHandle then
        stuckTimerHandle:Cancel()
        stuckTimerHandle = nil
    end
    
    if reportTimerHandle then
        reportTimerHandle:Cancel()
        reportTimerHandle = nil
    end
end

function addon.StatusIndicator:ReportStatus()
    local status = self:CheckStatus()
    local statusText
    
    if status == "stuck" then
        statusText = "STUCK"
    elseif status == "dead" then
        statusText = "DEAD"
    elseif status == "ghost" then
        statusText = "GHOST"
    else
        statusText = "OK"
    end
    
    print(string.format("[TitanPerf] Status Update: %s | Stuck: %s", statusText, LastStuckState and "YES" or "NO"))
    
    -- Обновление визуала
    self:SetStatus(status)
end

-- ============================================================================
-- УПРАВЛЕНИЕ ВИДИМОСТЬЮ
-- ============================================================================

function addon.StatusIndicator:ToggleVisibility()
    if IndicatorFrame then
        if IndicatorFrame:IsShown() then
            IndicatorFrame:Hide()
            print("TitanPerf: Status indicator hidden. Type /tp indicator to show.")
        else
            IndicatorFrame:Show()
        end
    end
end

function addon.StatusIndicator:Show()
    if IndicatorFrame then
        IndicatorFrame:Show()
    end
end

function addon.StatusIndicator:Hide()
    if IndicatorFrame then
        IndicatorFrame:Hide()
    end
end

-- ============================================================================
-- ЗАВЕРШЕНИЕ РАБОТЫ
-- ============================================================================

function addon.StatusIndicator:Shutdown()
    self:StopTimers()
    -- Финальный отчет перед выходом
    self:ReportStatus()
end
