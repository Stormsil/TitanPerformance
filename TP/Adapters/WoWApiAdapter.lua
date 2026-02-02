--[[
    ============================================================================
    Adapters/WoWApiAdapter.lua - Адаптер для WoW API
    ============================================================================
    
    Реализация WoWApiPort - обертка вокруг реальных функций WoW API.
    Это единственное место с прямыми вызовами UnitLevel, GetMoney и т.д.
    
    ============================================================================
]]

local WoWApiAdapter = {}
WoWApiAdapter.__index = WoWApiAdapter

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function WoWApiAdapter.New()
    local self = setmetatable({}, WoWApiAdapter)
    return self
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--- Безопасный вызов функции WoW API
--- @param func function функция
--- @param ... any аргументы
--- @return boolean success
--- @return any result
local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false, nil
    end
    local success, result = pcall(func, ...)
    return success, result
end

-- ============================================================================
-- ИНФОРМАЦИЯ О ПЕРСОНАЖЕ
-- ============================================================================

function WoWApiAdapter:GetUnitName(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitName, unit)
    return success and result or "Unknown"
end

function WoWApiAdapter:GetRealmName()
    local success, result = SafeCall(GetRealmName)
    return success and result or "Unknown"
end

function WoWApiAdapter:GetUnitLevel(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitLevel, unit)
    return success and result or 1
end

function WoWApiAdapter:GetUnitXP(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitXP, unit)
    return success and result or 0
end

function WoWApiAdapter:GetUnitXPMax(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitXPMax, unit)
    return success and result or 100
end

function WoWApiAdapter:GetMaxPlayerLevel()
    local success, result = SafeCall(GetMaxPlayerLevel)
    if success and result then
        return result
    end
    -- Fallback для разных версий игры
    return 80  -- WotLK по умолчанию
end

function WoWApiAdapter:IsUnitDeadOrGhost(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitIsDeadOrGhost, unit)
    return success and result or false
end

function WoWApiAdapter:IsUnitGhost(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitIsGhost, unit)
    return success and result or false
end

function WoWApiAdapter:IsUnitInCombat(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitAffectingCombat, unit)
    return success and result or false
end

function WoWApiAdapter:GetUnitGUID(unit)
    unit = unit or "player"
    local success, result = SafeCall(UnitGUID, unit)
    return success and result or ""
end

-- ============================================================================
-- ВАЛЮТА
-- ============================================================================

function WoWApiAdapter:GetMoney()
    local success, result = SafeCall(GetMoney)
    return success and result or 0
end

-- ============================================================================
-- ПРОФЕССИИ
-- ============================================================================

function WoWApiAdapter:GetProfessions()
    local success, prof1, prof2, archaeology, fishing, cooking, firstAid = SafeCall(GetProfessions)
    if success then
        return prof1, prof2, archaeology, fishing, cooking, firstAid
    end
    return nil, nil, nil, nil, nil, nil
end

function WoWApiAdapter:GetProfessionInfo(professionIndex)
    if not professionIndex then
        return nil, nil, 0, 0, 0, 0, 0, 0, nil, nil
    end
    
    local success, name, texture, rank, maxRank, numSpells, spellOffset, skillLine, skillModifier, specializationIndex, specializationOffset = 
        SafeCall(GetProfessionInfo, professionIndex)
    
    if success then
        return name, texture, rank, maxRank, numSpells, spellOffset, skillLine, skillModifier, specializationIndex, specializationOffset
    end
    
    return nil, nil, 0, 0, 0, 0, 0, 0, nil, nil
end

-- ============================================================================
-- КАРТА И ПОЗИЦИЯ
-- ============================================================================

function WoWApiAdapter:GetBestMapForUnit(unit)
    unit = unit or "player"
    
    if C_Map and C_Map.GetBestMapForUnit then
        local success, result = SafeCall(C_Map.GetBestMapForUnit, unit)
        return success and result or nil
    end
    
    return nil
end

function WoWApiAdapter:GetPlayerMapPosition(mapId, unit)
    unit = unit or "player"
    
    if not mapId then
        return nil
    end
    
    if C_Map and C_Map.GetPlayerMapPosition then
        local success, result = SafeCall(C_Map.GetPlayerMapPosition, mapId, unit)
        return success and result or nil
    end
    
    return nil
end

function WoWApiAdapter:GetSubZoneText()
    local success, result = SafeCall(GetSubZoneText)
    return success and result or ""
end

function WoWApiAdapter:GetZoneText()
    local success, result = SafeCall(GetZoneText)
    return success and result or ""
end

-- ============================================================================
-- ПЕРЕДВИЖЕНИЕ
-- ============================================================================

function WoWApiAdapter:GetUnitSpeed(unit)
    unit = unit or "player"
    local success, result = SafeCall(GetUnitSpeed, unit)
    return success and result or 0
end

-- ============================================================================
-- ЗАКЛИНАНИЯ
-- ============================================================================

function WoWApiAdapter:GetUnitCastingInfo(unit)
    unit = unit or "player"
    
    -- В разных версиях WoW API различается
    if UnitCastingInfo then
        local success, result = SafeCall(UnitCastingInfo, unit)
        return success and result or nil
    end
    
    return nil
end

function WoWApiAdapter:GetUnitChannelInfo(unit)
    unit = unit or "player"
    
    if UnitChannelInfo then
        local success, result = SafeCall(UnitChannelInfo, unit)
        return success and result or nil
    end
    
    return nil
end

-- ============================================================================
-- ДЕБАФФЫ
-- ============================================================================

function WoWApiAdapter:GetUnitDebuff(unit, index)
    unit = unit or "player"
    index = index or 1
    
    if UnitDebuff then
        local success, name, icon, count, dispelType, duration, expirationTime, source, isStealable, nameplateShowPersonal, spellId = 
            SafeCall(UnitDebuff, unit, index)
        
        if success then
            return name, icon, count, dispelType, duration, expirationTime, source, isStealable, nameplateShowPersonal, spellId
        end
    end
    
    return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end

-- ============================================================================
-- ПРЕДМЕТЫ
-- ============================================================================

function WoWApiAdapter:GetItemInfo(itemLink)
    if not itemLink then
        return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    end
    
    local getItemInfo = GetItemInfo
    if C_Item and C_Item.GetItemInfo then
        getItemInfo = C_Item.GetItemInfo
    end
    
    if getItemInfo then
        local success, name, link, quality, iLevel, reqLevel, class, subclass, maxStack, equipSlot, texture, vendorPrice = 
            SafeCall(getItemInfo, itemLink)
        
        if success then
            return name, link, quality, iLevel, reqLevel, class, subclass, maxStack, equipSlot, texture, vendorPrice
        end
    end
    
    return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end

function WoWApiAdapter:GetItemIdFromLink(itemLink)
    if not itemLink then
        return nil
    end
    
    local itemId = itemLink:match("item:(%d+)")
    return itemId and tonumber(itemId) or nil
end

-- ============================================================================
-- UI ФРЕЙМЫ
-- ============================================================================

function WoWApiAdapter:IsMailFrameShown()
    return MailFrame and MailFrame:IsShown() or false
end

function WoWApiAdapter:IsAuctionFrameShown()
    return AuctionFrame and AuctionFrame:IsShown() or false
end

function WoWApiAdapter:IsGuildBankFrameShown()
    return GuildBankFrame and GuildBankFrame:IsShown() or false
end

function WoWApiAdapter:IsBankFrameShown()
    return BankFrame and BankFrame:IsShown() or false
end

function WoWApiAdapter:IsMerchantFrameShown()
    return MerchantFrame and MerchantFrame:IsShown() or false
end

function WoWApiAdapter:IsGossipFrameShown()
    return GossipFrame and GossipFrame:IsShown() or false
end

function WoWApiAdapter:IsTradeFrameShown()
    return TradeFrame and TradeFrame:IsShown() or false
end

-- ============================================================================
-- СИСТЕМНАЯ ИНФОРМАЦИЯ
-- ============================================================================

function WoWApiAdapter:GetFramerate()
    local success, result = SafeCall(GetFramerate)
    return success and result or 0
end

function WoWApiAdapter:GetNetStats()
    local success, bandwidthIn, bandwidthOut, latencyHome, latencyWorld = SafeCall(GetNetStats)
    
    if success then
        return bandwidthIn or 0, bandwidthOut or 0, latencyHome or 0, latencyWorld or 0
    end
    
    return 0, 0, 0, 0
end

function WoWApiAdapter:GetGcInfo()
    local success, memory, gcThreshold = SafeCall(gcinfo)
    
    if success then
        return memory or 0, gcThreshold or 0
    end
    
    return 0, 0
end

function WoWApiAdapter:GetTime()
    local success, result = SafeCall(GetTime)
    return success and result or 0
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Adapters_WoWApiAdapter = WoWApiAdapter

return WoWApiAdapter
