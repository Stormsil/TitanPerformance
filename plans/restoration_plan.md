# Архитектурный план восстановления функционала TitanPerformance V7

## Обзор

Этот документ содержит детальный план восстановления утраченного функционала в TitanPerformance V7 с сохранением чистоты Clean Architecture.

## Содержание

1. [Анализ текущего состояния](#анализ-текущего-состояния)
2. [Изменения в слоях архитектуры](#изменения-в-слоях-архитектуры)
3. [Порядок реализации](#порядок-реализации)
4. [Детальные спецификации](#детальные-спецификации)

---

## Анализ текущего состояния

### Что было утрачено

| # | Функционал | Критичность | Текущее состояние |
|---|------------|-------------|-------------------|
| 1 | Детальная статистика по уровням | Критично | Только `statsByStage.LEVELING.levelTime` |
| 2 | Детальная статистика по зонам | Критично | Только базовая `zones` в сессии |
| 3 | Почасовая статистика | Критично | Отсутствует |
| 4 | Прогресс профессий | Критично | Только `startProfessions` в сессии |
| 5 | Детальная статистика по стадиям | Критично | Только базовые агрегаты |
| 6 | Список убитых мобов в UI | Критично | Поле есть, не отображается |
| 7 | TSM интеграция для цен | Средний | Отсутствует |
| 8 | Команды `/tp reset` и `/tp played` | Средний | Отсутствуют |

### Текущая архитектура

```
┌─────────────────────────────────────────────────────────────┐
│                        UI Layer                             │
│  StatsPanelUI.lua    SlashCommandsUI.lua   StatusIndicator  │
├─────────────────────────────────────────────────────────────┤
│                      Domain Layer                           │
│  SessionService.lua  StageService.lua    StatsService.lua   │
├─────────────────────────────────────────────────────────────┤
│                    Adapters Layer                           │
│  SavedVariablesAdapter.lua   WoWApiAdapter.lua              │
├─────────────────────────────────────────────────────────────┤
│                      Ports Layer                            │
│  DatabasePort.lua    WoWApiPort.lua    TimePort.lua         │
├─────────────────────────────────────────────────────────────┤
│                       Core Layer                            │
│  SessionLogic.lua    StageLogic.lua    MetricsCalculator    │
└─────────────────────────────────────────────────────────────┘
```

---

## Изменения в слоях архитектуры

### 1. Ports Layer - Расширение DatabasePort

Добавить новые методы в [`Ports/DatabasePort.lua`](Ports/DatabasePort.lua):

```lua
-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
-- ============================================================================

--- Получает статистику по конкретному уровню
--- @param level number уровень
--- @return table|nil статистика уровня
function DatabasePort:GetLevelStats(level)
    error("Method GetLevelStats must be implemented")
end

--- Обновляет статистику уровня
--- @param level number уровень
--- @param stats table данные для обновления
--- @return boolean успешность
function DatabasePort:UpdateLevelStats(level, stats)
    error("Method UpdateLevelStats must be implemented")
end

--- Получает прогресс по всем уровням
--- @return table статистика по всем уровням
function DatabasePort:GetAllLevelStats()
    error("Method GetAllLevelStats must be implemented")
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО ЗОНАМ
-- ============================================================================

--- Получает детальную статистику по зоне
--- @param zoneId number|string ID зоны
--- @return table|nil детальная статистика зоны
function DatabasePort:GetDetailedZoneStats(zoneId)
    error("Method GetDetailedZoneStats must be implemented")
end

--- Обновляет детальную статистику зоны
--- @param zoneId number|string ID зоны
--- @param stats table данные для обновления
--- @return boolean успешность
function DatabasePort:UpdateDetailedZoneStats(zoneId, stats)
    error("Method UpdateDetailedZoneStats must be implemented")
end

--- Получает статистику по подзоне
--- @param zoneId number|string ID зоны
--- @param subZone string название подзоны
--- @return table|nil статистика подзоны
function DatabasePort:GetSubZoneStats(zoneId, subZone)
    error("Method GetSubZoneStats must be implemented")
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

--- Получает или создает почасовую статистику
--- @param dateKey string дата "YYYY-MM-DD"
--- @param hour number час (0-23)
--- @return table|nil почасовая статистика
function DatabasePort:GetOrCreateHourlyStats(dateKey, hour)
    error("Method GetOrCreateHourlyStats must be implemented")
end

--- Обновляет почасовую статистику
--- @param dateKey string дата
--- @param hour number час
--- @param stats table данные для обновления
--- @return boolean успешность
function DatabasePort:UpdateHourlyStats(dateKey, hour, stats)
    error("Method UpdateHourlyStats must be implemented")
end

--- Получает почасовую статистику за день
--- @param dateKey string дата
--- @return table почасовая статистика
function DatabasePort:GetHourlyStatsForDay(dateKey)
    error("Method GetHourlyStatsForDay must be implemented")
end

-- ============================================================================
-- ПРОГРЕСС ПРОФЕССИЙ
-- ============================================================================

--- Получает прогресс профессии
--- @param professionName string название профессии
--- @return table|nil прогресс профессии
function DatabasePort:GetProfessionProgress(professionName)
    error("Method GetProfessionProgress must be implemented")
end

--- Записывает достижение скилла профессии
--- @param professionName string название профессии
--- @param skill number достигнутый скилл
--- @param data table дополнительные данные {timestamp, maxRank}
--- @return boolean успешность
function DatabasePort:RecordProfessionSkill(professionName, skill, data)
    error("Method RecordProfessionSkill must be implemented")
end

--- Получает все профессии персонажа
--- @return table список профессий
function DatabasePort:GetAllProfessions()
    error("Method GetAllProfessions must be implemented")
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Получает детальную статистику стадии
--- @param stage string стадия
--- @return table|nil детальная статистика
function DatabasePort:GetDetailedStageStats(stage)
    error("Method GetDetailedStageStats must be implemented")
end

--- Обновляет детальную статистику стадии
--- @param stage string стадия
--- @param category string категория (deathsByLevel, stuckByLevel, etc.)
--- @param key string|number ключ в категории
--- @param value number значение
--- @return boolean успешность
function DatabasePort:UpdateDetailedStageStats(stage, category, key, value)
    error("Method UpdateDetailedStageStats must be implemented")
end

-- ============================================================================
-- УПРАВЛЕНИЕ ДАННЫМИ
-- ============================================================================

--- Полный сброс данных персонажа
--- @return boolean успешность
function DatabasePort:ResetAllData()
    error("Method ResetAllData must be implemented")
end

--- Получает /played время
--- @return table|nil данные /played
function DatabasePort:GetPlayedTime()
    error("Method GetPlayedTime must be implemented")
end

--- Обновляет /played время
--- @param total number общее время
--- @param level number время на уровне
--- @return boolean успешность
function DatabasePort:UpdatePlayedTime(total, level)
    error("Method UpdatePlayedTime must be implemented")
end
```

### 2. Adapters Layer - Расширение SavedVariablesAdapter

Расширить [`Adapters/SavedVariablesAdapter.lua`](Adapters/SavedVariablesAdapter.lua):

#### 2.1 Инициализация новых структур данных

```lua
--- Инициализирует данные персонажа (расширенная версия)
function SavedVariablesAdapter:InitCharacterData(charData)
    if not charData.character then
        charData.character = {
            name = self.wowApi:GetUnitName("player"),
            realm = self.wowApi:GetRealmName(),
            class = nil,
            firstSeen = time(),
            -- НОВОЕ: /played время
            played = {
                total = 0,
                level = 0,
                lastChecked = 0,
            },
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

--- Инициализирует дневную статистику (расширенная версия)
function SavedVariablesAdapter:InitDailyData(daily)
    -- Существующие поля
    daily.totalTime = daily.totalTime or 0
    daily.xpGained = daily.xpGained or 0
    daily.goldGained = daily.goldGained or 0
    daily.mobsKilled = daily.mobsKilled or 0
    daily.questsCompleted = daily.questsCompleted or 0
    daily.deaths = daily.deaths or 0
    daily.stuckCount = daily.stuckCount or 0
    daily.stage = daily.stage or nil
    
    -- НОВОЕ: Почасовая статистика
    if not daily.hourly then
        daily.hourly = {}
    end
    
    -- НОВОЕ: Детальный прогресс по уровням за день
    if not daily.levelProgress then
        daily.levelProgress = {}
    end
    
    -- НОВОЕ: Детальная статистика по зонам за день
    if not daily.zoneStats then
        daily.zoneStats = {}
    end
end

--- Инициализирует статистику по стадиям (расширенная версия)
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
                
                -- НОВОЕ: Детальная статистика
                deathsByLevel = {},
                stuckByLevel = {},
                deathsByZone = {},
                stuckByZone = {},
                mobsByZone = {},
                questsByZone = {},
                xpByZone = {},
                goldByZone = {},
            }
        end
    end
end
```

#### 2.2 Реализация новых методов

```lua
-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
-- ============================================================================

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
    prof[skill] = {
        timestamp = data.timestamp or time(),
        maxRank = data.maxRank or 0,
    }
    
    return true
end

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
    
    stageStats[category][key] = (stageStats[category][key] or 0) + value
    
    return true
end

-- ============================================================================
-- УПРАВЛЕНИЕ ДАННЫМИ
-- ============================================================================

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
```

### 3. Core Layer - Новые чистые функции

Создать новые файлы в Core/:

#### 3.1 Core/LevelLogic.lua

```lua
--[[
    Core/LevelLogic.lua - Чистые функции для работы с уровнями
]]

local LevelLogic = {}

--- Создает статистику для нового уровня
function LevelLogic.CreateLevelStats(level)
    return {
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

--- Обновляет статистику уровня
function LevelLogic.UpdateLevelStats(existing, updates)
    if not existing then
        existing = LevelLogic.CreateLevelStats(updates.level or 0)
    end
    
    local result = {}
    for k, v in pairs(existing) do
        result[k] = v
    end
    
    -- Обновляем числовые поля
    local numericFields = { "duration", "xpGained", "mobsKilled", "questsCompleted", "deaths", "stuckCount" }
    for _, field in ipairs(numericFields) do
        if updates[field] then
            result[field] = (result[field] or 0) + updates[field]
        end
    end
    
    -- Обновляем зоны
    if updates.zoneId and updates.time then
        result.zones = result.zones or {}
        result.zones[updates.zoneId] = (result.zones[updates.zoneId] or 0) + updates.time
    end
    
    return result
end

--- Рассчитывает эффективность прокачки уровня
function LevelLogic.CalculateLevelEfficiency(levelStats)
    if not levelStats or levelStats.duration <= 0 then
        return {
            xpPerHour = 0,
            mobsPerHour = 0,
            deathsPerHour = 0,
        }
    end
    
    local hours = levelStats.duration / 3600
    
    return {
        xpPerHour = math.floor((levelStats.xpGained or 0) / hours),
        mobsPerHour = math.floor((levelStats.mobsKilled or 0) / hours),
        deathsPerHour = (levelStats.deaths or 0) / hours,
    }
end

return LevelLogic
```

#### 3.2 Core/ZoneLogic.lua

```lua
--[[
    Core/ZoneLogic.lua - Чистые функции для работы с зонами
]]

local ZoneLogic = {}

--- Создает статистику для новой зоны
function ZoneLogic.CreateZoneStats(zoneId, zoneName)
    return {
        zoneId = zoneId,
        name = zoneName or "Unknown",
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

--- Обновляет статистику зоны
function ZoneLogic.UpdateZoneStats(existing, updates)
    if not existing then
        existing = ZoneLogic.CreateZoneStats(updates.zoneId, updates.name)
    end
    
    local result = {}
    for k, v in pairs(existing) do
        result[k] = v
    end
    
    -- Обновляем числовые поля
    local numericFields = { "time", "deaths", "stuck", "mobsKilled", "quests", "goldGained", "xpGained" }
    for _, field in ipairs(numericFields) do
        if updates[field] then
            result[field] = (result[field] or 0) + updates[field]
        end
    end
    
    -- Обновляем подзону
    if updates.subZone then
        result.subZones = result.subZones or {}
        if not result.subZones[updates.subZone] then
            result.subZones[updates.subZone] = {
                time = 0,
                deaths = 0,
                mobsKilled = 0,
            }
        end
        
        local subZone = result.subZones[updates.subZone]
        if updates.time then
            subZone.time = subZone.time + updates.time
        end
        if updates.deaths then
            subZone.deaths = subZone.deaths + updates.deaths
        end
        if updates.mobsKilled then
            subZone.mobsKilled = subZone.mobsKilled + updates.mobsKilled
        end
    end
    
    -- Обновляем уровни
    if updates.level and updates.time then
        result.levels = result.levels or {}
        result.levels[updates.level] = (result.levels[updates.level] or 0) + updates.time
    end
    
    return result
end

--- Получает топ подзон по времени
function ZoneLogic.GetTopSubZones(zoneStats, limit)
    if not zoneStats or not zoneStats.subZones then
        return {}
    end
    
    limit = limit or 5
    
    local subZones = {}
    for name, data in pairs(zoneStats.subZones) do
        table.insert(subZones, {
            name = name,
            time = data.time or 0,
            deaths = data.deaths or 0,
            mobsKilled = data.mobsKilled or 0,
        })
    end
    
    table.sort(subZones, function(a, b)
        return a.time > b.time
    end)
    
    local result = {}
    for i = 1, math.min(limit, #subZones) do
        result[i] = subZones[i]
    end
    
    return result
end

return ZoneLogic
```

#### 3.3 Core/HourlyLogic.lua

```lua
--[[
    Core/HourlyLogic.lua - Чистые функции для почасовой статистики
]]

local HourlyLogic = {}

--- Создает почасовую статистику
function HourlyLogic.CreateHourlyStats(hour, level)
    return {
        hour = hour,
        time = 0,
        level = level or 0,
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

--- Обновляет почасовую статистику
function HourlyLogic.UpdateHourlyStats(existing, updates)
    if not existing then
        existing = HourlyLogic.CreateHourlyStats(updates.hour, updates.level)
    end
    
    local result = {}
    for k, v in pairs(existing) do
        result[k] = v
    end
    
    -- Обновляем числовые поля
    local numericFields = { "time", "xp", "gold", "mobs", "quests", "deaths", "stuck" }
    for _, field in ipairs(numericFields) do
        if updates[field] then
            result[field] = (result[field] or 0) + updates[field]
        end
    end
    
    -- Обновляем уровень
    if updates.level then
        result.level = updates.level
    end
    
    -- Обновляем стадию
    if updates.stage then
        result.stage = updates.stage
    end
    
    -- Обновляем level up
    if updates.hadLevelUp then
        result.hadLevelUp = true
        result.levelUpFrom = updates.levelUpFrom
        result.levelUpTo = updates.levelUpTo
    end
    
    -- Обновляем профессии
    if updates.professions then
        for profName, skill in pairs(updates.professions) do
            result.professions[profName] = skill
        end
    end
    
    return result
end

--- Рассчитывает метрики для часа
function HourlyLogic.CalculateHourlyMetrics(hourlyStats)
    if not hourlyStats or hourlyStats.time <= 0 then
        return {
            gph = 0,
            xph = 0,
            mobsPerHour = 0,
        }
    end
    
    local hours = hourlyStats.time / 3600
    
    return {
        gph = math.floor((hourlyStats.gold or 0) / hours),
        xph = math.floor((hourlyStats.xp or 0) / hours),
        mobsPerHour = math.floor((hourlyStats.mobs or 0) / hours),
    }
end

--- Получает текущий час из timestamp
function HourlyLogic.GetCurrentHour(timestamp)
    return tonumber(os.date("%H", timestamp))
end

return HourlyLogic
```

#### 3.4 Core/ProfessionLogic.lua

```lua
--[[
    Core/ProfessionLogic.lua - Чистые функции для работы с профессиями
]]

local ProfessionLogic = {}

--- Создает запись о прогрессе профессии
function ProfessionLogic.CreateProfessionProgress(name)
    return {
        name = name,
        skillHistory = {},
        maxSkill = 0,
    }
end

--- Записывает достижение скилла
function ProfessionLogic.RecordSkill(profession, skill, maxRank, timestamp)
    if not profession then
        return nil
    end
    
    local result = {}
    for k, v in pairs(profession) do
        result[k] = v
    end
    
    result.skillHistory = result.skillHistory or {}
    result.skillHistory[skill] = {
        timestamp = timestamp,
        maxRank = maxRank,
    }
    
    if skill > (result.maxSkill or 0) then
        result.maxSkill = skill
    end
    
    return result
end

--- Рассчитывает прогресс профессии
function ProfessionLogic.CalculateProgress(profession)
    if not profession or not profession.skillHistory then
        return {
            currentSkill = 0,
            maxSkill = 0,
            progressPercent = 0,
        }
    end
    
    local currentSkill = 0
    for skill, _ in pairs(profession.skillHistory) do
        if skill > currentSkill then
            currentSkill = skill
        end
    end
    
    local maxSkill = profession.maxSkill or currentSkill
    
    return {
        currentSkill = currentSkill,
        maxSkill = maxSkill,
        progressPercent = maxSkill > 0 and math.floor((currentSkill / maxSkill) * 100) or 0,
    }
end

--- Проверяет, достигнут ли максимум
function ProfessionLogic.IsMaxed(profession, maxSkill)
    if not profession then
        return false
    end
    
    local progress = ProfessionLogic.CalculateProgress(profession)
    return progress.currentSkill >= (maxSkill or progress.maxSkill)
end

return ProfessionLogic
```

### 4. Domain Layer - Расширение сервисов

#### 4.1 Domain/StatsService.lua - Новые методы

```lua
-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
-- ============================================================================

--- Получает детальную статистику по уровню
--- @param level number уровень
--- @return table|nil статистика
function StatsService:GetDetailedLevelStats(level)
    local stats = self.db:GetLevelStats(level)
    if not stats then
        return nil
    end
    
    -- Рассчитываем дополнительные метрики
    local efficiency = MetricsCalculator.CalculateLevelEfficiency(stats)
    
    return {
        level = level,
        duration = stats.duration,
        durationFormatted = Formatters.FormatDuration(stats.duration),
        xpGained = stats.xpGained,
        mobsKilled = stats.mobsKilled,
        questsCompleted = stats.questsCompleted,
        deaths = stats.deaths,
        stuckCount = stats.stuckCount,
        zones = stats.zones,
        xpPerHour = efficiency.xpPerHour,
        mobsPerHour = efficiency.mobsPerHour,
        deathsPerHour = efficiency.deathsPerHour,
    }
end

--- Получает сводку по всем уровням
--- @return table массив статистики по уровням
function StatsService:GetAllLevelsSummary()
    local allStats = self.db:GetAllLevelStats()
    local result = {}
    
    for level, stats in pairs(allStats) do
        local detailed = self:GetDetailedLevelStats(tonumber(level))
        if detailed then
            table.insert(result, detailed)
        end
    end
    
    -- Сортируем по уровню
    table.sort(result, function(a, b)
        return a.level < b.level
    end)
    
    return result
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО ЗОНАМ
-- ============================================================================

--- Получает детальную статистику по зоне
--- @param zoneId number|string ID зоны
--- @return table|nil статистика
function StatsService:GetDetailedZoneStats(zoneId)
    local stats = self.db:GetDetailedZoneStats(zoneId)
    if not stats then
        return nil
    end
    
    -- Получаем топ подзон
    local topSubZones = ZoneLogic.GetTopSubZones(stats, 5)
    
    return {
        zoneId = zoneId,
        name = stats.name,
        time = stats.time,
        timeFormatted = Formatters.FormatDuration(stats.time),
        deaths = stats.deaths,
        stuck = stats.stuck,
        mobsKilled = stats.mobsKilled,
        quests = stats.quests,
        goldGained = stats.goldGained,
        goldFormatted = Formatters.FormatGoldCompact(stats.goldGained),
        xpGained = stats.xpGained,
        subZones = topSubZones,
        levels = stats.levels,
    }
end

--- Получает все зоны с детальной статистикой
--- @return table массив зон
function StatsService:GetAllZonesDetailed()
    local charData = self.db:GetCharData()
    if not charData or not charData.zoneStats then
        return {}
    end
    
    local result = {}
    for zoneId, _ in pairs(charData.zoneStats) do
        local detailed = self:GetDetailedZoneStats(zoneId)
        if detailed then
            table.insert(result, detailed)
        end
    end
    
    -- Сортируем по времени
    table.sort(result, function(a, b)
        return a.time > b.time
    end)
    
    return result
end

-- ============================================================================
-- ПОЧАСОВАЯ СТАТИСТИКА
-- ============================================================================

--- Получает почасовую статистику за день
--- @param dateKey string|nil дата (сегодня если не указана)
--- @return table массив почасовой статистики
function StatsService:GetHourlyStats(dateKey)
    dateKey = dateKey or self.time:GetDate()
    
    local hourly = self.db:GetHourlyStatsForDay(dateKey)
    local result = {}
    
    for hour, stats in pairs(hourly) do
        local metrics = HourlyLogic.CalculateHourlyMetrics(stats)
        
        table.insert(result, {
            hour = tonumber(hour),
            time = stats.time,
            timeFormatted = Formatters.FormatDuration(stats.time),
            level = stats.level,
            xp = stats.xp,
            gold = stats.gold,
            goldFormatted = Formatters.FormatGoldCompact(stats.gold),
            mobs = stats.mobs,
            quests = stats.quests,
            deaths = stats.deaths,
            stuck = stats.stuck,
            stage = stats.stage,
            hadLevelUp = stats.hadLevelUp,
            levelUpFrom = stats.levelUpFrom,
            levelUpTo = stats.levelUpTo,
            gph = metrics.gph,
            xph = metrics.xph,
            mobsPerHour = metrics.mobsPerHour,
        })
    end
    
    -- Сортируем по часу
    table.sort(result, function(a, b)
        return a.hour < b.hour
    end)
    
    return result
end

--- Получает текущую почасовую статистику
--- @return table|nil текущая статистика
function StatsService:GetCurrentHourlyStats()
    local currentHour = HourlyLogic.GetCurrentHour(self.time:GetTimestamp())
    local dateKey = self.time:GetDate()
    
    local hourly = self.db:GetOrCreateHourlyStats(dateKey, currentHour)
    if not hourly then
        return nil
    end
    
    local metrics = HourlyLogic.CalculateHourlyMetrics(hourly)
    
    return {
        hour = currentHour,
        time = hourly.time,
        xp = hourly.xp,
        gold = hourly.gold,
        mobs = hourly.mobs,
        gph = metrics.gph,
        xph = metrics.xph,
    }
end

-- ============================================================================
-- ПРОГРЕСС ПРОФЕССИЙ
-- ============================================================================

--- Получает прогресс профессии
--- @param professionName string название профессии
--- @return table|nil прогресс
function StatsService:GetProfessionProgress(professionName)
    local progress = self.db:GetProfessionProgress(professionName)
    if not progress then
        return nil
    end
    
    local calc = ProfessionLogic.CalculateProgress(progress)
    
    -- Форматируем историю
    local history = {}
    for skill, data in pairs(progress.skillHistory or {}) do
        table.insert(history, {
            skill = tonumber(skill),
            timestamp = data.timestamp,
            maxRank = data.maxRank,
        })
    end
    
    table.sort(history, function(a, b)
        return a.skill < b.skill
    end)
    
    return {
        name = professionName,
        currentSkill = calc.currentSkill,
        maxSkill = calc.maxSkill,
        progressPercent = calc.progressPercent,
        history = history,
    }
end

--- Получает все профессии с прогрессом
--- @return table массив профессий
function StatsService:GetAllProfessionsProgress()
    local professions = self.db:GetAllProfessions()
    local result = {}
    
    for _, name in ipairs(professions) do
        local progress = self:GetProfessionProgress(name)
        if progress then
            table.insert(result, progress)
        end
    end
    
    return result
end

-- ============================================================================
-- ДЕТАЛЬНАЯ СТАТИСТИКА ПО СТАДИЯМ
-- ============================================================================

--- Получает детальную статистику стадии
--- @param stage string стадия
--- @return table|nil статистика
function StatsService:GetDetailedStageStats(stage)
    local stats = self.db:GetDetailedStageStats(stage)
    if not stats then
        return nil
    end
    
    return {
        stage = stage,
        -- Базовые метрики
        totalTime = stats.totalTime,
        totalTimeFormatted = Formatters.FormatDuration(stats.totalTime),
        totalDeaths = stats.totalDeaths,
        totalMobs = stats.totalMobs,
        totalQuests = stats.totalQuests,
        totalStuck = stats.totalStuck,
        totalXP = stats.totalXP,
        totalGold = stats.totalGold,
        sessionCount = stats.sessionCount,
        avgXpPerHour = stats.avgXpPerHour,
        avgGPH = stats.avgGPH,
        -- Детальная статистика
        deathsByLevel = stats.deathsByLevel or {},
        stuckByLevel = stats.stuckByLevel or {},
        deathsByZone = stats.deathsByZone or {},
        stuckByZone = stats.stuckByZone or {},
        mobsByZone = stats.mobsByZone or {},
        questsByZone = stats.questsByZone or {},
        xpByZone = stats.xpByZone or {},
        goldByZone = stats.goldByZone or {},
    }
end

--- Получает сводку по смертям на уровнях
--- @param stage string стадия
--- @return table массив {level, deaths}
function StatsService:GetDeathsByLevel(stage)
    local stats = self.db:GetDetailedStageStats(stage)
    if not stats or not stats.deathsByLevel then
        return {}
    end
    
    local result = {}
    for level, deaths in pairs(stats.deathsByLevel) do
        table.insert(result, {
            level = tonumber(level),
            deaths = deaths,
        })
    end
    
    table.sort(result, function(a, b)
        return a.level < b.level
    end)
    
    return result
end

--- Получает сводку по мобам в зонах
--- @param stage string стадия
--- @return table массив {zoneId, mobs, name}
function StatsService:GetMobsByZone(stage)
    local stats = self.db:GetDetailedStageStats(stage)
    if not stats or not stats.mobsByZone then
        return {}
    end
    
    local result = {}
    for zoneId, mobs in pairs(stats.mobsByZone) do
        -- Получаем имя зоны
        local zoneStats = self.db:GetDetailedZoneStats(zoneId)
        local name = zoneStats and zoneStats.name or ("Zone " .. zoneId)
        
        table.insert(result, {
            zoneId = zoneId,
            name = name,
            mobs = mobs,
        })
    end
    
    table.sort(result, function(a, b)
        return a.mobs > b.mobs
    end)
    
    return result
end

-- ============================================================================
-- /PLAYED ВРЕМЯ
-- ============================================================================

--- Получает /played время
--- @return table|nil данные /played
function StatsService:GetPlayedTime()
    local played = self.db:GetPlayedTime()
    if not played then
        return nil
    end
    
    return {
        total = played.total,
        totalFormatted = Formatters.FormatDuration(played.total),
        level = played.level,
        levelFormatted = Formatters.FormatDuration(played.level),
        lastChecked = played.lastChecked,
    }
end

--- Получает список убитых мобов из текущей сессии
--- @return table массив {name, count}
function StatsService:GetKilledMobs()
    local session = self.db:GetCurrentSession()
    if not session or not session.killedMobs then
        return {}
    end
    
    local result = {}
    for name, count in pairs(session.killedMobs) do
        table.insert(result, {
            name = name,
            count = count,
        })
    end
    
    -- Сортируем по количеству
    table.sort(result, function(a, b)
        return a.count > b.count
    end)
    
    return result
end
```

#### 4.2 Domain/SessionService.lua - Обновления

```lua
-- ============================================================================
-- ОБНОВЛЕНИЕ ПОЧАСОВОЙ СТАТИСТИКИ
-- ============================================================================

--- Обновляет почасовую статистику
function SessionService:UpdateHourlyStats()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    local currentLevel = self.wowApi:GetUnitLevel("player")
    
    -- Получаем или создаем почасовую статистику
    local hourly = self.db:GetOrCreateHourlyStats(dateKey, currentHour)
    if not hourly then
        return
    end
    
    -- Обновляем базовые данные
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        time = Constants.INTERVALS.SESSION_UPDATE,
        level = currentLevel,
        stage = session.stage,
    })
end

--- Обновляет статистику при получении XP
function SessionService:UpdateXPHourly(xpGained)
    if xpGained <= 0 then
        return
    end
    
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        xp = xpGained,
    })
end

--- Обновляет статистику при получении золота
function SessionService:UpdateGoldHourly(goldGained)
    if goldGained <= 0 then
        return
    end
    
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        gold = goldGained,
    })
end

--- Обновляет статистику при убийстве моба
function SessionService:UpdateMobsHourly()
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        mobs = 1,
    })
end

--- Обновляет статистику при выполнении квеста
function SessionService:UpdateQuestsHourly()
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        quests = 1,
    })
end

--- Обновляет статистику при смерти
function SessionService:UpdateDeathsHourly()
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        deaths = 1,
    })
end

--- Обновляет статистику при застревании
function SessionService:UpdateStuckHourly()
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        stuck = 1,
    })
end

--- Обновляет статистику при level up
function SessionService:RecordLevelUp(fromLevel, toLevel)
    local currentTime = self.time:GetTimestamp()
    local dateKey = self.time:GetDate()
    local currentHour = HourlyLogic.GetCurrentHour(currentTime)
    
    self.db:UpdateHourlyStats(dateKey, currentHour, {
        hadLevelUp = true,
        levelUpFrom = fromLevel,
        levelUpTo = toLevel,
    })
end

-- ============================================================================
// ОБНОВЛЕНИЕ СТАТИСТИКИ ПО УРОВНЯМ
// ============================================================================

--- Обновляет статистику уровня
function SessionService:UpdateLevelStats(level, updates)
    self.db:UpdateLevelStats(level, updates)
end

--- Обновляет статистику зоны
function SessionService:UpdateZoneStats(zoneId, updates)
    self.db:UpdateDetailedZoneStats(zoneId, updates)
end

--- Обновляет детальную статистику стадии
function SessionService:UpdateDetailedStageStats(stage, category, key, value)
    self.db:UpdateDetailedStageStats(stage, category, key, value)
end

-- ============================================================================
// ОБНОВЛЕНИЕ ПРОФЕССИЙ
// ============================================================================

--- Обновляет прогресс профессий
function SessionService:UpdateProfessions()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local prof1, prof2 = self.wowApi:GetProfessions()
    local currentTime = self.time:GetTimestamp()
    
    if prof1 then
        local name, _, rank, maxRank = self.wowApi:GetProfessionInfo(prof1)
        if name then
            -- Проверяем, изменился ли скилл
            local existing = self.db:GetProfessionProgress(name)
            local currentMaxSkill = existing and existing.maxSkill or 0
            
            if not existing or not existing.skillHistory or not existing.skillHistory[rank] then
                self.db:RecordProfessionSkill(name, rank, {
                    timestamp = currentTime,
                    maxRank = maxRank,
                })
                
                -- Обновляем сессию
                session.professionPoints[name] = rank - (session.startProfessions[name] or 0)
                self.db:SaveCurrentSession(session)
            end
        end
    end
    
    if prof2 then
        local name, _, rank, maxRank = self.wowApi:GetProfessionInfo(prof2)
        if name then
            local existing = self.db:GetProfessionProgress(name)
            
            if not existing or not existing.skillHistory or not existing.skillHistory[rank] then
                self.db:RecordProfessionSkill(name, rank, {
                    timestamp = currentTime,
                    maxRank = maxRank,
                })
                
                session.professionPoints[name] = rank - (session.startProfessions[name] or 0)
                self.db:SaveCurrentSession(session)
            end
        end
    end
end

-- ============================================================================
// ОБНОВЛЕНИЕ /PLAYED
// ============================================================================

--- Обновляет /played время
function SessionService:UpdatePlayedTime()
    -- Запрашиваем /played у сервера
    -- Примечание: RequestTimePlayed() вызывает событие TIME_PLAYED_MSG
    if RequestTimePlayed then
        RequestTimePlayed()
    end
end

--- Обрабатывает ответ /played (вызывается из обработчика событий)
function SessionService:HandleTimePlayedMsg(total, level)
    self.db:UpdatePlayedTime(total, level)
    
    if self.logger then
        self.logger:Debug("Played time updated", { total = total, level = level })
    end
end

-- ============================================================================
// СБРОС ДАННЫХ
// ============================================================================

--- Полный сброс данных персонажа
function SessionService:ResetAllData()
    -- Архивируем текущую сессию если есть
    local session = self.db:GetCurrentSession()
    if session then
        self:ArchiveSession(session)
    end
    
    -- Сбрасываем все данные
    self.db:ResetAllData()
    
    -- Создаем новую сессию
    local newSession = self:CreateNewSession()
    self.db:SaveCurrentSession(newSession)
    
    if self.logger then
        self.logger:Info("All data reset")
    end
    
    -- Публикуем событие
    if self.eventBus then
        self.eventBus:Publish("DATA_RESET", {})
    end
    
    return true
end
```

#### 4.3 Domain/StageService.lua - Обновления

```lua
-- ============================================================================
// ОБНОВЛЕНИЕ СТАТИСТИКИ ПРИ АРХИВАЦИИ
// ============================================================================

--- Архивирует сессию с детальной статистикой (расширенная версия)
function StageService:ArchiveSessionWithDetails(session)
    if not session then
        return
    end
    
    -- Базовая архивация через SessionService
    if self.sessionService then
        self.sessionService:ArchiveSession(session)
    end
    
    -- Обновляем детальную статистику по уровням
    if session.stage == "LEVELING" and session.startLevel then
        local charData = self.db:GetCharData()
        if charData and charData.levelStats then
            for level, stats in pairs(charData.levelStats) do
                -- Обновляем deathsByLevel
                if stats.deaths and stats.deaths > 0 then
                    self.db:UpdateDetailedStageStats("LEVELING", "deathsByLevel", level, stats.deaths)
                end
                
                -- Обновляем stuckByLevel
                if stats.stuckCount and stats.stuckCount > 0 then
                    self.db:UpdateDetailedStageStats("LEVELING", "stuckByLevel", level, stats.stuckCount)
                end
            end
        end
    end
    
    -- Обновляем детальную статистику по зонам
    if session.zones then
        for zoneId, zoneData in pairs(session.zones) do
            if zoneData.mobs and zoneData.mobs > 0 then
                self.db:UpdateDetailedStageStats(session.stage, "mobsByZone", zoneId, zoneData.mobs)
            end
        end
    end
    
    if self.logger then
        self.logger:Info("Session archived with detailed stats", { stage = session.stage })
    end
end
```

### 5. UI Layer - Обновления

#### 5.1 UI/StatsPanelUI.lua - Новые вкладки и контент

```lua
-- ============================================================================
// РАСШИРЕННЫЕ ВКЛАДКИ
// ============================================================================

function StatsPanelUI:CreateTabs()
    local tabNames = {
        { id = "general", text = "General" },
        { id = "levels", text = "Levels" },
        { id = "zones", text = "Zones" },
        { id = "hourly", text = "Hourly" },  -- НОВОЕ
        { id = "professions", text = "Professions" },  -- НОВОЕ
        { id = "daily", text = "Daily" },
        { id = "events", text = "Events" },
        { id = "mobs", text = "Mobs" },  -- НОВОЕ
    }
    
    -- ... существующий код создания вкладок ...
end

-- ============================================================================
// ОБНОВЛЕННЫЙ КОНТЕНТ УРОВНЕЙ
// ============================================================================

function StatsPanelUI:GetLevelsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local levels = self.statsService:GetAllLevelsSummary()
    
    if #levels == 0 then
        return "No level data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Level Progress ===" .. Constants.COLORS.RESET,
        "",
    }
    
    for _, levelData in ipairs(levels) do
        table.insert(lines, Constants.COLORS.GREEN .. "Level " .. levelData.level .. Constants.COLORS.RESET)
        table.insert(lines, "  Time: " .. levelData.durationFormatted)
        table.insert(lines, "  XP: " .. Formatters.FormatNumber(levelData.xpGained) .. " (" .. Formatters.FormatNumber(levelData.xpPerHour) .. "/h)")
        table.insert(lines, "  Mobs: " .. Formatters.FormatNumber(levelData.mobsKilled) .. " (" .. Formatters.FormatNumber(levelData.mobsPerHour) .. "/h)")
        table.insert(lines, "  Quests: " .. levelData.questsCompleted .. " | Deaths: " .. levelData.deaths .. " | Stuck: " .. levelData.stuckCount)
        
        -- Показываем зоны
        if levelData.zones and next(levelData.zones) then
            local zoneList = {}
            for zoneId, time in pairs(levelData.zones) do
                table.insert(zoneList, zoneId)
            end
            table.insert(lines, "  Zones: " .. table.concat(zoneList, ", "))
        end
        
        table.insert(lines, "")
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
// ОБНОВЛЕННЫЙ КОНТЕНТ ЗОН
// ============================================================================

function StatsPanelUI:GetZonesContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local zones = self.statsService:GetAllZonesDetailed()
    
    if #zones == 0 then
        return "No zone data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Zone Statistics ===" .. Constants.COLORS.RESET,
        "",
    }
    
    for _, zone in ipairs(zones) do
        table.insert(lines, Constants.COLORS.GREEN .. zone.name .. Constants.COLORS.RESET)
        table.insert(lines, "  Time: " .. zone.timeFormatted)
        table.insert(lines, "  Mobs: " .. Formatters.FormatNumber(zone.mobsKilled) .. " | Quests: " .. zone.quests)
        table.insert(lines, "  Gold: " .. zone.goldFormatted .. " | XP: " .. Formatters.FormatNumber(zone.xpGained))
        table.insert(lines, "  Deaths: " .. zone.deaths .. " | Stuck: " .. zone.stuck)
        
        -- Показываем топ подзон
        if #zone.subZones > 0 then
            table.insert(lines, "  Top SubZones:")
            for i, subZone in ipairs(zone.subZones) do
                if i <= 3 then
                    table.insert(lines, "    " .. i .. ". " .. subZone.name .. " - " .. Formatters.FormatDuration(subZone.time))
                end
            end
        end
        
        table.insert(lines, "")
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
// НОВАЯ ВКЛАДКА: ПОЧАСОВАЯ СТАТИСТИКА
// ============================================================================

function StatsPanelUI:GetHourlyContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local hourly = self.statsService:GetHourlyStats()
    
    if #hourly == 0 then
        return "No hourly data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Hourly Statistics ===" .. Constants.COLORS.RESET,
        "",
    }
    
    for _, hour in ipairs(hourly) do
        local hourStr = string.format("%02d:00", hour.hour)
        local levelUpStr = ""
        
        if hour.hadLevelUp then
            levelUpStr = Constants.COLORS.GREEN .. " [LEVEL UP: " .. hour.levelUpFrom .. "->" .. hour.levelUpTo .. "]" .. Constants.COLORS.RESET
        end
        
        table.insert(lines, Constants.COLORS.CYAN .. hourStr .. Constants.COLORS.RESET .. levelUpStr)
        table.insert(lines, "  Level: " .. hour.level .. " | Stage: " .. (hour.stage or "N/A"))
        table.insert(lines, "  Time: " .. hour.timeFormatted)
        table.insert(lines, "  XP: " .. Formatters.FormatNumber(hour.xp) .. " (" .. Formatters.FormatNumber(hour.xph) .. "/h)")
        table.insert(lines, "  Gold: " .. hour.goldFormatted .. " (" .. Formatters.FormatNumber(hour.gph) .. "/h)")
        table.insert(lines, "  Mobs: " .. hour.mobs .. " | Quests: " .. hour.quests)
        table.insert(lines, "  Deaths: " .. hour.deaths .. " | Stuck: " .. hour.stuck)
        table.insert(lines, "")
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
// НОВАЯ ВКЛАДКА: ПРОФЕССИИ
// ============================================================================

function StatsPanelUI:GetProfessionsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local professions = self.statsService:GetAllProfessionsProgress()
    
    if #professions == 0 then
        return "No profession data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Profession Progress ===" .. Constants.COLORS.RESET,
        "",
    }
    
    for _, prof in ipairs(professions) do
        local percentStr = ""
        if prof.maxSkill > 0 then
            local color = prof.progressPercent >= 100 and Constants.COLORS.GREEN or Constants.COLORS.YELLOW
            percentStr = color .. " (" .. prof.progressPercent .. "%)" .. Constants.COLORS.RESET
        end
        
        table.insert(lines, Constants.COLORS.CYAN .. prof.name .. Constants.COLORS.RESET)
        table.insert(lines, "  Skill: " .. prof.currentSkill .. "/" .. prof.maxSkill .. percentStr)
        
        -- Показываем историю
        if #prof.history > 0 then
            table.insert(lines, "  History:")
            -- Показываем последние 5 записей
            local startIdx = math.max(1, #prof.history - 4)
            for i = startIdx, #prof.history do
                local record = prof.history[i]
                local timeStr = Formatters.FormatTime(record.timestamp, "%m/%d %H:%M")
                table.insert(lines, "    " .. timeStr .. " - Skill " .. record.skill .. "/" .. record.maxRank)
            end
        end
        
        table.insert(lines, "")
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
// НОВАЯ ВКЛАДКА: УБИТЫЕ МОБЫ
// ============================================================================

function StatsPanelUI:GetMobsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local mobs = self.statsService:GetKilledMobs()
    
    if #mobs == 0 then
        return "No mob data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Killed Mobs ===" .. Constants.COLORS.RESET,
        "",
    }
    
    local totalMobs = 0
    for _, mob in ipairs(mobs) do
        totalMobs = totalMobs + mob.count
    end
    
    table.insert(lines, "Total: " .. Formatters.FormatNumber(totalMobs) .. " mobs killed")
    table.insert(lines, "")
    
    for i, mob in ipairs(mobs) do
        local percent = math.floor((mob.count / totalMobs) * 100)
        table.insert(lines, i .. ". " .. mob.name .. ": " .. Formatters.FormatNumber(mob.count) .. " (" .. percent .. "%)")
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
// ОБНОВЛЕНИЕ КОНТЕНТА
// ============================================================================

function StatsPanelUI:UpdateContent()
    if not self.panel or not self.panel:IsShown() then
        return
    end
    
    local text = ""
    
    if self.currentTab == "general" then
        text = self:GetGeneralContent()
    elseif self.currentTab == "levels" then
        text = self:GetLevelsContent()
    elseif self.currentTab == "zones" then
        text = self:GetZonesContent()
    elseif self.currentTab == "hourly" then  -- НОВОЕ
        text = self:GetHourlyContent()
    elseif self.currentTab == "professions" then  -- НОВОЕ
        text = self:GetProfessionsContent()
    elseif self.currentTab == "daily" then
        text = self:GetDailyContent()
    elseif self.currentTab == "events" then
        text = self:GetEventsContent()
    elseif self.currentTab == "mobs" then  -- НОВОЕ
        text = self:GetMobsContent()
    end
    
    self.panel.Text:SetText(text)
end
```

#### 5.2 UI/SlashCommandsUI.lua - Новые команды

```lua
-- ============================================================================
// РАСШИРЕННЫЕ ОБРАБОТЧИКИ КОМАНД
// ============================================================================

function SlashCommandsUI:HandleCommand(msg)
    local args = self:ParseArgs(msg)
    local cmd = args[1] or "status"
    
    local handlers = {
        ["stage"] = function() self:HandleStageCommand(args[2]) end,
        ["status"] = function() self:HandleStatusCommand() end,
        ["stats"] = function() self:HandleStatsCommand() end,
        ["daily"] = function() self:HandleDailyCommand() end,
        ["events"] = function() self:HandleEventsCommand(args[2]) end,
        ["levels"] = function() self:HandleLevelsCommand() end,
        ["zones"] = function() self:HandleZonesCommand() end,
        ["hourly"] = function() self:HandleHourlyCommand() end,  -- НОВОЕ
        ["professions"] = function() self:HandleProfessionsCommand() end,  -- НОВОЕ
        ["mobs"] = function() self:HandleMobsCommand() end,  -- НОВОЕ
        ["played"] = function() self:HandlePlayedCommand() end,  -- НОВОЕ
        ["reset"] = function() self:HandleResetCommand(args[2]) end,  -- НОВОЕ
        ["stuck"] = function() self:HandleStuckCommand() end,
        ["indicator"] = function() self:HandleIndicatorCommand() end,
        ["help"] = function() self:PrintHelp() end,
        ["?"] = function() self:PrintHelp() end,
    }
    
    local handler = handlers[cmd]
    if handler then
        local success, err = pcall(handler)
        if not success and self.logger then
            self.logger:Error("Command handler error", { cmd = cmd, error = err })
        end
    else
        print("TitanPerf: Unknown command. Type /tp help for available commands.")
    end
end

-- ============================================================================
// НОВЫЕ КОМАНДЫ
// ============================================================================

function SlashCommandsUI:HandleHourlyCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local hourly = self.statsService:GetHourlyStats()
    
    if #hourly == 0 then
        print("TitanPerf: No hourly data available")
        return
    end
    
    print("=== Hourly Statistics ===")
    for _, hour in ipairs(hourly) do
        local hourStr = string.format("%02d:00", hour.hour)
        local levelUpStr = hour.hadLevelUp and " [LEVEL UP]" or ""
        print(string.format("%s: XP %s, Gold %s, Mobs %d%s",
            hourStr,
            Formatters.FormatNumber(hour.xp),
            Formatters.FormatGoldCompact(hour.gold),
            hour.mobs,
            levelUpStr
        ))
    end
    print("=========================")
end

function SlashCommandsUI:HandleProfessionsCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local professions = self.statsService:GetAllProfessionsProgress()
    
    if #professions == 0 then
        print("TitanPerf: No profession data available")
        return
    end
    
    print("=== Profession Progress ===")
    for _, prof in ipairs(professions) do
        local percent = prof.maxSkill > 0 and (" (" .. prof.progressPercent .. "%)") or ""
        print(string.format("%s: %d/%d%s",
            prof.name,
            prof.currentSkill,
            prof.maxSkill,
            percent
        ))
    end
    print("===========================")
end

function SlashCommandsUI:HandleMobsCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local mobs = self.statsService:GetKilledMobs()
    
    if #mobs == 0 then
        print("TitanPerf: No mob data available")
        return
    end
    
    local total = 0
    for _, mob in ipairs(mobs) do
        total = total + mob.count
    end
    
    print("=== Killed Mobs (Total: " .. total .. ") ===")
    for i, mob in ipairs(mobs) do
        if i <= 10 then  -- Показываем топ 10
            print(string.format("%d. %s: %d", i, mob.name, mob.count))
        end
    end
    print("============================")
end

function SlashCommandsUI:HandlePlayedCommand()
    if not self.statsService then
        print("TitanPerf: Stats service not available")
        return
    end
    
    local played = self.statsService:GetPlayedTime()
    
    if not played then
        print("TitanPerf: No played time data available")
        return
    end
    
    print("=== Played Time ===")
    print("Total: " .. played.totalFormatted)
    print("This Level: " .. played.levelFormatted)
    print("===================")
    
    -- Обновляем /played
    if self.sessionService then
        self.sessionService:UpdatePlayedTime()
        print("Updating played time...")
    end
end

function SlashCommandsUI:HandleResetCommand(confirm)
    if confirm ~= "confirm" then
        print("TitanPerf: WARNING: This will delete ALL data for this character!")
        print("Type '/tp reset confirm' to proceed.")
        return
    end
    
    if not self.sessionService then
        print("TitanPerf: Session service not available")
        return
    end
    
    self.sessionService:ResetAllData()
    print("TitanPerf: All data has been reset.")
end

-- ============================================================================
// ОБНОВЛЕННАЯ СПРАВКА
// ============================================================================

function SlashCommandsUI:PrintHelp()
    print("=== TitanPerformance V7 Commands ===")
    print("/tp status           - Show current status")
    print("/tp stats            - Toggle statistics panel")
    print("/tp stage            - Show stage status")
    print("/tp stage [name]     - Change stage (leveling/professions/farming/idle)")
    print("/tp stage auto       - Enable auto-stage switching")
    print("/tp stage manual     - Disable auto-stage switching")
    print("/tp daily            - Show daily summary")
    print("/tp events [n]       - Show recent events (default 10)")
    print("/tp levels           - Show level progress")
    print("/tp zones            - Show zone statistics")
    print("/tp hourly           - Show hourly statistics")  -- НОВОЕ
    print("/tp professions      - Show profession progress")  -- НОВОЕ
    print("/tp mobs             - Show killed mobs list")  -- НОВОЕ
    print("/tp played           - Show /played time")  -- НОВОЕ
    print("/tp reset            - Reset all data (use with caution)")  -- НОВОЕ
    print("/tp indicator        - Toggle status indicator")
    print("/tp help             - Show this help")
    print("====================================")
end
```

### 6. Integration Layer - Обновление EventService

```lua
-- ============================================================================
// ОБНОВЛЕННЫЕ ОБРАБОТЧИКИ СОБЫТИЙ
// ============================================================================

--- Обрабатывает убийство моба (расширенная версия)
function EventService:HandleCombatLogMobKill(mobName, mobGUID)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    -- Обновляем базовую статистику
    local newSession = SessionLogic.AddMobKill(session, mobName, session.currentZone)
    
    -- НОВОЕ: Обновляем список убитых мобов
    if mobName then
        newSession.killedMobs = newSession.killedMobs or {}
        newSession.killedMobs[mobName] = (newSession.killedMobs[mobName] or 0) + 1
    end
    
    self.db:SaveCurrentSession(newSession)
    
    -- НОВОЕ: Обновляем почасовую статистику
    if self.sessionService then
        self.sessionService:UpdateMobsHourly()
    end
    
    -- НОВОЕ: Обновляем статистику по зоне
    if session.currentZone then
        self.db:UpdateDetailedZoneStats(session.currentZone, {
            mobsKilled = 1,
        })
    end
    
    -- НОВОЕ: Обновляем статистику уровня
    local currentLevel = self.wowApi:GetUnitLevel("player")
    self.db:UpdateLevelStats(currentLevel, {
        mobsKilled = 1,
    })
    
    -- Публикуем событие
    self.eventBus:Publish("MOB_KILLED", {
        mobName = mobName,
        zoneId = session.currentZone,
    })
end

--- Обрабатывает смерть (расширенная версия)
function EventService:HandlePlayerDeath()
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    -- Обновляем базовую статистику
    local newSession = SessionLogic.AddDeath(session, nil, session.currentZone)
    self.db:SaveCurrentSession(newSession)
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local currentZone = session.currentZone
    
    -- НОВОЕ: Обновляем почасовую статистику
    if self.sessionService then
        self.sessionService:UpdateDeathsHourly()
    end
    
    -- НОВОЕ: Обновляем статистику уровня
    self.db:UpdateLevelStats(currentLevel, {
        deaths = 1,
    })
    
    -- НОВОЕ: Обновляем статистику зоны
    if currentZone then
        self.db:UpdateDetailedZoneStats(currentZone, {
            deaths = 1,
        })
    end
    
    -- НОВОЕ: Обновляем детальную статистику стадии
    self.db:UpdateDetailedStageStats(session.stage, "deathsByLevel", currentLevel, 1)
    if currentZone then
        self.db:UpdateDetailedStageStats(session.stage, "deathsByZone", currentZone, 1)
    end
    
    -- Публикуем событие
    self.eventBus:Publish("PLAYER_DEATH", {
        level = currentLevel,
        zoneId = currentZone,
    })
end

--- Обрабатывает level up (расширенная версия)
function EventService:HandleLevelUp(newLevel)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    local previousLevel = newLevel - 1
    local currentTime = self.time:GetTimestamp()
    
    -- НОВОЕ: Записываем level up в почасовую статистику
    if self.sessionService then
        self.sessionService:RecordLevelUp(previousLevel, newLevel)
    end
    
    -- НОВОЕ: Обновляем статистику предыдущего уровня
    -- Рассчитываем время на уровне
    local levelTime = currentTime - (session.levelStartTime or session.startTime)
    
    self.db:UpdateLevelStats(previousLevel, {
        duration = levelTime,
    })
    
    -- НОВОЕ: Обновляем статистику зоны для предыдущего уровня
    if session.currentZone then
        self.db:UpdateDetailedZoneStats(session.currentZone, {
            level = previousLevel,
            time = levelTime,
        })
    end
    
    -- Обновляем сессию
    session.startLevel = newLevel
    session.levelStartTime = currentTime
    self.db:SaveCurrentSession(session)
    
    -- Публикуем событие
    self.eventBus:Publish("LEVEL_UP", {
        fromLevel = previousLevel,
        toLevel = newLevel,
    })
end

--- Обрабатывает застревание (расширенная версия)
function EventService:HandleStuckDetected(stuckType, duration)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    -- Обновляем базовую статистику
    local newSession = SessionLogic.AddStuck(session, stuckType, duration)
    self.db:SaveCurrentSession(newSession)
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local currentZone = session.currentZone
    
    -- НОВОЕ: Обновляем почасовую статистику
    if self.sessionService then
        self.sessionService:UpdateStuckHourly()
    end
    
    -- НОВОЕ: Обновляем статистику уровня
    self.db:UpdateLevelStats(currentLevel, {
        stuckCount = 1,
    })
    
    -- НОВОЕ: Обновляем статистику зоны
    if currentZone then
        self.db:UpdateDetailedZoneStats(currentZone, {
            stuck = 1,
        })
    end
    
    -- НОВОЕ: Обновляем детальную статистику стадии
    self.db:UpdateDetailedStageStats(session.stage, "stuckByLevel", currentLevel, 1)
    if currentZone then
        self.db:UpdateDetailedStageStats(session.stage, "stuckByZone", currentZone, 1)
    end
    
    -- Публикуем событие
    self.eventBus:Publish("STUCK_DETECTED", {
        type = stuckType,
        duration = duration,
        level = currentLevel,
        zoneId = currentZone,
    })
end

--- Обрабатывает выполнение квеста (расширенная версия)
function EventService:HandleQuestTurnIn(questId, xpReward, goldReward)
    local session = self.db:GetCurrentSession()
    if not session then
        return
    end
    
    -- Обновляем базовую статистику
    local newSession = SessionLogic.AddQuest(session, questId, xpReward, goldReward)
    self.db:SaveCurrentSession(newSession)
    
    local currentLevel = self.wowApi:GetUnitLevel("player")
    local currentZone = session.currentZone
    
    -- НОВОЕ: Обновляем почасовую статистику
    if self.sessionService then
        self.sessionService:UpdateQuestsHourly()
    end
    
    -- НОВОЕ: Обновляем статистику уровня
    self.db:UpdateLevelStats(currentLevel, {
        questsCompleted = 1,
    })
    
    -- НОВОЕ: Обновляем статистику зоны
    if currentZone then
        self.db:UpdateDetailedZoneStats(currentZone, {
            quests = 1,
        })
        
        -- Обновляем детальную статистику стадии
        self.db:UpdateDetailedStageStats(session.stage, "questsByZone", currentZone, 1)
    end
    
    -- Публикуем событие
    self.eventBus:Publish("QUEST_COMPLETED", {
        questId = questId,
        xpReward = xpReward,
        goldReward = goldReward,
    })
end

--- Обрабатывает ответ /played
function EventService:HandleTimePlayedMsg(total, level)
    if self.sessionService then
        self.sessionService:HandleTimePlayedMsg(total, level)
    end
end
```

### 7. TSM Integration (опционально)

Создать [`Ports/PriceProviderPort.lua`](Ports/PriceProviderPort.lua):

```lua
--[[
    Ports/PriceProviderPort - Интерфейс для получения цен предметов
]]

local PriceProviderPort = {}

--- Получает цену предмета
--- @param itemId number ID предмета
--- @param itemLink string ссылка на предмет
--- @return table|nil цена {market, minBuyout, vendor}
function PriceProviderPort:GetItemPrice(itemId, itemLink)
    error("Method GetItemPrice must be implemented")
end

--- Проверяет доступность провайдера
--- @return boolean доступен ли провайдер
function PriceProviderPort:IsAvailable()
    error("Method IsAvailable must be implemented")
end

return PriceProviderPort
```

Создать [`Adapters/TSMPriceAdapter.lua`](Adapters/TSMPriceAdapter.lua):

```lua
--[[
    Adapters/TSMPriceAdapter - Адаптер для TSM API
]]

local TSMPriceAdapter = {}
TSMPriceAdapter.__index = TSMPriceAdapter

function TSMPriceAdapter.New(wowApi)
    local self = setmetatable({}, TSMPriceAdapter)
    self.wowApi = wowApi
    return self
end

function TSMPriceAdapter:IsAvailable()
    return TSM_API and TSM_API.GetCustomPriceValue ~= nil
end

function TSMPriceAdapter:GetItemPrice(itemId, itemLink)
    if not self:IsAvailable() then
        return nil
    end
    
    -- Получаем цену из TSM
    local marketPrice = TSM_API.GetCustomPriceValue("dbmarket", itemLink)
    local minBuyout = TSM_API.GetCustomPriceValue("dbminbuyout", itemLink)
    
    -- Fallback на vendor price
    local vendorPrice = 0
    if itemLink then
        local _, _, _, _, _, _, _, _, _, _, vendorSellPrice = self.wowApi:GetItemInfo(itemLink)
        vendorPrice = vendorSellPrice or 0
    end
    
    return {
        market = marketPrice or 0,
        minBuyout = minBuyout or 0,
        vendor = vendorPrice,
        -- Используем лучшую доступную цену
        best = marketPrice or minBuyout or vendorPrice,
    }
end

return TSMPriceAdapter
```

---

## Порядок реализации

### Фаза 1: Foundation (Критично)
1. **Расширение DatabasePort** - Добавить новые методы в порт
2. **Расширение SavedVariablesAdapter** - Реализовать новые методы
3. **Создание Core модулей** - LevelLogic, ZoneLogic, HourlyLogic, ProfessionLogic
4. **Миграция данных** - Обновить версию БД и добавить миграцию

### Фаза 2: Domain Services (Критично)
5. **Расширение StatsService** - Добавить новые методы получения статистики
6. **Расширение SessionService** - Добавить обновление детальной статистики
7. **Расширение StageService** - Добавить архивацию с деталями

### Фаза 3: Event Handling (Критично)
8. **Обновление EventService** - Добавить обработчики для детальной статистики
9. **Интеграция с существующими событиями** - Обновить существующие обработчики

### Фаза 4: UI (Критично)
10. **Обновление StatsPanelUI** - Добавить новые вкладки
11. **Обновление SlashCommandsUI** - Добавить новые команды

### Фаза 5: Polish (Средний)
12. **TSM Integration** - Добавить поддержку цен
13. **Тестирование** - Проверить все сценарии
14. **Документация** - Обновить документацию

---

## Диаграмма архитектуры

```mermaid
flowchart TB
    subgraph UI["UI Layer"]
        SP[StatsPanelUI]
        SC[SlashCommandsUI]
    end
    
    subgraph Domain["Domain Layer"]
        SS[StatsService]
        SES[SessionService]
        STS[StageService]
        ES[EventService]
    end
    
    subgraph Adapters["Adapters Layer"]
        SVA[SavedVariablesAdapter]
        WAA[WoWApiAdapter]
    end
    
    subgraph Ports["Ports Layer"]
        DP[DatabasePort]
        WAP[WoWApiPort]
    end
    
    subgraph Core["Core Layer"]
        SL[SessionLogic]
        STL[StageLogic]
        LL[LevelLogic]
        ZL[ZoneLogic]
        HL[HourlyLogic]
        PL[ProfessionLogic]
        MC[MetricsCalculator]
    end
    
    SP --> SS
    SC --> SS
    SC --> SES
    SC --> STS
    
    SS --> DP
    SES --> DP
    STS --> DP
    ES --> DP
    
    SS --> LL
    SS --> ZL
    SS --> HL
    SS --> PL
    SS --> MC
    
    SES --> SL
    SES --> HL
    STS --> STL
    
    ES --> SES
    ES --> WAP
    
    SVA --> DP
    WAA --> WAP
    
    SVA -.implements.-> DP
    WAA -.implements.-> WAP
```

---

## Проверка Clean Architecture

| Принцип | Реализация |
|---------|------------|
| **Core чистый** | Все новые функции в Core не имеют side effects |
| **Порты определяют контракты** | DatabasePort расширен новыми методами |
| **Адаптеры реализуют хранение** | SavedVariablesAdapter реализует все новые методы |
| **Домен координирует** | Сервисы используют Core и Ports |
| **UI только отображает** | StatsPanelUI получает данные из StatsService |

---

## Риски и решения

| Риск | Вероятность | Решение |
|------|-------------|---------|
| Размер SavedVariables | Средняя | Ограничить историю, добавить очистку старых данных |
| Производительность | Низкая | Использовать batch updates, не сохранять на каждое событие |
| Обратная совместимость | Средняя | Миграция данных при обновлении версии БД |
| Сложность тестирования | Низкая | Core функции чистые, легко тестировать |

---

## Заключение

Этот план обеспечивает восстановление всего утраченного функционала с сохранением чистоты Clean Architecture:

1. **Core** остается чистым с чистыми функциями
2. **Ports** четко определяют контракты
3. **Adapters** изолируют детали хранения
4. **Domain** координирует бизнес-логику
5. **UI** только отображает данные

Все изменения следуют принципам SOLID и позволяют легко тестировать код.
