--[[
    ============================================================================
    Adapters/SystemTimeAdapter.lua - Адаптер для системного времени
    ============================================================================
    
    Реализация TimePort использующая системное время.
    ============================================================================
]]

local SystemTimeAdapter = {}
SystemTimeAdapter.__index = SystemTimeAdapter

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function SystemTimeAdapter.New()
    local self = setmetatable({}, SystemTimeAdapter)
    return self
end

-- ============================================================================
-- ПОЛУЧЕНИЕ ВРЕМЕНИ
-- ============================================================================

function SystemTimeAdapter:GetTimestamp()
    return time()
end

function SystemTimeAdapter:GetDate(format)
    format = format or "%Y-%m-%d"
    return date(format)
end

function SystemTimeAdapter:GetTime(format)
    format = format or "%H:%M:%S"
    return date(format)
end

function SystemTimeAdapter:GetDateTime()
    return date("%Y-%m-%d %H:%M:%S")
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ
-- ============================================================================

function SystemTimeAdapter:FormatDate(timestamp, format)
    if not timestamp then
        return "Unknown"
    end
    
    format = format or "%Y-%m-%d"
    return date(format, timestamp) or "Invalid"
end

function SystemTimeAdapter:FormatTime(timestamp, format)
    if not timestamp then
        return "Unknown"
    end
    
    format = format or "%H:%M:%S"
    return date(format, timestamp) or "Invalid"
end

function SystemTimeAdapter:FormatDuration(seconds)
    if not seconds or seconds <= 0 then
        return "0s"
    end
    
    seconds = math.floor(seconds)
    
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60
    
    if hours > 0 then
        return string.format("%dh %dm %ds", hours, minutes, secs)
    elseif minutes > 0 then
        return string.format("%dm %ds", minutes, secs)
    else
        return string.format("%ds", secs)
    end
end

function SystemTimeAdapter:FormatDurationCompact(seconds)
    if not seconds or seconds <= 0 then
        return "0:00"
    end
    
    seconds = math.floor(seconds)
    
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60
    
    if hours > 0 then
        return string.format("%d:%02d:%02d", hours, minutes, secs)
    else
        return string.format("%d:%02d", minutes, secs)
    end
end

-- ============================================================================
-- РАСЧЕТЫ
-- ============================================================================

function SystemTimeAdapter:GetTimeDiff(startTime, endTime)
    if not startTime then
        return 0
    end
    
    endTime = endTime or time()
    return endTime - startTime
end

function SystemTimeAdapter:IsNewDay(lastDate)
    if not lastDate then
        return true
    end
    
    local today = date("%Y-%m-%d")
    return lastDate ~= today
end

function SystemTimeAdapter:GetStartOfDay()
    local now = time()
    local dateTable = date("*t", now)
    dateTable.hour = 0
    dateTable.min = 0
    dateTable.sec = 0
    return time(dateTable)
end

function SystemTimeAdapter:GetEndOfDay()
    local now = time()
    local dateTable = date("*t", now)
    dateTable.hour = 23
    dateTable.min = 59
    dateTable.sec = 59
    return time(dateTable)
end

function SystemTimeAdapter:AddDays(dateStr, days)
    if not dateStr then
        return nil
    end
    
    -- Парсим дату
    local year, month, day = dateStr:match("(%d+)-(%d+)-(%d+)")
    if not year then
        return nil
    end
    
    local timestamp = time({
        year = tonumber(year),
        month = tonumber(month),
        day = tonumber(day),
    })
    
    if not timestamp then
        return nil
    end
    
    timestamp = timestamp + (days * 86400)
    return date("%Y-%m-%d", timestamp)
end

function SystemTimeAdapter:DaysBetween(date1, date2)
    if not date1 or not date2 then
        return 0
    end
    
    -- Парсим первую дату
    local year1, month1, day1 = date1:match("(%d+)-(%d+)-(%d+)")
    if not year1 then
        return 0
    end
    
    -- Парсим вторую дату
    local year2, month2, day2 = date2:match("(%d+)-(%d+)-(%d+)")
    if not year2 then
        return 0
    end
    
    local ts1 = time({
        year = tonumber(year1),
        month = tonumber(month1),
        day = tonumber(day1),
    })
    
    local ts2 = time({
        year = tonumber(year2),
        month = tonumber(month2),
        day = tonumber(day2),
    })
    
    if not ts1 or not ts2 then
        return 0
    end
    
    return math.floor(math.abs(ts2 - ts1) / 86400)
end

-- ============================================================================
-- ПАРСИНГ
-- ============================================================================

function SystemTimeAdapter:ParseDate(dateStr)
    if not dateStr then
        return nil
    end
    
    local year, month, day = dateStr:match("(%d+)-(%d+)-(%d+)")
    if not year then
        return nil
    end
    
    local timestamp = time({
        year = tonumber(year),
        month = tonumber(month),
        day = tonumber(day),
    })
    
    return timestamp
end

function SystemTimeAdapter:IsValidDateFormat(dateStr)
    if not dateStr then
        return false
    end
    
    local year, month, day = dateStr:match("^(%d%d%d%d)-(%d%d)-(%d%d)$")
    if not year then
        return false
    end
    
    year = tonumber(year)
    month = tonumber(month)
    day = tonumber(day)
    
    -- Базовая валидация
    if year < 2000 or year > 2100 then
        return false
    end
    
    if month < 1 or month > 12 then
        return false
    end
    
    if day < 1 or day > 31 then
        return false
    end
    
    return true
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Adapters_SystemTimeAdapter = SystemTimeAdapter

return SystemTimeAdapter
