--[[
    ============================================================================
    MockEventBusPort - Мок для EventBusPort
    ============================================================================
    
    Используется для тестирования событийной системы.
    Позволяет проверять какие события были опубликованы.
    ============================================================================
]]

local MockEventBusPort = {}
MockEventBusPort.__index = MockEventBusPort

--- Создает новый мок EventBusPort
function MockEventBusPort.New()
    local self = setmetatable({}, MockEventBusPort)
    
    -- Хранилище подписок
    self.subscribers = {}
    
    -- История опубликованных событий
    self.publishedEvents = {}
    
    -- Счетчик подписок
    self.subscriptionCounter = 0
    
    return self
end

-- ============================================================================
-- ПОДПИСКА
-- ============================================================================

function MockEventBusPort:Subscribe(eventName, callback)
    if not self.subscribers[eventName] then
        self.subscribers[eventName] = {}
    end
    
    self.subscriptionCounter = self.subscriptionCounter + 1
    local subscriptionId = eventName .. "_" .. self.subscriptionCounter
    
    self.subscribers[eventName][subscriptionId] = callback
    
    return subscriptionId
end

function MockEventBusPort:Unsubscribe(subscriptionId)
    for eventName, callbacks in pairs(self.subscribers) do
        if callbacks[subscriptionId] then
            callbacks[subscriptionId] = nil
            return true
        end
    end
    return false
end

function MockEventBusPort:UnsubscribeAll(eventName)
    if not self.subscribers[eventName] then
        return 0
    end
    
    local count = 0
    for _ in pairs(self.subscribers[eventName]) do
        count = count + 1
    end
    
    self.subscribers[eventName] = {}
    return count
end

-- ============================================================================
-- ПУБЛИКАЦИЯ
-- ============================================================================

function MockEventBusPort:Publish(eventName, eventData)
    -- Записываем событие в историю
    table.insert(self.publishedEvents, {
        event = eventName,
        data = eventData,
        timestamp = os.time(),
    })
    
    -- Вызываем подписчиков
    local count = 0
    if self.subscribers[eventName] then
        for _, callback in pairs(self.subscribers[eventName]) do
            local success, err = pcall(callback, eventData)
            if success then
                count = count + 1
            end
        end
    end
    
    return count
end

function MockEventBusPort:PublishAsync(eventName, eventData)
    -- В тестах асинхронная публикация работает как синхронная
    return self:Publish(eventName, eventData)
end

-- ============================================================================
-- УПРАВЛЕНИЕ
-- ============================================================================

function MockEventBusPort:HasSubscribers(eventName)
    return self.subscribers[eventName] ~= nil and next(self.subscribers[eventName]) ~= nil
end

function MockEventBusPort:GetSubscriberCount(eventName)
    if not self.subscribers[eventName] then
        return 0
    end
    
    local count = 0
    for _ in pairs(self.subscribers[eventName]) do
        count = count + 1
    end
    return count
end

function MockEventBusPort:GetEventNames()
    local names = {}
    for eventName, _ in pairs(self.subscribers) do
        table.insert(names, eventName)
    end
    return names
end

function MockEventBusPort:Clear()
    self.subscribers = {}
    self.publishedEvents = {}
    self.subscriptionCounter = 0
end

-- ============================================================================
-- ОТЛАДКА
-- ============================================================================

function MockEventBusPort:EnableDebug(enabled)
    -- В моке отладка всегда включена через историю событий
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ ТЕСТОВ
-- ============================================================================

--- Получает все опубликованные события
function MockEventBusPort:GetPublishedEvents()
    return self.publishedEvents
end

--- Получает события по имени
function MockEventBusPort:GetEventsByName(eventName)
    local events = {}
    for _, event in ipairs(self.publishedEvents) do
        if event.event == eventName then
            table.insert(events, event)
        end
    end
    return events
end

--- Проверяет, было ли событие опубликовано
function MockEventBusPort:WasEventPublished(eventName)
    for _, event in ipairs(self.publishedEvents) do
        if event.event == eventName then
            return true
        end
    end
    return false
end

--- Получает последнее событие по имени
function MockEventBusPort:GetLastEvent(eventName)
    for i = #self.publishedEvents, 1, -1 do
        if self.publishedEvents[i].event == eventName then
            return self.publishedEvents[i]
        end
    end
    return nil
end

--- Сбрасывает историю событий
function MockEventBusPort:ClearHistory()
    self.publishedEvents = {}
end

--- Сбрасывает все данные
function MockEventBusPort:Reset()
    self:Clear()
end

--- Получает количество опубликованных событий
function MockEventBusPort:GetPublishedEventCount()
    return #self.publishedEvents
end

return MockEventBusPort
