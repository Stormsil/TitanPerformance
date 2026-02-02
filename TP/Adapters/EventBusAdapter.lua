--[[
    ============================================================================
    Adapters/EventBusAdapter.lua - Адаптер для шины событий
    ============================================================================
    
    Реализация EventBusPort - простая шина событий.
    ============================================================================
]]

local EventBusAdapter = {}
EventBusAdapter.__index = EventBusAdapter

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function EventBusAdapter.New()
    local self = setmetatable({}, EventBusAdapter)
    self.subscribers = {}  -- { eventName = { [id] = callback } }
    self.debugMode = false
    self.history = {}
    self.maxHistory = 100
    self.idCounter = 0
    return self
end

-- ============================================================================
-- ПОДПИСКА
-- ============================================================================

function EventBusAdapter:Subscribe(eventName, callback)
    if not eventName or type(callback) ~= "function" then
        return nil
    end
    
    if not self.subscribers[eventName] then
        self.subscribers[eventName] = {}
    end
    
    self.idCounter = self.idCounter + 1
    local subscriptionId = eventName .. "_" .. self.idCounter
    
    self.subscribers[eventName][subscriptionId] = callback
    
    if self.debugMode then
        print("[EventBus] Subscribed: " .. eventName .. " -> " .. subscriptionId)
    end
    
    return subscriptionId
end

function EventBusAdapter:Unsubscribe(subscriptionId)
    if not subscriptionId then
        return false
    end
    
    -- Извлекаем имя события из ID
    local eventName = subscriptionId:match("^([^_]+)_")
    if not eventName then
        return false
    end
    
    local subscribers = self.subscribers[eventName]
    if not subscribers then
        return false
    end
    
    if subscribers[subscriptionId] then
        subscribers[subscriptionId] = nil
        
        if self.debugMode then
            print("[EventBus] Unsubscribed: " .. subscriptionId)
        end
        
        return true
    end
    
    return false
end

function EventBusAdapter:UnsubscribeAll(eventName)
    if not eventName then
        return 0
    end
    
    local subscribers = self.subscribers[eventName]
    if not subscribers then
        return 0
    end
    
    local count = 0
    for _ in pairs(subscribers) do
        count = count + 1
    end
    
    self.subscribers[eventName] = {}
    
    if self.debugMode then
        print("[EventBus] Unsubscribed all from: " .. eventName .. " (" .. count .. " subscribers)")
    end
    
    return count
end

-- ============================================================================
-- ПУБЛИКАЦИЯ
-- ============================================================================

function EventBusAdapter:Publish(eventName, eventData)
    if not eventName then
        return 0
    end
    
    eventData = eventData or {}
    eventData._eventName = eventName
    eventData._timestamp = time()
    
    local subscribers = self.subscribers[eventName]
    if not subscribers then
        return 0
    end
    
    local count = 0
    for id, callback in pairs(subscribers) do
        local success, err = pcall(callback, eventData)
        
        if not success then
            print("[EventBus] Error in subscriber " .. id .. ": " .. tostring(err))
        else
            count = count + 1
        end
    end
    
    -- Сохраняем в историю
    if self.debugMode then
        table.insert(self.history, 1, {
            eventName = eventName,
            data = eventData,
            timestamp = time(),
            subscriberCount = count,
        })
        
        while #self.history > self.maxHistory do
            table.remove(self.history)
        end
    end
    
    return count
end

function EventBusAdapter:PublishAsync(eventName, eventData)
    -- В Lua нет настоящей асинхронности, но можно использовать C_Timer
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            self:Publish(eventName, eventData)
        end)
    else
        -- Fallback - публикуем синхронно
        self:Publish(eventName, eventData)
    end
end

-- ============================================================================
-- УПРАВЛЕНИЕ
-- ============================================================================

function EventBusAdapter:HasSubscribers(eventName)
    if not eventName then
        return false
    end
    
    local subscribers = self.subscribers[eventName]
    if not subscribers then
        return false
    end
    
    return next(subscribers) ~= nil
end

function EventBusAdapter:GetSubscriberCount(eventName)
    if not eventName then
        return 0
    end
    
    local subscribers = self.subscribers[eventName]
    if not subscribers then
        return 0
    end
    
    local count = 0
    for _ in pairs(subscribers) do
        count = count + 1
    end
    
    return count
end

function EventBusAdapter:GetEventNames()
    local names = {}
    for eventName, _ in pairs(self.subscribers) do
        table.insert(names, eventName)
    end
    return names
end

function EventBusAdapter:Clear()
    self.subscribers = {}
    self.history = {}
    self.idCounter = 0
end

-- ============================================================================
-- ОТЛАДКА
-- ============================================================================

function EventBusAdapter:SetDebugMode(enabled)
    self.debugMode = enabled
    
    if not enabled then
        self.history = {}
    end
end

function EventBusAdapter:GetEventHistory(limit)
    limit = limit or #self.history
    
    local result = {}
    for i = 1, math.min(limit, #self.history) do
        result[i] = self.history[i]
    end
    
    return result
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Adapters_EventBusAdapter = EventBusAdapter

return EventBusAdapter
