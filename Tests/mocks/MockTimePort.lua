--[[
    ============================================================================
    MockTimePort - Мок для TimePort
    ============================================================================
    
    Используется для тестирования временных зависимостей.
    Позволяет контролировать время в тестах.
    ============================================================================
]]

local MockTimePort = {}
MockTimePort.__index = MockTimePort

--- Создает новый мок TimePort
function MockTimePort.New()
    local self = setmetatable({}, MockTimePort)
    
    -- Базовое время (2026-02-01 12:00:00 UTC)
    self.timestamp = 1706788800
    self.dateFormat = "%Y-%m-%d"
    self.timeFormat = "%H:%M:%S"
    
    return self
end

-- ============================================================================
-- ПОЛУЧЕНИЕ ВРЕМЕНИ
-- ============================================================================

function MockTimePort:GetTimestamp()
    return self.timestamp
end

function MockTimePort:GetDate(format)
    format = format or self.dateFormat
    return os.date(format, self.timestamp)
end

function MockTimePort:GetTime(format)
    format = format or self.timeFormat
    return os.date(format, self.timestamp)
end

function MockTimePort:GetDateTime()
    return os.date("%Y-%m-%d %H:%M:%S", self.timestamp)
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ
-- ============================================================================

function MockTimePort:FormatDate(timestamp, format)
    format = format or self.dateFormat
    return os.date(format, timestamp or self.timestamp)
end

function MockTimePort:FormatTime(timestamp, format)
    format = format or self.timeFormat
    return os.date(format, timestamp or self.timestamp)
end

function MockTimePort:FormatDuration(seconds)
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

function MockTimePort:FormatDurationCompact(seconds)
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

function MockTimePort:GetTimeDiff(startTime, endTime)
    endTime = endTime or self.timestamp
    return endTime - startTime
end

function MockTimePort:IsNewDay(lastTimestamp)
    local lastDate = os.date("%Y-%m-%d", lastTimestamp or 0)
    local currentDate = self:GetDate()
    return lastDate ~= currentDate
end

function MockTimePort:GetHour()
    return tonumber(os.date("%H", self.timestamp)) or 0
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ ТЕСТОВ
-- ============================================================================

--- Устанавливает текущий timestamp
function MockTimePort:SetTimestamp(timestamp)
    self.timestamp = timestamp
end

--- Устанавливает дату и время из строки
function MockTimePort:SetDateTime(dateTimeStr)
    -- Формат: "2026-02-01 14:30:00"
    local year, month, day, hour, min, sec = dateTimeStr:match("(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)")
    if year then
        self.timestamp = os.time({
            year = tonumber(year),
            month = tonumber(month),
            day = tonumber(day),
            hour = tonumber(hour),
            min = tonumber(min),
            sec = tonumber(sec),
        })
    end
end

--- Устанавливает только дату
function MockTimePort:SetDate(dateStr)
    -- Формат: "2026-02-01"
    local year, month, day = dateStr:match("(%d+)-(%d+)-(%d+)")
    if year then
        local currentTime = os.date("*t", self.timestamp)
        self.timestamp = os.time({
            year = tonumber(year),
            month = tonumber(month),
            day = tonumber(day),
            hour = currentTime.hour,
            min = currentTime.min,
            sec = currentTime.sec,
        })
    end
end

--- Устанавливает только время
function MockTimePort:SetTime(timeStr)
    -- Формат: "14:30:00"
    local hour, min, sec = timeStr:match("(%d+):(%d+):(%d+)")
    if hour then
        local currentDate = os.date("*t", self.timestamp)
        self.timestamp = os.time({
            year = currentDate.year,
            month = currentDate.month,
            day = currentDate.day,
            hour = tonumber(hour),
            min = tonumber(min),
            sec = tonumber(sec),
        })
    end
end

--- Перематывает время вперед на указанное количество секунд
function MockTimePort:Advance(seconds)
    self.timestamp = self.timestamp + seconds
end

--- Перематывает время вперед на указанное количество минут
function MockTimePort:AdvanceMinutes(minutes)
    self:Advance(minutes * 60)
end

--- Перематывает время вперед на указанное количество часов
function MockTimePort:AdvanceHours(hours)
    self:Advance(hours * 3600)
end

--- Перематывает время вперед на указанное количество дней
function MockTimePort:AdvanceDays(days)
    self:Advance(days * 86400)
end

--- Сбрасывает время к дефолтному значению
function MockTimePort:Reset()
    self.timestamp = 1706788800
end

return MockTimePort
