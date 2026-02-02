--[[
    ============================================================================
    Domain/EventService.lua - Сервис обработки игровых событий
    ============================================================================
    
    Сервис слушает события WoW и перенаправляет их в приложение.
    ============================================================================
]]

local Constants = _G.TitanPerformanceV7_Core_Constants

local EventService = {}
EventService.__index = EventService

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function EventService.New(deps)
    local self = setmetatable({}, EventService)
    
    self.db = deps.database
    self.wowApi = deps.wowApi
    self.sessionService = deps.sessionService
    self.stageService = deps.stageService
    self.eventBus = deps.eventBus
    self.logger = deps.logger
    
    self.eventFrame = nil
    self.enemyGUIDs = {}
    self.recentDamage = {}
    
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function EventService:Init()
    if self.logger then
        self.logger:Info("EventService initializing")
    end
    
    self:CreateEventFrame()
    self:RegisterEvents()
    
    return true
end

function EventService:Shutdown()
    if self.eventFrame then
        self.eventFrame:UnregisterAllEvents()
    end
end

-- ============================================================================
-- ФРЕЙМ И СОБЫТИЯ
-- ============================================================================

function EventService:CreateEventFrame()
    self.eventFrame = CreateFrame("Frame")
    self.eventFrame:SetScript("OnEvent", function(_, event, ...)
        self:OnEvent(event, ...)
    end)
end

function EventService:RegisterEvents()
    local events = {
        "PLAYER_DEAD",
        "PLAYER_LEVEL_UP",
        "QUEST_TURNED_IN",
        "CHAT_MSG_LOOT",
        "CHAT_MSG_MONEY",
        "CHAT_MSG_SKILL",
        "ZONE_CHANGED",
        "ZONE_CHANGED_NEW_AREA",
        "COMBAT_LOG_EVENT_UNFILTERED",
    }
    
    for _, event in ipairs(events) do
        self.eventFrame:RegisterEvent(event)
    end
end

function EventService:OnEvent(event, ...)
    local handlers = {
        ["PLAYER_DEAD"] = function() self:OnPlayerDead() end,
        ["PLAYER_LEVEL_UP"] = function(...) self:OnLevelUp(...) end,
        ["QUEST_TURNED_IN"] = function(...) self:OnQuestTurnedIn(...) end,
        ["CHAT_MSG_LOOT"] = function(...) self:OnChatMsgLoot(...) end,
        ["CHAT_MSG_MONEY"] = function(...) self:OnChatMsgMoney(...) end,
        ["CHAT_MSG_SKILL"] = function(...) self:OnChatMsgSkill(...) end,
        ["ZONE_CHANGED"] = function() self:OnZoneChanged() end,
        ["ZONE_CHANGED_NEW_AREA"] = function() self:OnZoneChanged() end,
        ["COMBAT_LOG_EVENT_UNFILTERED"] = function(...) self:OnCombatLogEvent(...) end,
    }
    
    local handler = handlers[event]
    if handler then
        local success, err = pcall(handler, ...)
        if not success and self.logger then
            self.logger:Error("Event handler error", { event = event, error = err })
        end
    end
end

-- ============================================================================
-- ОБРАБОТЧИКИ СОБЫТИЙ
-- ============================================================================

function EventService:OnPlayerDead()
    if self.logger then
        self.logger:Info("Player died")
    end
    
    -- Определяем убийцу из истории урона
    local killer = self:FindKillerFromDamageHistory()
    
    if self.sessionService then
        self.sessionService:AddDeath(killer)
    end
end

function EventService:OnLevelUp(newLevel)
    if self.logger then
        self.logger:Info("Level up!", { level = newLevel })
    end
    
    -- Добавляем событие
    if self.sessionService then
        -- Обновляем сессию
        self.sessionService:UpdateXP()
    end
    
    -- Проверяем авто-переключение стадии
    if self.stageService then
        self.stageService:CheckAutoSwitch()
    end
    
    if self.eventBus then
        self.eventBus:Publish("PLAYER_LEVEL_UP", {
            newLevel = newLevel,
        })
    end
end

function EventService:OnQuestTurnedIn(questId, xpReward, moneyReward)
    if self.logger then
        self.logger:Info("Quest completed", { questId = questId, xp = xpReward })
    end
    
    if self.sessionService then
        self.sessionService:AddQuest(questId, xpReward, moneyReward)
    end
end

function EventService:OnChatMsgLoot(text, playerName)
    -- Парсим добычу из сообщения
    local itemLink, count = self:ParseLootMessage(text)
    
    if itemLink then
        -- Получаем цену предмета
        local itemPrice = self:GetItemPrice(itemLink)
        local totalValue = itemPrice * (count or 1)
        
        if self.logger then
            self.logger:Debug("Loot received", { item = itemLink, count = count, value = totalValue })
        end
        
        if self.sessionService and totalValue > 0 then
            self.sessionService:AddLootValue(totalValue)
        end
    end
end

function EventService:OnChatMsgMoney(text)
    -- Деньги уже отслеживаются через UpdateGold
    -- Здесь можно добавить дополнительную логику если нужно
end

function EventService:OnChatMsgSkill(text)
    -- Парсим повышение профессии
    local professionName, newRank = self:ParseSkillMessage(text)
    
    if professionName and self.stageService then
        self.stageService:HandleProfessionSkillUp(professionName, newRank)
    end
end

function EventService:OnZoneChanged()
    if self.logger then
        self.logger:Debug("Zone changed")
    end
    
    if self.sessionService then
        self.sessionService:UpdateZone()
    end
end

function EventService:OnCombatLogEvent(...)
    local timestamp, subEvent, _, sourceGUID, sourceName, _, _, destGUID, destName = ...
    
    -- Отслеживаем урон от игрока
    if subEvent == "SWING_DAMAGE" or subEvent == "SPELL_DAMAGE" or subEvent == "RANGE_DAMAGE" then
        if sourceGUID == self.wowApi:GetUnitGUID("player") then
            -- Игрок нанес урон - запоминаем цель
            self:RecordDamage(destGUID, destName)
        end
    end
    
    -- Отслеживаем смерть врага
    if subEvent == "UNIT_DIED" or subEvent == "PARTY_KILL" then
        -- Проверяем, убил ли игрок
        if self:DidPlayerKill(destGUID) then
            if self.logger then
                self.logger:Debug("Mob killed", { name = destName })
            end
            
            if self.sessionService then
                self.sessionService:AddMobKill(destName)
            end
        end
    end
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
-- ============================================================================

function EventService:RecordDamage(targetGUID, targetName)
    if not targetGUID then
        return
    end
    
    -- Запоминаем GUID врага
    self.enemyGUIDs[targetGUID] = {
        name = targetName,
        time = GetTime(),
    }
    
    -- Добавляем в историю урона
    table.insert(self.recentDamage, {
        guid = targetGUID,
        name = targetName,
        time = GetTime(),
    })
    
    -- Очищаем старую историю
    self:CleanOldDamage()
end

function EventService:DidPlayerKill(targetGUID)
    if not targetGUID then
        return false
    end
    
    -- Проверяем, наносил ли игрок урон этой цели
    return self.enemyGUIDs[targetGUID] ~= nil
end

function EventService:FindKillerFromDamageHistory()
    local now = GetTime()
    
    -- Ищем последнего кто наносил урон игроку
    -- В упрощенной версии возвращаем nil
    -- Полная реализация требует отслеживания входящего урона
    
    return nil
end

function EventService:CleanOldDamage()
    local now = GetTime()
    local cutoff = now - Constants.INTERVALS.DAMAGE_HISTORY
    
    -- Очищаем историю
    for i = #self.recentDamage, 1, -1 do
        if self.recentDamage[i].time < cutoff then
            local guid = self.recentDamage[i].guid
            self.enemyGUIDs[guid] = nil
            table.remove(self.recentDamage, i)
        end
    end
end

function EventService:ParseLootMessage(text)
    -- Паттерн для добычи: "You receive loot: [Item Link]x2"
    local itemLink, count = text:match("You receive loot: (|c%x+|Hitem:.+|h%[.-%]|h|r)x?(%d*)")
    
    if not itemLink then
        -- Альтернативный паттерн
        itemLink = text:match("( |c%x+|Hitem:.+|h%[.-%]|h|r)")
    end
    
    count = tonumber(count) or 1
    
    return itemLink, count
end

function EventService:ParseSkillMessage(text)
    -- Паттерн для профессий: "Your skill in Mining has increased to 150."
    local profession, rank = text:match("Your skill in (.+) has increased to (%d+)")
    
    return profession, tonumber(rank)
end

function EventService:GetItemPrice(itemLink)
    if not itemLink then
        return 0
    end
    
    -- Получаем базовую информацию о предмете
    local _, _, _, _, _, _, _, _, _, _, vendorPrice = self.wowApi:GetItemInfo(itemLink)
    local price = vendorPrice or 0
    
    -- Пробуем получить цену из TSM если доступен
    local itemId = self.wowApi:GetItemIdFromLink(itemLink)
    if itemId and TSM_API and TSM_API.GetCustomPriceValue then
        local success, tsmPrice = pcall(TSM_API.GetCustomPriceValue, "DBMinBuyout", "i:" .. itemId)
        if success and tsmPrice and tsmPrice > 0 then
            price = tsmPrice
        end
    end
    
    return price
end

-- ============================================================================
-- ОБРАБОТЧИКИ СОБЫТИЙ ДЛЯ ДЕТАЛЬНОЙ СТАТИСТИКИ
-- ============================================================================

--- Обрабатывает смерть персонажа
function EventService:HandlePlayerDeath(eventData)
    if not self.sessionService then
        return
    end
    
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local zoneId = self.wowApi:GetBestMapForUnit("player")
    local zoneName = self.wowApi:GetZoneText()
    local subZone = self.wowApi:GetSubZoneText()
    
    -- Обновляем статистику уровня
    self.sessionService:UpdateLevelStats(currentLevel, {
        deaths = 1,
    })
    
    -- Обновляем статистику зоны
    if zoneId then
        self.sessionService:UpdateZoneStats(zoneId, zoneName, {
            deaths = 1,
        })
        
        -- Обновляем подзону
        if subZone and subZone ~= "" then
            self.sessionService:UpdateSubZoneStats(zoneId, subZone, {
                deaths = 1,
            })
        end
    end
    
    -- Обновляем почасовую статистику
    self.sessionService:UpdateHourlyStats({
        deaths = 1,
    })
    
    -- Обновляем детальную статистику стадии
    local currentStage = self.db:GetConfig("currentStage", "LEVELING")
    self.sessionService:UpdateStageDetailedStats(currentStage, "deathsByLevel", currentLevel, 1)
    if zoneId then
        self.sessionService:UpdateStageDetailedStats(currentStage, "deathsByZone", zoneId, 1)
    end
    
    if self.logger then
        self.logger:Info("Player death recorded", {
            level = currentLevel,
            zone = zoneName,
            subZone = subZone
        })
    end
end

--- Обрабатывает убийство моба
function EventService:HandleMobKill(eventData)
    if not self.sessionService then
        return
    end
    
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local zoneId = self.wowApi:GetBestMapForUnit("player")
    local zoneName = self.wowApi:GetZoneText()
    local subZone = self.wowApi:GetSubZoneText()
    local mobName = eventData.mobName or "Unknown"
    
    -- Обновляем статистику уровня
    self.sessionService:UpdateLevelStats(currentLevel, {
        mobsKilled = 1,
    })
    
    -- Обновляем статистику зоны
    if zoneId then
        self.sessionService:UpdateZoneStats(zoneId, zoneName, {
            mobsKilled = 1,
        })
        
        -- Обновляем подзону
        if subZone and subZone ~= "" then
            self.sessionService:UpdateSubZoneStats(zoneId, subZone, {
                mobsKilled = 1,
            })
        end
    end
    
    -- Обновляем почасовую статистику
    self.sessionService:UpdateHourlyStats({
        mobs = 1,
    })
    
    -- Обновляем детальную статистику стадии
    local currentStage = self.db:GetConfig("currentStage", "LEVELING")
    if zoneId then
        self.sessionService:UpdateStageDetailedStats(currentStage, "mobsByZone", zoneId, 1)
    end
    
    -- Обновляем killedMobs в сессии
    if not session.killedMobs then
        session.killedMobs = {}
    end
    session.killedMobs[mobName] = (session.killedMobs[mobName] or 0) + 1
    self.db:SaveCurrentSession(session)
    
    if self.logger then
        self.logger:Debug("Mob kill recorded", {
            mob = mobName,
            zone = zoneName
        })
    end
end

--- Обрабатывает выполнение квеста
function EventService:HandleQuestComplete(eventData)
    if not self.sessionService then
        return
    end
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local zoneId = self.wowApi:GetBestMapForUnit("player")
    local zoneName = self.wowApi:GetZoneText()
    
    -- Обновляем статистику уровня
    self.sessionService:UpdateLevelStats(currentLevel, {
        questsCompleted = 1,
    })
    
    -- Обновляем статистику зоны
    if zoneId then
        self.sessionService:UpdateZoneStats(zoneId, zoneName, {
            quests = 1,
        })
    end
    
    -- Обновляем почасовую статистику
    self.sessionService:UpdateHourlyStats({
        quests = 1,
    })
    
    -- Обновляем детальную статистику стадии
    local currentStage = self.db:GetConfig("currentStage", "LEVELING")
    if zoneId then
        self.sessionService:UpdateStageDetailedStats(currentStage, "questsByZone", zoneId, 1)
    end
end

--- Обрабатывает получение XP
function EventService:HandleXPGain(eventData)
    if not self.sessionService then
        return
    end
    
    local xpGained = eventData.xp or 0
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local zoneId = self.wowApi:GetBestMapForUnit("player")
    local zoneName = self.wowApi:GetZoneText()
    
    -- Обновляем статистику уровня
    self.sessionService:UpdateLevelStats(currentLevel, {
        xpGained = xpGained,
    })
    
    -- Обновляем статистику зоны
    if zoneId then
        self.sessionService:UpdateZoneStats(zoneId, zoneName, {
            xpGained = xpGained,
        })
    end
    
    -- Обновляем почасовую статистику
    self.sessionService:UpdateHourlyStats({
        xp = xpGained,
    })
    
    -- Обновляем детальную статистику стадии
    local currentStage = self.db:GetConfig("currentStage", "LEVELING")
    if zoneId then
        self.sessionService:UpdateStageDetailedStats(currentStage, "xpByZone", zoneId, xpGained)
    end
end

--- Обрабатывает получение золота
function EventService:HandleGoldGain(eventData)
    if not self.sessionService then
        return
    end
    
    local goldGained = eventData.gold or 0
    local zoneId = self.wowApi:GetBestMapForUnit("player")
    local zoneName = self.wowApi:GetZoneText()
    
    -- Обновляем статистику зоны
    if zoneId then
        self.sessionService:UpdateZoneStats(zoneId, zoneName, {
            goldGained = goldGained,
        })
    end
    
    -- Обновляем почасовую статистику
    self.sessionService:UpdateHourlyStats({
        gold = goldGained,
    })
    
    -- Обновляем детальную статистику стадии
    local currentStage = self.db:GetConfig("currentStage", "LEVELING")
    if zoneId then
        self.sessionService:UpdateStageDetailedStats(currentStage, "goldByZone", zoneId, goldGained)
    end
end

--- Обрабатывает повышение уровня
function EventService:HandleLevelUp(eventData)
    if not self.sessionService then
        return
    end
    
    local newLevel = eventData.newLevel or self.wowApi:GetUnitLevel("player")
    
    -- Отмечаем повышение уровня в почасовой статистике
    self.sessionService:MarkHourlyLevelUp(newLevel)
    
    if self.logger then
        self.logger:Info("Level up recorded", { newLevel = newLevel })
    end
end

--- Обрабатывает повышение профессии
function EventService:HandleProfessionSkillUp(eventData)
    if not self.sessionService then
        return
    end
    
    local professionName = eventData.professionName
    local skill = eventData.skill
    local maxRank = eventData.maxRank
    
    if professionName and skill then
        self.sessionService:UpdateProfessionProgress(professionName, skill, maxRank or skill)
        
        if self.logger then
            self.logger:Info("Profession skill up", {
                profession = professionName,
                skill = skill
            })
        end
    end
end

--- Обрабатывает застревание
function EventService:HandleStuck(eventData)
    if not self.sessionService then
        return
    end
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local zoneId = self.wowApi:GetBestMapForUnit("player")
    local zoneName = self.wowApi:GetZoneText()
    
    -- Обновляем статистику уровня
    self.sessionService:UpdateLevelStats(currentLevel, {
        stuckCount = 1,
    })
    
    -- Обновляем статистику зоны
    if zoneId then
        self.sessionService:UpdateZoneStats(zoneId, zoneName, {
            stuck = 1,
        })
    end
    
    -- Обновляем почасовую статистику
    self.sessionService:UpdateHourlyStats({
        stuck = 1,
    })
    
    -- Обновляем детальную статистику стадии
    local currentStage = self.db:GetConfig("currentStage", "LEVELING")
    self.sessionService:UpdateStageDetailedStats(currentStage, "stuckByLevel", currentLevel, 1)
    if zoneId then
        self.sessionService:UpdateStageDetailedStats(currentStage, "stuckByZone", zoneId, 1)
    end
end

--- Обрабатывает смену зоны
function EventService:HandleZoneChange(eventData)
    if not self.sessionService then
        return
    end
    
    local zoneId = eventData.zoneId
    local zoneName = eventData.zoneName
    local subZone = eventData.subZone
    
    -- Инициализируем статистику зоны если нужно
    if zoneId then
        local existing = self.db:GetDetailedZoneStats(zoneId)
        if not existing then
            local ZoneLogic = require("Core.ZoneLogic")
            local newZone = ZoneLogic.CreateZoneStats(zoneId, zoneName)
            self.db:UpdateDetailedZoneStats(zoneId, newZone)
        end
    end
    
    if self.logger then
        self.logger:Debug("Zone changed", {
            zone = zoneName,
            subZone = subZone
        })
    end
end

--- Обновляет /played время
function EventService:UpdatePlayedTime()
    if not self.sessionService then
        return
    end
    
    self.sessionService:UpdatePlayedTime()
end

-- ============================================================================
-- ПРОВЕРКИ СОСТОЯНИЯ
-- ============================================================================

function EventService:HasResurrectionSickness()
    for i = 1, 40 do
        local name = self.wowApi:GetUnitDebuff("player", i)
        if not name then
            break
        end
        
        if name:find("Resurrection") or name:find("Sickness") or name:find("Weakness") then
            return true
        end
    end
    
    return false
end

function EventService:IsPlayerCasting()
    return self.wowApi:GetUnitCastingInfo("player") ~= nil or
           self.wowApi:GetUnitChannelInfo("player") ~= nil
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Domain_EventService = EventService

return EventService
