--[[
    ============================================================================
    Core/Formatters.lua - Чистые функции форматирования
    ============================================================================
    
    Функции форматирования данных для отображения.
    Не зависят от WoW API, не имеют побочных эффектов.
    ============================================================================
]]

local Formatters = {}

-- ============================================================================
-- ФОРМАТИРОВАНИЕ ЧИСЕЛ
-- ============================================================================

--- Форматирует число с разделителями тысяч
--- @param number number число для форматирования
--- @return string отформатированное число
function Formatters.FormatNumber(number)
    if not number then
        return "0"
    end
    
    number = tonumber(number) or 0
    
    -- Для больших чисел используем сокращения
    if number >= 1000000 then
        return string.format("%.1fM", number / 1000000)
    elseif number >= 1000 then
        return string.format("%.1fk", number / 1000)
    else
        return tostring(math.floor(number))
    end
end

--- Форматирует число с точностью
--- @param number number число
--- @param decimals number количество знаков после запятой
--- @return string отформатированное число
function Formatters.FormatDecimal(number, decimals)
    decimals = decimals or 2
    number = tonumber(number) or 0
    return string.format("%." .. decimals .. "f", number)
end

--- Форматирует процент
--- @param value number значение (0-1 или 0-100)
--- @param useSign boolean добавлять знак %
--- @return string процент
function Formatters.FormatPercent(value, useSign)
    useSign = useSign ~= false  -- По умолчанию true
    value = tonumber(value) or 0
    
    -- Если значение > 1, считаем что уже в процентах
    if value <= 1 then
        value = value * 100
    end
    
    if useSign then
        return string.format("%.1f%%", value)
    else
        return string.format("%.1f", value)
    end
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ ВРЕМЕНИ
-- ============================================================================

--- Форматирует длительность в читаемый формат
--- @param seconds number длительность в секундах
--- @return string отформатированная длительность
function Formatters.FormatDuration(seconds)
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

--- Форматирует длительность в компактный формат
--- @param seconds number длительность в секундах
--- @return string компактная длительность
function Formatters.FormatDurationCompact(seconds)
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

--- Форматирует длительность в короткий формат
--- @param seconds number длительность в секундах
--- @return string короткая длительность
function Formatters.FormatDurationShort(seconds)
    if not seconds or seconds <= 0 then
        return "0s"
    end
    
    seconds = math.floor(seconds)
    
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    
    if hours > 0 then
        return string.format("%dh %dm", hours, minutes)
    elseif minutes > 0 then
        return string.format("%dm", minutes)
    else
        return string.format("%ds", seconds)
    end
end

--- Форматирует timestamp в дату
--- @param timestamp number Unix timestamp
--- @param format string|nil формат (по умолчанию "YYYY-MM-DD")
--- @return string отформатированная дата
function Formatters.FormatDate(timestamp, format)
    if not timestamp then
        return "Unknown"
    end
    
    format = format or "%Y-%m-%d"
    return os.date(format, timestamp) or "Invalid"
end

--- Форматирует timestamp в время
--- @param timestamp number Unix timestamp
--- @param format string|nil формат (по умолчанию "HH:MM:SS")
--- @return string отформатированное время
function Formatters.FormatTime(timestamp, format)
    if not timestamp then
        return "Unknown"
    end
    
    format = format or "%H:%M:%S"
    return os.date(format, timestamp) or "Invalid"
end

--- Форматирует timestamp в дату и время
--- @param timestamp number Unix timestamp
--- @return string отформатированная дата и время
function Formatters.FormatDateTime(timestamp)
    if not timestamp then
        return "Unknown"
    end
    
    return os.date("%Y-%m-%d %H:%M:%S", timestamp) or "Invalid"
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ ЗОЛОТА
-- ============================================================================

--- Форматирует золото (медь) в читаемый формат
--- @param copper number количество меди
--- @param colored boolean цветной вывод
--- @return string отформатированное золото
function Formatters.FormatGold(copper, colored)
    if not copper then
        copper = 0
    end
    
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local c = copper % 100
    
    local result = ""
    
    if gold > 0 then
        result = string.format("%dg ", gold)
    end
    
    if silver > 0 or gold > 0 then
        result = result .. string.format("%ds ", silver)
    end
    
    result = result .. string.format("%dc", c)
    
    if colored then
        -- WoW цвета
        result = result:gsub("(%d+)g", "|cffffd700%1g|r")
        result = result:gsub("(%d+)s", "|cffc7c7cf%1s|r")
        result = result:gsub("(%d+)c", "|cffeda55f%1c|r")
    end
    
    return result:trim()
end

--- Форматирует золото в компактный формат (только золото)
--- @param copper number количество меди
--- @param decimals number знаков после запятой
--- @return string отформатированное золото
function Formatters.FormatGoldCompact(copper, decimals)
    decimals = decimals or 1
    
    if not copper then
        copper = 0
    end
    
    local gold = copper / 10000
    return string.format("%." .. decimals .. "fg", gold)
end

--- Форматирует золото в целое число
--- @param copper number количество меди
--- @return string золото без дробной части
function Formatters.FormatGoldInt(copper)
    if not copper then
        copper = 0
    end
    
    local gold = math.floor(copper / 10000)
    return tostring(gold)
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ МЕТРИК
-- ============================================================================

--- Форматирует "в час" метрику
--- @param value number значение
--- @param unit string единица измерения ("XP", "g", "mobs", etc.)
--- @return string отформатированная метрика
function Formatters.FormatPerHour(value, unit)
    unit = unit or ""
    value = tonumber(value) or 0
    
    local formatted = Formatters.FormatNumber(value)
    
    if unit ~= "" then
        return string.format("%s %s/h", formatted, unit)
    else
        return string.format("%s/h", formatted)
    end
end

--- Форматирует отношение
--- @param numerator number числитель
--- @param denominator number знаменатель
--- @param unit string единица измерения
--- @return string отформатированное отношение
function Formatters.FormatRatio(numerator, denominator, unit)
    unit = unit or ""
    numerator = tonumber(numerator) or 0
    denominator = tonumber(denominator) or 0
    
    if denominator <= 0 then
        return "N/A"
    end
    
    local ratio = numerator / denominator
    local formatted = Formatters.FormatNumber(ratio)
    
    if unit ~= "" then
        return string.format("%s %s", formatted, unit)
    else
        return formatted
    end
end

-- ============================================================================
-- ФОРМАТИРОВАНИЕ ТЕКСТА
-- ============================================================================

--- Добавляет цвет к тексту (WoW формат)
--- @param text string текст
--- @param color string цвет в формате "RRGGBB"
--- @return string цветной текст
function Formatters.Colorize(text, color)
    if not color then
        return text
    end
    
    return string.format("|cff%s%s|r", color, text)
end

--- Форматирует имя стадии для отображения
--- @param stage string идентификатор стадии
--- @return string отформатированное имя
function Formatters.FormatStageName(stage)
    local names = {
        IDLE = "Idle",
        LEVELING = "Leveling",
        PROFESSIONS = "Professions",
        FARMING = "Farming",
    }
    
    return names[stage] or stage or "Unknown"
end

--- Форматирует статус сессии
--- @param status string статус ("active", "paused")
--- @param colored boolean цветной вывод
--- @return string отформатированный статус
function Formatters.FormatSessionStatus(status, colored)
    if status == "active" then
        if colored then
            return Formatters.Colorize("Active", "00ff00")
        else
            return "Active"
        end
    elseif status == "paused" then
        if colored then
            return Formatters.Colorize("Paused", "ffaa00")
        else
            return "Paused"
        end
    else
        return status or "Unknown"
    end
end

--- Создает прогресс-бар строкой
--- @param current number текущее значение
--- @param max number максимальное значение
--- @param width number ширина бара в символах
--- @param filledChar string символ заполнения
--- @param emptyChar string символ пустоты
--- @return строка прогресс-бара
function Formatters.CreateProgressBar(current, max, width, filledChar, emptyChar)
    width = width or 20
    filledChar = filledChar or "="
    emptyChar = emptyChar or "-"
    
    if not max or max <= 0 then
        return string.rep(emptyChar, width)
    end
    
    current = math.min(current or 0, max)
    local percent = current / max
    local filled = math.floor(percent * width)
    local empty = width - filled
    
    return string.rep(filledChar, filled) .. string.rep(emptyChar, empty)
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--- Обрезает строку до указанной длины
--- @param str string строка
--- @param maxLength number максимальная длина
--- @param suffix string суффикс для обрезки (по умолчанию "...")
--- @return string обрезанная строка
function Formatters.Truncate(str, maxLength, suffix)
    if not str then
        return ""
    end
    
    suffix = suffix or "..."
    
    if #str <= maxLength then
        return str
    end
    
    return str:sub(1, maxLength - #suffix) .. suffix
end

--- Выравнивает текст по ширине
--- @param str string строка
--- @param width number ширина
--- @param align string выравнивание ("left", "right", "center")
--- @return string выровненная строка
function Formatters.Align(str, width, align)
    str = str or ""
    align = align or "left"
    
    local len = #str
    if len >= width then
        return str
    end
    
    local padding = width - len
    
    if align == "right" then
        return string.rep(" ", padding) .. str
    elseif align == "center" then
        local left = math.floor(padding / 2)
        local right = padding - left
        return string.rep(" ", left) .. str .. string.rep(" ", right)
    else
        return str .. string.rep(" ", padding)
    end
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_Formatters = Formatters

return Formatters
