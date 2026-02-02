--[[
    ============================================================================
    EventBusPort - Интерфейс для публикации и подписки на события
    ============================================================================
    
    Event Bus позволяет модулям общаться друг с другом без прямых зависимостей.
    Вместо того чтобы модуль A напрямую вызывал модуль B:
    - Модуль A публикует событие
    - Модуль B подписан на это событие и реагирует
    
    Это снижает связанность (coupling) между модулями.
    ============================================================================
]]

local EventBusPort = {}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function EventBusPort.New()
    error("EventBusPort is an interface and cannot be instantiated directly. Use an implementation.")
end

-- ============================================================================
-- ПОДПИСКА
-- ============================================================================

--- Подписывается на событие
--- @param eventName string имя события
--- @param callback function функция-обработчик (получает eventData)
--- @return string subscriptionId уникальный ID подписки
function EventBusPort:Subscribe(eventName, callback)
    error("Method Subscribe must be implemented")
end

--- Отписывается от события
--- @param subscriptionId string ID подписки
--- @return boolean успешность операции
function EventBusPort:Unsubscribe(subscriptionId)
    error("Method Unsubscribe must be implemented")
end

--- Отписывает все обработчики от события
--- @param eventName string имя события
--- @return number количество удаленных подписок
function EventBusPort:UnsubscribeAll(eventName)
    error("Method UnsubscribeAll must be implemented")
end

-- ============================================================================
-- ПУБЛИКАЦИЯ
-- ============================================================================

--- Публикует событие (синхронно)
--- @param eventName string имя события
--- @param eventData table данные события
--- @return number количество вызванных обработчиков
function EventBusPort:Publish(eventName, eventData)
    error("Method Publish must be implemented")
end

--- Публикует событие (асинхронно, в следующем кадре)
--- @param eventName string имя события
--- @param eventData table данные события
function EventBusPort:PublishAsync(eventName, eventData)
    error("Method PublishAsync must be implemented")
end

-- ============================================================================
-- УПРАВЛЕНИЕ
-- ============================================================================

--- Проверяет, есть ли подписчики на событие
--- @param eventName string имя события
--- @return boolean true если есть подписчики
function EventBusPort:HasSubscribers(eventName)
    error("Method HasSubscribers must be implemented")
end

--- Получает количество подписчиков события
--- @param eventName string имя события
--- @return number количество подписчиков
function EventBusPort:GetSubscriberCount(eventName)
    error("Method GetSubscriberCount must be implemented")
end

--- Получает список всех событий с подписчиками
--- @return table массив имен событий
function EventBusPort:GetEventNames()
    error("Method GetEventNames must be implemented")
end

--- Очищает все подписки
function EventBusPort:Clear()
    error("Method Clear must be implemented")
end

-- ============================================================================
-- ОТЛАДКА
-- ============================================================================

--- Включает/выключает логирование событий
--- @param enabled boolean включить логирование
function EventBusPort:SetDebugMode(enabled)
    error("Method SetDebugMode must be implemented")
end

--- Получает историю событий (если включен debug mode)
--- @param limit number|nil максимальное количество записей
--- @return table массив событий
function EventBusPort:GetEventHistory(limit)
    error("Method GetEventHistory must be implemented")
end

return EventBusPort
