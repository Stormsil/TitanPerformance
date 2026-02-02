--[[
    Название модуля: Database
    Назначение: Управление сохранением и загрузкой данных персонажа
    Зависимости: Нет (базовый модуль)
    
    Основные функции:
    - Init: Инициализация базы данных
    - CreateNewSession: Создание новой игровой сессии
    - GetCurrentSession: Получение текущей сессии
    - SaveCurrentSession: Сохранение текущей сессии
    - GetCharData: Получение данных персонажа
    - GetConfig: Получение конфигурации
    - SetConfig: Установка значения конфигурации
    - AddEvent: Добавление события
    - GetOrCreateDaily: Получение или создание дневной статистики
    - UpdateZoneStats: Обновление статистики по зонам
    - Migrate: Миграция данных при обновлении версии
]]

-- ============================================================================
-- КОНСТАНТЫ
-- ============================================================================

-- Версия базы данных
local DB_VERSION = 7

-- Максимальный уровень по умолчанию
local MAX_LEVEL_DEFAULT = 80

-- Максимальное количество сохраняемых событий
local MAX_EVENTS_COUNT = 1000

-- ============================================================================
-- ЛОКАЛЬНЫЕ ПЕРЕМЕННЫЕ
-- ============================================================================

local _, addon = ...
addon.Database = {}

-- Локальные ссылки на функции WoW API для производительности
local time = time
local date = date
local UnitLevel = UnitLevel
local UnitXP = UnitXP
local UnitXPMax = UnitXPMax
local GetMoney = GetMoney
local GetRealmName = GetRealmName
local UnitName = UnitName
local GetMaxPlayerLevel = GetMaxPlayerLevel or function() return MAX_LEVEL_DEFAULT end
local C_Map = C_Map
local GetProfessions = GetProfessions
local GetProfessionInfo = GetProfessionInfo
local GetSubZoneText = GetSubZoneText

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
    Название: GetPlayerMapID
    Назначение: Получение ID текущей карты
    Возвращает: number - ID карты или 0
]]
local function GetPlayerMapID()
    if C_Map and C_Map.GetBestMapForUnit then
        local success, result = SafeCall(C_Map.GetBestMapForUnit, "player")
        return success and result or 0
    end
    return 0
end

--[[
    Название: GetCurrentProfessions
    Назначение: Получение информации о профессиях персонажа
    Возвращает: table - таблица с профессиями { [name] = rank }
]]
local function GetCurrentProfessions()
    local profs = {}
    
    if not GetProfessions then
        return profs
    end
    
    local success, prof1, prof2 = SafeCall(GetProfessions)
    if not success then
        return profs
    end
    
    if prof1 and GetProfessionInfo then
        local success, name, _, rank = SafeCall(GetProfessionInfo, prof1)
        if success and name then
            profs[name] = rank
        end
    end
    
    if prof2 and GetProfessionInfo then
        local success, name, _, rank = SafeCall(GetProfessionInfo, prof2)
        if success and name then
            profs[name] = rank
        end
    end
    
    return profs
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ БАЗЫ ДАННЫХ
-- ============================================================================

--[[
    Название: addon.Database.Init
    Назначение: Инициализация глобальной базы данных
    Примечания: Создает структуры данных если они отсутствуют
]]
function addon.Database:Init()
    -- Инициализация глобальной переменной сохранения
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
    
    -- Проверка и обновление версии
    local currentVersion = TitanPerfDB.config.version or 0
    if currentVersion < DB_VERSION then
        local success = SafeCall(self.Migrate, self, currentVersion)
        if success then
            TitanPerfDB.config.version = DB_VERSION
        end
    end
    
    -- Получение ключа персонажа
    local success, charName = SafeCall(UnitName, "player")
    local success2, realmName = SafeCall(GetRealmName)
    
    if success and success2 and charName and realmName then
        addon.charKey = charName .. " - " .. realmName
    else
        addon.charKey = "Unknown - Unknown"
    end
    
    -- Инициализация данных персонажа
    if not TitanPerfDB[addon.charKey] then
        TitanPerfDB[addon.charKey] = {}
    end
    
    local charData = TitanPerfDB[addon.charKey]
    
    -- Инициализация данных персонажа
    self:InitCharacterData(charData)
    
    -- Инициализация текущей сессии
    if not charData.currentSession then
        charData.currentSession = self:CreateNewSession()
    end
    
    -- Инициализация дневной статистики
    if not charData.daily then
        charData.daily = {}
    end
    
    -- Инициализация событий
    if not charData.events then
        charData.events = {}
    end
    
    -- Инициализация статистики по стадиям
    self:InitStageStats(charData)
    
    return charData
end

--[[
    Название: addon.Database.InitCharacterData
    Назначение: Инициализация базовых данных персонажа
    Параметры:
        - charData: table - таблица данных персонажа
]]
function addon.Database:InitCharacterData(charData)
    if not charData.character then
        charData.character = {
            firstSeen = time(),
            totalPlayTime = 0,
            played = {
                total = 0,
                level = 0,
                lastChecked = 0,
            },
            levelProgress = {},
            professionProgress = {},
            zoneStats = {},
            levelStats = {
                deaths = {},
                stuck = {},
                mobs = {},
                quests = {},
            },
        }
    end
end

--[[
    Название: addon.Database.InitStageStats
    Назначение: Инициализация статистики по стадиям
    Параметры:
        - charData: table - таблица данных персонажа
]]
function addon.Database:InitStageStats(charData)
    if not charData.statsByStage then
        charData.statsByStage = {
            LEVELING = {
                totalTime = 0,
                totalXP = 0,
                totalDeaths = 0,
                totalMobs = 0,
                totalQuests = 0,
                totalStuck = 0,
                levelTime = {},
                deathsByLevel = {},
                stuckByLevel = {},
                deathsByZone = {},
                stuckByZone = {},
                mobsByZone = {},
                questsByZone = {},
            },
            PROFESSIONS = {
                totalTime = 0,
                totalStuck = 0,
                professions = {},
            },
            FARMING = {
                totalTime = 0,
                totalGold = 0,
                totalStuck = 0,
                avgGPH = 0,
                bestGPH = 0,
                worstGPH = 0,
                gphByZone = {},
                stuckByZone = {},
                deathsByZone = {},
            },
        }
    end
end

-- ============================================================================
-- УПРАВЛЕНИЕ СЕССИЯМИ
-- ============================================================================

--[[
    Название: addon.Database.CreateNewSession
    Назначение: Создание новой игровой сессии
    Возвращает: table - объект сессии
    Примечания: Запоминает текущее состояние персонажа как начальное
]]
function addon.Database:CreateNewSession()
    local currentLevel = UnitLevel("player") or 1
    local currentXP = UnitXP("player") or 0
    local currentGold = GetMoney() or 0
    local currentDate = date("%Y-%m-%d")
    local mapID = GetPlayerMapID()
    local profs = GetCurrentProfessions()
    
    return {
        stage = TitanPerfDB.config.currentStage or "LEVELING",
        status = "active",
        
        startTime = time(),
        loginTime = time(),
        totalTime = 0,
        currentDate = currentDate,
        
        startLevel = currentLevel,
        startXP = currentXP,
        startGold = currentGold,
        startProfessions = profs,
        
        -- Поля для отслеживания XP
        totalXP = 0,
        hourlyXPBaseline = 0,
        lastRecordedXP = currentXP,
        
        gainedXP = 0,
        gainedGold = 0,
        lootedValue = 0,
        deaths = 0,
        mobsKilled = 0,
        questsCompleted = 0,
        stuckCount = 0,
        
        currentZone = mapID,
        zoneEnterTime = time(),
    }
end

--[[
    Название: addon.Database.GetCurrentSession
    Назначение: Получение текущей сессии
    Возвращает: table или nil - объект сессии
]]
function addon.Database:GetCurrentSession()
    local charData = self:GetCharData()
    return charData and charData.currentSession
end

--[[
    Название: addon.Database.SaveCurrentSession
    Назначение: Сохранение текущей сессии
    Параметры:
        - session: table - объект сессии для сохранения
]]
function addon.Database:SaveCurrentSession(session)
    local charData = self:GetCharData()
    if charData then
        charData.currentSession = session
    end
end

-- ============================================================================
-- ДОСТУП К ДАННЫМ
-- ============================================================================

--[[
    Название: addon.Database.GetCharData
    Назначение: Получение данных персонажа
    Возвращает: table или nil - данные персонажа
]]
function addon.Database:GetCharData()
    return TitanPerfDB[addon.charKey]
end

--[[
    Название: addon.Database.GetConfig
    Назначение: Получение конфигурации
    Возвращает: table - таблица конфигурации
]]
function addon.Database:GetConfig()
    return TitanPerfDB.config
end

--[[
    Название: addon.Database.SetConfig
    Назначение: Установка значения конфигурации
    Параметры:
        - key: string - ключ конфигурации
        - value: any - значение для установки
]]
function addon.Database:SetConfig(key, value)
    if TitanPerfDB.config then
        TitanPerfDB.config[key] = value
    end
end

-- ============================================================================
-- УПРАВЛЕНИЕ СОБЫТИЯМИ
-- ============================================================================

--[[
    Название: addon.Database.AddEvent
    Назначение: Добавление события в историю
    Параметры:
        - eventType: string - тип события
        - data: table - дополнительные данные события
]]
function addon.Database:AddEvent(eventType, data)
    local charData = self:GetCharData()
    if not charData or not charData.events then
        return
    end
    
    local mapID = GetPlayerMapID()
    local zoneName = ""
    
    -- Получение названия зоны
    if C_Map and C_Map.GetMapInfo then
        local success, mapInfo = SafeCall(C_Map.GetMapInfo, mapID)
        if success and mapInfo then
            zoneName = mapInfo.name or ""
        end
    end
    
    local currentStage = TitanPerfDB.config.currentStage or "LEVELING"
    local currentLevel = UnitLevel("player") or 0
    
    local event = {
        ts = time(),
        type = eventType,
        lvl = currentLevel,
        zone = mapID,
        zoneName = zoneName ~= "" and zoneName or nil,
        stage = currentStage,
    }
    
    -- Объединение дополнительных данных
    if data and type(data) == "table" then
        for k, v in pairs(data) do
            event[k] = v
        end
    end
    
    table.insert(charData.events, event)
    
    -- Ограничение количества событий
    if #charData.events > MAX_EVENTS_COUNT then
        table.remove(charData.events, 1)
    end
end

-- ============================================================================
-- ДНЕВНАЯ СТАТИСТИКА
-- ============================================================================

--[[
    Название: addon.Database.GetTodayKey
    Назначение: Получение ключа для текущего дня
    Возвращает: string - ключ в формате YYYY-MM-DD
]]
function addon.Database:GetTodayKey()
    return date("%Y-%m-%d")
end

--[[
    Название: addon.Database.GetOrCreateDaily
    Назначение: Получение или создание дневной статистики
    Параметры:
        - dateKey: string - ключ даты (YYYY-MM-DD)
    Возвращает: table или nil - дневная статистика
]]
function addon.Database:GetOrCreateDaily(dateKey)
    local charData = self:GetCharData()
    if not charData or not charData.daily then
        return nil
    end
    
    if not charData.daily[dateKey] then
        charData.daily[dateKey] = {
            totalTime = 0,
            stage = TitanPerfDB.config.currentStage,
            xpGained = 0,
            goldGained = 0,
            mobsKilled = 0,
            questsCompleted = 0,
            deaths = 0,
            stuckCount = 0,
            levelProgress = {},
            zoneStats = {},
            hourly = {},
        }
    end
    
    return charData.daily[dateKey]
end

-- ============================================================================
-- СТАТИСТИКА ПО ЗОНАМ
-- ============================================================================

--[[
    Название: addon.Database.UpdateZoneStats
    Назначение: Обновление статистики по зонам
    Параметры:
        - mapID: number - ID карты
        - stats: table - статистика для обновления
]]
function addon.Database:UpdateZoneStats(mapID, stats)
    local charData = self:GetCharData()
    if not charData or not mapID then
        return
    end
    
    -- Получение названия зоны
    local zoneName = ""
    if C_Map and C_Map.GetMapInfo then
        local success, mapInfo = SafeCall(C_Map.GetMapInfo, mapID)
        if success and mapInfo then
            zoneName = mapInfo.name or ""
        end
    end
    
    -- Получение названия подзоны
    local subZoneName = ""
    if GetSubZoneText then
        local success, result = SafeCall(GetSubZoneText)
        if success then
            subZoneName = result or ""
        end
    end
    
    -- Обновление глобальной статистики по зонам
    if not charData.character.zoneStats[mapID] then
        charData.character.zoneStats[mapID] = {
            name = zoneName,
            subZones = {},
            time = 0,
            deaths = 0,
            stuck = 0,
            mobsKilled = 0,
            quests = 0,
            goldGained = 0,
        }
    end
    
    -- Обновление подзоны
    if subZoneName and subZoneName ~= "" then
        local zoneStats = charData.character.zoneStats[mapID]
        if not zoneStats.subZones then
            zoneStats.subZones = {}
        end
        if not zoneStats.subZones[subZoneName] then
            zoneStats.subZones[subZoneName] = {
                time = 0,
                deaths = 0,
                mobsKilled = 0,
            }
        end
        
        if stats.time then
            zoneStats.subZones[subZoneName].time = 
                zoneStats.subZones[subZoneName].time + stats.time
        end
        if stats.deaths then
            zoneStats.subZones[subZoneName].deaths = 
                zoneStats.subZones[subZoneName].deaths + stats.deaths
        end
        if stats.mobsKilled then
            zoneStats.subZones[subZoneName].mobsKilled = 
                zoneStats.subZones[subZoneName].mobsKilled + stats.mobsKilled
        end
    end
    
    -- Обновление названия зоны если оно появилось
    if zoneName ~= "" and charData.character.zoneStats[mapID].name == "" then
        charData.character.zoneStats[mapID].name = zoneName
    end
    
    -- Обновление статистики
    local zoneStats = charData.character.zoneStats[mapID]
    for k, v in pairs(stats) do
        if zoneStats[k] and type(v) == "number" then
            zoneStats[k] = zoneStats[k] + v
        end
    end
    
    -- Обновление дневной статистики по зонам
    self:UpdateDailyZoneStats(mapID, zoneName, stats)
end

--[[
    Название: addon.Database.UpdateDailyZoneStats
    Назначение: Обновление дневной статистики по зонам
    Параметры:
        - mapID: number - ID карты
        - zoneName: string - название зоны
        - stats: table - статистика для обновления
]]
function addon.Database:UpdateDailyZoneStats(mapID, zoneName, stats)
    local daily = self:GetOrCreateDaily(self:GetTodayKey())
    if not daily then
        return
    end
    
    if not daily.zoneStats[mapID] then
        daily.zoneStats[mapID] = {
            name = zoneName,
            time = 0,
            deaths = 0,
            stuck = 0,
            mobs = 0,
            quests = 0,
            levels = {},
        }
    end
    
    local dailyZone = daily.zoneStats[mapID]
    for k, v in pairs(stats) do
        if dailyZone[k] and type(v) == "number" then
            dailyZone[k] = dailyZone[k] + v
        end
    end
    
    if zoneName ~= "" and (not dailyZone.name or dailyZone.name == "") then
        dailyZone.name = zoneName
    end
end

-- ============================================================================
-- МИГРАЦИЯ ДАННЫХ
-- ============================================================================

--[[
    Название: addon.Database.Migrate
    Назначение: Миграция данных при обновлении версии
    Параметры:
        - oldVersion: number - старая версия базы данных
    Примечания: Заглушка для будущих миграций
]]
function addon.Database:Migrate(oldVersion)
    -- Заглушка для будущих миграций
    -- if oldVersion < 7 then
    --     -- Код миграции
    -- end
end

-- ============================================================================
-- ОТЛАДКА
-- ============================================================================

--[[
    Название: addon.Database.PrintSummary
    Назначение: Вывод сводки базы данных в чат
    Примечания: Используется для отладки
]]
function addon.Database:PrintSummary()
    local charData = self:GetCharData()
    if not charData then
        print("TitanPerf: No data found")
        return
    end
    
    local dailyCount = 0
    for _ in pairs(charData.daily or {}) do
        dailyCount = dailyCount + 1
    end
    
    print("=== TitanPerformance V7 Database Summary ===")
    print("Character: " .. tostring(addon.charKey))
    print("First seen: " .. date("%Y-%m-%d %H:%M", charData.character.firstSeen))
    print("Total play time: " .. math.floor(charData.character.totalPlayTime / 3600) .. " hours")
    print("Current stage: " .. tostring(TitanPerfDB.config.currentStage))
    print("Events recorded: " .. #(charData.events or {}))
    print("Daily entries: " .. dailyCount)
    print("==========================================")
end
