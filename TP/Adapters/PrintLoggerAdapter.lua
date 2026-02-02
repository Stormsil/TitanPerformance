--[[
    ============================================================================
    Adapters/PrintLoggerAdapter.lua - Адаптер для логирования через print
    ============================================================================
    
    Простая реализация LoggerPort использующая print() для вывода.
    ============================================================================
]]

local PrintLoggerAdapter = {}
PrintLoggerAdapter.__index = PrintLoggerAdapter

-- Уровни логирования
local LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4,
    NONE = 5,
}

local LEVEL_NAMES = {
    [1] = "DEBUG",
    [2] = "INFO",
    [3] = "WARN",
    [4] = "ERROR",
    [5] = "NONE",
}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function PrintLoggerAdapter.New()
    local self = setmetatable({}, PrintLoggerAdapter)
    self.level = LEVELS.INFO
    self.prefix = "[TitanPerf]"
    self.showTimestamp = false
    self.globalContext = {}
    self.traces = {}
    self.debugMode = false
    self.history = {}
    self.maxHistory = 100
    return self
end

-- ============================================================================
-- БАЗОВОЕ ЛОГИРОВАНИЕ
-- ============================================================================

function PrintLoggerAdapter:Debug(message, context)
    self:Log(LEVELS.DEBUG, message, context)
end

function PrintLoggerAdapter:Info(message, context)
    self:Log(LEVELS.INFO, message, context)
end

function PrintLoggerAdapter:Warn(message, context)
    self:Log(LEVELS.WARN, message, context)
end

function PrintLoggerAdapter:Error(message, context)
    self:Log(LEVELS.ERROR, message, context)
end

-- ============================================================================
-- ВНУТРЕННИЕ МЕТОДЫ
-- ============================================================================

function PrintLoggerAdapter:Log(level, message, context)
    if level < self.level then
        return
    end
    
    -- Формируем строку лога
    local parts = {}
    
    -- Timestamp
    if self.showTimestamp then
        table.insert(parts, date("%H:%M:%S"))
    end
    
    -- Prefix
    if self.prefix and self.prefix ~= "" then
        table.insert(parts, self.prefix)
    end
    
    -- Level
    table.insert(parts, "[" .. (LEVEL_NAMES[level] or "UNKNOWN") .. "]")
    
    -- Message
    table.insert(parts, tostring(message))
    
    -- Context
    local contextStr = self:FormatContext(context)
    if contextStr and contextStr ~= "" then
        table.insert(parts, contextStr)
    end
    
    -- Вывод
    local logLine = table.concat(parts, " ")
    print(logLine)
    
    -- Сохраняем в историю если debug mode
    if self.debugMode then
        table.insert(self.history, 1, {
            timestamp = time(),
            level = level,
            message = message,
            context = context,
        })
        
        -- Ограничиваем историю
        while #self.history > self.maxHistory do
            table.remove(self.history)
        end
    end
end

function PrintLoggerAdapter:FormatContext(context)
    if not context then
        return nil
    end
    
    -- Объединяем с глобальным контекстом
    local combined = {}
    for k, v in pairs(self.globalContext) do
        combined[k] = v
    end
    for k, v in pairs(context) do
        combined[k] = v
    end
    
    if not next(combined) then
        return nil
    end
    
    -- Форматируем в строку
    local parts = {}
    for k, v in pairs(combined) do
        if type(v) == "table" then
            table.insert(parts, k .. "={...}")
        else
            table.insert(parts, k .. "=" .. tostring(v))
        end
    end
    
    return "{" .. table.concat(parts, ", ") .. "}"
end

-- ============================================================================
-- ФОРМАТИРОВАННОЕ ЛОГИРОВАНИЕ
-- ============================================================================

function PrintLoggerAdapter:Logf(level, format, ...)
    local message = string.format(format, ...)
    self:Log(level, message, nil)
end

function PrintLoggerAdapter:LogTable(level, label, data)
    if type(level) == "string" then
        level = LEVELS[level:upper()] or LEVELS.INFO
    end
    
    if level < self.level then
        return
    end
    
    print(self.prefix .. " [" .. LEVEL_NAMES[level] .. "] " .. label .. ":")
    
    if type(data) ~= "table" then
        print("  " .. tostring(data))
        return
    end
    
    for k, v in pairs(data) do
        if type(v) == "table" then
            print("  " .. tostring(k) .. " = {table}")
        else
            print("  " .. tostring(k) .. " = " .. tostring(v))
        end
    end
end

-- ============================================================================
-- НАСТРОЙКА
-- ============================================================================

function PrintLoggerAdapter:SetLevel(level)
    if type(level) == "string" then
        self.level = LEVELS[level:upper()] or LEVELS.INFO
    else
        self.level = level or LEVELS.INFO
    end
end

function PrintLoggerAdapter:GetLevel()
    return self.level
end

function PrintLoggerAdapter:SetPrefix(prefix)
    self.prefix = prefix
end

function PrintLoggerAdapter:SetShowTimestamp(enabled)
    self.showTimestamp = enabled
end

-- ============================================================================
-- КОНТЕКСТ
-- ============================================================================

function PrintLoggerAdapter:SetGlobalContext(context)
    self.globalContext = context or {}
end

function PrintLoggerAdapter:AddContext(context)
    if not context then
        return
    end
    
    for k, v in pairs(context) do
        self.globalContext[k] = v
    end
end

function PrintLoggerAdapter:ClearContext()
    self.globalContext = {}
end

-- ============================================================================
-- ТРАССИРОВКА
-- ============================================================================

function PrintLoggerAdapter:TraceStart(functionName, args)
    local traceId = functionName .. "_" .. time() .. "_" .. math.random(1000)
    
    self.traces[traceId] = {
        functionName = functionName,
        startTime = time(),
        args = args,
    }
    
    if self.debugMode then
        self:Debug("TRACE START: " .. functionName, args)
    end
    
    return traceId
end

function PrintLoggerAdapter:TraceEnd(traceId, result)
    local trace = self.traces[traceId]
    if not trace then
        return
    end
    
    local duration = time() - trace.startTime
    self.traces[traceId] = nil
    
    if self.debugMode then
        self:Debug("TRACE END: " .. trace.functionName .. " (" .. duration .. "s)", result)
    end
end

function PrintLoggerAdapter:LogTiming(label, startTime)
    local duration = time() - startTime
    self:Debug(label .. " took " .. duration .. "s")
end

-- ============================================================================
-- ОТЛАДКА
-- ============================================================================

function PrintLoggerAdapter:SetDebugMode(enabled)
    self.debugMode = enabled
    
    if not enabled then
        self.history = {}
    end
end

function PrintLoggerAdapter:GetEventHistory(limit)
    limit = limit or #self.history
    
    local result = {}
    for i = 1, math.min(limit, #self.history) do
        result[i] = self.history[i]
    end
    
    return result
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Adapters_PrintLoggerAdapter = PrintLoggerAdapter

return PrintLoggerAdapter
