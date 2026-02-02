--[[
    Название модуля: EventTracker
    Назначение: Отслеживание игровых событий (убийства, смерти, добыча, квесты)
    Зависимости: Database, Session, StageManager
    
    Основные функции:
    - Init: Инициализация отслеживания событий
    - RegisterEvents: Регистрация обработчиков событий
    - OnCombatLogEvent: Обработка боевых событий
    - OnPlayerDead: Обработка смерти игрока
    - OnLevelUp: Обработка повышения уровня
    - OnQuestTurnedIn: Обработка сдачи квеста
    - OnChatMsgLoot: Обработка добычи
    - OnChatMsgMoney: Обработка денег
    - OnChatMsgSkill: Обработка прокачки профессий
    - OnZoneChanged: Обработка смены зоны
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Время хранения истории урона (в секундах)
local DAMAGE_HISTORY_TIME = 30

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.EventTracker = {}

-- Локальные ссылки на функции WoW API
local time = time
local strmatch = string.match
local tonumber = tonumber
local UnitLevel = UnitLevel
local UnitXP = UnitXP
local GetMoney = GetMoney
local C_Map = C_Map
local UnitAffectingCombat = UnitAffectingCombat
local UnitCastingInfo = UnitCastingInfo
local UnitChannelInfo = UnitChannelInfo
local UnitGUID = UnitGUID
local GetTime = GetTime
local GetItemInfo = GetItemInfo or C_Item.GetItemInfo

-- Локальные переменные модуля
local eventFrame = nil
local enemyGUIDs = {}
local recentDamage = {}
local pendingDeathInfo = nil

-- ============================================================================
-- СПИСОК ОСНОВНЫХ ПРОФЕССИЙ
-- ============================================================================

local MAIN_PROFESSIONS = {
    -- Собирательские профессии
    ["Mining"] = true,
    ["Herbalism"] = true,
    ["Skinning"] = true,
    -- Крафтовые профессии
    ["Alchemy"] = true,
    ["Blacksmithing"] = true,
    ["Enchanting"] = true,
    ["Engineering"] = true,
    ["Inscription"] = true,
    ["Jewelcrafting"] = true,
    ["Leatherworking"] = true,
    ["Tailoring"] = true,
}

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================================================

--[[
    Название: SafeCall
    Назначение: Безопасный вызов функции с обработкой ошибок
    Параметры:
        - func: function - функция для вызова
        - ...: any - аргументы функции
    Возвращает: boolean, any - успешность выполнения и результат
]]
local function SafeCall(func, ...)
    if type(func) ~= "function" then
        return false
    end
    local success, result = pcall(func, ...)
    return success, result
end

--[[
    Название: CleanOldDamage
    Назначение: Очистка старых записей об уроне
    Примечания: Удаляет записи старше DAMAGE_HISTORY_TIME секунд
]]
local function CleanOldDamage()
    local now = GetTime()
    for i = #recentDamage, 1, -1 do
        if now - recentDamage[i].time > DAMAGE_HISTORY_TIME then
            table.remove(recentDamage, i)
        end
    end
end

-- ============================================================================
-- ПРОВЕРКА СОСТОЯНИЯ ИГРОКА
-- ============================================================================

--[[
    Название: addon.EventTracker.IsTradingWindowOpen
    Назначение: Проверка открытых торговых окон
    Возвращает: boolean - true если открыто торговое окно
]]
function addon.EventTracker:IsTradingWindowOpen()
    return (MailFrame and MailFrame:IsShown()) or
           (AuctionFrame and AuctionFrame:IsShown()) or
           (GuildBankFrame and GuildBankFrame:IsShown()) or
           (BankFrame and BankFrame:IsShown()) or
           (MerchantFrame and MerchantFrame:IsShown()) or
           (GossipFrame and GossipFrame:IsShown())
end

--[[
    Название: addon.EventTracker.IsMailOpen
    Назначение: Проверка открытой почты
    Возвращает: boolean - true если открыта почта
]]
function addon.EventTracker:IsMailOpen()
    return MailFrame and MailFrame:IsShown()
end

--[[
    Название: addon.EventTracker.IsAuctionOpen
    Назначение: Проверка открытого аукциона
    Возвращает: boolean - true если открыт аукцион
]]
function addon.EventTracker:IsAuctionOpen()
    return AuctionFrame and AuctionFrame:IsShown()
end

--[[
    Название: addon.EventTracker.IsGuildBankOpen
    Назначение: Проверка открытого банка гильдии
    Возвращает: boolean - true если открыт банк гильдии
]]
function addon.EventTracker:IsGuildBankOpen()
    return GuildBankFrame and GuildBankFrame:IsShown()
end

--[[
    Название: addon.EventTracker.IsBankOpen
    Назначение: Проверка открытого банка
    Возвращает: boolean - true если открыт банк
]]
function addon.EventTracker:IsBankOpen()
    return BankFrame and BankFrame:IsShown()
end

--[[
    Название: addon.EventTracker.IsMerchantOpen
    Назначение: Проверка открытого торговца
    Возвращает: boolean - true если открыт торговец
]]
function addon.EventTracker:IsMerchantOpen()
    return MerchantFrame and MerchantFrame:IsShown()
end

--[[
    Название: addon.EventTracker.IsGossipOpen
    Назначение: Проверка открытого диалога
    Возвращает: boolean - true если открыт диалог
]]
function addon.EventTracker:IsGossipOpen()
    return GossipFrame and GossipFrame:IsShown()
end

--[[
    Название: addon.EventTracker.HasResurrectionSickness
    Назначение: Проверка наличия болезни воскрешения
    Возвращает: boolean - true если есть дебафф
]]
function addon.EventTracker:HasResurrectionSickness()
    for i = 1, 40 do
        local success, name = SafeCall(UnitDebuff, "player", i)
        if not success or not name then
            break
        end
        -- Проверка на болезнь воскрешения или похожие дебаффы
        if name and (name:find("Resurrection") or name:find("Sickness") or name:find("Weakness")) then
            return true
        end
    end
    return false
end

--[[
    Название: addon.EventTracker.IsPlayerCasting
    Назначение: Проверка чтения заклинания
    Возвращает: boolean - true если игрок кастует
]]
function addon.EventTracker:IsPlayerCasting()
    local success, spellName = SafeCall(UnitCastingInfo, "player")
    if success and spellName then
        return true
    end
    
    local success2, channelName = SafeCall(UnitChannelInfo, "player")
    return success2 and channelName ~= nil
end

--[[
    Название: addon.EventTracker.IsValidForGoldTracking
    Назначение: Проверка допустимости отслеживания золота
    Возвращает: boolean - true если можно отслеживать
    Примечания: Проверяет открытые торговые окна
]]
function addon.EventTracker:IsValidForGoldTracking()
    if self:IsMailOpen() then
        return false
    end
    if self:IsAuctionOpen() then
        return false
    end
    if self:IsGuildBankOpen() then
        return false
    end
    if self:IsBankOpen() then
        return false
    end
    return true
end

--[[
    Название: addon.EventTracker.IsExcludedFromStuckDetection
    Назначение: Проверка исключения из обнаружения застревания
    Возвращает: boolean - true если следует исключить
    Примечания: Проверяет бой, каст, торговлю, диалог, дебаффы
]]
function addon.EventTracker:IsExcludedFromStuckDetection()
    -- В бою
    local success, inCombat = SafeCall(UnitAffectingCombat, "player")
    if success and inCombat then
        return true
    end
    
    -- Кастует или каналирует
    if self:IsPlayerCasting() then
        return true
    end
    
    -- У торговца
    if self:IsMerchantOpen() then
        return true
    end
    
    -- В диалоге
    if self:IsGossipOpen() then
        return true
    end
    
    -- Есть болезнь воскрешения
    if self:HasResurrectionSickness() then
        return true
    end
    
    return false
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

--[[
    Название: addon.EventTracker.Init
    Назначение: Инициализация отслеживания событий
]]
function addon.EventTracker:Init()
    eventFrame = CreateFrame("Frame")
    eventFrame:SetScript("OnEvent", function(_, event, ...)
        SafeCall(self.OnEvent, self, event, ...)
    end)
    
    -- Регистрация событий
    self:RegisterEvents()
    
    -- Запрос времени игры
    self:RequestPlayedTime()
end

--[[
    Название: addon.EventTracker.RegisterEvents
    Назначение: Регистрация обработчиков событий
]]
function addon.EventTracker:RegisterEvents()
    local f = eventFrame
    
    -- Боевые события
    f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    f:RegisterEvent("PLAYER_DEAD")
    
    -- События XP/уровня
    f:RegisterEvent("PLAYER_LEVEL_UP")
    
    -- События квестов
    f:RegisterEvent("QUEST_TURNED_IN")
    
    -- События добычи
    f:RegisterEvent("CHAT_MSG_LOOT")
    f:RegisterEvent("CHAT_MSG_MONEY")
    
    -- События профессий
    f:RegisterEvent("CHAT_MSG_SKILL")
    
    -- События зоны
    f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    
    -- Время игры
    f:RegisterEvent("TIME_PLAYED_MSG")
end

--[[
    Название: addon.EventTracker.OnEvent
    Назначение: Главный обработчик событий
    Параметры:
        - event: string - имя события
        - ...: any - аргументы события
]]
function addon.EventTracker:OnEvent(event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        self:OnCombatLogEvent(...)
    elseif event == "PLAYER_DEAD" then
        self:OnPlayerDead()
    elseif event == "PLAYER_LEVEL_UP" then
        self:OnLevelUp(...)
    elseif event == "QUEST_TURNED_IN" then
        self:OnQuestTurnedIn(...)
    elseif event == "CHAT_MSG_LOOT" then
        self:OnChatMsgLoot(...)
    elseif event == "CHAT_MSG_MONEY" then
        self:OnChatMsgMoney(...)
    elseif event == "CHAT_MSG_SKILL" then
        self:OnChatMsgSkill(...)
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        self:OnZoneChanged()
    elseif event == "TIME_PLAYED_MSG" then
        self:OnTimePlayedMsg(...)
    end
end

-- ============================================================================
-- ОБРАБОТКА БОЕВЫХ СОБЫТИЙ
-- ============================================================================

--[[
    Название: addon.EventTracker.OnCombatLogEvent
    Назначение: Обработка боевого журнала
    Параметры:
        - ...: any - аргументы события CLEU
    Примечания: Отслеживает убийства мобов и урон по игроку
]]
function addon.EventTracker:OnCombatLogEvent(...)
    -- Обработка формата CLEU (изменился в WoW Classic 1.15.0+)
    local timestamp, eventType, hideCaster, sourceGUID, sourceName, sourceFlags, sourceRaidFlags,
          destGUID, destName, destFlags, destRaidFlags = ...
    
    -- Проверка формата события
    if type(eventType) ~= "string" or not eventType:find("_") then
        -- Альтернативный парсинг
        local args = {...}
        timestamp = args[1]
        eventType = args[2]
        hideCaster = args[3]
        sourceGUID = args[4]
        sourceName = args[5]
        sourceFlags = args[6]
        sourceRaidFlags = args[7]
        destGUID = args[8]
        destName = args[9]
        destFlags = args[10]
        destRaidFlags = args[11]
    end
    
    local success, playerGUID = SafeCall(UnitGUID, "player")
    local success2, petGUID = SafeCall(UnitGUID, "pet")
    
    if not success then
        return
    end
    
    -- Отслеживание врагов, которых атаковал игрок
    if sourceGUID == playerGUID and destGUID then
        local isNPC = destGUID:match("^Creature-") or destGUID:match("^Pet-")
        if isNPC and not enemyGUIDs[destGUID] then
            enemyGUIDs[destGUID] = destName or "Unknown"
        end
    end
    
    -- Отслеживание урона по игроку
    if destGUID == playerGUID then
        self:TrackDamageToPlayer(eventType, sourceGUID, sourceName, ...)
    end
    
    -- Проверка смерти
    if eventType == "UNIT_DIED" then
        self:HandleUnitDied(destGUID, destName, sourceGUID, playerGUID, petGUID)
    end
end

--[[
    Название: addon.EventTracker.TrackDamageToPlayer
    Назначение: Отслеживание урона по игроку
    Параметры:
        - eventType: string - тип события урона
        - sourceGUID: string - GUID источника
        - sourceName: string - имя источника
        - ...: any - дополнительные аргументы
]]
function addon.EventTracker:TrackDamageToPlayer(eventType, sourceGUID, sourceName, ...)
    local damageEvents = {
        ["SWING_DAMAGE"] = true,
        ["SPELL_DAMAGE"] = true,
        ["RANGE_DAMAGE"] = true,
        ["SPELL_PERIODIC_DAMAGE"] = true,
        ["SPELL_BUILDING_DAMAGE"] = true,
        ["ENVIRONMENTAL_DAMAGE"] = true,
    }
    
    if not damageEvents[eventType] then
        return
    end
    
    -- Очистка старых записей
    CleanOldDamage()
    
    -- Парсинг урона в зависимости от типа события
    local damage = 0
    local args = {...}
    
    if eventType == "SWING_DAMAGE" then
        damage = args[12] or 0
    elseif eventType == "SPELL_DAMAGE" or eventType == "RANGE_DAMAGE" or 
           eventType == "SPELL_PERIODIC_DAMAGE" or eventType == "SPELL_BUILDING_DAMAGE" then
        damage = args[15] or 0
    elseif eventType == "ENVIRONMENTAL_DAMAGE" then
        damage = args[13] or 0
    end
    
    -- Запись урона
    table.insert(recentDamage, {
        time = GetTime(),
        sourceGUID = sourceGUID,
        sourceName = sourceName,
        damage = damage,
        eventType = eventType,
    })
end

--[[
    Название: addon.EventTracker.HandleUnitDied
    Назначение: Обработка смерти юнита
    Параметры:
        - destGUID: string - GUID умершего
        - destName: string - имя умершего
        - sourceGUID: string - GUID убийцы
        - playerGUID: string - GUID игрока
        - petGUID: string - GUID питомца
]]
function addon.EventTracker:HandleUnitDied(destGUID, destName, sourceGUID, playerGUID, petGUID)
    -- Проверка убийства моба игроком
    local isOurKill = enemyGUIDs[destGUID] or sourceGUID == playerGUID or sourceGUID == petGUID
    
    if isOurKill and addon.Session and addon.Session.AddMobKill then
        SafeCall(addon.Session.AddMobKill, addon.Session, destName)
        enemyGUIDs[destGUID] = nil
    end
    
    -- Проверка смерти игрока
    if destGUID == playerGUID then
        self:ProcessPlayerDeath()
    end
end

--[[
    Название: addon.EventTracker.ProcessPlayerDeath
    Назначение: Обработка смерти игрока
    Примечания: Определяет тип и имя убийцы
]]
function addon.EventTracker:ProcessPlayerDeath()
    local killerType = "unknown"
    local killerName = "Unknown"
    local now = GetTime()
    
    -- Поиск источника урона из истории
    if #recentDamage > 0 then
        local bestCandidate = nil
        local bestScore = 0
        
        for _, dmg in ipairs(recentDamage) do
            local score = dmg.damage / (now - dmg.time + 1)
            if score > bestScore then
                bestScore = score
                bestCandidate = dmg
            end
        end
        
        if bestCandidate then
            local sourceGUID = bestCandidate.sourceGUID
            local sourceName = bestCandidate.sourceName
            
            -- Определение типа убийцы
            if sourceGUID:match("^Player-") then
                killerType = "player"
                killerName = sourceName or "Unknown Player"
            elseif sourceGUID:match("^Creature-") or sourceGUID:match("^Pet-") then
                killerType = "mob"
                killerName = sourceName or "Unknown Mob"
            elseif sourceGUID:match("^Vehicle-") then
                killerType = "mob"
                killerName = sourceName or "Unknown Vehicle"
            elseif sourceGUID == "" or not sourceGUID then
                killerType = "environment"
                killerName = "Environment"
            else
                killerName = sourceName or "Unknown"
            end
        else
            killerType = "environment"
            killerName = "Environment"
        end
    else
        killerType = "environment"
        killerName = "Environment"
    end
    
    -- Сохранение информации о смерти
    pendingDeathInfo = {
        type = killerType,
        name = killerName,
    }
end

--[[
    Название: addon.EventTracker.OnPlayerDead
    Назначение: Обработка события смерти игрока
]]
function addon.EventTracker:OnPlayerDead()
    local deathInfo = pendingDeathInfo or { type = "unknown", name = "Unknown" }
    
    if addon.Session and addon.Session.AddDeath then
        SafeCall(addon.Session.AddDeath, addon.Session, deathInfo)
    end
    
    pendingDeathInfo = nil
end

-- ============================================================================
-- ОБРАБОТКА ПОВЫШЕНИЯ УРОВНЯ
-- ============================================================================

--[[
    Название: addon.EventTracker.OnLevelUp
    Назначение: Обработка повышения уровня
    Параметры:
        - newLevel: number - новый уровень
]]
function addon.EventTracker:OnLevelUp(newLevel)
    SafeCall(addon.Database.AddEvent, addon.Database, "levelup", {
        from = newLevel - 1,
        to = newLevel,
    })
end

-- ============================================================================
-- ОБРАБОТКА КВЕСТОВ
-- ============================================================================

--[[
    Название: addon.EventTracker.OnQuestTurnedIn
    Назначение: Обработка сдачи квеста
    Параметры:
        - questID: number - ID квеста
        - xpReward: number - награда XP
        - moneyReward: number - награда золотом
]]
function addon.EventTracker:OnQuestTurnedIn(questID, xpReward, moneyReward)
    if addon.Session then
        if addon.Session.AddQuest then
            SafeCall(addon.Session.AddQuest, addon.Session)
        end
        
        if xpReward and xpReward > 0 and addon.Session.UpdateHourlyXP then
            SafeCall(addon.Session.UpdateHourlyXP, addon.Session, xpReward)
        end
        
        if moneyReward and moneyReward > 0 and addon.Session.UpdateHourlyGold then
            SafeCall(addon.Session.UpdateHourlyGold, addon.Session, moneyReward)
        end
    end
    
    -- Обновление события с ID квеста
    local charData = addon.Database:GetCharData()
    if charData and charData.events and #charData.events > 0 then
        local lastEvent = charData.events[#charData.events]
        if lastEvent.type == "quest" then
            lastEvent.id = questID
            lastEvent.xpReward = xpReward
            lastEvent.moneyReward = moneyReward
        end
    end
end

-- ============================================================================
-- ОБРАБОТКА ДОБЫЧИ
-- ============================================================================

--[[
    Название: addon.EventTracker.OnChatMsgLoot
    Назначение: Обработка сообщения о добыче
    Параметры:
        - msg: string - сообщение чата
]]
function addon.EventTracker:OnChatMsgLoot(msg)
    -- Парсинг сообщения о добыче
    local itemLink, count = strmatch(msg, LOOT_ITEM_SELF_MULTIPLE)
    if not itemLink then
        itemLink = strmatch(msg, LOOT_ITEM_SELF)
        count = 1
    end
    
    if itemLink and addon.Metrics and addon.Metrics.CalculateLootValue then
        count = tonumber(count) or 1
        local success, value = SafeCall(addon.Metrics.CalculateLootValue, addon.Metrics, itemLink, count)
        
        if success and value and value > 0 and addon.Session and addon.Session.AddLootValue then
            SafeCall(addon.Session.AddLootValue, addon.Session, value)
        end
    end
end

--[[
    Название: addon.EventTracker.OnChatMsgMoney
    Назначение: Обработка сообщения о деньгах
    Параметры:
        - msg: string - сообщение чата
]]
function addon.EventTracker:OnChatMsgMoney(msg)
    -- Парсинг денег из сообщения
    local gold = strmatch(msg, GOLD_AMOUNT:gsub("%%d", "(%1+)")) or 0
    local silver = strmatch(msg, SILVER_AMOUNT:gsub("%%d", "(%1+)")) or 0
    local copper = strmatch(msg, COPPER_AMOUNT:gsub("%%d", "(%1+)")) or 0
    
    gold = tonumber(gold) or 0
    silver = tonumber(silver) or 0
    copper = tonumber(copper) or 0
    
    -- Конвертация в медь
    local totalCopper = gold * 10000 + silver * 100 + copper
    
    if totalCopper > 0 and addon.Session and addon.Session.AddLootValue then
        SafeCall(addon.Session.AddLootValue, addon.Session, totalCopper)
    end
end

-- ============================================================================
-- ОБРАБОТКА ПРОФЕССИЙ
-- ============================================================================

--[[
    Название: addon.EventTracker.IsMainProfession
    Назначение: Проверка является ли навык основной профессией
    Параметры:
        - skillName: string - название навыка
    Возвращает: boolean - true если основная профессия
]]
function addon.EventTracker:IsMainProfession(skillName)
    if not skillName then
        return false
    end
    return MAIN_PROFESSIONS[skillName] == true
end

--[[
    Название: addon.EventTracker.OnChatMsgSkill
    Назначение: Обработка сообщения о прокачке навыка
    Параметры:
        - msg: string - сообщение чата
]]
function addon.EventTracker:OnChatMsgSkill(msg)
    -- Парсинг сообщения о повышении навыка
    local skillName, newRank = strmatch(msg, "Your skill in (.+) has increased to (%d+)")
    
    if not skillName or not newRank then
        return
    end
    
    newRank = tonumber(newRank)
    
    -- Фильтрация только основных профессий
    if not self:IsMainProfession(skillName) then
        return
    end
    
    -- Определение максимального ранга
    local maxRank = 75
    if newRank > 75 then
        maxRank = 150
    elseif newRank > 150 then
        maxRank = 225
    elseif newRank > 225 then
        maxRank = 300
    elseif newRank > 300 then
        maxRank = 375
    end
    
    -- Обработка повышения профессии
    if addon.StageManager and addon.StageManager.HandleProfessionSkillUp then
        SafeCall(addon.StageManager.HandleProfessionSkillUp, addon.StageManager, skillName, newRank, maxRank)
    end
    
    -- Добавление события
    SafeCall(addon.Database.AddEvent, addon.Database, "prof", {
        name = skillName,
        rank = newRank,
        maxRank = maxRank,
    })
end

-- ============================================================================
-- ОБРАБОТКА ЗОН
-- ============================================================================

--[[
    Название: addon.EventTracker.OnZoneChanged
    Назначение: Обработка смены зоны
]]
function addon.EventTracker:OnZoneChanged()
    local session = addon.Database:GetCurrentSession()
    if not session then
        return
    end
    
    local success, newZone = SafeCall(C_Map.GetBestMapForUnit, "player")
    newZone = success and newZone or 0
    
    if newZone ~= session.currentZone then
        -- Расчет времени в старой зоне
        local now = time()
        local timeInZone = now - session.zoneEnterTime
        
        SafeCall(addon.Database.UpdateZoneStats, addon.Database, session.currentZone, { time = timeInZone })
        
        -- Переключение на новую зону
        session.currentZone = newZone
        session.zoneEnterTime = now
        addon.Database:SaveCurrentSession(session)
    end
end

-- ============================================================================
-- ВРЕМЯ ИГРЫ
-- ============================================================================

--[[
    Название: addon.EventTracker.RequestPlayedTime
    Назначение: Запрос времени игры
]]
function addon.EventTracker:RequestPlayedTime()
    if RequestTimePlayed then
        SafeCall(RequestTimePlayed)
    end
end

--[[
    Название: addon.EventTracker.OnTimePlayedMsg
    Назначение: Обработка ответа о времени игры
    Параметры:
        - total: number - общее время
        - level: number - время на уровне
]]
function addon.EventTracker:OnTimePlayedMsg(total, level)
    local charData = addon.Database:GetCharData()
    if not charData then
        return
    end
    
    charData.character.played.total = total
    charData.character.played.level = level
    charData.character.played.lastChecked = time()
end

-- ============================================================================
-- ВНЕШНИЙ API
-- ============================================================================

--[[
    Название: addon.EventTracker.TrackStuck
    Назначение: Внешний вызов отслеживания застревания
    Параметры:
        - duration: number - длительность
]]
function addon.EventTracker:TrackStuck(duration)
    if addon.Session and addon.Session.AddStuck then
        SafeCall(addon.Session.AddStuck, addon.Session, duration)
    end
end

--[[
    Название: addon.EventTracker.TrackEvent
    Назначение: Внешний вызов отслеживания события
    Параметры:
        - eventType: string - тип события
        - data: table - данные события
]]
function addon.EventTracker:TrackEvent(eventType, data)
    SafeCall(addon.Database.AddEvent, addon.Database, eventType, data)
end
