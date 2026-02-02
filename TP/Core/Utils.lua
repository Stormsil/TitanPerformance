--[[
    ============================================================================
    Core/Utils.lua - Общие утилиты (чистые функции)
    ============================================================================
    
    Общие вспомогательные функции без побочных эффектов.
    ============================================================================
]]

local Utils = {}

-- ============================================================================
-- БЕЗОПАСНЫЙ ВЫЗОВ
-- ============================================================================

--- Безопасно вызывает функцию с обработкой ошибок
--- @param func function функция для вызова
--- @param ... any аргументы функции
--- @return boolean success успешность выполнения
--- @return any result результат или ошибка
function Utils.SafeCall(func, ...)
    if type(func) ~= "function" then
        return false, "Not a function"
    end
    
    local success, result = pcall(func, ...)
    return success, result
end

--- Безопасно вызывает функцию и возвращает значение по умолчанию при ошибке
--- @param func function функция для вызова
--- @param default any значение по умолчанию
--- @param ... any аргументы функции
--- @return any результат или default
function Utils.SafeCallWithDefault(func, default, ...)
    local success, result = Utils.SafeCall(func, ...)
    if success then
        return result
    else
        return default
    end
end

-- ============================================================================
-- РАБОТА С ТАБЛИЦАМИ
-- ============================================================================

--- Создает копию таблицы (shallow copy)
--- @param tbl table исходная таблица
--- @return table копия
function Utils.ShallowCopy(tbl)
    if type(tbl) ~= "table" then
        return tbl
    end
    
    local copy = {}
    for k, v in pairs(tbl) do
        copy[k] = v
    end
    return copy
end

--- Создает глубокую копию таблицы
--- @param tbl table исходная таблица
--- @param seen table|nil внутренний параметр для отслеживания циклов
--- @return table копия
function Utils.DeepCopy(tbl, seen)
    if type(tbl) ~= "table" then
        return tbl
    end
    
    seen = seen or {}
    if seen[tbl] then
        return seen[tbl]
    end
    
    local copy = {}
    seen[tbl] = copy
    
    for k, v in pairs(tbl) do
        if type(v) == "table" then
            copy[k] = Utils.DeepCopy(v, seen)
        else
            copy[k] = v
        end
    end
    
    return copy
end

--- Объединяет две таблицы (shallow merge)
--- @param base table базовая таблица
--- @param override table таблица с переопределениями
--- @return table объединенная таблица
function Utils.Merge(base, override)
    local result = Utils.ShallowCopy(base or {})
    
    if override then
        for k, v in pairs(override) do
            result[k] = v
        end
    end
    
    return result
end

--- Объединяет таблицы рекурсивно (deep merge)
--- @param base table базовая таблица
--- @param override table таблица с переопределениями
--- @return table объединенная таблица
function Utils.DeepMerge(base, override)
    local result = Utils.DeepCopy(base or {})
    
    if not override then
        return result
    end
    
    for k, v in pairs(override) do
        if type(v) == "table" and type(result[k]) == "table" then
            result[k] = Utils.DeepMerge(result[k], v)
        else
            result[k] = v
        end
    end
    
    return result
end

--- Проверяет, пуста ли таблица
--- @param tbl table таблица для проверки
--- @return boolean true если пуста
function Utils.IsTableEmpty(tbl)
    if type(tbl) ~= "table" then
        return true
    end
    
    return next(tbl) == nil
end

--- Получает количество элементов в таблице
--- @param tbl table таблица
--- @return number количество элементов
function Utils.TableCount(tbl)
    if type(tbl) ~= "table" then
        return 0
    end
    
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

--- Фильтрует таблицу
--- @param tbl table исходная таблица
--- @param predicate function функция-фильтр (value, key) -> boolean
--- @return table отфильтрованная таблица
function Utils.Filter(tbl, predicate)
    local result = {}
    
    for k, v in pairs(tbl) do
        if predicate(v, k) then
            result[k] = v
        end
    end
    
    return result
end

--- Преобразует таблицу
--- @param tbl table исходная таблица
--- @param transform function функция преобразования (value, key) -> newValue
--- @return table преобразованная таблица
function Utils.Map(tbl, transform)
    local result = {}
    
    for k, v in pairs(tbl) do
        result[k] = transform(v, k)
    end
    
    return result
end

--- Сортирует таблицу по значению
--- @param tbl table исходная таблица
--- @param comparator function|nil функция сравнения (a, b) -> boolean
--- @return table отсортированный массив {key, value}
function Utils.SortByValue(tbl, comparator)
    comparator = comparator or function(a, b) return a.value > b.value end
    
    local array = {}
    for k, v in pairs(tbl) do
        table.insert(array, { key = k, value = v })
    end
    
    table.sort(array, comparator)
    return array
end

-- ============================================================================
-- РАБОТА СО СТРОКАМИ
-- ============================================================================

--- Разбивает строку по разделителю
--- @param str string строка
--- @param delimiter string разделитель
--- @return table массив подстрок
function Utils.Split(str, delimiter)
    if not str then
        return {}
    end
    
    delimiter = delimiter or " "
    local result = {}
    
    for match in str:gmatch("[^" .. delimiter .. "]+") do
        table.insert(result, match)
    end
    
    return result
end

--- Обрезает пробелы с начала и конца строки
--- @param str string строка
--- @return string обрезанная строка
function Utils.Trim(str)
    if not str then
        return ""
    end
    
    return str:match("^%s*(.-)%s*$")
end

--- Проверяет, начинается ли строка с подстроки
--- @param str string строка
--- @param prefix string префикс
--- @return boolean true если начинается
function Utils.StartsWith(str, prefix)
    if not str or not prefix then
        return false
    end
    
    return str:sub(1, #prefix) == prefix
end

--- Проверяет, заканчивается ли строка подстрокой
--- @param str string строка
--- @param suffix string суффикс
--- @return boolean true если заканчивается
function Utils.EndsWith(str, suffix)
    if not str or not suffix then
        return false
    end
    
    return str:sub(-#suffix) == suffix
end

--- Извлекает число из строки
--- @param str string строка
--- @return number|nil извлеченное число или nil
function Utils.ExtractNumber(str)
    if not str then
        return nil
    end
    
    local num = str:match("%-?%d+")
    return num and tonumber(num) or nil
end

-- ============================================================================
-- ВАЛИДАЦИЯ
-- ============================================================================

--- Проверяет, что значение не nil
--- @param value any значение
--- @param name string имя для сообщения об ошибке
--- @return any значение
function Utils.AssertNotNil(value, name)
    if value == nil then
        error(name .. " cannot be nil")
    end
    return value
end

--- Проверяет, что значение является числом
--- @param value any значение
--- @param name string имя для сообщения об ошибке
--- @return number значение
function Utils.AssertNumber(value, name)
    if type(value) ~= "number" then
        error(name .. " must be a number, got " .. type(value))
    end
    return value
end

--- Проверяет, что значение является строкой
--- @param value any значение
--- @param name string имя для сообщения об ошибке
--- @return string значение
function Utils.AssertString(value, name)
    if type(value) ~= "string" then
        error(name .. " must be a string, got " .. type(value))
    end
    return value
end

--- Проверяет, что значение является таблицей
--- @param value any значение
--- @param name string имя для сообщения об ошибке
--- @return table значение
function Utils.AssertTable(value, name)
    if type(value) ~= "table" then
        error(name .. " must be a table, got " .. type(value))
    end
    return value
end

--- Проверяет, что значение является функцией
--- @param value any значение
--- @param name string имя для сообщения об ошибке
--- @return function значение
function Utils.AssertFunction(value, name)
    if type(value) ~= "function" then
        error(name .. " must be a function, got " .. type(value))
    end
    return value
end

-- ============================================================================
-- МАТЕМАТИКА
-- ============================================================================

--- Ограничивает значение диапазоном
--- @param value number значение
--- @param min number минимум
--- @param max number максимум
--- @return number ограниченное значение
function Utils.Clamp(value, min, max)
    if value < min then
        return min
    elseif value > max then
        return max
    else
        return value
    end
end

--- Линейная интерполяция
--- @param a number начальное значение
--- @param b number конечное значение
--- @param t number коэффициент (0-1)
--- @return number интерполированное значение
function Utils.Lerp(a, b, t)
    return a + (b - a) * Utils.Clamp(t, 0, 1)
end

--- Округляет до ближайшего целого
--- @param value number значение
--- @return number округленное значение
function Utils.Round(value)
    return math.floor(value + 0.5)
end

--- Округляет до указанного количества знаков
--- @param value number значение
--- @param decimals number количество знаков
--- @return number округленное значение
function Utils.RoundTo(value, decimals)
    decimals = decimals or 0
    local mult = 10 ^ decimals
    return math.floor(value * mult + 0.5) / mult
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_Utils = Utils

return Utils
