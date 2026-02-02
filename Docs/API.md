# API Documentation TitanPerformance V7 (Рефакторинг)

## Обзор

После рефакторинга API разделен на слои. Этот документ описывает публичные интерфейсы каждого слоя.

## Содержание

1. [Core API](#core-api) — Чистые функции
2. [Domain API](#domain-api) — Сервисы
3. [UI API](#ui-api) — Интерфейс
4. [Integration API](#integration-api) — Доступ к компонентам

---

## Core API

### Constants

```lua
local Constants = require("Core.Constants")

-- Версии
Constants.VERSION.DB           -- number: версия базы данных
Constants.VERSION.ADDON        -- string: версия аддона

-- Стадии
Constants.STAGES.LEVELING      -- table: определение стадии
Constants.STAGE_LIST           -- table: массив всех стадий

-- Игровые константы
Constants.GAME.MAX_LEVEL_DEFAULT
Constants.GAME.COPPER_PER_GOLD
Constants.GAME.SECONDS_PER_HOUR

-- Интервалы
Constants.INTERVALS.SESSION_UPDATE
Constants.INTERVALS.STUCK_CHECK

-- Функции
Constants.IsValidStage(stage)              -- boolean
Constants.IsStageTracked(stage)            -- boolean
Constants.GetStageMetrics(stage)           -- table
Constants.IsMainProfession(name)           -- boolean
Constants.CopperToGold(copper)             -- number
Constants.GoldToCopper(gold)               -- number
```

### MetricsCalculator

```lua
local MetricsCalculator = require("Core.MetricsCalculator")

-- Расчет "в час"
MetricsCalculator.CalculateGPH(copper, durationSeconds)     -- number
MetricsCalculator.CalculateXPH(xp, durationSeconds)         -- number
MetricsCalculator.CalculateMPH(mobs, durationSeconds)       -- number
MetricsCalculator.CalculateQPH(quests, durationSeconds)     -- number

-- Золото
MetricsCalculator.CalculateLootValue(itemPrice, count)      -- number
MetricsCalculator.CalculateGoldChange(startGold, currentGold, tradingWindows)  -- table

-- Время
MetricsCalculator.CalculateTotalTime(startTime, totalTime, currentTime)  -- number
MetricsCalculator.CalculateEffectiveTime(totalTime, afkTime)             -- number

-- Прогресс
MetricsCalculator.CalculateLevelProgress(currentXP, maxXP)  -- number (0-100)
MetricsCalculator.CalculateXPToLevel(currentXP, maxXP)      -- number
MetricsCalculator.CalculateLevelETA(xpRemaining, xph)       -- number|nil

-- Эффективность
MetricsCalculator.CalculateGoldPerMob(totalGold, mobsKilled)  -- number
MetricsCalculator.CalculateXPPerMob(totalXP, mobsKilled)      -- number
MetricsCalculator.CalculateDeathsPerHour(deaths, duration)    -- number

-- Агрегация
MetricsCalculator.AggregateDailyData(dailyData, days)       -- table
MetricsCalculator.GetTopZones(zoneStats, metric, limit)     -- table
```

### SessionLogic

```lua
local SessionLogic = require("Core.SessionLogic")

-- Создание и управление
SessionLogic.CreateNewSession(stage, currentTime, playerData)   -- table
SessionLogic.ResumeSession(session, currentTime)                -- table
SessionLogic.PauseSession(session, currentTime)                 -- table

-- Обновление
SessionLogic.UpdateXP(session, currentXP, maxXP)                -- table
SessionLogic.UpdateGold(session, currentGold, isTrading)        -- table
SessionLogic.AddMobKill(session, mobName, zoneId)               -- table
SessionLogic.AddQuest(session, questId, xpReward, goldReward)   -- table
SessionLogic.AddDeath(session, killer, zoneId)                  -- table
SessionLogic.AddStuck(session, stuckType, duration)             -- table
SessionLogic.AddLootValue(session, value)                       -- table
SessionLogic.UpdateZone(session, zoneId, zoneName)              -- table
SessionLogic.AddZoneTime(session, zoneId, timeSpent)            -- table

-- Проверки
SessionLogic.ShouldArchive(session, currentDate)                -- boolean
SessionLogic.IsActive(session)                                  -- boolean
SessionLogic.IsPaused(session)                                  -- boolean

-- Вспомогательные
SessionLogic.CopySession(session)                               -- table
SessionLogic.GetSummary(session, currentTime)                   -- table
SessionLogic.CountZones(session)                                -- number
```

### StageLogic

```lua
local StageLogic = require("Core.StageLogic")

-- Информация о стадиях
StageLogic.IsValidStage(stage)                                  -- boolean
StageLogic.GetAllStages()                                       -- table
StageLogic.GetStageInfo(stage)                                  -- table
StageLogic.IsTracked(stage)                                     -- boolean
StageLogic.GetMetrics(stage)                                    -- table

-- Авто-переключение
StageLogic.CheckAutoSwitch(currentStage, playerLevel, maxLevel, professions, autoEnabled)  -- table
StageLogic.AreAllProfessionsMaxed(professions, maxLevel)        -- boolean
StageLogic.GetMaxProfessionSkill(playerLevel)                   -- number

-- Переключение
StageLogic.CreateStageTransition(fromStage, toStage, force)     -- table
StageLogic.CanSwitchToStage(targetStage, playerLevel, maxLevel) -- table

-- Статистика
StageLogic.CreateEmptyStats(stage)                              -- table
StageLogic.UpdateStats(stats, session)                          -- table

-- Вспомогательные
StageLogic.GetRecommendedStage(playerLevel, maxLevel, professions)  -- string
StageLogic.CompareStages(stageA, stageB)                        -- boolean
```

### StuckDetector

```lua
local StuckDetector = require("Core.StuckDetector")

-- Состояние
StuckDetector.CreateState()                                     -- table
StuckDetector.CopyState(state)                                  -- table
StuckDetector.Reset()                                           -- table

-- Обновление
StuckDetector.Update(state, posX, posY, speed, currentTime)     -- table
StuckDetector.UpdateVariantA(state, posX, posY, speed, deltaTime)   -- table
StuckDetector.UpdateVariantB(state, posX, posY, speed, deltaTime)   -- table

-- Проверки
StuckDetector.IsStuck(state)                                    -- boolean
StuckDetector.GetStuckType(state)                               -- string|nil
StuckDetector.GetTimeUntilStuck(state)                          -- table

-- Конфигурация
StuckDetector.SetThresholdsA(time, distance)
StuckDetector.SetThresholdsB(time)
StuckDetector.GetThresholds()                                   -- table
```

### Formatters

```lua
local Formatters = require("Core.Formatters")

-- Числа
Formatters.FormatNumber(number)                                 -- string
Formatters.FormatDecimal(number, decimals)                      -- string
Formatters.FormatPercent(value, useSign)                        -- string

-- Время
Formatters.FormatDuration(seconds)                              -- string
Formatters.FormatDurationCompact(seconds)                       -- string
Formatters.FormatDurationShort(seconds)                         -- string
Formatters.FormatDate(timestamp, format)                        -- string
Formatters.FormatTime(timestamp, format)                        -- string
Formatters.FormatDateTime(timestamp)                            -- string

-- Золото
Formatters.FormatGold(copper, colored)                          -- string
Formatters.FormatGoldCompact(copper, decimals)                  -- string
Formatters.FormatGoldInt(copper)                                -- string

-- Метрики
Formatters.FormatPerHour(value, unit)                           -- string
Formatters.FormatRatio(numerator, denominator, unit)            -- string

-- Текст
Formatters.Colorize(text, color)                                -- string
Formatters.FormatStageName(stage)                               -- string
Formatters.FormatSessionStatus(status, colored)                 -- string
Formatters.CreateProgressBar(current, max, width, filled, empty) -- string
```

### Utils

```lua
local Utils = require("Core.Utils")

-- Безопасный вызов
Utils.SafeCall(func, ...)                                       -- boolean, any
Utils.SafeCallWithDefault(func, default, ...)                   -- any

-- Таблицы
Utils.ShallowCopy(tbl)                                          -- table
Utils.DeepCopy(tbl, seen)                                       -- table
Utils.Merge(base, override)                                     -- table
Utils.DeepMerge(base, override)                                 -- table
Utils.IsTableEmpty(tbl)                                         -- boolean
Utils.TableCount(tbl)                                           -- number
Utils.Filter(tbl, predicate)                                    -- table
Utils.Map(tbl, transform)                                       -- table
Utils.SortByValue(tbl, comparator)                              -- table

-- Строки
Utils.Split(str, delimiter)                                     -- table
Utils.Trim(str)                                                 -- string
Utils.StartsWith(str, prefix)                                   -- boolean
Utils.EndsWith(str, suffix)                                     -- boolean
Utils.ExtractNumber(str)                                        -- number|nil

-- Валидация
Utils.AssertNotNil(value, name)                                 -- any
Utils.AssertNumber(value, name)                                 -- number
Utils.AssertString(value, name)                                 -- string
Utils.AssertTable(value, name)                                  -- table
Utils.AssertFunction(value, name)                               -- function

-- Математика
Utils.Clamp(value, min, max)                                    -- number
Utils.Lerp(a, b, t)                                             -- number
Utils.Round(value)                                              -- number
Utils.RoundTo(value, decimals)                                  -- number
```

---

## Domain API

### SessionService

```lua
local sessionService = TitanPerformanceV7.GetService("session")

-- Управление сессией
sessionService:CreateNewSession(stage)                          -- table
sessionService:GetCurrentSession()                              -- table|nil
sessionService:ArchiveSession(session)                          -- boolean

-- Обновление данных
sessionService:AddXP(amount)                                    -- boolean
sessionService:AddGold(amount, source)                          -- boolean
sessionService:AddMobKill(mobName, zoneId)                      -- boolean
sessionService:AddQuest(questId, xpReward, goldReward)          -- boolean
sessionService:AddDeath(deathInfo)                              -- boolean
sessionService:AddStuck(stuckType, duration)                    -- boolean
sessionService:AddLootValue(value)                              -- boolean
sessionService:UpdateZone(zoneId, zoneName)                     -- boolean

-- Состояние
sessionService:IsActive()                                       -- boolean
sessionService:IsPaused()                                       -- boolean
sessionService:Pause()                                          -- boolean
sessionService:Resume()                                         -- boolean
```

### StageService

```lua
local stageService = TitanPerformanceV7.GetService("stage")

-- Управление стадиями
stageService:GetCurrentStage()                                  -- string
stageService:SetStage(newStage, force)                          -- boolean
stageService:CanSwitchToStage(targetStage)                      -- table

-- Авто-переключение
stageService:CheckAutoSwitch()                                  -- table
stageService:StartAutoDetection()                               -- boolean
stageService:StopAutoDetection()                                -- boolean
stageService:IsAutoDetectionEnabled()                           -- boolean

-- Информация
stageService:GetAvailableStages()                               -- table
stageService:GetStageInfo(stage)                                -- table
stageService:IsValidStage(stage)                                -- boolean
```

### EventService

```lua
local eventService = TitanPerformanceV7.GetService("event")

-- События обрабатываются автоматически
-- Доступны через EventBus:
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")
eventBus:Subscribe("MOB_KILLED", handler)
```

### StuckService

```lua
local stuckService = TitanPerformanceV7.GetService("stuck")

-- Состояние
stuckService:IsStuck()                                          -- boolean
stuckService:GetStuckType()                                     -- string|nil
stuckService:GetStuckDuration()                                 -- number

-- Управление
stuckService:Reset()                                            -- boolean
stuckService:StartTimers()                                      -- boolean
stuckService:StopTimers()                                       -- boolean
```

### StatsService

```lua
local statsService = TitanPerformanceV7.GetService("stats")

-- Сессия
statsService:GetSessionSummary()                                -- table|nil
statsService:GetSessionStats()                                  -- table|nil

-- Дневная статистика
statsService:GetDailyStats(dateKey)                             -- table|nil
statsService:GetTodayStats()                                    -- table|nil
statsService:GetDailyList(limit)                                -- table

-- Стадии
statsService:GetStageStats(stage)                               -- table|nil
statsService:GetAllStageStats()                                 -- table

-- Зоны
statsService:GetZoneStats(zoneId)                               -- table|nil
statsService:GetTopZones(metric, limit)                         -- table

-- Уровни
statsService:GetLevelStats(level)                               -- table|nil
statsService:GetLevelProgress()                                 -- table

-- Профессии
statsService:GetProfessionProgress(professionName)              -- table|nil
statsService:GetAllProfessionProgress()                         -- table

-- Почасовая статистика
statsService:GetHourlyStats(dateKey, hour)                      -- table|nil
statsService:GetAllHourlyStats(dateKey)                         -- table

-- /played статистика
statsService:GetPlayedStats()                                   -- table|nil

-- Сводка
statsService:GetOverallSummary()                                -- table

-- Новые методы V7
statsService:GetDetailedZoneStats(zoneId)                       -- table|nil
statsService:GetSubZoneStats(zoneId, subZoneName)               -- table|nil
statsService:GetLevelXPH(level)                                 -- number
statsService:GetLevelKPM(level)                                 -- number
```

### Новые Core модули API

#### LevelLogic

```lua
local LevelLogic = require("Core.LevelLogic")

-- Создание
LevelLogic.CreateLevelStats(level, data)                        -- table

-- Обновление
LevelLogic.UpdateLevelStats(existing, delta)                    -- table
LevelLogic.MergeZones(existing, delta)                          -- table
LevelLogic.AddZoneTime(levelStats, zoneId, time)                -- table

-- Расчеты
LevelLogic.CalculateLevelXPH(levelStats)                        -- number
LevelLogic.CalculateLevelKPM(levelStats)                        -- number
LevelLogic.CalculateLevelQPH(levelStats)                        -- number
```

#### ZoneLogic

```lua
local ZoneLogic = require("Core.ZoneLogic")

-- Создание
ZoneLogic.CreateZoneStats(zoneId, zoneName)                     -- table
ZoneLogic.CreateSubZoneStats(subZoneName, data)                 -- table

-- Обновление
ZoneLogic.UpdateZoneStats(existing, delta)                      -- table
ZoneLogic.MergeSubZones(existing, delta)                        -- table

-- Работа с подзонами
ZoneLogic.AddSubZoneTime(zoneStats, subZoneName, time)          -- table
ZoneLogic.AddSubZoneDeath(zoneStats, subZoneName)               -- table
ZoneLogic.AddSubZoneMobKill(zoneStats, subZoneName)             -- table
```

#### ProfessionLogic

```lua
local ProfessionLogic = require("Core.ProfessionLogic")

-- Создание
ProfessionLogic.CreateSkillRecord(skill, maxRank, timestamp)    -- table
ProfessionLogic.CreateProfessionProgress(name, data)            -- table

-- Обновление
ProfessionLogic.AddMilestone(progress, skill, maxRank, ts)      -- table
ProfessionLogic.UpdateCurrentSkill(progress, skill, maxSkill)   -- table
ProfessionLogic.RemoveMilestone(progress, skill)                -- table

-- Анализ
ProfessionLogic.GetLatestMilestone(progress)                    -- table|nil
ProfessionLogic.GetMilestoneAt(progress, skill)                 -- table|nil
ProfessionLogic.CalculateProgressPercent(progress)              -- number
```

#### HourlyLogic

```lua
local HourlyLogic = require("Core.HourlyLogic")

-- Создание
HourlyLogic.CreateHourlyStats(hour, data)                       -- table

-- Обновление
HourlyLogic.UpdateHourlyStats(existing, delta)                  -- table
HourlyLogic.MarkLevelUp(hourlyStats, newLevel)                  -- table

-- Стадии
HourlyLogic.STAGES.LEVELING                                     -- "LEVELING"
HourlyLogic.STAGES.DUNGEON                                      -- "DUNGEON"
HourlyLogic.STAGES.RAID                                         -- "RAID"
HourlyLogic.STAGES.PVP                                          -- "PVP"
HourlyLogic.STAGES.IDLE                                         -- "IDLE"
HourlyLogic.STAGES.TRAVEL                                       -- "TRAVEL"
```

---

## UI API

### StatsPanelUI

```lua
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")

-- Управление окном
statsPanel:Show()                                               -- boolean
statsPanel:Hide()                                               -- boolean
statsPanel:Toggle()                                             -- boolean
statsPanel:IsVisible()                                          -- boolean

-- Вкладки
statsPanel:SwitchTab(tabName)                                   -- boolean
statsPanel:GetCurrentTab()                                      -- string
statsPanel:GetAvailableTabs()                                   -- table

-- Обновление
statsPanel:Update()                                             -- boolean
statsPanel:StartUpdateTimer()                                   -- boolean
statsPanel:StopUpdateTimer()                                    -- boolean
```

### StatusIndicatorUI

```lua
local indicator = TitanPerformanceV7.GetUI("statusIndicator")

-- Управление
indicator:Show()                                                -- boolean
indicator:Hide()                                                -- boolean
indicator:Toggle()                                              -- boolean
indicator:IsVisible()                                           -- boolean

-- Позиция
indicator:SetPosition(x, y)                                     -- boolean
indicator:GetPosition()                                         -- table
indicator:ResetPosition()                                       -- boolean
```

### SlashCommandsUI

```lua
local slash = TitanPerformanceV7.GetUI("slashCommands")

-- Команды регистрируются автоматически
-- Доступны в игре:
-- /tp status
-- /tp stats
-- /tp stage
-- /tp daily
-- /tp events
-- /tp levels
-- /tp zones
-- /tp stuck
-- /tp indicator
-- /tp hourly          -- Новая команда V7
-- /tp professions     -- Новая команда V7
-- /tp mobs            -- Новая команда V7
-- /tp played          -- Новая команда V7
-- /tp reset
-- /tp help
```

### TSMPriceAdapter (Новый в V7)

```lua
local tsmPrice = TitanPerformanceV7.GetAdapter("tsmPrice")

-- Получение цены предмета
tsmPrice:GetItemPrice(itemLink)                                 -- number (copper)

-- Проверка доступности TSM
tsmPrice:CheckTSM()                                             -- boolean
tsmPrice.hasTSM                                                 -- boolean (property)

-- Источники цен (приоритет)
-- 1. TSM DBMinBuyout
-- 2. TSM DBMarket
-- 3. TSM DBHistorical
-- 4. Vendor price (fallback)
```

---

## Integration API

### Доступ к компонентам

```lua
-- Получить сервис
local session = TitanPerformanceV7.GetService("session")
local stage = TitanPerformanceV7.GetService("stage")
local event = TitanPerformanceV7.GetService("event")
local stuck = TitanPerformanceV7.GetService("stuck")
local stats = TitanPerformanceV7.GetService("stats")

-- Получить адаптер
local db = TitanPerformanceV7.GetAdapter("database")
local wowApi = TitanPerformanceV7.GetAdapter("wowApi")
local time = TitanPerformanceV7.GetAdapter("time")
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")
local logger = TitanPerformanceV7.GetAdapter("logger")
local tsmPrice = TitanPerformanceV7.GetAdapter("tsmPrice")  -- Новый в V7

-- Получить UI
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")
local statusIndicator = TitanPerformanceV7.GetUI("statusIndicator")
local slashCommands = TitanPerformanceV7.GetUI("slashCommands")
```

### Bootstrap

```lua
local bootstrap = TitanPerformanceV7.Bootstrap

-- Доступ к компонентам
bootstrap.adapters    -- таблица адаптеров
bootstrap.services    -- таблица сервисов
bootstrap.ui          -- таблица UI

-- Методы жизненного цикла
bootstrap:CreateAdapters()
bootstrap:CreateServices()
bootstrap:CreateUI()
bootstrap:InitAdapters()
bootstrap:InitServices()
bootstrap:InitUI()
```

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры
- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектура
- [PORTS.md](PORTS.md) — Описание портов
- [MIGRATION.md](MIGRATION.md) — Миграция со старой архитектуры
- [TESTING.md](TESTING.md) — Руководство по тестированию
