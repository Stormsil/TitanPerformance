--[[
    ============================================================================
    Domain/SessionService.lua - Сервис управления сессиями
    ============================================================================
    
    Сервис координирует работу с сессиями.
    Зависимости передаются через конструктор - можно тестировать с моками.
    
    ============================================================================
]]

local SessionLogic = _G.TitanPerformanceV7_Core_SessionLogic
local MetricsCalculator = _G.TitanPerformanceV7_Core_MetricsCalculator
local Constants = _G.TitanPerformanceV7_Core_Constants

local SessionService = {}
SessionService.__index = SessionService

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

--- Создает новый сервис сессий
--- @param deps table зависимости {database, wowApi, time, eventBus, logger}
--- @return SessionService
function SessionService.New(deps)
    local self = setmetatable({}, SessionService)
    
    -- Зависимости
    self.db = deps.database
    self.wowApi = deps.wowApi
    self.time = deps.time
    self.eventBus = deps.eventBus
    self.logger = deps.logger
    
    -- Состояние
    self.updateTimer = nil
    self.lastValidGold = 0
    self.inTradingWindow = false
    
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

--- Инициализирует сервис
--- @return boolean успешность
function SessionService:Init()
    if self.logger then
        self.logger:Info("SessionService initializing")
    end
    
    -- Получаем текущую сессию
    local session = self.db:GetCurrentSession()
    
    if not session then
        -- Создаем новую сессию
        session = self:CreateNewSession()
        self.db:SaveCurrentSession(session)
        
        if self.logger then
            self.logger:Info("New session created", { stage = session.stage })
        end
    else
        -- Проверяем смену дня
        local today = self.time:GetDate()
        if SessionLogic.ShouldArchive(session, today) then
            -- Архивируем старую сессию
            self:ArchiveSession(session)
            
            -- Создаем новую
            session = self:CreateNewSession()
            self.db:SaveCurrentSession(session)
            
            if self.logger then
                self.logger:Info("New day - new session created")
            end
        else
            -- Возобновляем существующую
            session = SessionLogic.ResumeSession(session, self.time:GetTimestamp())
            self.db:SaveCurrentSession(session)
            
            if self.logger then
                self.logger:Info("Session resumed", { stage = session.stage })
            end
        end
    end
    
    -- Инициализируем отслеживание золота
    self.lastValidGold = self.wowApi:GetMoney()
    self.inTradingWindow = false
    
    -- Запускаем таймер обновления
    self:StartUpdateTimer()
    
    -- Публикуем событие
    if self.eventBus then
        self.eventBus:Publish("SESSION_STARTED", {
            session = session,
        })
    end
    
    return true
end

--- Завершает работу сервиса
function SessionService:Shutdown()
    self:StopUpdateTimer()
    
    local session = self.db:GetCurrentSession()
    if session then
        session = SessionLogic.PauseSession(session, self.time:GetTimestamp())
        self.db:SaveCurrentSession(session)
        
        if self.logger then
            self.logger:Info("Session paused")
        end
        
        if self.eventBus then
            self.eventBus:Publish("SESSION_PAUSED", {
                session = session,
            })
        end
    end
end

-- ============================================================================
-- УПРАВЛЕНИЕ СЕССИЯМИ
-- ============================================================================

--- Создает новую сессию
--- @param stage string|nil стадия (берется из конфига если не указана)
--- @return table новая сессия
function SessionService:CreateNewSession(stage)
    stage = stage or self.db:GetConfig("currentStage", "LEVELING")
    
    local currentTime = self.time:GetTimestamp()
    local playerData = {
        level = self.wowApi:GetUnitLevel("player"),
        xp = self.wowApi:GetUnitXP("player"),
        gold = self.wowApi:GetMoney(),
        professions = self:GetCurrentProfessions(),
    }
    
    return SessionLogic.CreateNewSession(stage, currentTime, playerData)
end

--- Архивирует сессию
--- @param session table сессия для архивации
function SessionService:ArchiveSession(session)
    if not session then
        return
    end
    
    -- Получаем дневную статистику
    local daily = self.db:GetOrCreateDaily(session.currentDate)
    if daily then
        -- Обновляем дневную статистику
        daily.totalTime = daily.totalTime + session.totalTime
        daily.xpGained = daily.xpGained + session.gainedXP
        daily.goldGained = daily.goldGained + session.gainedGold + session.lootedValue
        daily.mobsKilled = daily.mobsKilled + session.mobsKilled
        daily.questsCompleted = daily.questsCompleted + session.questsCompleted
        daily.deaths = daily.deaths + session.deaths
        daily.stuckCount = daily.stuckCount + session.stuckCount
        daily.stage = session.stage
    end
    
    -- Обновляем статистику стадии
    local stageStats = self.db:GetStageStats(session.stage)
    if stageStats then
        local updates = {
            totalTime = session.totalTime,
            totalDeaths = session.deaths,
            totalMobs = session.mobsKilled,
            totalQuests = session.questsCompleted,
            totalStuck = session.stuckCount,
            totalXP = session.gainedXP,
            totalGold = session.gainedGold + session.lootedValue,
            sessionCount = 1,
        }
        
        if session.stage == "LEVELING" then
            updates.levelTime = { [session.startLevel] = session.totalTime }
        end
        
        self.db:UpdateStageStats(session.stage, updates)
    end
    
    if self.logger then
        self.logger:Info("Session archived", { date = session.currentDate })
    end
end

--- Переключает сессию на новую стадию
--- @param newStage string новая стадия
function SessionService:SwitchStage(newStage)
    -- Архивируем текущую
    local currentSession = self.db:GetCurrentSession()
    if currentSession then
        self:ArchiveSession(currentSession)
    end
    
    -- Создаем новую
    local newSession = self:CreateNewSession(newStage)
    self.db:SaveCurrentSession(newSession)
    
    if self.logger then
        self.logger:Info("Switched to new session", { stage = newStage })
    end
    
    if self.eventBus then
        self.eventBus:Publish("SESSION_STARTED", {
            session = newSession,
            previousStage = currentSession and currentSession.stage or nil,
        })
    end
end

-- ============================================================================
-- ОБНОВЛЕНИЕ
-- ============================================================================

--- Запускает таймер обновления
function SessionService:StartUpdateTimer()
    self:StopUpdateTimer()
    
    if C_Timer and C_Timer.NewTicker then
        self.updateTimer = C_Timer.NewTicker(Constants.INTERVALS.SESSION_UPDATE, function()
            self:Update()
        end)
    end
end

--- Останавливает таймер обновления
function SessionService:StopUpdateTimer()
    if self.updateTimer then
        self.updateTimer:Cancel()
        self.updateTimer = nil
    end
end

--- Обновляет сессию
function SessionService:Update()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    -- Обновляем XP
    self:UpdateXP()
    
    -- Обновляем золото
    self:UpdateGold()
    
    -- Обновляем зону
    self:UpdateZone()
end

--- Обновляет XP
function SessionService:UpdateXP()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local currentXP = self.wowApi:GetUnitXP("player")
    local maxXP = self.wowApi:GetUnitXPMax("player")
    
    local result = SessionLogic.UpdateXP(session, currentXP, maxXP)
    
    if result.success and result.gained > 0 then
        self.db:SaveCurrentSession(result.newSession)
        
        if self.logger then
            self.logger:Debug("XP updated", { gained = result.gained, total = result.newSession.gainedXP })
        end
    end
end

--- Обновляет золото
function SessionService:UpdateGold()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local currentGold = self.wowApi:GetMoney()
    local isTrading = self:IsTradingWindowOpen()
    
    local result = SessionLogic.UpdateGold(session, currentGold, isTrading)
    
    if result.success then
        self.db:SaveCurrentSession(result.newSession)
        
        if result.gained ~= session.gainedGold then
            if self.logger then
                self.logger:Debug("Gold updated", { gained = result.gained })
            end
            
            if self.eventBus then
                self.eventBus:Publish("GOLD_CHANGED", {
                    gained = result.gained,
                    delta = result.gained - session.gainedGold,
                })
            end
        end
    end
end

--- Обновляет зону
function SessionService:UpdateZone()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local mapId = self.wowApi:GetBestMapForUnit("player")
    
    if mapId and mapId ~= session.currentZone then
        local zoneName = self.wowApi:GetZoneText()
        local newSession = SessionLogic.UpdateZone(session, mapId, zoneName)
        self.db:SaveCurrentSession(newSession)
        
        if self.logger then
            self.logger:Debug("Zone changed", { zone = zoneName, id = mapId })
        end
    end
end

-- ============================================================================
-- СОБЫТИЯ
-- ============================================================================

--- Добавляет убийство моба
--- @param mobName string имя моба
function SessionService:AddMobKill(mobName)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local mapId = self.wowApi:GetBestMapForUnit("player")
    local newSession = SessionLogic.AddMobKill(session, mobName, mapId)
    self.db:SaveCurrentSession(newSession)
    
    if self.eventBus then
        self.eventBus:Publish("MOB_KILLED", {
            mobName = mobName,
            zoneId = mapId,
            total = newSession.mobsKilled,
        })
    end
end

--- Добавляет выполненный квест
--- @param questId number|string ID квеста
--- @param xpReward number награда XP
--- @param goldReward number награда золота
function SessionService:AddQuest(questId, xpReward, goldReward)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local newSession = SessionLogic.AddQuest(session, questId, xpReward, goldReward)
    self.db:SaveCurrentSession(newSession)
    
    if self.eventBus then
        self.eventBus:Publish("QUEST_COMPLETED", {
            questId = questId,
            xpReward = xpReward,
            goldReward = goldReward,
            total = newSession.questsCompleted,
        })
    end
end

--- Добавляет смерть
--- @param killer string имя убийцы
function SessionService:AddDeath(killer)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local mapId = self.wowApi:GetBestMapForUnit("player")
    local newSession = SessionLogic.AddDeath(session, killer, mapId)
    self.db:SaveCurrentSession(newSession)
    
    -- Добавляем событие
    self.db:AddEvent("death", {
        timestamp = self.time:GetTimestamp(),
        killer = killer,
        zoneId = mapId,
    })
    
    if self.eventBus then
        self.eventBus:Publish("DEATH_RECORDED", {
            killer = killer,
            zoneId = mapId,
            total = newSession.deaths,
        })
    end
end

--- Добавляет событие "застрял"
--- @param stuckType string тип ("A" или "B")
function SessionService:AddStuck(stuckType)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local newSession = SessionLogic.AddStuck(session, stuckType)
    self.db:SaveCurrentSession(newSession)
    
    -- Добавляем событие
    self.db:AddEvent("stuck", {
        timestamp = self.time:GetTimestamp(),
        type = stuckType,
    })
    
    if self.eventBus then
        self.eventBus:Publish("STUCK_DETECTED", {
            stuckType = stuckType,
            total = newSession.stuckCount,
        })
    end
end

--- Добавляет стоимость добычи
--- @param value number стоимость в меди
function SessionService:AddLootValue(value)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local newSession = SessionLogic.AddLootValue(session, value)
    self.db:SaveCurrentSession(newSession)
    
    if self.eventBus then
        self.eventBus:Publish("LOOT_RECEIVED", {
            value = value,
            total = newSession.lootedValue,
        })
    end
end

-- ============================================================================
-- ПРОВЕРКИ
-- ============================================================================

--- Проверяет, открыто ли торговое окно
--- @return boolean true если открыто
function SessionService:IsTradingWindowOpen()
    return self.wowApi:IsMailFrameShown() or
           self.wowApi:IsAuctionFrameShown() or
           self.wowApi:IsGuildBankFrameShown() or
           self.wowApi:IsBankFrameShown() or
           self.wowApi:IsMerchantFrameShown() or
           self.wowApi:IsGossipFrameShown() or
           self.wowApi:IsTradeFrameShown()
end

--- Получает текущие профессии
--- @return table {name = rank}
function SessionService:GetCurrentProfessions()
    local professions = {}
    
    local prof1, prof2 = self.wowApi:GetProfessions()
    
    if prof1 then
        local name, _, rank = self.wowApi:GetProfessionInfo(prof1)
        if name then
            professions[name] = rank
        end
    end
    
    if prof2 then
        local name, _, rank = self.wowApi:GetProfessionInfo(prof2)
        if name then
            professions[name] = rank
        end
    end
    
    return professions
end

-- ============================================================================
-- ПОЛУЧЕНИЕ ДАННЫХ
-- ============================================================================

--- Получает текущую сессию
--- @return table|nil сессия
function SessionService:GetCurrentSession()
    return self.db:GetCurrentSession()
end

--- Получает сводку сессии
--- @return table|nil сводка
function SessionService:GetSummary()
    local session = self.db:GetCurrentSession()
    if not session then
        return nil
    end
    
    local currentTime = self.time:GetTimestamp()
    local summary = SessionLogic.GetSummary(session, currentTime)
    
    -- Добавляем рассчитанные метрики
    if summary then
        summary.duration = summary.duration or 0
        summary.gph = MetricsCalculator.CalculateGPH(summary.gainedGold, summary.duration)
        summary.xph = MetricsCalculator.CalculateXPH(summary.gainedXP, summary.duration)
        summary.mph = MetricsCalculator.CalculateMPH(summary.mobsKilled, summary.duration)
    end
    
    return summary
end

-- ============================================================================
-- ОБНОВЛЕНИЕ ДЕТАЛЬНОЙ СТАТИСТИКИ
-- ============================================================================

--- Обновляет статистику уровня
--- @param level number уровень
--- @param delta table изменения
function SessionService:UpdateLevelStats(level, delta)
    if not self.db then
        return
    end
    
    local LevelLogic = require("Core.LevelLogic")
    
    local existing = self.db:GetLevelStats(level) or {
        duration = 0,
        xpGained = 0,
        mobsKilled = 0,
        questsCompleted = 0,
        deaths = 0,
        stuckCount = 0,
        zones = {},
    }
    
    local updated = LevelLogic.UpdateLevelStats(existing, delta)
    self.db:UpdateLevelStats(level, updated)
    
    if self.logger then
        self.logger:Debug("Level stats updated", { level = level })
    end
end

--- Обновляет статистику зоны
--- @param zoneId number|string ID зоны
--- @param zoneName string название зоны
--- @param delta table изменения
function SessionService:UpdateZoneStats(zoneId, zoneName, delta)
    if not self.db then
        return
    end
    
    local ZoneLogic = require("Core.ZoneLogic")
    
    local existing = self.db:GetDetailedZoneStats(zoneId)
    if not existing then
        existing = ZoneLogic.CreateZoneStats(zoneId, zoneName)
    end
    
    local updated = ZoneLogic.UpdateZoneStats(existing, delta)
    self.db:UpdateDetailedZoneStats(zoneId, updated)
    
    if self.logger then
        self.logger:Debug("Zone stats updated", { zoneId = zoneId, name = zoneName })
    end
end

--- Обновляет статистику подзоны
--- @param zoneId number|string ID зоны
--- @param subZoneName string название подзоны
--- @param delta table изменения
function SessionService:UpdateSubZoneStats(zoneId, subZoneName, delta)
    if not self.db then
        return
    end
    
    if not subZoneName or subZoneName == "" then
        return
    end
    
    local ZoneLogic = require("Core.ZoneLogic")
    
    local zoneStats = self.db:GetDetailedZoneStats(zoneId)
    if not zoneStats then
        return
    end
    
    local updatedSubZones = ZoneLogic.UpdateSubZoneStats(zoneStats, subZoneName, delta)
    zoneStats.subZones = updatedSubZones
    self.db:UpdateDetailedZoneStats(zoneId, zoneStats)
    
    if self.logger then
        self.logger:Debug("SubZone stats updated", { zoneId = zoneId, subZone = subZoneName })
    end
end

--- Обновляет почасовую статистику
--- @param delta table изменения
function SessionService:UpdateHourlyStats(delta)
    if not self.db or not self.time then
        return
    end
    
    local HourlyLogic = require("Core.HourlyLogic")
    
    local dateKey = self.time:GetDate()
    local currentHour = tonumber(date("%H", self.time:GetTimestamp()))
    
    local existing = self.db:GetOrCreateHourlyStats(dateKey, currentHour)
    local updated = HourlyLogic.UpdateHourlyStats(existing, delta)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, updated)
    
    if self.logger then
        self.logger:Debug("Hourly stats updated", { hour = currentHour })
    end
end

--- Отмечает повышение уровня в почасовой статистике
--- @param newLevel number новый уровень
function SessionService:MarkHourlyLevelUp(newLevel)
    if not self.db or not self.time then
        return
    end
    
    local HourlyLogic = require("Core.HourlyLogic")
    
    local dateKey = self.time:GetDate()
    local currentHour = tonumber(date("%H", self.time:GetTimestamp()))
    
    local existing = self.db:GetOrCreateHourlyStats(dateKey, currentHour)
    local updated = HourlyLogic.MarkLevelUp(existing, newLevel)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, updated)
    
    if self.logger then
        self.logger:Info("Level up marked in hourly stats", { level = newLevel, hour = currentHour })
    end
end

--- Обновляет прогресс профессии
--- @param professionName string название профессии
--- @param skill number текущий скилл
--- @param maxRank number максимальный ранг
function SessionService:UpdateProfessionProgress(professionName, skill, maxRank)
    if not self.db or not self.time then
        return
    end
    
    local ProfessionLogic = require("Core.ProfessionLogic")
    
    local existing = self.db:GetProfessionProgress(professionName)
    if not existing then
        existing = ProfessionLogic.CreateProfessionProgress(professionName)
    end
    
    -- Проверяем, достигнут ли новый milestone
    if skill > existing.currentSkill then
        local timestamp = self.time:GetTimestamp()
        local updated = ProfessionLogic.AddMilestone(existing, skill, maxRank, timestamp)
        self.db:RecordProfessionSkill(professionName, skill, {
            maxRank = maxRank,
            timestamp = timestamp,
        })
        
        if self.logger then
            self.logger:Info("Profession milestone recorded", { profession = professionName, skill = skill })
        end
    end
end

--- Обновляет детальную статистику стадии
--- @param stage string стадия
--- @param category string категория ("deathsByLevel", "mobsByZone" и т.д.)
--- @param key string|number ключ (уровень или zoneId)
--- @param value number значение для добавления
function SessionService:UpdateStageDetailedStats(stage, category, key, value)
    if not self.db then
        return
    end
    
    self.db:UpdateDetailedStageStats(stage, category, key, value)
    
    if self.logger then
        self.logger:Debug("Stage detailed stats updated", { stage = stage, category = category, key = key })
    end
end

--- Обновляет /played время
function SessionService:UpdatePlayedTime()
    if not self.db or not self.wowApi then
        return
    end
    
    -- Получаем текущее /played из WoW API
    local totalPlayed, levelPlayed = self.wowApi:GetPlayedTime()
    if totalPlayed and levelPlayed then
        self.db:UpdatePlayedTime(totalPlayed, levelPlayed)
        
        if self.logger then
            self.logger:Debug("Played time updated", { total = totalPlayed, level = levelPlayed })
        end
    end
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Domain_SessionService = SessionService

return SessionService
