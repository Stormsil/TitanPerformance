--[[
    ============================================================================
    Integration/Bootstrap.lua - Централизованная сборка приложения
    ============================================================================
    
    Этот файл отвечает за:
    - Создание всех компонентов
    - Связывание зависимостей
    - Инициализацию в правильном порядке
    - Управление жизненным циклом
    
    ============================================================================
]]

-- Core (чистые функции)
local Constants = require("Core.Constants")

-- Ports (интерфейсы)
-- (они не требуют require, это просто документация)

-- Adapters (реализации)
local SavedVariablesAdapter = require("Adapters.SavedVariablesAdapter")
local WoWApiAdapter = require("Adapters.WoWApiAdapter")
local SystemTimeAdapter = require("Adapters.SystemTimeAdapter")
local PrintLoggerAdapter = require("Adapters.PrintLoggerAdapter")
local EventBusAdapter = require("Adapters.EventBusAdapter")

-- Domain (сервисы)
local SessionService = require("Domain.SessionService")
local StageService = require("Domain.StageService")
local EventService = require("Domain.EventService")
local StuckService = require("Domain.StuckService")
local StatsService = require("Domain.StatsService")

-- UI
local StatsPanelUI = require("UI.StatsPanelUI")
local StatusIndicatorUI = require("UI.StatusIndicatorUI")
local SlashCommandsUI = require("UI.SlashCommandsUI")

-- ============================================================================
-- BOOTSTRAP
-- ============================================================================

local Bootstrap = {}
Bootstrap.__index = Bootstrap

function Bootstrap.New()
    local self = setmetatable({}, Bootstrap)
    
    -- Компоненты
    self.adapters = {}
    self.services = {}
    self.ui = {}
    
    -- Фрейм для событий
    self.frame = nil
    
    return self
end

-- ============================================================================
-- СОЗДАНИЕ КОМПОНЕНТОВ
-- ============================================================================

function Bootstrap:CreateAdapters()
    -- Создаем адаптеры (нет зависимостей друг от друга)
    self.adapters.wowApi = WoWApiAdapter.New()
    self.adapters.time = SystemTimeAdapter.New()
    self.adapters.logger = PrintLoggerAdapter.New()
    self.adapters.eventBus = EventBusAdapter.New()
    
    -- Database адаптер зависит от wowApi
    self.adapters.database = SavedVariablesAdapter.New(self.adapters.wowApi, self.adapters.logger)
    
    -- TSM Price Adapter
    self.adapters.tsmPrice = self:CreateTSMPriceAdapter(self.adapters.logger)
    
    -- Настройка логгера
    self.adapters.logger:SetPrefix("[TitanPerf]")
    self.adapters.logger:SetLevel("INFO")
    
    return true
end

function Bootstrap:CreateTSMPriceAdapter(logger)
    local TSMPriceAdapter = require("Adapters.TSMPriceAdapter")
    return TSMPriceAdapter.New(logger)
end

function Bootstrap:CreateServices()
    -- SessionService
    self.services.session = SessionService.New({
        database = self.adapters.database,
        wowApi = self.adapters.wowApi,
        time = self.adapters.time,
        eventBus = self.adapters.eventBus,
        logger = self.adapters.logger,
    })
    
    -- StageService
    self.services.stage = StageService.New({
        database = self.adapters.database,
        wowApi = self.adapters.wowApi,
        eventBus = self.adapters.eventBus,
        logger = self.adapters.logger,
        sessionService = self.services.session,
    })
    
    -- EventService
    self.services.event = EventService.New({
        database = self.adapters.database,
        wowApi = self.adapters.wowApi,
        sessionService = self.services.session,
        stageService = self.services.stage,
        eventBus = self.adapters.eventBus,
        logger = self.adapters.logger,
    })
    
    -- StuckService
    self.services.stuck = StuckService.New({
        wowApi = self.adapters.wowApi,
        sessionService = self.services.session,
        eventBus = self.adapters.eventBus,
        logger = self.adapters.logger,
    })
    
    -- StatsService
    self.services.stats = StatsService.New({
        database = self.adapters.database,
        time = self.adapters.time,
        logger = self.adapters.logger,
    })
    
    return true
end

function Bootstrap:CreateUI()
    -- StatsPanelUI
    self.ui.statsPanel = StatsPanelUI.New({
        statsService = self.services.stats,
        logger = self.adapters.logger,
    })
    
    -- StatusIndicatorUI
    self.ui.statusIndicator = StatusIndicatorUI.New({
        stuckService = self.services.stuck,
        logger = self.adapters.logger,
    })
    
    -- SlashCommandsUI
    self.ui.slashCommands = SlashCommandsUI.New({
        stageService = self.services.stage,
        sessionService = self.services.session,
        statsService = self.services.stats,
        statsPanelUI = self.ui.statsPanel,
        statusIndicatorUI = self.ui.statusIndicator,
        logger = self.adapters.logger,
    })
    
    return true
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function Bootstrap:InitAdapters()
    -- Инициализируем базу данных первой
    self.adapters.database:Init()
    
    return true
end

function Bootstrap:InitServices()
    -- Порядок важен из-за зависимостей
    self.services.session:Init()
    self.services.stage:Init()
    self.services.event:Init()
    self.services.stuck:Init()
    -- StatsService не требует инициализации
    
    return true
end

function Bootstrap:InitUI()
    self.ui.statsPanel:Init()
    self.ui.statusIndicator:Init()
    self.ui.slashCommands:Init()
    
    return true
end

-- ============================================================================
-- ЖИЗНЕННЫЙ ЦИКЛ
-- ============================================================================

function Bootstrap:OnAddonLoaded(addonName)
    if addonName ~= "TitanPerformance" then
        return
    end
    
    self.adapters.logger:Info("TitanPerformance V7 loading...")
    
    -- Создаем компоненты
    self:CreateAdapters()
    self:InitAdapters()
end

function Bootstrap:OnPlayerLogin()
    self.adapters.logger:Info("TitanPerformance V7 initializing...")
    
    -- Создаем и инициализируем сервисы
    self:CreateServices()
    self:InitServices()
    
    -- Создаем и инициализируем UI
    self:CreateUI()
    self:InitUI()
    
    -- Подписываемся на события
    self:SubscribeToEvents()
    
    -- Очищаем старые данные
    self.adapters.database:CleanOldData(Constants.DATA.CLEANUP_DAYS)
    
    self.adapters.logger:Info("TitanPerformance V7 ready! Type /tp for commands.")
    
    -- Публикуем событие готовности
    self.adapters.eventBus:Publish("ADDON_READY", {
        version = Constants.VERSION.ADDON,
    })
end

function Bootstrap:OnPlayerLogout()
    self.adapters.logger:Info("TitanPerformance V7 saving data...")
    
    -- Завершаем работу сервисов в обратном порядке
    if self.services.stuck then
        self.services.stuck:Shutdown()
    end
    
    if self.services.event then
        self.services.event:Shutdown()
    end
    
    if self.services.stage then
        self.services.stage:Shutdown()
    end
    
    if self.services.session then
        self.services.session:Shutdown()
    end
    
    -- Завершаем работу UI
    if self.ui.statsPanel then
        self.ui.statsPanel:Shutdown()
    end
    
    if self.ui.statusIndicator then
        self.ui.statusIndicator:Shutdown()
    end
end

-- ============================================================================
-- СОБЫТИЯ
-- ============================================================================

function Bootstrap:SubscribeToEvents()
    local eventBus = self.adapters.eventBus
    local eventService = self.services.event
    
    -- Подписываемся на кастомные события для детальной статистики
    
    -- Обработчики для детальной статистики
    eventBus:Subscribe("PLAYER_DEATH", function(data)
        eventService:HandlePlayerDeath(data)
    end)
    
    eventBus:Subscribe("MOB_KILL", function(data)
        eventService:HandleMobKill(data)
    end)
    
    eventBus:Subscribe("QUEST_COMPLETE", function(data)
        eventService:HandleQuestComplete(data)
    end)
    
    eventBus:Subscribe("XP_GAIN", function(data)
        eventService:HandleXPGain(data)
    end)
    
    eventBus:Subscribe("GOLD_GAIN", function(data)
        eventService:HandleGoldGain(data)
    end)
    
    eventBus:Subscribe("LEVEL_UP", function(data)
        eventService:HandleLevelUp(data)
    end)
    
    eventBus:Subscribe("PROFESSION_SKILL_UP", function(data)
        eventService:HandleProfessionSkillUp(data)
    end)
    
    eventBus:Subscribe("STUCK_DETECTED", function(data)
        eventService:HandleStuck(data)
    end)
    
    eventBus:Subscribe("ZONE_CHANGED", function(data)
        eventService:HandleZoneChange(data)
    end)
    
    -- Например, можно подписаться на смену стадии
    eventBus:Subscribe("STAGE_CHANGED", function(data)
        self.adapters.logger:Info("Stage changed event received", data)
    end)
    
    -- Таймер для обновления /played
    if C_Timer then
        C_Timer.NewTicker(60, function()
            eventService:UpdatePlayedTime()
        end)
    end
end

function Bootstrap:CreateEventFrame()
    self.frame = CreateFrame("Frame")
    
    self.frame:RegisterEvent("ADDON_LOADED")
    self.frame:RegisterEvent("PLAYER_LOGIN")
    self.frame:RegisterEvent("PLAYER_LOGOUT")
    
    local selfRef = self
    self.frame:SetScript("OnEvent", function(_, event, ...)
        if event == "ADDON_LOADED" then
            selfRef:OnAddonLoaded(...)
        elseif event == "PLAYER_LOGIN" then
            selfRef:OnPlayerLogin()
        elseif event == "PLAYER_LOGOUT" then
            selfRef:OnPlayerLogout()
        end
    end)
end

-- ============================================================================
-- ЗАПУСК
-- ============================================================================

function Bootstrap:Start()
    self:CreateEventFrame()
end

-- ============================================================================
-- ГЛОБАЛЬНЫЙ ДОСТУП
-- ============================================================================

-- Создаем глобальный объект для отладки
_G.TitanPerformanceV7 = {
    Bootstrap = nil,
    GetService = function(name)
        local bs = _G.TitanPerformanceV7.Bootstrap
        if bs and bs.services then
            return bs.services[name]
        end
        return nil
    end,
    GetAdapter = function(name)
        local bs = _G.TitanPerformanceV7.Bootstrap
        if bs and bs.adapters then
            return bs.adapters[name]
        end
        return nil
    end,
    GetUI = function(name)
        local bs = _G.TitanPerformanceV7.Bootstrap
        if bs and bs.ui then
            return bs.ui[name]
        end
        return nil
    end,
}

-- Создаем и запускаем бутстрап
local bootstrap = Bootstrap.New()
_G.TitanPerformanceV7.Bootstrap = bootstrap
bootstrap:Start()

return Bootstrap
