--[[
    ============================================================================
    Adapters/TSMPriceAdapter.lua - Адаптер для получения цен предметов
    ============================================================================
    
    Предоставляет единый интерфейс для получения цен предметов.
    Использует TSM API если доступен, иначе fallback на цену торговца.
    ============================================================================
]]

local TSMPriceAdapter = {}
TSMPriceAdapter.__index = TSMPriceAdapter

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

local TSM_PRICE_SOURCES = {
    "DBMinBuyout",  -- Минимальная цена покупки
    "DBMarket",     -- Рыночная цена
    "DBHistorical", -- Историческая цена
}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function TSMPriceAdapter.New(logger)
    local self = setmetatable({}, TSMPriceAdapter)
    self.logger = logger
    self.hasTSM = self:CheckTSM()
    return self
end

-- ============================================================================
-- ПРОВЕРКА TSM
-- ============================================================================

--- Проверяет доступность TSM
function TSMPriceAdapter:CheckTSM()
    local hasTSM = TSM_API and TSM_API.GetCustomPriceValue ~= nil
    
    if self.logger then
        self.logger:Info("TSM check", { available = hasTSM })
    end
    
    return hasTSM
end

-- ============================================================================
-- ПОЛУЧЕНИЕ ЦЕН
-- ============================================================================

--- Получает цену предмета
--- @param itemLink string ссылка на предмет
--- @return number цена в меди
function TSMPriceAdapter:GetItemPrice(itemLink)
    if not itemLink then
        return 0
    end
    
    -- Пытаемся получить цену из TSM
    if self.hasTSM then
        local tsmPrice = self:GetTSMPrice(itemLink)
        if tsmPrice and tsmPrice > 0 then
            return tsmPrice
        end
    end
    
    -- Fallback на цену торговца
    return self:GetVendorPrice(itemLink)
end

--- Получает цену из TSM
function TSMPriceAdapter:GetTSMPrice(itemLink)
    if not self.hasTSM or not itemLink then
        return 0
    end
    
    local itemID = self:ExtractItemID(itemLink)
    if not itemID then
        return 0
    end
    
    -- Пробуем разные источники цен
    for _, source in ipairs(TSM_PRICE_SOURCES) do
        local success, price = pcall(function()
            return TSM_API.GetCustomPriceValue(source, "i:" .. itemID)
        end)
        
        if success and price and price > 0 then
            if self.logger then
                self.logger:Debug("TSM price found", { 
                    source = source, 
                    price = price 
                })
            end
            return price
        end
    end
    
    return 0
end

--- Получает цену торговца
function TSMPriceAdapter:GetVendorPrice(itemLink)
    if not itemLink then
        return 0
    end
    
    local success, _, _, _, _, _, _, _, _, _, vendorPrice = pcall(function()
        if C_Item and C_Item.GetItemInfo then
            return C_Item.GetItemInfo(itemLink)
        elseif GetItemInfo then
            return GetItemInfo(itemLink)
        end
        return nil
    end)
    
    if success and vendorPrice then
        return vendorPrice
    end
    
    return 0
end

--- Извлекает ID предмета из ссылки
function TSMPriceAdapter:ExtractItemID(itemLink)
    if not itemLink then
        return nil
    end
    
    local itemID = string.match(itemLink, "item:(%d+)")
    return itemID and tonumber(itemID) or nil
end

--- Рассчитывает стоимость добычи
function TSMPriceAdapter:CalculateLootValue(itemLink, count)
    count = count or 1
    local price = self:GetItemPrice(itemLink)
    return price * count
end

return TSMPriceAdapter
