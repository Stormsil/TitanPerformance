# Структура данных TitanPerformance V7

Подробное описание всех структур данных, используемых аддоном в новой архитектуре.

## Содержание

1. [Глобальная структура](#глобальная-структура)
2. [Конфигурация](#конфигурация)
3. [Данные персонажа](#данные-персонажа)
4. [Сессия](#сессия)
5. [Персонаж (характеристики)](#персонаж-характеристики)
6. [Дневная статистика](#дневная-статистика)
7. [События](#события)
8. [Статистика по стадиям](#статистика-по-стадиям)
9. [Статистика по зонам](#статистика-по-зонам)
10. [Детальная статистика по уровням](#детальная-статистика-по-уровням)
11. [Прогресс профессий](#прогресс-профессий)
12. [Почасовая статистика](#почасовая-статистика)
13. [Доступ через DatabasePort](#доступ-через-databaseport)

---

## Глобальная структура

```lua
TitanPerfDB = {
    -- Глобальная конфигурация аддона
    config = { ... },
    
    -- Данные персонажей (ключ: "Имя - Сервер")
    ["PlayerName - RealmName"] = { ... },
    ["AltName - RealmName"] = { ... },
}
```

---

## Конфигурация

```lua
TitanPerfDB.config = {
    -- Версия базы данных (для миграций)
    version = 7,
    
    -- Текущая стадия игры
    currentStage = "LEVELING",  -- "LEVELING" | "PROFESSIONS" | "FARMING" | "IDLE"
    
    -- Автоматическое переключение стадий
    autoStage = true,  -- boolean
}
```

### Доступ через DatabasePort

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Получение
local currentStage = db:GetConfig("currentStage", "LEVELING")
local autoStage = db:GetConfig("autoStage", true)

-- Установка
db:SetConfig("currentStage", "FARMING")
db:SetConfig("autoStage", false)
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `version` | number | Версия схемы базы данных |
| `currentStage` | string | Текущая игровая стадия |
| `autoStage` | boolean | Авто-переключение стадий включено |

---

## Данные персонажа

```lua
TitanPerfDB["PlayerName - RealmName"] = {
    -- Общая информация о персонаже
    character = { ... },
    
    -- Текущая активная сессия
    currentSession = { ... },
    
    -- Дневная статистика (ключ: "YYYY-MM-DD")
    daily = {
        ["2026-02-01"] = { ... },
        ["2026-02-02"] = { ... },
    },
    
    -- Журнал событий
    events = { ... },
    
    -- Статистика по стадиям
    statsByStage = { ... },
}
```

### Доступ через DatabasePort

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Получение данных персонажа
local charData = db:GetCharData()

-- Получение дневной статистики
local today = db:GetOrCreateDaily("2026-02-01")

-- Получение статистики стадии
local levelStats = db:GetStageStats("LEVELING")
```

---

## Сессия

Текущая игровая сессия. Обновляется в реальном времени.

```lua
currentSession = {
    -- === Идентификация ===
    stage = "LEVELING",           -- Текущая стадия
    status = "active",            -- "active" | "paused"
    
    -- === Время ===
    startTime = 1706793600,       -- Unix timestamp начала сессии
    loginTime = 1706797200,       -- Unix timestamp входа (для расчета времени)
    totalTime = 3600,             -- Общее время сессии в секундах
    currentDate = "2026-02-01",   -- Дата сессии
    
    -- === Уровень и XP ===
    startLevel = 25,              -- Уровень при старте сессии
    startXP = 5000,               -- XP при старте (текущего уровня)
    gainedXP = 3000,              -- Полученный XP (сбрасывается при level up)
    totalXP = 15000,              -- Общий XP (не сбрасывается)
    hourlyXPBaseline = 0,         -- Базовый XP для почасового расчета
    lastRecordedXP = 8000,        -- Последнее записанное значение XP
    
    -- === Золото ===
    startGold = 100000,           -- Золото при старте (в меди)
    gainedGold = 50000,           -- Полученное золото (в меди)
    lootedValue = 25000,          -- Стоимость добычи (в меди)
    tradingWindows = {},          -- Окна торговли для фильтрации
    
    -- === Профессии ===
    startProfessions = {
        ["Mining"] = 75,
        ["Blacksmithing"] = 50,
    },
    professionPoints = {},        -- Накопленные очки профессий
    
    -- === Прогресс ===
    mobsKilled = 50,              -- Убито мобов
    questsCompleted = 5,          -- Завершено квестов
    deaths = 0,                   -- Смертей
    stuckCount = 2,               -- Застреваний
    
    -- === Зона ===
    currentZone = 1411,           -- ID текущей зоны (C_Map)
    zoneEnterTime = 1706797200,   -- Время входа в зону
    
    -- === Детали убийств ===
    killedMobs = {
        ["Wolf"] = 20,
        ["Bear"] = 15,
        ["Bandit"] = 15,
    },
    
    -- === Зоны ===
    zones = {
        [1411] = {
            name = "Durotar",
            time = 3600,
            mobs = 50,
            deaths = 0,
        },
    },
}
```

### Доступ через SessionService

```lua
local sessionService = TitanPerformanceV7.GetService("session")
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение текущей сессии
local session = sessionService:GetCurrentSession()

-- Получение сводки (с рассчитанными метриками)
local summary = statsService:GetSessionSummary()
-- summary содержит: stage, status, duration, xp, xph, gold, gph, mobs, mph, etc.
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `stage` | string | Текущая стадия игры |
| `status` | string | Статус сессии |
| `startTime` | number | Время начала сессии (Unix timestamp) |
| `loginTime` | number | Время входа в игру (Unix timestamp) |
| `totalTime` | number | Общее время в секундах |
| `currentDate` | string | Дата в формате "YYYY-MM-DD" |
| `startLevel` | number | Уровень персонажа при старте |
| `startXP` | number | XP текущего уровня при старте |
| `gainedXP` | number | Полученный XP (сбрасывается при level up) |
| `totalXP` | number | Общий XP за всю сессию |
| `hourlyXPBaseline` | number | Базовый XP для расчета XPH |
| `lastRecordedXP` | number | Последнее записанное значение XP |
| `startGold` | number | Золото при старте (в меди) |
| `gainedGold` | number | Полученное золото (в меди) |
| `lootedValue` | number | Стоимость добычи (в меди) |
| `tradingWindows` | table | Окна торговли для фильтрации |
| `startProfessions` | table | Профессии при старте |
| `professionPoints` | table | Накопленные очки профессий |
| `mobsKilled` | number | Количество убитых мобов |
| `questsCompleted` | number | Количество завершенных квестов |
| `deaths` | number | Количество смертей |
| `stuckCount` | number | Количество застреваний |
| `currentZone` | number | ID текущей зоны |
| `zoneEnterTime` | number | Время входа в текущую зону |
| `killedMobs` | table | Список убитых мобов по имени |
| `zones` | table | Статистика по посещенным зонам |

---

## Персонаж (характеристики)

Долгосрочная статистика персонажа.

```lua
character = {
    -- === Общая информация ===
    firstSeen = 1706740800,       -- Первое появление (Unix timestamp)
    totalPlayTime = 36000,        -- Общее время в игре (секунды)
    
    -- === Время /played ===
    played = {
        total = 86400,            -- Общее /played (секунды)
        level = 3600,             -- /played на текущем уровне
        lastChecked = 1706793600, -- Последняя проверка
    },
    
    -- === Прогресс по уровням ===
    levelProgress = {
        [24] = {                  -- Данные для 24 уровня
            duration = 7200,      -- Время на уровне (сек)
            xpGained = 10000,     -- Полученный XP
            mobsKilled = 100,     -- Убито мобов
            questsCompleted = 10, -- Квестов выполнено
            deaths = 1,           -- Смертей
            stuckCount = 0,       -- Застреваний
            zones = { ... },      -- Зоны, где качался
        },
        [25] = { ... },
    },
    
    -- === Прогресс профессий ===
    professionProgress = {
        ["Mining"] = {
            [75] = {              -- Достигнут 75 skill
                timestamp = 1706790000,
                maxRank = 150,
            },
            [100] = { ... },
        },
        ["Blacksmithing"] = { ... },
    },
    
    -- === Статистика по зонам ===
    zoneStats = {
        [1411] = {                -- Durotar
            name = "Durotar",
            subZones = {
                ["Valley of Trials"] = {
                    time = 1800,
                    deaths = 0,
                    mobsKilled = 20,
                },
            },
            time = 7200,          -- Общее время в зоне
            deaths = 2,           -- Смертей в зоне
            stuck = 1,            -- Застреваний в зоне
            mobsKilled = 150,     -- Убито мобов
            quests = 10,          -- Квестов выполнено
            goldGained = 50000,   -- Получено золота (медь)
        },
    },
    
    -- === Статистика по уровням (агрегированная) ===
    levelStats = {
        deaths = {
            [24] = 1,             -- Смертей на 24 уровне
            [25] = 0,
        },
        stuck = {
            [24] = 0,
            [25] = 2,
        },
        mobs = {
            [24] = 100,
            [25] = 50,
        },
        quests = {
            [24] = 10,
            [25] = 5,
        },
    },
}
```

### Доступ через StatsService

```lua
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение статистики по уровню
local level24 = statsService:GetLevelStats(24)

-- Получение статистики по зоне
local durotar = statsService:GetZoneStats(1411)

-- Получение прогресса
local progress = statsService:GetLevelProgress()
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `firstSeen` | number | Timestamp первого использования аддона |
| `totalPlayTime` | number | Общее время в игре (отслеживается аддоном) |
| `played.total` | number | Общее время /played |
| `played.level` | number | Время /played на текущем уровне |
| `played.lastChecked` | number | Когда последний раз проверялось /played |
| `levelProgress` | table | Детальная статистика по каждому уровню |
| `professionProgress` | table | История прокачки профессий |
| `zoneStats` | table | Статистика по зонам |
| `levelStats` | table | Агрегированная статистика по уровням |

---

## Дневная статистика

```lua
daily = {
    ["2026-02-01"] = {
        -- === Общие показатели ===
        totalTime = 14400,        -- Общее время игры (сек)
        stage = "LEVELING",       -- Основная стадия дня
        
        -- === Прогресс ===
        xpGained = 50000,         -- Получено XP
        goldGained = 100000,      -- Получено золота (медь)
        mobsKilled = 200,         -- Убито мобов
        questsCompleted = 15,     -- Квестов выполнено
        deaths = 2,               -- Смертей
        stuckCount = 3,           -- Застреваний
        
        -- === Прогресс по уровням ===
        levelProgress = {
            [24] = {
                time = 7200,
                xpGained = 30000,
                deaths = 1,
                stuck = 1,
                mobs = 100,
                quests = 10,
                zones = { 1411, 1412 },
            },
            [25] = { ... },
        },
        
        -- === Статистика по зонам ===
        zoneStats = {
            [1411] = {
                name = "Durotar",
                time = 7200,
                deaths = 1,
                stuck = 1,
                mobs = 100,
                quests = 10,
                levels = { 24, 25 },
            },
        },
        
        -- === Почасовая статистика ===
        hourly = {
            [10] = {              -- 10:00 - 11:00
                time = 3600,      -- Время в часе (сек)
                deaths = 0,
                xp = 15000,       -- Получено XP
                gold = 25000,     -- Получено золота (медь)
                mobs = 50,        -- Убито мобов
                quests = 5,       -- Квестов
                stuck = 0,        -- Застреваний
                level = 24,       -- Уровень в этот час
                stage = "LEVELING", -- Стадия
                professions = {}, -- Прокачка профессий
                gph = 25,         -- GPH для часа
                xph = 15000,      -- XPH для часа
                
                -- Специальные события
                hadLevelUp = true,
                levelUpFrom = 24,
                levelUpTo = 25,
            },
            [11] = { ... },
        },
    },
}
```

### Доступ через StatsService

```lua
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение дневной статистики
local today = statsService:GetTodayStats()
local specificDay = statsService:GetDailyStats("2026-02-01")

-- Получение списка дней
local recentDays = statsService:GetDailyList(7)  -- Последние 7 дней
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `totalTime` | number | Общее время игры за день |
| `stage` | string | Основная стадия дня |
| `xpGained` | number | Всего получено XP |
| `goldGained` | number | Всего получено золота (медь) |
| `mobsKilled` | number | Всего убито мобов |
| `questsCompleted` | number | Всего квестов |
| `deaths` | number | Всего смертей |
| `stuckCount` | number | Всего застреваний |
| `levelProgress` | table | Прогресс по уровням за день |
| `zoneStats` | table | Статистика по зонам за день |
| `hourly` | table | Почасовая разбивка |

### Почасовая статистика

| Поле | Тип | Описание |
|------|-----|----------|
| `time` | number | Время проведенное в этот час |
| `deaths` | number | Смертей в час |
| `xp` | number | XP получено |
| `gold` | number | Золота получено (медь) |
| `mobs` | number | Мобов убито |
| `quests` | number | Квестов выполнено |
| `stuck` | number | Застреваний |
| `level` | number | Уровень персонажа |
| `stage` | string | Стадия игры |
| `professions` | table | Прокачка профессий |
| `gph` | number | Gold Per Hour |
| `xph` | number | XP Per Hour |
| `hadLevelUp` | boolean | Был ли level up в этот час |
| `levelUpFrom` | number | Уровень до повышения |
| `levelUpTo` | number | Уровень после повышения |

---

## События

Журнал игровых событий (лимит: 1000 последних).

```lua
events = {
    [1] = {
        ts = 1706793600,          -- Timestamp события
        type = "death",           -- Тип события
        lvl = 25,                 -- Уровень персонажа
        zone = 1411,              -- ID зоны
        zoneName = "Durotar",     -- Название зоны
        stage = "LEVELING",       -- Текущая стадия
        
        -- Специфичные для типа данные:
        killerType = "mob",       -- "player" | "mob" | "environment"
        killerName = "Wolf",      -- Имя убийцы
    },
    [2] = {
        ts = 1706797200,
        type = "levelup",
        lvl = 25,
        zone = 1411,
        zoneName = "Durotar",
        stage = "LEVELING",
        from = 24,                -- С какого уровня
        to = 25,                  -- На какой уровень
    },
    [3] = {
        ts = 1706800800,
        type = "quest",
        lvl = 25,
        zone = 1412,
        zoneName = "The Barrens",
        stage = "LEVELING",
        id = 12345,               -- ID квеста
        xpReward = 2000,          -- Награда XP
        moneyReward = 1000,       -- Награда золота (медь)
    },
    -- ... максимум 1000 событий
}
```

### Доступ через DatabasePort

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Добавление события
db:AddEvent("death", { 
    killerType = "mob", 
    killerName = "Elite Wolf" 
})

-- Получение событий
local recentEvents = db:GetEvents(10)           -- Последние 10
local deaths = db:GetEvents(10, "death")        -- Последние 10 смертей
```

### Типы событий

| Тип | Описание | Дополнительные поля |
|-----|----------|---------------------|
| `death` | Смерть персонажа | `killerType`, `killerName` |
| `levelup` | Повышение уровня | `from`, `to` |
| `quest` | Завершение квеста | `id`, `xpReward`, `moneyReward` |
| `profession` | Повышение профессии | `profession`, `rank`, `maxRank` |
| `stuck` | Застревание | `stuckType`, `duration` |
| `stage_change` | Смена стадии | `from`, `to`, `reason` |

---

## Статистика по стадиям

Агрегированная статистика для каждой стадии.

```lua
statsByStage = {
    LEVELING = {
        -- === Общие ===
        totalTime = 86400,        -- Общее время (сек)
        totalDeaths = 5,          -- Всего смертей
        totalMobs = 1000,         -- Всего мобов
        totalQuests = 50,         -- Всего квестов
        totalStuck = 10,          -- Всего застреваний
        
        -- === XP ===
        totalXP = 500000,         -- Всего XP
        avgXpPerHour = 20000,     -- Средний XP/hour
        
        -- === По уровням ===
        levelTime = {
            [24] = 7200,          -- Время на 24 уровне
            [25] = 6800,
        },
        deathsByLevel = {
            [24] = 2,
            [25] = 3,
        },
        stuckByLevel = {
            [24] = 1,
            [25] = 4,
        },
        
        -- === По зонам ===
        deathsByZone = {
            [1411] = 2,
            [1412] = 3,
        },
        stuckByZone = {
            [1411] = 1,
            [1412] = 4,
        },
        mobsByZone = {
            [1411] = 500,
            [1412] = 500,
        },
        questsByZone = {
            [1411] = 25,
            [1412] = 25,
        },
    },
    
    PROFESSIONS = {
        totalTime = 7200,
        totalStuck = 2,
        professions = {
            ["Mining"] = {
                skillUps = 50,    -- Количество повышений
                timeSpent = 3600, -- Время (сек)
            },
            ["Blacksmithing"] = {
                skillUps = 30,
                timeSpent = 3600,
            },
        },
    },
    
    FARMING = {
        totalTime = 14400,
        totalGold = 500000,       -- Всего золота (медь)
        totalStuck = 5,
        avgGPH = 125,             -- Средний GPH
        bestGPH = 200,            -- Лучший GPH
        worstGPH = 50,            -- Худший GPH
        gphByZone = {
            [1411] = 150,
            [1412] = 100,
        },
        stuckByZone = {
            [1411] = 2,
            [1412] = 3,
        },
        deathsByZone = {
            [1411] = 1,
            [1412] = 2,
        },
    },
}
```

### Доступ через StatsService

```lua
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение статистики стадии
local levelStats = statsService:GetStageStats("LEVELING")
local allStats = statsService:GetAllStageStats()
```

### Описание полей LEVELING

| Поле | Тип | Описание |
|------|-----|----------|
| `totalTime` | number | Общее время в стадии |
| `totalDeaths` | number | Всего смертей |
| `totalMobs` | number | Всего убито мобов |
| `totalQuests` | number | Всего квестов |
| `totalStuck` | number | Всего застреваний |
| `totalXP` | number | Всего получено XP |
| `avgXpPerHour` | number | Средний XP в час |
| `levelTime` | table | Время на каждом уровне |
| `deathsByLevel` | table | Смерти по уровням |
| `stuckByLevel` | table | Застревания по уровням |
| `deathsByZone` | table | Смерти по зонам |
| `stuckByZone` | table | Застревания по зонам |
| `mobsByZone` | table | Мобы по зонам |
| `questsByZone` | table | Квесты по зонам |

### Описание полей PROFESSIONS

| Поле | Тип | Описание |
|------|-----|----------|
| `totalTime` | number | Общее время |
| `totalStuck` | number | Застреваний |
| `professions` | table | Статистика по каждой профессии |

### Описание полей FARMING

| Поле | Тип | Описание |
|------|-----|----------|
| `totalTime` | number | Общее время |
| `totalGold` | number | Всего золота (медь) |
| `totalStuck` | number | Застреваний |
| `avgGPH` | number | Средний GPH |
| `bestGPH` | number | Лучший GPH |
| `worstGPH` | number | Худший GPH |
| `gphByZone` | table | GPH по зонам |
| `stuckByZone` | table | Застревания по зонам |
| `deathsByZone` | table | Смерти по зонам |

---

## Статистика по зонам

Детальная статистика по зонам (хранится в `character.zoneStats`).

```lua
zoneStats = {
    [1411] = {                    -- ID зоны (C_Map)
        name = "Durotar",         -- Название зоны
        
        -- Подзоны (опционально)
        subZones = {
            ["Valley of Trials"] = {
                time = 1800,      -- Время в подзоне
                deaths = 0,
                mobsKilled = 20,
            },
            ["Razor Hill"] = {
                time = 1200,
                deaths = 1,
                mobsKilled = 15,
            },
        },
        
        -- Общая статистика
        time = 7200,              -- Общее время в зоне
        deaths = 2,               -- Смертей
        stuck = 1,                -- Застреваний
        mobsKilled = 150,         -- Убито мобов
        quests = 10,              -- Квестов
        goldGained = 50000,       -- Золота (медь)
    },
}
```

### Доступ через StatsService

```lua
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение статистики зоны
local durotar = statsService:GetZoneStats(1411)

-- Получение топ зон
local topZones = statsService:GetTopZones("mobsKilled", 5)
local topGoldZones = statsService:GetTopZones("goldGained", 3)
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `name` | string | Название зоны |
| `subZones` | table | Статистика по подзонам |
| `time` | number | Общее время в зоне |
| `deaths` | number | Смертей в зоне |
| `stuck` | number | Застреваний в зоне |
| `mobsKilled` | number | Убито мобов |
| `quests` | number | Выполнено квестов |
| `goldGained` | number | Получено золота (медь) |

---

## Доступ через DatabasePort

### Примеры использования

```lua
local db = TitanPerformanceV7.GetAdapter("database")
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение текущей сессии
local session = db:GetCurrentSession()
if session then
    print("Stage:", session.stage)
    print("XP gained:", session.gainedXP)
    print("Gold gained:", Formatters.FormatGold(session.gainedGold))
end

-- Получение статистики за день
local daily = db:GetOrCreateDaily("2026-02-01")
print("Time played:", Formatters.FormatDuration(daily.totalTime))
print("Mobs killed:", daily.mobsKilled)

-- Получение статистики по уровню
local charData = db:GetCharData()
local level24 = charData.character.levelProgress[24]
if level24 then
    print("Time on level 24:", Formatters.FormatDuration(level24.duration))
    print("Deaths:", level24.deaths)
end

-- Получение статистики по зоне
local durotar = charData.character.zoneStats[1411]
if durotar then
    print("Time in Durotar:", Formatters.FormatDuration(durotar.time))
    print("Deaths:", durotar.deaths)
end

-- Перебор событий
for _, event in ipairs(charData.events) do
    if event.type == "death" then
        print("Died at level", event.lvl, "in", event.zoneName)
    end
end
```

---

## Миграция данных

При обновлении версии базы данных выполняется миграция:

```lua
function SavedVariablesAdapter:Migrate(fromVersion, toVersion)
    if fromVersion < 7 then
        -- Миграция с версии 6 на 7
        -- Добавление новых полей, преобразование структур
    end
    
    if fromVersion < 6 then
        -- Миграция с версии 5 на 6
    end
    
    -- ...
end
```

### Текущая версия: 7

Изменения в версии 7:
- Добавлено поле `totalXP` в сессию
- Добавлено поле `hourlyXPBaseline` в сессию
- Добавлено поле `lastRecordedXP` в сессию
- Добавлена почасовая статистика (`hourly`)
- Добавлена поддержка подзон (`subZones`)
- Добавлена детальная статистика по стадиям (`statsByStage`)
- Добавлена структура `levelStats` с детальной статистикой по уровням
- Добавлена структура `zoneStats` с подзонами
- Добавлена структура `professionProgress` для отслеживания прогресса профессий
- Добавлена структура `played` для отслеживания /played времени

---

## Детальная статистика по уровням

Структура `levelStats` хранит детальную статистику для каждого уровня персонажа.

```lua
levelStats = {
    [24] = {                      -- Уровень 24
        level = 24,
        duration = 7200,          -- Время на уровне (сек)
        xpGained = 35000,         -- Получено XP
        mobsKilled = 120,         -- Убито мобов
        questsCompleted = 12,     -- Выполнено квестов
        deaths = 1,               -- Смертей
        stuckCount = 0,           -- Застреваний
        zones = {                 -- Время в зонах
            [1411] = 3600,        -- Durotar: 1 час
            [1412] = 3600,        -- The Barrens: 1 час
        },
    },
    [25] = {                      -- Уровень 25
        level = 25,
        duration = 6800,
        xpGained = 38000,
        mobsKilled = 100,
        questsCompleted = 10,
        deaths = 0,
        stuckCount = 1,
        zones = {
            [1412] = 6800,        -- The Barrens
        },
    },
}
```

### Доступ через DatabasePort

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Получение статистики уровня
local level24Stats = db:GetLevelStats(24)
if level24Stats then
    print("Time on level 24:", level24Stats.duration)
    print("Mobs killed:", level24Stats.mobsKilled)
end

-- Получение всех уровней
local allLevelStats = db:GetAllLevelStats()
for level, stats in pairs(allLevelStats) do
    print(string.format("Level %d: %d mobs, %d deaths", level, stats.mobsKilled, stats.deaths))
end

-- Обновление статистики уровня
db:UpdateLevelStats(25, {
    duration = 100,
    mobsKilled = 5,
})
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `level` | number | Номер уровня |
| `duration` | number | Время, проведенное на уровне (сек) |
| `xpGained` | number | Получено опыта на уровне |
| `mobsKilled` | number | Убито мобов на уровне |
| `questsCompleted` | number | Выполнено квестов на уровне |
| `deaths` | number | Смертей на уровне |
| `stuckCount` | number | Застреваний на уровне |
| `zones` | table | Время, проведенное в каждой зоне (ключ: zoneId, значение: секунды) |

---

## Прогресс профессий

Структура `professionProgress` хранит историю прокачки профессий с milestones.

```lua
professionProgress = {
    ["Mining"] = {
        name = "Mining",
        milestones = {            -- Ключ: skill value
            [75] = {              -- Достигнут 75 skill
                skill = 75,
                maxRank = 150,    -- Максимальный ранг (Journeyman)
                timestamp = 1706790000,
            },
            [150] = {             -- Достигнут 150 skill
                skill = 150,
                maxRank = 225,    -- Expert
                timestamp = 1706800000,
            },
            [225] = {             -- Достигнут 225 skill
                skill = 225,
                maxRank = 300,    -- Artisan
                timestamp = 1706810000,
            },
        },
        currentSkill = 225,       -- Текущий скилл
        maxSkill = 300,           -- Текущий максимум
    },
    ["Blacksmithing"] = {
        name = "Blacksmithing",
        milestones = {
            [50] = {
                skill = 50,
                maxRank = 75,
                timestamp = 1706795000,
            },
        },
        currentSkill = 65,
        maxSkill = 75,
    },
}
```

### Доступ через DatabasePort

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Получение прогресса профессии
local miningProgress = db:GetProfessionProgress("Mining")
if miningProgress then
    print("Current skill:", miningProgress.currentSkill)
    print("Milestones:", table.concat(table.keys(miningProgress.milestones), ", "))
end

-- Получение всех профессий
local allProfessions = db:GetAllProfessionProgress()
for name, progress in pairs(allProfessions) do
    print(string.format("%s: %d/%d", name, progress.currentSkill, progress.maxSkill))
end

-- Обновление прогресса (добавление milestone)
db:UpdateProfessionProgress("Mining", {
    skill = 250,
    maxRank = 300,
    timestamp = time(),
})
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `name` | string | Название профессии |
| `milestones` | table | Таблица достижений (ключ: skill value) |
| `currentSkill` | number | Текущий уровень скилла |
| `maxSkill` | number | Текущий максимальный скилл |

### Структура milestone

| Поле | Тип | Описание |
|------|-----|----------|
| `skill` | number | Значение скилла при достижении |
| `maxRank` | number | Максимальный ранг на момент достижения |
| `timestamp` | number | Unix timestamp достижения |

---

## Почасовая статистика

Структура `hourly` хранит статистику по часам (0-23) для каждого дня.

```lua
hourly = {
    [10] = {                      -- 10:00 - 11:00
        hour = 10,
        time = 3600,              -- Время в часе (сек)
        level = 24,               -- Уровень персонажа
        xp = 15000,               -- Получено XP
        gold = 25000,             -- Получено золота (медь)
        mobs = 50,                -- Убито мобов
        deaths = 0,               -- Смертей
        stuck = 0,                -- Застреваний
        stage = "LEVELING",       -- Стадия игры
        hadLevelUp = true,        -- Был ли level up
        levelUpTo = 25,           -- На какой уровень
    },
    [11] = {                      -- 11:00 - 12:00
        hour = 11,
        time = 1800,              -- Игрок играл только 30 минут
        level = 25,
        xp = 8000,
        gold = 12000,
        mobs = 25,
        deaths = 1,
        stuck = 0,
        stage = "LEVELING",
        hadLevelUp = false,
    },
    [14] = {                      -- 14:00 - 15:00 (пропущенные часы = AFK)
        hour = 14,
        time = 3600,
        level = 25,
        xp = 20000,
        gold = 30000,
        mobs = 60,
        deaths = 0,
        stuck = 1,
        stage = "LEVELING",
        hadLevelUp = false,
    },
}
```

### Доступ через DatabasePort

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Получение почасовой статистики
local hourlyStats = db:GetHourlyStats("2026-02-01", 10)  -- 10:00
if hourlyStats then
    print("XP at 10:00:", hourlyStats.xp)
    print("Mobs killed:", hourlyStats.mobs)
end

-- Получение всех часов за день
local allHourly = db:GetAllHourlyStats("2026-02-01")
for hour = 0, 23 do
    local stats = allHourly[hour]
    if stats and stats.time > 0 then
        print(string.format("%02d:00 - XP: %d, Mobs: %d", hour, stats.xp, stats.mobs))
    end
end

-- Обновление часовой статистики
db:UpdateHourlyStats("2026-02-01", 15, {
    xp = 5000,
    mobs = 20,
})
```

### Описание полей

| Поле | Тип | Описание |
|------|-----|----------|
| `hour` | number | Час (0-23) |
| `time` | number | Время, проведенное в игре в этот час (сек) |
| `level` | number | Уровень персонажа в этот час |
| `xp` | number | Получено XP |
| `gold` | number | Получено золота (медь) |
| `mobs` | number | Убито мобов |
| `deaths` | number | Смертей |
| `stuck` | number | Застреваний |
| `stage` | string | Стадия игры |
| `hadLevelUp` | boolean | Был ли level up в этот час |
| `levelUpTo` | number | На какой уровень повысился (если hadLevelUp) |

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры
- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектура
- [PORTS.md](PORTS.md) — Описание портов
- [API.md](API.md) — Документация API
- [MIGRATION.md](MIGRATION.md) — Миграция
