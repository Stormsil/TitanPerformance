--[[
    ============================================================================
    MockDatabasePort - Мок для DatabasePort
    ============================================================================
    
    Используется для тестирования Domain Services без реальной базы данных.
    Хранит все данные в памяти.
    ============================================================================
]]

local MockDatabasePort = {}
MockDatabasePort.__index = MockDatabasePort

--- Создает новый мок DatabasePort
function MockDatabasePort.New()
    local self = setmetatable({}, MockDatabasePort)
    
    -- Хранилище данных
    self.config = {}
    self.currentSession = nil
    self.charData = {
        daily = {},
        zones = {},
        stageStats = {},
    }
    self.stageStats = {}
    
    return self
end

-- ============================================================================
-- ОПЕРАЦИИ С КОНФИГУРАЦИЕЙ
-- ============================================================================

function MockDatabasePort:GetConfig(key, default)
    if self.config[key] ~= nil then
        return self.config[key]
    end
    return default
end

function MockDatabasePort:SetConfig(key, value)
    self.config[key] = value
    return true
end

-- ============================================================================
-- ОПЕРАЦИИ С СЕССИЯМИ
-- ============================================================================

function MockDatabasePort:GetCurrentSession()
    return self.currentSession
end

function MockDatabasePort:SaveCurrentSession(session)
    self.currentSession = session
    return true
end

function MockDatabasePort:CreateNewSession(stage)
    return {
        stage = stage or "LEVELING",
        status = "active",
        startTime = os.time(),
        loginTime = os.time(),
        totalTime = 0,
        currentDate = os.date("%Y-%m-%d"),
        startLevel = 1,
        startXP = 0,
        startGold = 0,
        gainedXP = 0,
        gainedGold = 0,
        mobsKilled = 0,
        questsCompleted = 0,
        deaths = 0,
        stuckCount = 0,
        zones = {},
    }
end

-- ============================================================================
-- ОПЕРАЦИИ С ДАННЫМИ ПЕРСОНАЖА
-- ============================================================================

function MockDatabasePort:GetCharData()
    return self.charData
end

function MockDatabasePort:GetOrCreateDaily(dateKey)
    if not self.charData.daily[dateKey] then
        self.charData.daily[dateKey] = {
            date = dateKey,
            totalTime = 0,
            xpGained = 0,
            goldGained = 0,
            mobsKilled = 0,
            questsCompleted = 0,
            deaths = 0,
            stuckCount = 0,
            stage = "LEVELING",
        }
    end
    return self.charData.daily[dateKey]
end

function MockDatabasePort:UpdateZoneStats(zoneId, stats)
    if not self.charData.zones[zoneId] then
        self.charData.zones[zoneId] = {
            zoneId = zoneId,
            name = "Unknown",
            time = 0,
            deaths = 0,
            stuck = 0,
            mobsKilled = 0,
            quests = 0,
            goldGained = 0,
            xpGained = 0,
        }
    end
    
    for key, value in pairs(stats) do
        if type(value) == "number" then
            self.charData.zones[zoneId][key] = (self.charData.zones[zoneId][key] or 0) + value
        else
            self.charData.zones[zoneId][key] = value
        end
    end
    
    return true
end

-- ============================================================================
-- СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

function MockDatabasePort:GetStageStats(stage)
    if not self.stageStats[stage] then
        self.stageStats[stage] = {
            stage = stage,
            totalTime = 0,
            totalDeaths = 0,
            totalMobs = 0,
            totalQuests = 0,
            totalStuck = 0,
            totalXP = 0,
            totalGold = 0,
            sessionCount = 0,
            levelTime = {},
            avgXpPerHour = 0,
            avgGPH = 0,
        }
    end
    return self.stageStats[stage]
end

function MockDatabasePort:UpdateStageStats(stage, updates)
    local stats = self:GetStageStats(stage)
    
    for key, value in pairs(updates) do
        if key == "levelTime" then
            for level, time in pairs(value) do
                stats.levelTime[level] = (stats.levelTime[level] or 0) + time
            end
        elseif type(value) == "number" then
            stats[key] = (stats[key] or 0) + value
        else
            stats[key] = value
        end
    end
    
    return true
end

-- ============================================================================
-- УРОВНИ И ПРОФЕССИИ
-- ============================================================================

function MockDatabasePort:GetLevelStats(level)
    if not self.charData.levelStats then
        self.charData.levelStats = {}
    end
    if not self.charData.levelStats[level] then
        self.charData.levelStats[level] = {
            level = level,
            duration = 0,
            xpGained = 0,
            mobsKilled = 0,
            questsCompleted = 0,
            deaths = 0,
            stuckCount = 0,
            zones = {},
        }
    end
    return self.charData.levelStats[level]
end

function MockDatabasePort:UpdateLevelStats(level, updates)
    local stats = self:GetLevelStats(level)
    for key, value in pairs(updates) do
        if type(value) == "number" then
            stats[key] = (stats[key] or 0) + value
        end
    end
    return true
end

function MockDatabasePort:GetProfessionProgress(profession)
    if not self.charData.professions then
        self.charData.professions = {}
    end
    return self.charData.professions[profession]
end

function MockDatabasePort:UpdateProfessionProgress(profession, data)
    if not self.charData.professions then
        self.charData.professions = {}
    end
    self.charData.professions[profession] = data
    return true
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

function MockDatabasePort:GetHourlyStats(hour)
    if not self.charData.hourly then
        self.charData.hourly = {}
    end
    if not self.charData.hourly[hour] then
        self.charData.hourly[hour] = {
            hour = hour,
            time = 0,
            level = 0,
            xp = 0,
            gold = 0,
            mobs = 0,
            deaths = 0,
            stuck = 0,
            stage = "LEVELING",
            hadLevelUp = false,
        }
    end
    return self.charData.hourly[hour]
end

function MockDatabasePort:UpdateHourlyStats(hour, updates)
    local stats = self:GetHourlyStats(hour)
    for key, value in pairs(updates) do
        if type(value) == "number" then
            stats[key] = (stats[key] or 0) + value
        else
            stats[key] = value
        end
    end
    return true
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ ТЕСТОВ
-- ============================================================================

--- Сбрасывает все данные
function MockDatabasePort:Reset()
    self.config = {}
    self.currentSession = nil
    self.charData = {
        daily = {},
        zones = {},
        stageStats = {},
    }
    self.stageStats = {}
end

--- Устанавливает текущую сессию напрямую
function MockDatabasePort:SetSession(session)
    self.currentSession = session
end

--- Получает все опубликованные события (для совместимости с EventBus)
function MockDatabasePort:GetPublishedEvents()
    return {}
end

return MockDatabasePort
