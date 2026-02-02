# TitanPerformance V7 - Детальный план реализации

## 1. Концепция "Стадии" (Stages)

Бот проходит через четкие стадии прокачки. Каждая стадия имеет свою метрику и не мешает другим.

### Стадии:
1. **LEVELING** - прокачка уровня персонажа
2. **PROFESSIONS** - кач профессий
3. **FARMING** - фарм золота/ресурсов
4. **IDLE** - простой (не отслеживается)

Переключение стадий через slash commands или автоматически (по условиям).

---

## 2. Расширенная структура БД (TitanPerfDB)

```lua
TitanPerfDB = {
    -- Глобальные настройки
    config = {
        version = 7,
        currentStage = "LEVELING",  -- Текущая активная стадия
        autoDetectStage = true,      -- Автоопределение стадии
    },

    -- Данные по персонажам (Key = "Name - Realm")
    ["BotName - RealmName"] = {
        
        -- ============================================
        -- ОБЩАЯ СТАТИСТИКА ПЕРСОНАЖА (все время)
        -- ============================================
        character = {
            firstSeen = 1710000000,     -- Первый вход
            totalPlayTime = 0,          -- Общее время в игре (сек)
            totalSessions = 0,          -- Количество сессий
            
            -- Прогресс уровней: сколько времени ушло на каждый уровень
            levelProgress = {
                [15] = { 
                    startTime = 1710000000,     -- Начало 15 уровня
                    endTime = 1710036000,       -- Конец 15 уровня (получен 16)
                    duration = 36000,           -- 10 часов на 15 уровень
                    xpGained = 15000,           -- Сколько XP получено
                    mobsKilled = 500,
                    deaths = 3,
                    zones = { ["Durotar"] = 18000, ["Barrens"] = 18000 }, -- Время по зонам
                },
                [16] = { ... },
            },
            
            -- Прогресс профессий
            professionProgress = {
                ["Mining"] = {
                    [1] = { startTime = 1710000000, endTime = 1710020000, duration = 20000, pointsGained = 75 },
                    [75] = { startTime = 1710020000, endTime = 1710040000, duration = 20000, pointsGained = 75 },
                },
            },
        },

        -- ============================================
        -- ТЕКУЩАЯ АКТИВНАЯ СЕССИЯ (незавершенная)
        -- ============================================
        currentSession = {
            stage = "LEVELING",         -- LEVELING | PROFESSIONS | FARMING
            status = "active",          -- active | paused
            
            -- Время
            startTime = 1710000000,     -- UNIX timestamp начала сессии
            loginTime = 1710001000,     -- UNIX timestamp текущего входа
            totalTime = 3600,           -- Накопленное время до текущего входа
            
            -- Текущая дата для архивации (проверяется при логине)
            currentDate = "2026-01-31",
            
            -- Anchor Points (начальные значения)
            startLevel = 15,
            startXP = 150000,
            startGold = 5000000,
            
            -- Профессии на старте (snapshot)
            startProfessions = {
                [1] = { name = "Mining", rank = 50, maxRank = 150, skillLine = 186 },
                [2] = { name = "Herbalism", rank = 75, maxRank = 150, skillLine = 182 },
            },
            
            -- Накопленные данные (cache)
            gainedXP = 5000,
            gainedGold = 1200,
            lootedValue = 5000,
            deaths = 2,
            mobsKilled = 150,
            itemsLooted = 45,
            questsCompleted = 12,
            
            -- Детальный лут за сессию
            lootedItems = {
                ["item:12345"] = { count = 5, value = 2500 },
            },
            
            -- Убитые мобы
            killedMobs = {
                ["Boar"] = 50,
                ["Scorpion"] = 25,
            },
            
            -- Детальные события (для аналитики)
            events = {
                { time = 1710003600, type = "death", level = 15, zone = "Durotar", mob = "Boar" },
                { time = 1710007200, type = "death", level = 15, zone = "Barrens", mob = "Lion" },
                { time = 1710010800, type = "levelup", level = 16 },
            },
        },

        -- ============================================
        -- ИСТОРИЯ ПО ДНЯМ (для дашбордов)
        -- ============================================
        -- Автоматически создается новая запись при смене даты
        daily = {
            ["2026-01-31"] = {
                -- Общие метрики дня
                totalTime = 16200,      -- 4.5 часов
                sessions = 3,           -- 3 сессии (игровых захода)
                
                -- По стадиям
                stages = {
                    LEVELING = {
                        time = 7200,        -- 2 часа
                        xpGained = 25000,
                        levelsGained = { 15, 16 }, -- Какие уровни качались
                        mobsKilled = 80,
                        deaths = 1,
                        -- Детально по уровням за этот день
                        levelProgress = {
                            [15] = { time = 3600, xpGained = 10000, deaths = 1 },
                            [16] = { time = 3600, xpGained = 15000, deaths = 0 },
                        },
                    },
                    PROFESSIONS = {
                        time = 3600,        -- 1 час
                        professionPoints = 25,
                    },
                    FARMING = {
                        time = 5400,        -- 1.5 часа
                        goldEarned = 15000,
                        lootValue = 45000,
                        gph = 10000,        -- gold per hour
                    },
                },
                
                -- Итоги дня
                totalGoldEarned = 15000,
                totalXPGained = 25000,
                totalDeaths = 1,
                
                -- Детальные события дня
                events = {
                    { time = 1710003600, type = "death", level = 15, zone = "Durotar" },
                    { time = 1710010800, type = "levelup", levelFrom = 15, levelTo = 16 },
                },
            },
        },

        -- ============================================
        -- СТАТИСТИКА ПО СТАДИЯМ (агрегированная за все время)
        -- ============================================
        statsByStage = {
            LEVELING = {
                totalTime = 72000,      -- 20 часов всего
                totalSessions = 8,
                totalXP = 150000,
                avgXpPerHour = 7500,
                totalDeaths = 5,
                avgDeathsPerSession = 0.6,
                -- Сколько времени ушло на каждый уровень
                levelTime = {
                    [15] = 36000,  -- 10 часов
                    [16] = 28800,  -- 8 часов
                    [17] = 32400,  -- 9 часов
                },
                -- Смерти по уровням
                deathsByLevel = {
                    [15] = 3,
                    [16] = 1,
                    [17] = 1,
                },
                -- Смерти по зонам
                deathsByZone = {
                    ["Durotar"] = 2,
                    ["Barrens"] = 3,
                },
            },
            PROFESSIONS = {
                totalTime = 36000,      -- 10 часов
                totalSessions = 5,
                professions = {
                    ["Mining"] = { 
                        pointsGained = 150, 
                        timeSpent = 18000,
                        avgPointsPerHour = 30,
                    },
                    ["Herbalism"] = { 
                        pointsGained = 150, 
                        timeSpent = 18000,
                        avgPointsPerHour = 30,
                    },
                },
            },
            FARMING = {
                totalTime = 54000,      -- 15 часов
                totalSessions = 10,
                totalGold = 150000,
                avgGPH = 10000,
                bestGPH = 15000,
                worstGPH = 5000,
                -- GPH по зонам
                gphByZone = {
                    ["Stranglethorn"] = 12000,
                    ["Tanaris"] = 8000,
                },
            },
        },
    }
}
```

---

## 3. Система стадий (Stage System)

### 3.1 Определение стадий

```lua
local STAGES = {
    IDLE = {
        id = "IDLE",
        name = "Idle",
        track = false,  -- Не отслеживаем статистику
    },
    LEVELING = {
        id = "LEVELING",
        name = "Leveling",
        track = true,
        metrics = { "xp", "levels", "mobs", "deaths", "quests", "time" },
        -- Автоопределение: игрок < maxLevel И получает XP
    },
    PROFESSIONS = {
        id = "PROFESSIONS",
        name = "Professions",
        track = true,
        metrics = { "professionPoints", "time", "materials" },
        -- Автоопределение: игрок крафтит/собирает ресурсы
    },
    FARMING = {
        id = "FARMING",
        name = "Farming",
        track = true,
        metrics = { "gold", "lootValue", "gph", "mobs", "time" },
        -- Автоопределение: игрок убивает мобов на фарме (одна зона, циклически)
    },
}
```

### 3.2 Переключение стадий

**Ручное:**
```lua
/tp stage leveling      -- Переключиться на прокачку
/tp stage professions   -- Переключиться на профессии
/tp stage farming       -- Переключиться на фарм
/tp stage idle          -- Остановить отслеживание
```

**Автоматическое:**
- Если `autoDetectStage = true`:
  - LEVELING: игрок < maxLevel и получает XP
  - PROFESSIONS: игрок крафтит или собирает ресурсы (травы/руда)
  - FARMING: игрок убивает мобов в одной зоне > 15 минут

### 3.3 Архивация при смене стадии

При переключении стадии:
1. Текущая сессия архивируется в `daily[date].stages[oldStage]`
2. Данные добавляются в `statsByStage[oldStage]`
3. Создается новая сессия с новой стадией

---

## 4. Автоматическая архивация по датам

### 4.1 При логине проверяется:
```lua
local today = date("%Y-%m-%d")
if currentSession.currentDate ~= today then
    -- Сменился день!
    -- 1. Архивируем вчерашнюю сессию в daily[вчера]
    -- 2. Создаем новую запись в daily[сегодня]
    -- 3. Обновляем currentSession.currentDate = today
end
```

### 4.2 Структура архивации:
- Нет отдельного "списка сессий" - данные идут сразу в `daily`
- Каждый день имеет полную статистику
- Можно строить графики по дням
- Внутри дня данные по стадиям агрегированы

---

## 5. Отслеживаемые метрики

### 5.1 LEVELING метрики
- `time` - время в стадии
- `xpGained` - опыт получен
- `xpPerHour` - опыт в час
- `levelsGained` - уровней получено (список)
- `mobsKilled` - мобов убито
- `deaths` - смертей
- `deathsByLevel` - смерти по уровням
- `deathsByZone` - смерти по зонам
- `questsCompleted` - квестов выполнено
- `levelTime` - сколько времени ушло на каждый уровень

### 5.2 PROFESSIONS метрики
- `time` - время в стадии
- `professionName` - название профессии
- `startRank`, `endRank` - прогресс
- `pointsGained` - очков получено
- `pointsPerHour` - очков в час
- `materialsCollected` - собрано материалов
- `itemsCrafted` - скрафчено предметов

### 5.3 FARMING метрики
- `time` - время в стадии  
- `goldGained` - золото получено (разница с startGold)
- `lootedValue` - стоимость лута (по TSM/vendor)
- `gph` - gold per hour
- `gphByZone` - GPH по зонам
- `mobsKilled` - мобов убито
- `mobsPerHour` - мобов в час
- `itemsLooted` - предметов получено
- `deaths` - смертей (штраф)

---

## 6. Детальные события (Events)

Для построения графиков и аналитики:

```lua
events = {
    { 
        timestamp = 1710003600, 
        type = "death", 
        level = 15, 
        zone = "Durotar", 
        mob = "Boar",
        position = { x = 1234, y = 5678 }
    },
    { 
        timestamp = 1710010800, 
        type = "levelup", 
        fromLevel = 15, 
        toLevel = 16,
        zone = "Barrens"
    },
    { 
        timestamp = 1710014400, 
        type = "profession_rankup",
        profession = "Mining",
        fromRank = 50,
        toRank = 51
    },
}
```

Типы событий:
- `death` - смерть (уровень, зона, моб)
- `levelup` - повышение уровня
- `profession_rankup` - повышение скилла профессии
- `stage_change` - смена стадии
- `quest_complete` - выполнение квеста
- `instance_enter` / `instance_leave` - вход/выход в инстанс

---

## 7. Архитектура модуля

### 7.1 Основные модули

```
TitanPerformance/
├── TitanPerformance.toc
├── TitanPerformance.lua (основной)
├── Modules/
│   ├── Database.lua      -- Инициализация и работа с TitanPerfDB
│   ├── Session.lua       -- Управление сессиями
│   ├── StageManager.lua  -- Переключение стадий
│   ├── Metrics.lua       -- Подсчет метрик
│   ├── EventTracker.lua  -- Отслеживание событий
│   ├── DailyArchive.lua  -- Архивация по дням
│   └── PixelBridgeV7.lua -- Обновленный Pixel Bridge
```

### 7.2 Жизненный цикл

```mermaid
stateDiagram-v2
    [*] --> Init: ADDON_LOADED
    Init --> Login: PLAYER_LOGIN
    
    Login --> CheckDate: Проверить дату
    CheckDate --> ArchiveOldDay: Сменился день?
    ArchiveOldDay --> ActiveSession: Архивировать вчера
    CheckDate --> ActiveSession: Тот же день
    
    ActiveSession --> ActiveSession: OnUpdate (1 сек)
    ActiveSession --> StageChanged: Смена стадии
    ActiveSession --> CheckDateHourly: Каждый час
    ActiveSession --> Logout: PLAYER_LOGOUT
    
    StageChanged --> ActiveSession: Архивация + Новая сессия
    CheckDateHourly --> CheckDate: Проверить дату
    
    Logout --> [*]: Сохранение данных
```

---

## 8. Pixel Bridge V7

### 8.1 Блоки данных

Блоки 0-12 остаются как в V6, добавляются новые:

```lua
-- [Block 13] Session Info: Stage + Duration
-- R: StageID (1=LEVELING, 2=PROF, 3=FARMING, 0=IDLE)
-- G: SessionDuration (hours, capped at 255)
-- B: SessionDuration (minutes % 60)
local stageID = ({LEVELING=1, PROFESSIONS=2, FARMING=3, IDLE=0})[stage] or 0
local hours = math.min(math.floor(duration / 3600), 255)
local mins = math.floor((duration % 3600) / 60)
SignalEmitter[13]:SetColorTexture(stageID/255, hours/255, mins/255, 1)

-- [Block 14] Session Gold: GainedGold (2 bytes + fractional)
local goldGained = currentSession.gainedGold or 0
local goldHigh = math.floor(goldGained / 256)
local goldLow = goldGained % 256
SignalEmitter[14]:SetColorTexture(goldHigh/255, goldLow/255, 0, 1)

-- [Block 15] Session XP: GainedXP (3 bytes)
local xp = currentSession.gainedXP or 0
local x1 = xp % 256
local x2 = math.floor(xp / 256) % 256
local x3 = math.floor(xp / 65536) % 256
SignalEmitter[15]:SetColorTexture(x1/255, x2/255, x3/255, 1)

-- [Block 16] GPH: Gold Per Hour (2 bytes)
local gph = calculateGPH()
local gphHigh = math.floor(gph / 256)
local gphLow = gph % 256
SignalEmitter[16]:SetColorTexture(gphHigh/255, gphLow/255, 0, 1)
```

---

## 9. План разработки

### Этап 1: Ядро БД (1-2 дня)
- [ ] Создать `Database.lua` - инициализация TitanPerfDB
- [ ] Создать `Session.lua` - базовое управление сессиями
- [ ] Реализовать сохранение/загрузку
- [ ] Тест: релог, проверка сохранения данных

### Этап 2: Система стадий (1-2 дня)
- [ ] Создать `StageManager.lua`
- [ ] Реализовать ручное переключение (/tp stage)
- [ ] Реализовать автоопределение стадий
- [ ] Реализовать архивацию при смене стадии

### Этап 3: Архивация по дням (1 день)
- [ ] Создать `DailyArchive.lua`
- [ ] Реализовать проверку даты при логине
- [ ] Реализовать архивацию в daily
- [ ] Реализовать агрегацию в statsByStage

### Этап 4: Метрики (2-3 дня)
- [ ] Создать `Metrics.lua`
- [ ] Реализовать подсчет всех метрик для LEVELING
- [ ] Реализовать подсчет всех метрик для PROFESSIONS
- [ ] Реализовать подсчет всех метрик для FARMING
- [ ] Добавить расчет GPH, XP/hour, etc.

### Этап 5: Event Scanner (1-2 дня)
- [ ] Создать `EventTracker.lua`
- [ ] Отслеживание лута с ценами
- [ ] Отслеживание XP и levelup
- [ ] Отслеживание профессий
- [ ] Отслеживание смертей, квестов
- [ ] Сохранение детальных событий

### Этап 6: Pixel Bridge V7 (1 день)
- [ ] Обновить существующий Pixel Bridge
- [ ] Добавить новые блоки (13-16)
- [ ] Изменить Block 4 и 5 для gained значений
- [ ] Тест с сканером

### Этап 7: Интеграция (1-2 дня)
- [ ] Интегрировать все модули в TitanPerformance.lua
- [ ] Добавить slash commands
- [ ] Добавить debug output
- [ ] Рефакторинг и оптимизация

### Этап 8: Тестирование (2-3 дня)
- [ ] Тест сценариев: leveling, professions, farming
- [ ] Тест релогов и смены стадий
- [ ] Тест автоматического отслеживания
- [ ] Проверка SavedVariables (читаемость)

---

## 10. Команды

```lua
/tp stage [leveling|professions|farming|idle]  -- Сменить стадию
/tp status                                     -- Текущая статистика
/tp summary                                    -- Сводка по всем стадиям
/tp daily                                      -- Статистика за сегодня
/tp history [days]                             -- История за N дней
/tp export                                     -- Экспорт в JSON-формат
/tp config                                     -- Настройки
```

---

## 11. Формат для Sync Agent

SavedVariables сохраняется как Lua таблица. Sync Agent должен:

1. Парсить `WTF/Account/{ACCOUNT}/SavedVariables/TitanPerformance.lua`
2. Извлекать `TitanPerfDB["Character - Realm"]`
3. Конвертировать в JSON:

```json
{
  "character": "BotName - RealmName",
  "snapshot": {
    "currentSession": { ... },
    "daily": { ... },
    "statsByStage": { ... }
  },
  "exportedAt": "2026-01-31T18:00:00Z"
}
```

4. Отправлять в БД
5. (Опционально) Очищать `daily` старше N дней

---

## 12. Примеры аналитики (для дашбордов)

### Гистограммы:
- Время на каждый уровень (bar chart)
- Смерти по уровням (bar chart)
- Смерти по зонам (pie chart)
- GPH по зонам (bar chart)

### Линейные графики:
- Прогресс XP за день
- Накопленное золото за день
- Активность по часам (когда бот играл)

### Таблицы:
- Сводка по дням (дата, время, XP, золото, смерти)
- Детальные события (время, тип, локация)

---

## 13. Вопросы для уточнения

1. **Автоопределение стадий:**
   - Как часто проверять условия? (каждые 5 сек?)
   - Какой порог для FARMING? (15 мин в одной зоне?)
   - Что делать если условия пересекаются? (priority?)

2. **Цены на лут:**
   - Приоритет источников: TSM DBMinBuyout > TSM DBMarket > VendorSell?
   - Кэшировать цены? (чтобы не спамить TSM API)

3. **Профессии:**
   - Отслеживать каждую профессию отдельно или все вместе?
   - Как определять "крафт" vs "сбор ресурсов"?

4. **События:**
   - Ограничивать количество событий? (топ 1000?)
   - Какие события еще важны?

5. **Очистка данных:**
   - Очищать `daily` старше 90 дней?
   - Ограничивать размер `events`?
