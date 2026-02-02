--[[
    ============================================================================
    WoWApiPort - Интерфейс для World of Warcraft API
    ============================================================================
    
    Этот файл определяет контракт для всех операций с API World of Warcraft.
    Изоляция WoW API позволяет:
    - Тестировать код без запущенного клиента WoW
    - Симулировать разные игровые ситуации
    - Подменять реальные вызовы на mock-реализации
    
    Все функции WoW API должны проходить через этот интерфейс.
    ============================================================================
]]

local WoWApiPort = {}

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function WoWApiPort.New()
    error("WoWApiPort is an interface and cannot be instantiated directly. Use an implementation.")
end

-- ============================================================================
-- ИНФОРМАЦИЯ О ПЕРСОНАЖЕ
-- ============================================================================

--- Получает имя персонажа
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return string имя персонажа
function WoWApiPort:GetUnitName(unit)
    error("Method GetUnitName must be implemented")
end

--- Получает имя сервера
--- @return string имя сервера
function WoWApiPort:GetRealmName()
    error("Method GetRealmName must be implemented")
end

--- Получает уровень персонажа
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return number уровень
function WoWApiPort:GetUnitLevel(unit)
    error("Method GetUnitLevel must be implemented")
end

--- Получает текущий опыт
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return number текущий XP
function WoWApiPort:GetUnitXP(unit)
    error("Method GetUnitXP must be implemented")
end

--- Получает максимальный опыт для текущего уровня
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return number максимальный XP
function WoWApiPort:GetUnitXPMax(unit)
    error("Method GetUnitXPMax must be implemented")
end

--- Получает максимальный уровень для текущей версии игры
--- @return number максимальный уровень
function WoWApiPort:GetMaxPlayerLevel()
    error("Method GetMaxPlayerLevel must be implemented")
end

--- Проверяет, мертв ли персонаж
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return boolean true если мертв
function WoWApiPort:IsUnitDeadOrGhost(unit)
    error("Method IsUnitDeadOrGhost must be implemented")
end

--- Проверяет, является ли персонаж призраком
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return boolean true если призрак
function WoWApiPort:IsUnitGhost(unit)
    error("Method IsUnitGhost must be implemented")
end

--- Проверяет, находится ли персонаж в бою
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return boolean true если в бою
function WoWApiPort:IsUnitInCombat(unit)
    error("Method IsUnitInCombat must be implemented")
end

--- Получает GUID юнита
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return string GUID
function WoWApiPort:GetUnitGUID(unit)
    error("Method GetUnitGUID must be implemented")
end

-- ============================================================================
-- ВАЛЮТА
-- ============================================================================

--- Получает текущее количество денег (в меди)
--- @return number количество меди
function WoWApiPort:GetMoney()
    error("Method GetMoney must be implemented")
end

-- ============================================================================
-- ПРОФЕССИИ
-- ============================================================================

--- Получает список профессий персонажа
--- @return number|nil, number|nil, number|nil, number|nil индексы профессий
function WoWApiPort:GetProfessions()
    error("Method GetProfessions must be implemented")
end

--- Получает информацию о профессии
--- @param professionIndex number индекс профессии
--- @return string name, string texture, number rank, number maxRank, number numSpells, number spellOffset, number skillLine, number skillModifier, number specializationIndex, number specializationOffset
function WoWApiPort:GetProfessionInfo(professionIndex)
    error("Method GetProfessionInfo must be implemented")
end

-- ============================================================================
-- КАРТА И ПОЗИЦИЯ
-- ============================================================================

--- Получает ID текущей карты для юнита
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return number|nil ID карты
function WoWApiPort:GetBestMapForUnit(unit)
    error("Method GetBestMapForUnit must be implemented")
end

--- Получает позицию игрока на карте
--- @param mapId number ID карты
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return table|nil объект с методами GetXY()
function WoWApiPort:GetPlayerMapPosition(mapId, unit)
    error("Method GetPlayerMapPosition must be implemented")
end

--- Получает название подзоны
--- @return string название подзоны
function WoWApiPort:GetSubZoneText()
    error("Method GetSubZoneText must be implemented")
end

--- Получает название зоны
--- @return string название зоны
function WoWApiPort:GetZoneText()
    error("Method GetZoneText must be implemented")
end

-- ============================================================================
-- ПЕРЕДВИЖЕНИЕ
-- ============================================================================

--- Получает скорость движения юнита
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return number скорость (0 = стоит, 1 = бег, 1.4 = спринт и т.д.)
function WoWApiPort:GetUnitSpeed(unit)
    error("Method GetUnitSpeed must be implemented")
end

-- ============================================================================
-- ЗАКЛИНАНИЯ
-- ============================================================================

--- Проверяет, читает ли юнит заклинание
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return string|nil название заклинания
function WoWApiPort:GetUnitCastingInfo(unit)
    error("Method GetUnitCastingInfo must be implemented")
end

--- Проверяет, поддерживает ли юнит канал
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return string|nil название канала
function WoWApiPort:GetUnitChannelInfo(unit)
    error("Method GetUnitChannelInfo must be implemented")
end

-- ============================================================================
-- ДЕБАФФЫ
-- ============================================================================

--- Получает информацию о дебаффе
--- @param unit string unit ID
--- @param index number индекс дебаффа
--- @return string|nil name, string|nil icon, number|nil count, string|nil dispelType, number|nil duration, number|nil expirationTime, string|nil source, boolean|nil isStealable, boolean|nil nameplateShowPersonal, string|nil spellId
function WoWApiPort:GetUnitDebuff(unit, index)
    error("Method GetUnitDebuff must be implemented")
end

-- ============================================================================
-- ПРЕДМЕТЫ
-- ============================================================================

--- Получает информацию о предмете
--- @param itemLink string ссылка на предмет
--- @return string name, string link, number quality, number iLevel, number reqLevel, string class, string subclass, number maxStack, string equipSlot, string texture, number vendorPrice
function WoWApiPort:GetItemInfo(itemLink)
    error("Method GetItemInfo must be implemented")
end

--- Получает ID предмета из ссылки
--- @param itemLink string ссылка на предмет
--- @return number|nil ID предмета
function WoWApiPort:GetItemIdFromLink(itemLink)
    error("Method GetItemIdFromLink must be implemented")
end

-- ============================================================================
-- UI ФРЕЙМЫ (для проверки состояния)
-- ============================================================================

--- Проверяет, открыто ли окно почты
--- @return boolean true если открыто
function WoWApiPort:IsMailFrameShown()
    error("Method IsMailFrameShown must be implemented")
end

--- Проверяет, открыто ли окно аукциона
--- @return boolean true если открыто
function WoWApiPort:IsAuctionFrameShown()
    error("Method IsAuctionFrameShown must be implemented")
end

--- Проверяет, открыто ли окно банка гильдии
--- @return boolean true если открыто
function WoWApiPort:IsGuildBankFrameShown()
    error("Method IsGuildBankFrameShown must be implemented")
end

--- Проверяет, открыто ли окно банка
--- @return boolean true если открыто
function WoWApiPort:IsBankFrameShown()
    error("Method IsBankFrameShown must be implemented")
end

--- Проверяет, открыто ли окно торговца
--- @return boolean true если открыто
function WoWApiPort:IsMerchantFrameShown()
    error("Method IsMerchantFrameShown must be implemented")
end

--- Проверяет, открыто ли окно диалога
--- @return boolean true если открыто
function WoWApiPort:IsGossipFrameShown()
    error("Method IsGossipFrameShown must be implemented")
end

--- Проверяет, открыто ли окно обмена
--- @return boolean true если открыто
function WoWApiPort:IsTradeFrameShown()
    error("Method IsTradeFrameShown must be implemented")
end

-- ============================================================================
-- СИСТЕМНАЯ ИНФОРМАЦИЯ
-- ============================================================================

--- Получает текущий FPS
--- @return number FPS
function WoWApiPort:GetFramerate()
    error("Method GetFramerate must be implemented")
end

--- Получает информацию о сети
--- @return number bandwidthIn, number bandwidthOut, number latencyHome, number latencyWorld
function WoWApiPort:GetNetStats()
    error("Method GetNetStats must be implemented")
end

--- Получает информацию о памяти
--- @return number currentMemory, number gcThreshold
function WoWApiPort:GetGcInfo()
    error("Method GetGcInfo must be implemented")
end

--- Получает текущее время (серверное)
--- @return number timestamp
function WoWApiPort:GetTime()
    error("Method GetTime must be implemented")
end

return WoWApiPort
