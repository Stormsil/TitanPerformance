--[[
    ============================================================================
    MockLoggerPort - Мок для LoggerPort
    ============================================================================
    
    Используется для тестирования логирования.
    Позволяет проверять какие сообщения были залогированы.
    ============================================================================
]]

local MockLoggerPort = {}
MockLoggerPort.__index = MockLoggerPort

local LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4,
    NONE = 5
}

--- Создает новый мок LoggerPort
function MockLoggerPort.New()
    local self = setmetatable({}, MockLoggerPort)
    
    -- История логов
    self.logs = {}
    
    -- Минимальный уровень логирования
    self.level = LEVELS.DEBUG
    
    -- Флаг для вывода в консоль
    self.printToConsole = false
    
    return self
end

-- ============================================================================
-- БАЗОВОЕ ЛОГИРОВАНИЕ
-- ============================================================================

function MockLoggerPort:Debug(message, context)
    self:Log("DEBUG", message, context)
end

function MockLoggerPort:Info(message, context)
    self:Log("INFO", message, context)
end

function MockLoggerPort:Warn(message, context)
    self:Log("WARN", message, context)
end

function MockLoggerPort:Error(message, context)
    self:Log("ERROR", message, context)
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
-- ============================================================================

function MockLoggerPort:Log(level, message, context)
    local levelNum = LEVELS[level] or LEVELS.INFO
    
    if levelNum < self.level then
        return
    end
    
    local entry = {
        level = level,
        message = message,
        context = context,
        timestamp = os.time(),
    }
    
    table.insert(self.logs, entry)
    
    if self.printToConsole then
        local contextStr = ""
        if context then
            contextStr = " " .. self:TableToString(context)
        end
        print(string.format("[%s] %s%s", level, message, contextStr))
    end
end

function MockLoggerPort:TableToString(tbl)
    if type(tbl) ~= "table" then
        return tostring(tbl)
    end
    
    local parts = {}
    for k, v in pairs(tbl) do
        table.insert(parts, k .. "=" .. tostring(v))
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

-- ============================================================================
-- ФОРМАТИРОВАННОЕ ЛОГИРОВАНИЕ
-- ============================================================================

function MockLoggerPort:Logf(level, formatStr, ...)
    local message = string.format(formatStr, ...)
    self:Log(level, message, nil)
end

function MockLoggerPort:LogTable(level, label, data)
    self:Log(level, label .. ": " .. self:TableToString(data), nil)
end

-- ============================================================================
-- НАСТРОЙКА
-- ============================================================================

function MockLoggerPort:SetLevel(level)
    if type(level) == "string" then
        self.level = LEVELS[level] or LEVELS.DEBUG
    else
        self.level = level or LEVELS.DEBUG
    end
end

function MockLoggerPort:GetLevel()
    return self.level
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ ТЕСТОВ
-- ============================================================================

--- Получает все логи
function MockLoggerPort:GetLogs()
    return self.logs
end

--- Получает логи по уровню
function MockLoggerPort:GetLogsByLevel(level)
    local result = {}
    for _, log in ipairs(self.logs) do
        if log.level == level then
            table.insert(result, log)
        end
    end
    return result
end

--- Проверяет, было ли сообщение залогировано
function MockLoggerPort:WasLogged(messagePattern)
    for _, log in ipairs(self.logs) do
        if log.message:find(messagePattern) then
            return true
        end
    end
    return false
end

--- Проверяет, было ли сообщение залогировано с определенным уровнем
function MockLoggerPort:WasLoggedWithLevel(level, messagePattern)
    for _, log in ipairs(self.logs) do
        if log.level == level and log.message:find(messagePattern) then
            return true
        end
    end
    return false
end

--- Получает последний лог
function MockLoggerPort:GetLastLog()
    return self.logs[#self.logs]
end

--- Получает количество логов
function MockLoggerPort:GetLogCount()
    return #self.logs
end

--- Очищает историю логов
function MockLoggerPort:Clear()
    self.logs = {}
end

--- Сбрасывает все данные
function MockLoggerPort:Reset()
    self:Clear()
    self.level = LEVELS.DEBUG
    self.printToConsole = false
end

--- Включает/выключает вывод в консоль
function MockLoggerPort:SetPrintToConsole(enabled)
    self.printToConsole = enabled
end

return MockLoggerPort
