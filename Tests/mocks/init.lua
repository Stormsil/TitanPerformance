--[[
    ============================================================================
    Tests/mocks/init.lua - Инициализация всех моков
    ============================================================================
    
    Подключает все мок-объекты для использования в тестах.
    ============================================================================
]]

local Mocks = {}

-- Загрузка всех моков
Mocks.DatabasePort = require("Tests.mocks.MockDatabasePort")
Mocks.WoWApiPort = require("Tests.mocks.MockWoWApiPort")
Mocks.TimePort = require("Tests.mocks.MockTimePort")
Mocks.EventBusPort = require("Tests.mocks.MockEventBusPort")
Mocks.LoggerPort = require("Tests.mocks.MockLoggerPort")

--- Создает полный набор моков для тестирования Domain Services
function Mocks.CreateFullSet()
    return {
        database = Mocks.DatabasePort.New(),
        wowApi = Mocks.WoWApiPort.New(),
        time = Mocks.TimePort.New(),
        eventBus = Mocks.EventBusPort.New(),
        logger = Mocks.LoggerPort.New(),
    }
end

--- Создает минимальный набор моков (только необходимое)
function Mocks.CreateMinimalSet()
    return {
        database = Mocks.DatabasePort.New(),
        wowApi = Mocks.WoWApiPort.New(),
        time = Mocks.TimePort.New(),
    }
end

return Mocks
