--[[
    ============================================================================
    TimePort - Интерфейс для работы со временем
    ============================================================================
    
    Изоляция работы со временем позволяет:
    - Тестировать временные зависимости (сессии, архивация)
    - Симулировать прохождение времени в тестах
    - Контролировать форматирование дат
    
    ============================================================================
]]

local TimePort = {}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function TimePort.New()
    error("TimePort is an interface and cannot be instantiated directly. Use an implementation.")
end

-- ============================================================================
-- ПОЛУЧЕНИЕ ВРЕМЕНИ
-- ============================================================================

--- Получает текущее время в формате Unix timestamp
--- @return number Unix timestamp
function TimePort:GetTimestamp()
    error("Method GetTimestamp must be implemented")
end

--- Получает текущую дату в формате строки
--- @param format string|nil формат даты (по умолчанию "%Y-%m-%d")
--- @return string отформатированная дата
function TimePort:GetDate(format)
    error("Method GetDate must be implemented")
end

--- Получает текущее время
--- @param format string|nil формат времени (по умолчанию "%H:%M:%S")
--- @return string отформатированное время
function TimePort:GetTime(format)
    error("Method GetTime must be implemented")
end

--- Получает текущую дату и время
--- @return string дата в формате "YYYY-MM-DD HH:MM:SS"
function TimePort:GetDateTime()
    error("Method GetDateTime must be implemented")
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ
-- ============================================================================

--- Форматирует timestamp в строку даты
--- @param timestamp number Unix timestamp
--- @param format string|nil формат (по умолчанию "%Y-%m-%d")
--- @return string отформатированная дата
function TimePort:FormatDate(timestamp, format)
    error("Method FormatDate must be implemented")
end

--- Форматирует timestamp в строку времени
--- @param timestamp number Unix timestamp
--- @param format string|nil формат (по умолчанию "%H:%M:%S")
--- @return string отформатированное время
function TimePort:FormatTime(timestamp, format)
    error("Method FormatTime must be implemented")
end

--- Форматирует длительность в секундах в читаемый формат
--- @param seconds number длительность в секундах
--- @return string отформатированная длительность (например "2h 30m 15s")
function TimePort:FormatDuration(seconds)
    error("Method FormatDuration must be implemented")
end

--- Форматирует длительность в компактный формат
--- @param seconds number длительность в секундах
--- @return string отформатированная длительность (например "2:30:15")
function TimePort:FormatDurationCompact(seconds)
    error("Method FormatDurationCompact must be implemented")
end

-- ============================================================================
-- РАСЧЕТЫ
-- ============================================================================

--- Вычисляет разницу между двумя timestamp
--- @param startTime number начальное время
--- @param endTime number|nil конечное время (nil = текущее)
--- @return number разница в секундах
function TimePort:GetTimeDiff(startTime, endTime)
    error("Method GetTimeDiff must be implemented")
end

--- Проверяет, наступил ли следующий день
--- @param lastDate string дата в формате "YYYY-MM-DD"
--- @return boolean true если наступил новый день
function TimePort:IsNewDay(lastDate)
    error("Method IsNewDay must be implemented")
end

--- Получает начало текущего дня (00:00:00)
--- @return number Unix timestamp начала дня
function TimePort:GetStartOfDay()
    error("Method GetStartOfDay must be implemented")
end

--- Получает конец текущего дня (23:59:59)
--- @return number Unix timestamp конца дня
function TimePort:GetEndOfDay()
    error("Method GetEndOfDay must be implemented")
end

--- Добавляет дни к дате
--- @param dateStr string дата в формате "YYYY-MM-DD"
--- @param days number количество дней
--- @return string новая дата
function TimePort:AddDays(dateStr, days)
    error("Method AddDays must be implemented")
end

--- Вычисляет разницу в днях между датами
--- @param date1 string дата в формате "YYYY-MM-DD"
--- @param date2 string дата в формате "YYYY-MM-DD"
--- @return number разница в днях
function TimePort:DaysBetween(date1, date2)
    error("Method DaysBetween must be implemented")
end

-- ============================================================================
-- ПАРСИНГ
-- ============================================================================

--- Парсит строку даты в timestamp
--- @param dateStr string дата в формате "YYYY-MM-DD"
--- @return number|nil Unix timestamp или nil если невалидно
function TimePort:ParseDate(dateStr)
    error("Method ParseDate must be implemented")
end

--- Проверяет валидность формата даты
--- @param dateStr string строка для проверки
--- @return boolean true если формат корректен
function TimePort:IsValidDateFormat(dateStr)
    error("Method IsValidDateFormat must be implemented")
end

return TimePort
