# Руководство по миграции TitanPerformance V6 → V7

Это руководство поможет перейти с версии V6 на V7 restoration.

## Содержание

1. [Обзор изменений](#обзор-изменений)
2. [Breaking Changes](#breaking-changes)
3. [Миграция данных](#миграция-данных)
4. [Изменения в структуре данных](#изменения-в-структуре-данных)
5. [Обновление кода](#обновление-кода)
6. [Часто задаваемые вопросы](#часто-задаваемые-вопросы)

---

## Обзор изменений

### Что нового в V7

- **4 новых Core модуля**: LevelLogic, ZoneLogic, ProfessionLogic, HourlyLogic
- **Расширенная статистика**: levelStats, zoneStats с подзонами, professionProgress
- **Почасовая статистика**: Отслеживание по часам (0-23)
- **TSM интеграция**: Автоматический расчет стоимости добычи
- **Новые команды**: `/tp hourly`, `/tp professions`, `/tp mobs`, `/tp played`
- **Расширенная панель статистики**: 8 вкладок вместо 5

### Архитектурные изменения

```
V6 (Legacy)                          V7 (Restoration)
─────────────────────────────────    ─────────────────────────────────
Modules/                             Core/ (9 модулей)
  - Integration.lua                    - Constants.lua
  - Database.lua                       - Utils.lua
  - Session.lua                        - Formatters.lua
  - EventTracker.lua                   - MetricsCalculator.lua
  - StageManager.lua                   - SessionLogic.lua
  - Metrics.lua                        - StageLogic.lua
  - DailyArchive.lua                   - StuckDetector.lua
  - StatsPanel.lua                     - LevelLogic.lua (NEW)
  - StatusIndicator.lua                - ZoneLogic.lua (NEW)
  - SlashCommands.lua                  - ProfessionLogic.lua (NEW)
                                       - HourlyLogic.lua (NEW)
                                     
                                     Ports/ (5 портов)
                                       - DatabasePort.lua (расширен)
                                       - WoWApiPort.lua
                                       - TimePort.lua
                                       - EventBusPort.lua
                                       - LoggerPort.lua
                                     
                                     Adapters/ (6 адаптеров)
                                       - SavedVariablesAdapter.lua (расширен)
                                       - WoWApiAdapter.lua
                                       - SystemTimeAdapter.lua
                                       - PrintLoggerAdapter.lua
                                       - EventBusAdapter.lua
                                       - TSMPriceAdapter.lua (NEW)
                                     
                                     Domain/ (5 сервисов)
                                       - SessionService.lua (расширен)
                                       - StageService.lua
                                       - EventService.lua
                                       - StuckService.lua
                                       - StatsService.lua (расширен)
                                     
                                     UI/ (3 модуля)
                                       - StatsPanelUI.lua (расширен)
                                       - StatusIndicatorUI.lua
                                       - SlashCommandsUI.lua (расширен)
```

---

## Breaking Changes

### 1. Изменение глобальной переменной базы данных

**V6:**
```lua
TitanPerformanceDB  -- Глобальная переменная
```

**V7:**
```lua
TitanPerfDB  -- Новое имя глобальной переменной
```

**Миграция:** Данные автоматически мигрируются при первом запуске V7.

---

### 2. Изменение структуры персонажа

**V6:**
```lua
TitanPerformanceDB["Player - Realm"] = {
    currentSession = { ... },
    daily = { ... },
    events = { ... },
    -- character не было отдельной структуры
}
```

**V7:**
```lua
TitanPerfDB["Player - Realm"] = {
    character = {          -- NEW
        name = "Player",
        realm = "Realm",
        firstSeen = timestamp,
        played = {         -- NEW
            total = 0,
            level = 0,
            lastChecked = 0,
        },
    },
    currentSession = { ... },
    daily = { ... },
    events = { ... },
    levelStats = { ... },  -- NEW
    zoneStats = { ... },   -- NEW
    professionProgress = { ... },  -- NEW
    statsByStage = { ... },  -- Расширен
}
```

---

### 3. Изменение API доступа

**V6:**
```lua
-- Прямой доступ к модулям
TitanPerformance.GetModule("Session")
TitanPerformance.GetModule("Database")
```

**V7:**
```lua
-- Доступ через Bootstrap
TitanPerformanceV7.GetService("session")
TitanPerformanceV7.GetAdapter("database")
TitanPerformanceV7.GetUI("statsPanel")
```

---

### 4. Новые поля в сессии

**V7 добавляет:**
```lua
session = {
    -- Существующие поля
    stage = "LEVELING",
    startTime = timestamp,
    -- ...
    
    -- NEW поля V7
    totalXP = 0,              -- Общий XP (не сбрасывается при level up)
    hourlyXPBaseline = 0,     -- Для расчета XPH
    lastRecordedXP = 0,       -- Последнее значение XP
}
```

---

## Миграция данных

### Автоматическая миграция

При первом запуске V7 выполняется автоматическая миграция:

```lua
-- SavedVariablesAdapter:Migrate()
function SavedVariablesAdapter:Migrate(fromVersion, toVersion)
    if fromVersion < 7 then
        -- 1. Создание character структуры
        -- 2. Инициализация played времени
        -- 3. Создание levelStats
        -- 4. Создание zoneStats
        -- 5. Создание professionProgress
        -- 6. Расширение statsByStage
    end
end
```

### Ручная миграция (если автоматическая не сработала)

```lua
-- Сохранить старые данные
local oldData = TitanPerformanceDB

-- Создать новую структуру
TitanPerfDB = {
    config = {
        version = 7,
        currentStage = oldData.config and oldData.config.currentStage or "LEVELING",
        autoStage = oldData.config and oldData.config.autoStage or true,
    },
}

-- Мигрировать данные персонажей
for charKey, charData in pairs(oldData) do
    if charKey ~= "config" then
        TitanPerfDB[charKey] = {
            character = {
                name = charKey:match("^(.-) %-"),
                realm = charKey:match("%- (.+)$"),
                firstSeen = time(),
                played = { total = 0, level = 0, lastChecked = 0 },
            },
            currentSession = charData.currentSession,
            daily = charData.daily or {},
            events = charData.events or {},
            levelStats = {},
            zoneStats = {},
            professionProgress = {},
            statsByStage = charData.statsByStage or {},
        }
    end
end
```

---

## Изменения в структуре данных

### Новые структуры

#### 1. levelStats

```lua
-- V7 NEW
levelStats = {
    [24] = {
        level = 24,
        duration = 7200,
        xpGained = 35000,
        mobsKilled = 120,
        questsCompleted = 12,
        deaths = 1,
        stuckCount = 0,
        zones = {
            [1411] = 3600,
            [1412] = 3600,
        },
    },
}
```

#### 2. zoneStats с подзонами

```lua
-- V7 NEW
zoneStats = {
    [1411] = {
        zoneId = 1411,
        name = "Durotar",
        time = 7200,
        deaths = 2,
        stuck = 1,
        mobsKilled = 150,
        quests = 10,
        goldGained = 50000,
        subZones = {              -- NEW
            ["Valley of Trials"] = {
                time = 1800,
                deaths = 0,
                mobsKilled = 20,
            },
        },
    },
}
```

#### 3. professionProgress

```lua
-- V7 NEW
professionProgress = {
    ["Mining"] = {
        name = "Mining",
        milestones = {
            [75] = { skill = 75, maxRank = 150, timestamp = 1706790000 },
            [150] = { skill = 150, maxRank = 225, timestamp = 1706800000 },
        },
        currentSkill = 150,
        maxSkill = 225,
    },
}
```

#### 4. hourly статистика

```lua
-- V7 NEW (внутри daily)
daily["2026-02-01"] = {
    -- ... существующие поля
    hourly = {
        [10] = {
            hour = 10,
            time = 3600,
            level = 24,
            xp = 15000,
            gold = 25000,
            mobs = 50,
            deaths = 0,
            stuck = 0,
            stage = "LEVELING",
            hadLevelUp = true,
            levelUpTo = 25,
        },
    },
}
```

#### 5. played статистика

```lua
-- V7 NEW
character.played = {
    total = 302400,      -- Общее /played
    level = 8100,        -- /played на текущем уровне
    lastChecked = 1706793600,
}
```

---

### Расширенные структуры

#### statsByStage (расширен)

```lua
-- V6
statsByStage.LEVELING = {
    totalTime = 86400,
    totalDeaths = 5,
    totalMobs = 1000,
    totalQuests = 50,
    totalStuck = 10,
    totalXP = 500000,
    avgXpPerHour = 20000,
    levelTime = {},
}

-- V7 (добавлены поля)
statsByStage.LEVELING = {
    -- Существующие поля
    totalTime = 86400,
    totalDeaths = 5,
    -- ...
    
    -- NEW поля V7
    deathsByLevel = { [24] = 2, [25] = 3 },
    stuckByLevel = { [24] = 1, [25] = 4 },
    deathsByZone = { [1411] = 2, [1412] = 3 },
    stuckByZone = { [1411] = 1, [1412] = 4 },
    mobsByZone = { [1411] = 500, [1412] = 500 },
    questsByZone = { [1411] = 25, [1412] = 25 },
    xpByZone = { [1411] = 250000, [1412] = 250000 },
    goldByZone = { [1411] = 25000, [1412] = 25000 },
}
```

---

## Обновление кода

### Доступ к сервисам

**V6:**
```lua
local session = TitanPerformance.GetModule("Session")
local db = TitanPerformance.GetModule("Database")
```

**V7:**
```lua
local session = TitanPerformanceV7.GetService("session")
local db = TitanPerformanceV7.GetAdapter("database")
local stats = TitanPerformanceV7.GetService("stats")
```

### Доступ к данным

**V6:**
```lua
local charData = TitanPerformanceDB["Player - Realm"]
local session = charData.currentSession
```

**V7:**
```lua
local db = TitanPerformanceV7.GetAdapter("database")
local session = db:GetCurrentSession()
local charData = db:GetCharData()
```

### Новые методы

```lua
local db = TitanPerformanceV7.GetAdapter("database")
local stats = TitanPerformanceV7.GetService("stats")

-- Статистика уровней
local levelStats = db:GetLevelStats(25)
local allLevelStats = db:GetAllLevelStats()

-- Статистика зон
local zoneStats = db:GetDetailedZoneStats(1411)
local subZoneStats = db:GetSubZoneStats(1411, "Valley of Trials")

-- Прогресс профессий
local profProgress = db:GetProfessionProgress("Mining")
local allProfessions = db:GetAllProfessionProgress()

-- Почасовая статистика
local hourly = db:GetHourlyStats("2026-02-01", 14)
local allHourly = db:GetAllHourlyStats("2026-02-01")

-- /played
local played = stats:GetPlayedStats()
```

---

## Часто задаваемые вопросы

### Q: Сохранятся ли мои старые данные?

**A:** Да, данные автоматически мигрируют при первом запуске V7. Создается резервная копия.

### Q: Могу ли я использовать V6 и V7 одновременно?

**A:** Нет, они используют разные глобальные переменные (`TitanPerformanceDB` vs `TitanPerfDB`).

### Q: Что делать, если миграция не сработала?

**A:** 
1. Выйдите из игры
2. Сделайте резервную копию `WTF/Account/YourAccount/SavedVariables/TitanPerformance.lua`
3. Удалите `TitanPerfDB` из файла
4. Запустите игру снова

### Q: Как отключить новые функции?

**A:** Новые функции не могут быть отключены, но они не влияют на производительность.

### Q: Работает ли TSM интеграция без TSM?

**A:** Да, используется цена торговца (vendor price) как fallback.

### Q: Как очистить статистику?

**A:** Используйте команду `/tp reset`:
- `/tp reset session` - Сбросить текущую сессию
- `/tp reset daily` - Сбросить дневную статистику
- `/tp reset all` - Сбросить все данные

### Q: Где хранятся данные?

**A:** В `WTF/Account/YourAccount/SavedVariables/TitanPerformance.lua`

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры V7
- [NEW_FEATURES.md](NEW_FEATURES.md) — Новые функции V7
- [DATA_STRUCTURE.md](DATA_STRUCTURE.md) — Структуры данных
- [API.md](API.md) — Документация API
