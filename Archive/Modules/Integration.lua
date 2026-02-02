--[[
    Название модуля: Integration
    Назначение: Точка входа аддона, управление жизненным циклом и инициализация всех модулей
    Зависимости: Database, Session, StageManager, EventTracker, StatusIndicator, StatsPanel, SlashCommands, DailyArchive
    
    Основные функции:
    - OnAddonLoaded: Инициализация базы данных при загрузке аддона
    - OnPlayerLogin: Инициализация всех модулей при входе игрока
    - OnPlayerLogout: Сохранение данных и остановка таймеров при выходе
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

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--[[
    Название: SafeCall
    Назначение: Безопасный вызов функции с обработкой ошибок
    Параметры:
        - func: function - функция для вызова
        - ...: any - аргументы функции
    Возвращает: boolean - успешность выполнения
    Примечания: Использует pcall для перехвата ошибок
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
    Параметры:
        - moduleName: string - имя модуля
        - moduleTable: table - таблица модуля
    Возвращает: boolean - успешность инициализации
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
-- ОБРАБОТЧИКИ СОБЫТИЙ
-- ============================================================================

-- Регистрация событий жизненного цикла
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")

--[[
    Название: frame.OnEvent
    Назначение: Главный обработчик событий
    Параметры:
        - self: Frame - фрейм-получатель события
        - event: string - имя события
        - ...: any - дополнительные аргументы события
]]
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

--[[
    Название: addon.OnAddonLoaded
    Назначение: Инициализация при загрузке аддона
    Примечания: Вызывается до входа игрока в мир, инициализирует только базу данных
]]
function addon:OnAddonLoaded()
    -- Инициализация базы данных (критически важно делать первым делом)
    if addon.Database then
        local success = SafeCall(addon.Database.Init, addon.Database)
        if not success then
            print("TitanPerformance V7: CRITICAL - Database initialization failed!")
        end
    else
        print("TitanPerformance V7: CRITICAL - Database module not found!")
    end
end

--[[
    Название: addon.OnPlayerLogin
    Назначение: Инициализация всех модулей при входе игрока
    Примечания: Вызывается после полной загрузки персонажа
]]
function addon:OnPlayerLogin()
    print("TitanPerformance V7: Initializing...")
    
    -- Порядок инициализации важен из-за зависимостей
    local modulesToInit = {
        { name = "Session", table = addon.Session },
        { name = "StageManager", table = addon.StageManager },
        { name = "EventTracker", table = addon.EventTracker },
        { name = "StatusIndicator", table = addon.StatusIndicator },
        { name = "StatsPanel", table = addon.StatsPanel },
        { name = "SlashCommands", table = addon.SlashCommands },
    }
    
    -- Инициализация модулей
    for _, moduleInfo in ipairs(modulesToInit) do
        InitializeModule(moduleInfo.name, moduleInfo.table)
    end
    
    -- Проверка смены даты и архивация при необходимости
    if addon.DailyArchive then
        SafeCall(addon.DailyArchive.CheckDateChange, addon.DailyArchive)
    end
    
    -- Очистка старых данных
    if addon.DailyArchive then
        SafeCall(addon.DailyArchive.CleanOldData, addon.DailyArchive, DATA_CLEANUP_DAYS)
    end
    
    print("TitanPerformance V7: Ready! Type /tp for commands.")
end

--[[
    Название: addon.OnPlayerLogout
    Назначение: Сохранение данных и остановка таймеров при выходе
    Примечания: Гарантирует сохранение всех данных перед выходом
]]
function addon:OnPlayerLogout()
    -- Приостановка сессии
    if addon.Session then
        SafeCall(addon.Session.Pause, addon.Session)
    end
    
    -- Остановка авто-определения стадии
    if addon.StageManager then
        SafeCall(addon.StageManager.StopAutoDetection, addon.StageManager)
    end
    
    -- Остановка индикатора статуса
    if addon.StatusIndicator then
        SafeCall(addon.StatusIndicator.Shutdown, addon.StatusIndicator)
    end
    
    -- Остановка таймеров панели статистики
    if addon.StatsPanel then
        SafeCall(addon.StatsPanel.StopUpdateTimer, addon.StatsPanel)
    end
    
    print("TitanPerformance V7: Data saved.")
end

-- ============================================================================
-- ГЛОБАЛЬНЫЙ ДОСТУП
-- ============================================================================

-- Публикация аддона в глобальном пространстве имен
_G.TitanPerformance = addon
