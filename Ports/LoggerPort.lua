--[[
    ============================================================================
    LoggerPort - Интерфейс для логирования
    ============================================================================
    
    Изоляция логирования позволяет:
    - Контролировать вывод в тестах (отключать или перехватывать)
    - Добавлять структурированное логирование
    - Легко менять реализацию (print, файл, UI и т.д.)
    
    ============================================================================
]]

local LoggerPort = {}

-- Уровни логирования
LoggerPort.LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4,
    NONE = 5
}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function LoggerPort.New()
    error("LoggerPort is an interface and cannot be instantiated directly. Use an implementation.")
end

-- ============================================================================
-- БАЗОВОЕ ЛОГИРОВАНИЕ
-- ============================================================================

--- Логирует сообщение уровня DEBUG
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Debug(message, context)
    error("Method Debug must be implemented")
end

--- Логирует сообщение уровня INFO
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Info(message, context)
    error("Method Info must be implemented")
end

--- Логирует сообщение уровня WARN
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Warn(message, context)
    error("Method Warn must be implemented")
end

--- Логирует сообщение уровня ERROR
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Error(message, context)
    error("Method Error must be implemented")
end

-- ============================================================================
-- ФОРМАТИРОВАННОЕ ЛОГИРОВАНИЕ
-- ============================================================================

--- Логирует отформатированное сообщение
--- @param level string уровень логирования
--- @param format string формат строки
--- @param ... any аргументы для форматирования
function LoggerPort:Logf(level, format, ...)
    error("Method Logf must be implemented")
end

--- Логирует таблицу/объект
--- @param level string уровень логирования
--- @param label string метка
--- @param data table данные для логирования
function LoggerPort:LogTable(level, label, data)
    error("Method LogTable must be implemented")
end

-- ============================================================================
-- НАСТРОЙКА
-- ============================================================================

--- Устанавливает минимальный уровень логирования
--- @param level number|string уровень из LEVELS
function LoggerPort:SetLevel(level)
    error("Method SetLevel must be implemented")
end

--- Получает текущий уровень логирования
--- @return number текущий уровень
function LoggerPort:GetLevel()
    error("Method GetLevel must be implemented")
end

--- Устанавливает префикс для всех сообщений
--- @param prefix string префикс
function LoggerPort:SetPrefix(prefix)
    error("Method SetPrefix must be implemented")
end

--- Включает/выключает вывод времени
--- @param enabled boolean
function LoggerPort:SetShowTimestamp(enabled)
    error("Method SetShowTimestamp must be implemented")
end

-- ============================================================================
-- КОНТЕКСТ
-- ============================================================================

--- Устанавливает глобальный контекст для всех сообщений
--- @param context table контекст
function LoggerPort:SetGlobalContext(context)
    error("Method SetGlobalContext must be implemented")
end

--- Добавляет контекст к текущему
--- @param context table контекст для добавления
function LoggerPort:AddContext(context)
    error("Method AddContext must be implemented")
end

--- Очищает глобальный контекст
function LoggerPort:ClearContext()
    error("Method ClearContext must be implemented")
end

-- ============================================================================
-- ОТЛАДКА
-- ============================================================================

--- Начинает трассировку выполнения функции
--- @param functionName string имя функции
--- @param args table|nil аргументы
--- @return string traceId идентификатор трассировки
function LoggerPort:TraceStart(functionName, args)
    error("Method TraceStart must be implemented")
end

--- Завершает трассировку
--- @param traceId string идентификатор трассировки
--- @param result table|nil результат
function LoggerPort:TraceEnd(traceId, result)
    error("Method TraceEnd must be implemented")
end

--- Логирует время выполнения участка кода
--- @param label string метка
--- @param startTime number время начала (GetTime())
function LoggerPort:LogTiming(label, startTime)
    error("Method LogTiming must be implemented")
end

return LoggerPort
