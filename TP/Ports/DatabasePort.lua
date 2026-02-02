--[[
    ============================================================================
    DatabasePort - Интерфейс (контракт) для хранилища данных
    ============================================================================
    
    Этот файл определяет контракт (интерфейс) для всех операций с данными.
    Любая реализация хранилища должна соответствовать этому интерфейсу.
    
    Назначение:
    - Абстрагирование от конкретного способа хранения (SavedVariables, файлы, etc.)
    - Возможность подмены реализации для тестирования (mock)
    - Четкое определение операций с данными
    
    Примечание: Это Lua, нет строгой типизации, но комментарии описывают контракт.
    ============================================================================
]]

local DatabasePort = {}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

--- Создает новый экземпляр DatabasePort
--- @return table экземпляр порта
function DatabasePort.New()
    error("DatabasePort is an interface and cannot be instantiated directly. Use an implementation.")
end

-- ============================================================================
-- ОПЕРАЦИИ С КОНФИГУРАЦИЕЙ
-- ============================================================================

--- Получает значение из конфигурации
--- @param key string ключ конфигурации
--- @param default any значение по умолчанию
--- @return any значение конфигурации
function DatabasePort:GetConfig(key, default)
    error("Method GetConfig must be implemented")
end

--- Устанавливает значение конфигурации
--- @param key string ключ конфигурации
--- @param value any значение для установки
--- @return boolean успешность операции
function DatabasePort:SetConfig(key, value)
    error("Method SetConfig must be implemented")
end

-- ============================================================================
-- ОПЕРАЦИИ С СЕССИЯМИ
-- ============================================================================

--- Получает текущую активную сессию
--- @return table|nil объект сессии или nil
function DatabasePort:GetCurrentSession()
    error("Method GetCurrentSession must be implemented")
end

--- Сохраняет текущую сессию
--- @param session table объект сессии
--- @return boolean успешность операции
function DatabasePort:SaveCurrentSession(session)
    error("Method SaveCurrentSession must be implemented")
end

--- Создает новую сессию с начальными значениями
--- @param stage string стадия сессии (LEVELING, PROFESSIONS, FARMING, IDLE)
--- @return table объект новой сессии
function DatabasePort:CreateNewSession(stage)
    error("Method CreateNewSession must be implemented")
end

-- ============================================================================
-- ОПЕРАЦИИ С ДАННЫМИ ПЕРСОНАЖА
-- ============================================================================

--- Получает данные текущего персонажа
--- @return table|nil данные персонажа или nil
function DatabasePort:GetCharData()
    error("Method GetCharData must be implemented")
end

--- Получает или создает дневную статистику
--- @param dateKey string дата в формате "YYYY-MM-DD"
--- @return table объект дневной статистики
function DatabasePort:GetOrCreateDaily(dateKey)
    error("Method GetOrCreateDaily must be implemented")
end

--- Обновляет статистику по зоне
--- @param zoneId number|string идентификатор зоны
--- @param stats table статистика для обновления
--- @return boolean успешность операции
function DatabasePort:UpdateZoneStats(zoneId, stats)
    error("Method UpdateZoneStats must be implemented")
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
-- ============================================================================

--- Получает статистику по конкретному уровню
--- @param level number уровень
--- @return table|nil статистика уровня { duration, xpGained, mobsKilled, questsCompleted, deaths, stuckCount, zones }
function DatabasePort:GetLevelStats(level)
    error("Method GetLevelStats must be implemented")
end

--- Обновляет статистику уровня
--- @param level number уровень
--- @param stats table данные для обновления
--- @return boolean успешность
function DatabasePort:UpdateLevelStats(level, stats)
    error("Method UpdateLevelStats must be implemented")
end

--- Получает статистику по всем уровням
--- @return table статистика по всем уровням
function DatabasePort:GetAllLevelStats()
    error("Method GetAllLevelStats must be implemented")
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО ЗОНАМ
-- ============================================================================

--- Получает детальную статистику по зоне
--- @param zoneId number|string ID зоны
--- @return table|nil детальная статистика зоны
function DatabasePort:GetDetailedZoneStats(zoneId)
    error("Method GetDetailedZoneStats must be implemented")
end

--- Обновляет детальную статистику зоны
--- @param zoneId number|string ID зоны
--- @param stats table данные для обновления
--- @return boolean успешность
function DatabasePort:UpdateDetailedZoneStats(zoneId, stats)
    error("Method UpdateDetailedZoneStats must be implemented")
end

--- Получает статистику по подзоне
--- @param zoneId number|string ID зоны
--- @param subZone string название подзоны
--- @return table|nil статистика подзоны
function DatabasePort:GetSubZoneStats(zoneId, subZone)
    error("Method GetSubZoneStats must be implemented")
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

--- Получает или создает почасовую статистику
--- @param dateKey string дата "YYYY-MM-DD"
--- @param hour number час (0-23)
--- @return table|nil почасовая статистика
function DatabasePort:GetOrCreateHourlyStats(dateKey, hour)
    error("Method GetOrCreateHourlyStats must be implemented")
end

--- Обновляет почасовую статистику
--- @param dateKey string дата
--- @param hour number час
--- @param stats table данные для обновления
--- @return boolean успешность
function DatabasePort:UpdateHourlyStats(dateKey, hour, stats)
    error("Method UpdateHourlyStats must be implemented")
end

--- Получает почасовую статистику за день
--- @param dateKey string дата
--- @return table почасовая статистика
function DatabasePort:GetHourlyStatsForDay(dateKey)
    error("Method GetHourlyStatsForDay must be implemented")
end

-- ============================================================================
-- ПРОГРЕСС ПРОФЕССИЙ
-- ============================================================================

--- Получает прогресс профессии
--- @param professionName string название профессии
--- @return table|nil прогресс профессии
function DatabasePort:GetProfessionProgress(professionName)
    error("Method GetProfessionProgress must be implemented")
end

--- Записывает достижение скилла профессии
--- @param professionName string название профессии
--- @param skill number достигнутый скилл
--- @param data table дополнительные данные {timestamp, maxRank}
--- @return boolean успешность
function DatabasePort:RecordProfessionSkill(professionName, skill, data)
    error("Method RecordProfessionSkill must be implemented")
end

--- Получает все профессии персонажа
--- @return table список профессий
function DatabasePort:GetAllProfessions()
    error("Method GetAllProfessions must be implemented")
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Получает детальную статистику стадии
--- @param stage string стадия
--- @return table|nil детальная статистика
function DatabasePort:GetDetailedStageStats(stage)
    error("Method GetDetailedStageStats must be implemented")
end

--- Обновляет детальную статистику стадии
--- @param stage string стадия
--- @param category string категория (deathsByLevel, stuckByLevel, etc.)
--- @param key string|number ключ в категории
--- @param value number значение
--- @return boolean успешность
function DatabasePort:UpdateDetailedStageStats(stage, category, key, value)
    error("Method UpdateDetailedStageStats must be implemented")
end

-- ============================================================================
-- УПРАВЛЕНИЕ ДАННЫМИ - РАСШИРЕННОЕ
-- ============================================================================

--- Полный сброс данных персонажа
--- @return boolean успешность
function DatabasePort:ResetAllData()
    error("Method ResetAllData must be implemented")
end

--- Получает /played время
--- @return table|nil данные /played
function DatabasePort:GetPlayedTime()
    error("Method GetPlayedTime must be implemented")
end

--- Обновляет /played время
--- @param total number общее время
--- @param level number время на уровне
--- @return boolean успешность
function DatabasePort:UpdatePlayedTime(total, level)
    error("Method UpdatePlayedTime must be implemented")
end

-- ============================================================================
-- ОПЕРАЦИИ С СОБЫТИЯМИ
-- ============================================================================

--- Добавляет событие в журнал
--- @param eventType string тип события
--- @param data table данные события
--- @return boolean успешность операции
function DatabasePort:AddEvent(eventType, data)
    error("Method AddEvent must be implemented")
end

--- Получает список событий
--- @param limit number максимальное количество событий
--- @param eventType string|nil фильтр по типу (опционально)
--- @return table массив событий
function DatabasePort:GetEvents(limit, eventType)
    error("Method GetEvents must be implemented")
end

-- ============================================================================
-- ОПЕРАЦИИ СО СТАТИСТИКОЙ ПО СТАДИЯМ
-- ============================================================================

--- Получает статистику по стадии
--- @param stage string идентификатор стадии
--- @return table объект статистики стадии
function DatabasePort:GetStageStats(stage)
    error("Method GetStageStats must be implemented")
end

--- Обновляет статистику стадии
--- @param stage string идентификатор стадии
--- @param stats table данные для обновления
--- @return boolean успешность операции
function DatabasePort:UpdateStageStats(stage, stats)
    error("Method UpdateStageStats must be implemented")
end

-- ============================================================================
-- УПРАВЛЕНИЕ ДАННЫМИ
-- ============================================================================

--- Инициализирует хранилище
--- @return boolean успешность инициализации
function DatabasePort:Init()
    error("Method Init must be implemented")
end

--- Выполняет миграцию данных при обновлении версии
--- @param fromVersion number текущая версия данных
--- @param toVersion number целевая версия
--- @return boolean успешность миграции
function DatabasePort:Migrate(fromVersion, toVersion)
    error("Method Migrate must be implemented")
end

--- Получает версию базы данных
--- @return number версия
function DatabasePort:GetVersion()
    error("Method GetVersion must be implemented")
end

return DatabasePort
