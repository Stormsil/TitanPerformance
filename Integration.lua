--[[
    ============================================================================
    Integration.lua - Точка входа аддона, управление жизненным циклом V7
    ============================================================================
    
    Этот файл отвечает за:
    - Создание всех компонентов
    - Связывание зависимостей
    - Инициализацию в правильном порядке
    - Управление жизненным циклом
    
    Загружается через TOC файл после всех модулей.
    ============================================================================
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Интервал очистки старых данных (в днях)
local DATA_CLEANUP_DAYS = 60

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...

-- Основной фрейм для обработки событий
local frame = CreateFrame("Frame")

-- Компоненты системы
addon.adapters = {}
addon.services = {}
addon.ui = {}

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
    if not success then
        print("TitanPerformance Error: " .. tostring(result))
        return false
    end
    return true, result
end

--[[
    Название: InitializeModule
    Назначение: Инициализация отдельного модуля с проверкой
]]
local function InitializeModule(moduleName, moduleTable)
    if not moduleTable then
        return false
    end
    
    if type(moduleTable.Init) == "function" then
        local success = SafeCall(moduleTable.Init, moduleTable)
        if success then
            return true
        else
            print("TitanPerformance: Failed to initialize " .. moduleName)
            return false
        end
    end
    
    return true
end

-- ============================================================================
-- СОЗДАНИЕ КОМПОНЕНТОВ (без require, используем глобальные таблицы)
-- ============================================================================

function addon:CreateAdapters()
    -- Core модули (чистые функции)
    local Constants = _G.TitanPerformanceV7_Core_Constants or {}
    
    -- DIAGNOSTIC: Check what's available
    print("=== TitanPerformance V7 Diagnostic ===")
    print("Constants: " .. tostring(_G.TitanPerformanceV7_Core_Constants ~= nil))
    print("Formatters: " .. tostring(_G.TitanPerformanceV7_Core_Formatters ~= nil))
    print("Utils: " .. tostring(_G.TitanPerformanceV7_Core_Utils ~= nil))
    print("MetricsCalculator: " .. tostring(_G.TitanPerformanceV7_Core_MetricsCalculator ~= nil))
    print("SessionLogic: " .. tostring(_G.TitanPerformanceV7_Core_SessionLogic ~= nil))
    print("StageLogic: " .. tostring(_G.TitanPerformanceV7_Core_StageLogic ~= nil))
    print("StuckDetector: " .. tostring(_G.TitanPerformanceV7_Core_StuckDetector ~= nil))
    print("")
    print("WoWApiAdapter: " .. tostring(_G.TitanPerformanceV7_Adapters_WoWApiAdapter ~= nil))
    print("SystemTimeAdapter: " .. tostring(_G.TitanPerformanceV7_Adapters_SystemTimeAdapter ~= nil))
    print("PrintLoggerAdapter: " .. tostring(_G.TitanPerformanceV7_Adapters_PrintLoggerAdapter ~= nil))
    print("EventBusAdapter: " .. tostring(_G.TitanPerformanceV7_Adapters_EventBusAdapter ~= nil))
    print("SavedVariablesAdapter: " .. tostring(_G.TitanPerformanceV7_Adapters_SavedVariablesAdapter ~= nil))
    print("")
    print("SessionService: " .. tostring(_G.TitanPerformanceV7_Domain_SessionService ~= nil))
    print("StageService: " .. tostring(_G.TitanPerformanceV7_Domain_StageService ~= nil))
    print("EventService: " .. tostring(_G.TitanPerformanceV7_Domain_EventService ~= nil))
    print("StuckService: " .. tostring(_G.TitanPerformanceV7_Domain_StuckService ~= nil))
    print("StatsService: " .. tostring(_G.TitanPerformanceV7_Domain_StatsService ~= nil))
    print("")
    print("StatsPanelUI: " .. tostring(_G.TitanPerformanceV7_UI_StatsPanelUI ~= nil))
    print("StatusIndicatorUI: " .. tostring(_G.TitanPerformanceV7_UI_StatusIndicatorUI ~= nil))
    print("SlashCommandsUI: " .. tostring(_G.TitanPerformanceV7_UI_SlashCommandsUI ~= nil))
    print("===========================================")
    
    -- Создаем адаптеры
    self.adapters.wowApi = _G.TitanPerformanceV7_Adapters_WoWApiAdapter and _G.TitanPerformanceV7_Adapters_WoWApiAdapter.New()
    self.adapters.time = _G.TitanPerformanceV7_Adapters_SystemTimeAdapter and _G.TitanPerformanceV7_Adapters_SystemTimeAdapter.New()
    self.adapters.logger = _G.TitanPerformanceV7_Adapters_PrintLoggerAdapter and _G.TitanPerformanceV7_Adapters_PrintLoggerAdapter.New()
    self.adapters.eventBus = _G.TitanPerformanceV7_Adapters_EventBusAdapter and _G.TitanPerformanceV7_Adapters_EventBusAdapter.New()
    
    -- Database адаптер зависит от wowApi
    if _G.TitanPerformanceV7_Adapters_SavedVariablesAdapter then
        self.adapters.database = _G.TitanPerformanceV7_Adapters_SavedVariablesAdapter.New(
            self.adapters.wowApi, 
            self.adapters.logger
        )
    end
    
    -- Настройка логгера
    if self.adapters.logger then
        self.adapters.logger:SetPrefix("[TitanPerf]")
        self.adapters.logger:SetLevel("INFO")
    end
    
    return true
end

function addon:CreateServices()
    local SessionService = _G.TitanPerformanceV7_Domain_SessionService
    local StageService = _G.TitanPerformanceV7_Domain_StageService
    local EventService = _G.TitanPerformanceV7_Domain_EventService
    local StuckService = _G.TitanPerformanceV7_Domain_StuckService
    local StatsService = _G.TitanPerformanceV7_Domain_StatsService
    
    -- SessionService
    if SessionService then
        self.services.session = SessionService.New({
            database = self.adapters.database,
            wowApi = self.adapters.wowApi,
            time = self.adapters.time,
            eventBus = self.adapters.eventBus,
            logger = self.adapters.logger,
        })
    end
    
    -- StageService
    if StageService then
        self.services.stage = StageService.New({
            database = self.adapters.database,
            wowApi = self.adapters.wowApi,
            eventBus = self.adapters.eventBus,
            logger = self.adapters.logger,
            sessionService = self.services.session,
        })
    end
    
    -- EventService
    if EventService then
        self.services.event = EventService.New({
            database = self.adapters.database,
            wowApi = self.adapters.wowApi,
            sessionService = self.services.session,
            stageService = self.services.stage,
            eventBus = self.adapters.eventBus,
            logger = self.adapters.logger,
        })
    end
    
    -- StuckService
    if StuckService then
        self.services.stuck = StuckService.New({
            wowApi = self.adapters.wowApi,
            sessionService = self.services.session,
            eventBus = self.adapters.eventBus,
            logger = self.adapters.logger,
        })
    end
    
    -- StatsService
    if StatsService then
        self.services.stats = StatsService.New({
            database = self.adapters.database,
            time = self.adapters.time,
            logger = self.adapters.logger,
        })
    end
    
    return true
end

function addon:CreateUI()
    local StatsPanelUI = _G.TitanPerformanceV7_UI_StatsPanelUI
    local StatusIndicatorUI = _G.TitanPerformanceV7_UI_StatusIndicatorUI
    local SlashCommandsUI = _G.TitanPerformanceV7_UI_SlashCommandsUI
    
    -- StatsPanelUI
    if StatsPanelUI then
        self.ui.statsPanel = StatsPanelUI.New({
            statsService = self.services.stats,
            logger = self.adapters.logger,
        })
    end
    
    -- StatusIndicatorUI
    if StatusIndicatorUI then
        self.ui.statusIndicator = StatusIndicatorUI.New({
            stuckService = self.services.stuck,
            logger = self.adapters.logger,
        })
    end
    
    -- SlashCommandsUI
    if SlashCommandsUI then
        self.ui.slashCommands = SlashCommandsUI.New({
            stageService = self.services.stage,
            sessionService = self.services.session,
            statsService = self.services.stats,
            statsPanelUI = self.ui.statsPanel,
            statusIndicatorUI = self.ui.statusIndicator,
            logger = self.adapters.logger,
        })
    end
    
    return true
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function addon:InitAdapters()
    -- Инициализируем базу данных первой
    if self.adapters.database and self.adapters.database.Init then
        self.adapters.database:Init()
    end
    return true
end

function addon:InitServices()
    -- Порядок важен из-за зависимостей
    if self.services.session then
        InitializeModule("SessionService", self.services.session)
    end
    if self.services.stage then
        InitializeModule("StageService", self.services.stage)
    end
    if self.services.event then
        InitializeModule("EventService", self.services.event)
    end
    if self.services.stuck then
        InitializeModule("StuckService", self.services.stuck)
    end
    -- StatsService не требует инициализации
    
    return true
end

function addon:InitUI()
    if self.ui.statsPanel then
        InitializeModule("StatsPanelUI", self.ui.statsPanel)
    end
    if self.ui.statusIndicator then
        InitializeModule("StatusIndicatorUI", self.ui.statusIndicator)
    end
    if self.ui.slashCommands then
        InitializeModule("SlashCommandsUI", self.ui.slashCommands)
    end
    
    return true
end

-- ============================================================================
-- ПОДПИСКА НА СОБЫТИЯ
-- ============================================================================

function addon:SubscribeToEvents()
    local eventBus = self.adapters.eventBus
    local eventService = self.services.event
    
    if not eventBus or not eventService then
        return
    end
    
    -- Обработчики для детальной статистики
    eventBus:Subscribe("PLAYER_DEATH", function(data)
        if eventService.HandlePlayerDeath then
            eventService:HandlePlayerDeath(data)
        end
    end)
    
    eventBus:Subscribe("MOB_KILL", function(data)
        if eventService.HandleMobKill then
            eventService:HandleMobKill(data)
        end
    end)
    
    eventBus:Subscribe("QUEST_COMPLETE", function(data)
        if eventService.HandleQuestComplete then
            eventService:HandleQuestComplete(data)
        end
    end)
    
    eventBus:Subscribe("XP_GAIN", function(data)
        if eventService.HandleXPGain then
            eventService:HandleXPGain(data)
        end
    end)
    
    eventBus:Subscribe("GOLD_GAIN", function(data)
        if eventService.HandleGoldGain then
            eventService:HandleGoldGain(data)
        end
    end)
    
    eventBus:Subscribe("LEVEL_UP", function(data)
        if eventService.HandleLevelUp then
            eventService:HandleLevelUp(data)
        end
    end)
    
    eventBus:Subscribe("PROFESSION_SKILL_UP", function(data)
        if eventService.HandleProfessionSkillUp then
            eventService:HandleProfessionSkillUp(data)
        end
    end)
    
    eventBus:Subscribe("STUCK_DETECTED", function(data)
        if eventService.HandleStuck then
            eventService:HandleStuck(data)
        end
    end)
    
    eventBus:Subscribe("ZONE_CHANGED", function(data)
        if eventService.HandleZoneChange then
            eventService:HandleZoneChange(data)
        end
    end)
    
    -- Таймер для обновления /played
    if C_Timer then
        C_Timer.NewTicker(60, function()
            if eventService.UpdatePlayedTime then
                eventService:UpdatePlayedTime()
            end
        end)
    end
end

-- ============================================================================
-- ОБРАБОТЧИКИ СОБЫТИЙ ЖИЗНЕННОГО ЦИКЛА
-- ============================================================================

-- Регистрация событий жизненного цикла
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == "TitanPerformance" then
            addon:OnAddonLoaded()
        end
    elseif event == "PLAYER_LOGIN" then
        addon:OnPlayerLogin()
    elseif event == "PLAYER_LOGOUT" then
        addon:OnPlayerLogout()
    end
end)

-- ============================================================================
-- ОСНОВНЫЕ ФУНКЦИИ ЖИЗНЕННОГО ЦИКЛА
-- ============================================================================

function addon:OnAddonLoaded()
    print("TitanPerformance V7: Loading...")
    
    -- Создаем адаптеры
    self:CreateAdapters()
    
    -- Инициализируем адаптеры (только база данных)
    self:InitAdapters()
end

function addon:OnPlayerLogin()
    print("TitanPerformance V7: Initializing...")
    
    -- Создаем и инициализируем сервисы
    self:CreateServices()
    self:InitServices()
    
    -- Создаем и инициализируем UI
    self:CreateUI()
    self:InitUI()
    
    -- Подписываемся на события
    self:SubscribeToEvents()
    
    -- Очищаем старые данные
    if self.adapters.database and self.adapters.database.CleanOldData then
        SafeCall(self.adapters.database.CleanOldData, self.adapters.database, DATA_CLEANUP_DAYS)
    end
    
    print("TitanPerformance V7: Ready! Type /tp for commands.")
    
    -- Публикуем событие готовности
    if self.adapters.eventBus and self.adapters.eventBus.Publish then
        self.adapters.eventBus:Publish("ADDON_READY", {
            version = "7.0.0",
        })
    end
end

function addon:OnPlayerLogout()
    print("TitanPerformance V7: Saving data...")
    
    -- Завершаем работу сервисов в обратном порядке
    if self.services.stuck and self.services.stuck.Shutdown then
        SafeCall(self.services.stuck.Shutdown, self.services.stuck)
    end
    
    if self.services.event and self.services.event.Shutdown then
        SafeCall(self.services.event.Shutdown, self.services.event)
    end
    
    if self.services.stage and self.services.stage.Shutdown then
        SafeCall(self.services.stage.Shutdown, self.services.stage)
    end
    
    if self.services.session and self.services.session.Shutdown then
        SafeCall(self.services.session.Shutdown, self.services.session)
    end
    
    -- Завершаем работу UI
    if self.ui.statsPanel and self.ui.statsPanel.Shutdown then
        SafeCall(self.ui.statsPanel.Shutdown, self.ui.statsPanel)
    end
    
    if self.ui.statusIndicator and self.ui.statusIndicator.Shutdown then
        SafeCall(self.ui.statusIndicator.Shutdown, self.ui.statusIndicator)
    end
    
    print("TitanPerformance V7: Data saved.")
end

-- ============================================================================
-- ГЛОБАЛЬНЫЙ ДОСТУП
-- ============================================================================

-- Публикация аддона в глобальном пространстве имен
_G.TitanPerformanceV7 = addon
