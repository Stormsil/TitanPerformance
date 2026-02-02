--[[
    ============================================================================
    Adapters/SavedVariablesAdapter.lua - Адаптер для SavedVariables
    ============================================================================
    
    Реализация DatabasePort для хранения данных в WoW SavedVariables.
    Это единственное место, где происходит работа с глобальной TitanPerfDB.
    
    ============================================================================
]]

local SavedVariablesAdapter = {}
SavedVariablesAdapter.__index = SavedVariablesAdapter

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

local DB_VERSION = 7
local DEFAULT_MAX_LEVEL = 80

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

--- Создает новый адаптер
--- @param wowApi table реализация WoWApiPort
--- @param logger table|nil реализация LoggerPort
--- @return SavedVariablesAdapter
function SavedVariablesAdapter.New(wowApi, logger)
    local self = setmetatable({}, SavedVariablesAdapter)
    self.wowApi = wowApi
    self.logger = logger
    self.charKey = nil
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

--- Инициализирует хранилище
--- @return boolean успешность
function SavedVariablesAdapter:Init()
    -- Инициализация глобальной переменной
    if not TitanPerfDB then
        TitanPerfDB = {}
    end
    
    -- Инициализация конфигурации
    if not TitanPerfDB.config then
        TitanPerfDB.config = {
            version = DB_VERSION,
            currentStage = "LEVELING",
            autoStage = true,
        }
    end
    
    -- Проверка версии и миграция
    local currentVersion = TitanPerfDB.config.version or 0
    if currentVersion < DB_VERSION then
        self:Migrate(currentVersion, DB_VERSION)
        TitanPerfDB.config.version = DB_VERSION
    end
    
    -- Создание ключа персонажа
    self.charKey = self:CreateCharKey()
    
    -- Инициализация данных персонажа
    if not TitanPerfDB[self.charKey] then
        TitanPerfDB[self.charKey] = {}
    end
    
    local charData = TitanPerfDB[self.charKey]
    
    -- Инициализация структур данных
    self:InitCharacterData(charData)
    self:InitStageStats(charData)
    
    if not charData.currentSession then
        charData.currentSession = nil
    end
    
    if not charData.daily then
        charData.daily = {}
    end
    
    if not charData.events then
        charData.events = {}
    end
    
    if self.logger then
        self.logger:Info("SavedVariablesAdapter initialized", { charKey = self.charKey })
    end
    
    return true
end

--- Создает ключ персонажа
--- @return string ключ в формате "Name - Realm"
function SavedVariablesAdapter:CreateCharKey()
    local charName = self.wowApi:GetUnitName("player")
    local realmName = self.wowApi:GetRealmName()
    
    if charName and realmName then
        return charName .. " - " .. realmName
    end
    
    return "Unknown - Unknown"
end

--- Инициализирует данные персонажа (расширенная версия)
--- @param charData table данные персонажа
function SavedVariablesAdapter:InitCharacterData(charData)
    if not charData.character then
        charData.character = {
            name = self.wowApi:GetUnitName("player"),
            realm = self.wowApi:GetRealmName(),
            class = nil,  -- Заполняется позже если нужно
            firstSeen = time(),
            -- НОВОЕ: /played время
            played = {
                total = 0,
                level = 0,
                lastChecked = 0,
            },
        }
    end
    
    -- Обратная совместимость: добавляем played если отсутствует
    if not charData.character.played then
        charData.character.played = {
            total = 0,
            level = 0,
            lastChecked = 0,
        }
    end
    
    -- НОВОЕ: Детальная статистика по уровням
    if not charData.levelStats then
        charData.levelStats = {}
    end
    
    -- НОВОЕ: Детальная статистика по зонам
    if not charData.zoneStats then
        charData.zoneStats = {}
    end
    
    -- НОВОЕ: Прогресс профессий
    if not charData.professionProgress then
        charData.professionProgress = {}
    end
end

--- Инициализирует статистику по стадиям (расширенная версия)
--- @param charData table данные персонажа
function SavedVariablesAdapter:InitStageStats(charData)
    if not charData.statsByStage then
        charData.statsByStage = {}
    end
    
    local stages = { "IDLE", "LEVELING", "PROFESSIONS", "FARMING" }
    for _, stage in ipairs(stages) do
        if not charData.statsByStage[stage] then
            charData.statsByStage[stage] = {
                -- Существующие поля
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
                
                -- НОВОЕ: Детальная статистика по уровням и зонам
                deathsByLevel = {},
                stuckByLevel = {},
                deathsByZone = {},
                stuckByZone = {},
                mobsByZone = {},
                questsByZone = {},
                xpByZone = {},
                goldByZone = {},
            }
        else
            -- Обратная совместимость: добавляем новые поля если отсутствуют
            local stats = charData.statsByStage[stage]
            stats.deathsByLevel = stats.deathsByLevel or {}
            stats.stuckByLevel = stats.stuckByLevel or {}
            stats.deathsByZone = stats.deathsByZone or {}
            stats.stuckByZone = stats.stuckByZone or {}
            stats.mobsByZone = stats.mobsByZone or {}
            stats.questsByZone = stats.questsByZone or {}
            stats.xpByZone = stats.xpByZone or {}
            stats.goldByZone = stats.goldByZone or {}
        end
    end
end

-- ============================================================================
-- КОНФИГУРАЦИЯ
-- ============================================================================

--- Получает значение конфигурации
--- @param key string ключ
--- @param default any значение по умолчанию
--- @return any значение
function SavedVariablesAdapter:GetConfig(key, default)
    if not TitanPerfDB or not TitanPerfDB.config then
        return default
    end
    
    local value = TitanPerfDB.config[key]
    if value == nil then
        return default
    end
    
    return value
end

--- Устанавливает значение конфигурации
--- @param key string ключ
--- @param value any значение
--- @return boolean успешность
function SavedVariablesAdapter:SetConfig(key, value)
    if not TitanPerfDB then
        return false
    end
    
    if not TitanPerfDB.config then
        TitanPerfDB.config = {}
    end
    
    TitanPerfDB.config[key] = value
    return true
end

-- ============================================================================
-- СЕССИИ
-- ============================================================================

--- Получает текущую сессию
--- @return table|nil сессия
function SavedVariablesAdapter:GetCurrentSession()
    if not self.charKey then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return nil
    end
    
    return charData.currentSession
end

--- Сохраняет текущую сессию
--- @param session table сессия
--- @return boolean успешность
function SavedVariablesAdapter:SaveCurrentSession(session)
    if not self.charKey then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    charData.currentSession = session
    return true
end

--- Создает новую сессию
--- @param stage string стадия
--- @return table новая сессия
function SavedVariablesAdapter:CreateNewSession(stage)
    stage = stage or self:GetConfig("currentStage", "LEVELING")
    
    local currentTime = time()
    local playerLevel = self.wowApi:GetUnitLevel("player")
    local playerXP = self.wowApi:GetUnitXP("player")
    local playerGold = self.wowApi:GetMoney()
    
    -- Получаем профессии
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
    
    local session = {
        stage = stage,
        status = "active",
        startTime = currentTime,
        loginTime = currentTime,
        totalTime = 0,
        currentDate = date("%Y-%m-%d", currentTime),
        startLevel = playerLevel,
        startXP = playerXP,
        gainedXP = 0,
        totalXP = 0,
        hourlyXPBaseline = 0,
        lastRecordedXP = playerXP,
        startGold = playerGold,
        gainedGold = 0,
        lootedValue = 0,
        tradingWindows = {},
        mobsKilled = 0,
        questsCompleted = 0,
        deaths = 0,
        stuckCount = 0,
        zones = {},
        currentZone = nil,
        startProfessions = professions,
        professionPoints = {},
    }
    
    return session
end

-- ============================================================================
-- ДАННЫЕ ПЕРСОНАЖА
-- ============================================================================

--- Получает данные персонажа
--- @return table|nil данные
function SavedVariablesAdapter:GetCharData()
    if not self.charKey then
        return nil
    end
    
    return TitanPerfDB[self.charKey]
end

--- Получает или создает дневную статистику
--- @param dateKey string дата "YYYY-MM-DD"
--- @return table|nil дневная статистика
function SavedVariablesAdapter:GetOrCreateDaily(dateKey)
    if not self.charKey or not dateKey then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return nil
    end
    
    if not charData.daily then
        charData.daily = {}
    end
    
    if not charData.daily[dateKey] then
        charData.daily[dateKey] = {
            date = dateKey,
            totalTime = 0,
            xpGained = 0,
            goldGained = 0,
            mobsKilled = 0,
            questsCompleted = 0,
            deaths = 0,
            stuckCount = 0,
            stage = nil,
            levelProgress = {},
        }
    end
    
    return charData.daily[dateKey]
end

--- Обновляет статистику по зоне
--- @param zoneId number|string ID зоны
--- @param stats table статистика
--- @return boolean успешность
function SavedVariablesAdapter:UpdateZoneStats(zoneId, stats)
    if not self.charKey or not zoneId then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.zones then
        charData.zones = {}
    end
    
    -- Объединяем с существующей статистикой
    local existing = charData.zones[zoneId] or {}
    charData.zones[zoneId] = {
        time = (existing.time or 0) + (stats.time or 0),
        mobs = (existing.mobs or 0) + (stats.mobs or 0),
        gold = (existing.gold or 0) + (stats.gold or 0),
        xp = (existing.xp or 0) + (stats.xp or 0),
        deaths = (existing.deaths or 0) + (stats.deaths or 0),
        name = stats.name or existing.name,
    }
    
    return true
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
-- ============================================================================

--- Получает статистику по конкретному уровню
--- @param level number уровень
--- @return table|nil статистика уровня
function SavedVariablesAdapter:GetLevelStats(level)
    if not self.charKey or not level then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.levelStats then
        return nil
    end
    
    return charData.levelStats[level]
end

--- Обновляет статистику уровня
--- @param level number уровень
--- @param stats table данные для обновления
--- @return boolean успешность
function SavedVariablesAdapter:UpdateLevelStats(level, stats)
    if not self.charKey or not level or not stats then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.levelStats then
        charData.levelStats = {}
    end
    
    if not charData.levelStats[level] then
        charData.levelStats[level] = {
            duration = 0,
            xpGained = 0,
            mobsKilled = 0,
            questsCompleted = 0,
            deaths = 0,
            stuckCount = 0,
            zones = {},
        }
    end
    
    local existing = charData.levelStats[level]
    
    -- Обновляем числовые поля
    for key, value in pairs(stats) do
        if type(value) == "number" then
            existing[key] = (existing[key] or 0) + value
        elseif key == "zones" and type(value) == "table" then
            -- Мержим зоны
            for zoneId, zoneData in pairs(value) do
                existing.zones[zoneId] = zoneData
            end
        end
    end
    
    return true
end

--- Получает статистику по всем уровням
--- @return table статистика по всем уровням
function SavedVariablesAdapter:GetAllLevelStats()
    if not self.charKey then
        return {}
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.levelStats then
        return {}
    end
    
    return charData.levelStats
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО ЗОНАМ
-- ============================================================================

--- Получает детальную статистику по зоне
--- @param zoneId number|string ID зоны
--- @return table|nil детальная статистика зоны
function SavedVariablesAdapter:GetDetailedZoneStats(zoneId)
    if not self.charKey or not zoneId then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.zoneStats then
        return nil
    end
    
    return charData.zoneStats[zoneId]
end

--- Обновляет детальную статистику зоны
--- @param zoneId number|string ID зоны
--- @param stats table данные для обновления
--- @return boolean успешность
function SavedVariablesAdapter:UpdateDetailedZoneStats(zoneId, stats)
    if not self.charKey or not zoneId or not stats then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.zoneStats then
        charData.zoneStats = {}
    end
    
    if not charData.zoneStats[zoneId] then
        charData.zoneStats[zoneId] = {
            name = stats.name or "Unknown",
            subZones = {},
            time = 0,
            deaths = 0,
            stuck = 0,
            mobsKilled = 0,
            quests = 0,
            goldGained = 0,
            xpGained = 0,
            levels = {},
        }
    end
    
    local existing = charData.zoneStats[zoneId]
    
    -- Обновляем поля
    if stats.name then
        existing.name = stats.name
    end
    
    -- Числовые поля
    local numericFields = { "time", "deaths", "stuck", "mobsKilled", "quests", "goldGained", "xpGained" }
    for _, field in ipairs(numericFields) do
        if stats[field] then
            existing[field] = (existing[field] or 0) + stats[field]
        end
    end
    
    -- Подзоны
    if stats.subZone then
        if not existing.subZones[stats.subZone] then
            existing.subZones[stats.subZone] = {
                time = 0,
                deaths = 0,
                mobsKilled = 0,
            }
        end
        
        local subZone = existing.subZones[stats.subZone]
        if stats.time then
            subZone.time = subZone.time + stats.time
        end
        if stats.deaths then
            subZone.deaths = subZone.deaths + stats.deaths
        end
        if stats.mobsKilled then
            subZone.mobsKilled = subZone.mobsKilled + stats.mobsKilled
        end
    end
    
    -- Уровни
    if stats.level then
        existing.levels[stats.level] = (existing.levels[stats.level] or 0) + (stats.time or 0)
    end
    
    return true
end

--- Получает статистику по подзоне
--- @param zoneId number|string ID зоны
--- @param subZone string название подзоны
--- @return table|nil статистика подзоны
function SavedVariablesAdapter:GetSubZoneStats(zoneId, subZone)
    if not self.charKey or not zoneId or not subZone then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.zoneStats then
        return nil
    end
    
    local zone = charData.zoneStats[zoneId]
    if not zone or not zone.subZones then
        return nil
    end
    
    return zone.subZones[subZone]
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

--- Получает или создает почасовую статистику
--- @param dateKey string дата "YYYY-MM-DD"
--- @param hour number час (0-23)
--- @return table|nil почасовая статистика
function SavedVariablesAdapter:GetOrCreateHourlyStats(dateKey, hour)
    if not self.charKey or not dateKey or hour == nil then
        return nil
    end
    
    local daily = self:GetOrCreateDaily(dateKey)
    if not daily then
        return nil
    end
    
    if not daily.hourly then
        daily.hourly = {}
    end
    
    if not daily.hourly[hour] then
        daily.hourly[hour] = {
            time = 0,
            level = 0,
            xp = 0,
            gold = 0,
            mobs = 0,
            quests = 0,
            deaths = 0,
            stuck = 0,
            stage = nil,
            hadLevelUp = false,
            levelUpFrom = nil,
            levelUpTo = nil,
            professions = {},
            gph = 0,
            xph = 0,
        }
    end
    
    return daily.hourly[hour]
end

--- Обновляет почасовую статистику
--- @param dateKey string дата
--- @param hour number час
--- @param stats table данные для обновления
--- @return boolean успешность
function SavedVariablesAdapter:UpdateHourlyStats(dateKey, hour, stats)
    if not self.charKey or not dateKey or hour == nil or not stats then
        return false
    end
    
    local hourly = self:GetOrCreateHourlyStats(dateKey, hour)
    if not hourly then
        return false
    end
    
    -- Обновляем числовые поля
    local numericFields = { "time", "xp", "gold", "mobs", "quests", "deaths", "stuck" }
    for _, field in ipairs(numericFields) do
        if stats[field] then
            hourly[field] = (hourly[field] or 0) + stats[field]
        end
    end
    
    -- Обновляем уровень
    if stats.level then
        hourly.level = stats.level
    end
    
    -- Обновляем стадию
    if stats.stage then
        hourly.stage = stats.stage
    end
    
    -- Обновляем level up
    if stats.hadLevelUp then
        hourly.hadLevelUp = true
        hourly.levelUpFrom = stats.levelUpFrom
        hourly.levelUpTo = stats.levelUpTo
    end
    
    -- Обновляем профессии
    if stats.professions then
        for profName, skill in pairs(stats.professions) do
            hourly.professions[profName] = skill
        end
    end
    
    return true
end

--- Получает почасовую статистику за день
--- @param dateKey string дата
--- @return table почасовая статистика
function SavedVariablesAdapter:GetHourlyStatsForDay(dateKey)
    if not self.charKey or not dateKey then
        return {}
    end
    
    local daily = self:GetOrCreateDaily(dateKey)
    if not daily or not daily.hourly then
        return {}
    end
    
    return daily.hourly
end

-- ============================================================================
-- ПРОГРЕСС ПРОФЕССИЙ
-- ============================================================================

--- Получает прогресс профессии
--- @param professionName string название профессии
--- @return table|nil прогресс профессии
function SavedVariablesAdapter:GetProfessionProgress(professionName)
    if not self.charKey or not professionName then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.professionProgress then
        return nil
    end
    
    return charData.professionProgress[professionName]
end

--- Записывает достижение скилла профессии
--- @param professionName string название профессии
--- @param skill number достигнутый скилл
--- @param data table дополнительные данные {timestamp, maxRank}
--- @return boolean успешность
function SavedVariablesAdapter:RecordProfessionSkill(professionName, skill, data)
    if not self.charKey or not professionName or not skill then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.professionProgress then
        charData.professionProgress = {}
    end
    
    if not charData.professionProgress[professionName] then
        charData.professionProgress[professionName] = {}
    end
    
    local prof = charData.professionProgress[professionName]
    
    -- Записываем достижение скилла
    prof[tostring(skill)] = {
        timestamp = data.timestamp or time(),
        maxRank = data.maxRank or 0,
    }
    
    return true
end

--- Получает все профессии персонажа
--- @return table список профессий
function SavedVariablesAdapter:GetAllProfessions()
    if not self.charKey then
        return {}
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.professionProgress then
        return {}
    end
    
    local professions = {}
    for name, _ in pairs(charData.professionProgress) do
        table.insert(professions, name)
    end
    
    return professions
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Получает детальную статистику стадии
--- @param stage string стадия
--- @return table|nil детальная статистика
function SavedVariablesAdapter:GetDetailedStageStats(stage)
    if not self.charKey or not stage then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.statsByStage then
        return nil
    end
    
    return charData.statsByStage[stage]
end

--- Обновляет детальную статистику стадии
--- @param stage string стадия
--- @param category string категория (deathsByLevel, stuckByLevel, etc.)
--- @param key string|number ключ в категории
--- @param value number значение
--- @return boolean успешность
function SavedVariablesAdapter:UpdateDetailedStageStats(stage, category, key, value)
    if not self.charKey or not stage or not category or key == nil or value == nil then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.statsByStage then
        charData.statsByStage = {}
    end
    
    if not charData.statsByStage[stage] then
        self:InitStageStats(charData)
    end
    
    local stageStats = charData.statsByStage[stage]
    
    if not stageStats[category] then
        stageStats[category] = {}
    end
    
    stageStats[category][tostring(key)] = (stageStats[category][tostring(key)] or 0) + value
    
    return true
end

-- ============================================================================
-- УПРАВЛЕНИЕ ДАННЫМИ - РАСШИРЕННОЕ
-- ============================================================================

--- Полный сброс данных персонажа
--- @return boolean успешность
function SavedVariablesAdapter:ResetAllData()
    if not self.charKey then
        return false
    end
    
    -- Сохраняем только базовую информацию о персонаже
    local charName = self.wowApi:GetUnitName("player")
    local realmName = self.wowApi:GetRealmName()
    
    TitanPerfDB[self.charKey] = {
        character = {
            name = charName,
            realm = realmName,
            firstSeen = time(),
            played = {
                total = 0,
                level = 0,
                lastChecked = 0,
            },
        },
        currentSession = nil,
        daily = {},
        events = {},
        statsByStage = {},
        levelStats = {},
        zoneStats = {},
        professionProgress = {},
    }
    
    -- Переинициализируем структуры
    self:InitStageStats(TitanPerfDB[self.charKey])
    
    if self.logger then
        self.logger:Info("All data reset for character", { charKey = self.charKey })
    end
    
    return true
end

--- Получает /played время
--- @return table|nil данные /played
function SavedVariablesAdapter:GetPlayedTime()
    if not self.charKey then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.character then
        return nil
    end
    
    return charData.character.played
end

--- Обновляет /played время
--- @param total number общее время
--- @param level number время на уровне
--- @return boolean успешность
function SavedVariablesAdapter:UpdatePlayedTime(total, level)
    if not self.charKey then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.character then
        return false
    end
    
    if not charData.character.played then
        charData.character.played = {}
    end
    
    if total then
        charData.character.played.total = total
    end
    
    if level then
        charData.character.played.level = level
    end
    
    charData.character.played.lastChecked = time()
    
    return true
end

-- ============================================================================
-- СОБЫТИЯ
-- ============================================================================

--- Добавляет событие
--- @param eventType string тип события
--- @param data table данные
--- @return boolean успешность
function SavedVariablesAdapter:AddEvent(eventType, data)
    if not self.charKey or not eventType then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.events then
        charData.events = {}
    end
    
    local event = {
        type = eventType,
        timestamp = time(),
        data = data or {},
    }
    
    table.insert(charData.events, 1, event)  -- Добавляем в начало
    
    -- Ограничиваем количество событий
    local MAX_EVENTS = 1000
    while #charData.events > MAX_EVENTS do
        table.remove(charData.events)
    end
    
    return true
end

--- Получает события
--- @param limit number лимит
--- @param eventType string|nil фильтр по типу
--- @return table массив событий
function SavedVariablesAdapter:GetEvents(limit, eventType)
    if not self.charKey then
        return {}
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.events then
        return {}
    end
    
    limit = limit or 10
    local result = {}
    local count = 0
    
    for _, event in ipairs(charData.events) do
        if not eventType or event.type == eventType then
            table.insert(result, event)
            count = count + 1
            
            if count >= limit then
                break
            end
        end
    end
    
    return result
end

-- ============================================================================
-- СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Получает статистику стадии
--- @param stage string стадия
--- @return table|nil статистика
function SavedVariablesAdapter:GetStageStats(stage)
    if not self.charKey or not stage then
        return nil
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.statsByStage then
        return nil
    end
    
    return charData.statsByStage[stage]
end

--- Обновляет статистику стадии
--- @param stage string стадия
--- @param stats table данные
--- @return boolean успешность
function SavedVariablesAdapter:UpdateStageStats(stage, stats)
    if not self.charKey or not stage or not stats then
        return false
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData then
        return false
    end
    
    if not charData.statsByStage then
        charData.statsByStage = {}
    end
    
    if not charData.statsByStage[stage] then
        charData.statsByStage[stage] = {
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
    
    local existing = charData.statsByStage[stage]
    
    -- Обновляем значения
    for key, value in pairs(stats) do
        if type(value) == "number" then
            existing[key] = (existing[key] or 0) + value
        elseif type(value) == "table" then
            -- Для таблиц (например levelTime) - мержим
            if not existing[key] then
                existing[key] = {}
            end
            for k, v in pairs(value) do
                existing[key][k] = (existing[key][k] or 0) + v
            end
        else
            existing[key] = value
        end
    end
    
    return true
end

-- ============================================================================
-- МИГРАЦИЯ
-- ============================================================================

--- Выполняет миграцию данных
--- @param fromVersion number от какой версии
--- @param toVersion number до какой версии
--- @return boolean успешность
function SavedVariablesAdapter:Migrate(fromVersion, toVersion)
    if self.logger then
        self.logger:Info("Migrating database", { from = fromVersion, to = toVersion })
    end
    
    -- Здесь можно добавить логику миграции между версиями
    -- Например, переименование полей, конвертация форматов и т.д.
    
    return true
end

--- Получает версию базы данных
--- @return number версия
function SavedVariablesAdapter:GetVersion()
    if not TitanPerfDB or not TitanPerfDB.config then
        return 0
    end
    
    return TitanPerfDB.config.version or 0
end

-- ============================================================================
-- ДОПОЛНИТЕЛЬНЫЕ МЕТОДЫ
-- ============================================================================

--- Очищает старые данные
--- @param days number количество дней для хранения
--- @return number количество удаленных записей
function SavedVariablesAdapter:CleanOldData(days)
    if not self.charKey or not days then
        return 0
    end
    
    local charData = TitanPerfDB[self.charKey]
    if not charData or not charData.daily then
        return 0
    end
    
    local cutoff = time() - (days * 86400)
    local removed = 0
    
    for dateKey, _ in pairs(charData.daily) do
        -- Парсим дату
        local year, month, day = dateKey:match("(%d+)-(%d+)-(%d+)")
        if year then
            local timestamp = time({
                year = tonumber(year),
                month = tonumber(month),
                day = tonumber(day),
            })
            
            if timestamp and timestamp < cutoff then
                charData.daily[dateKey] = nil
                removed = removed + 1
            end
        end
    end
    
    if self.logger then
        self.logger:Info("Cleaned old data", { removed = removed, days = days })
    end
    
    return removed
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Adapters_SavedVariablesAdapter = SavedVariablesAdapter

return SavedVariablesAdapter
