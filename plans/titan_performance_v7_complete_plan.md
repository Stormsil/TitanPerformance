# TitanPerformance V7 - Полный план реализации (Complete Analytics)

## 1. Концепция "Этапы" (Life Stages)

Бот проходит через жизненные этапы с автоматическим переключением.

### Этапы:
1. **LEVELING** - прокачка до максимального уровня
2. **PROFESSIONS** - прокачка профессий до максимума
3. **FARMING** - фарм золота
4. **IDLE** - простой

### Автопереключение:
- **LEVELING → PROFESSIONS:** когда `playerLevel == maxLevel`
- **PROFESSIONS → FARMING:** когда ВСЕ изученные профессии == maxRank
- **PROFESSIONS остается:** если изучена новая профессия
- **FARMING:** финальный этап

---

## 2. Полная структура БД (TitanPerfDB)

```lua
TitanPerfDB = {
    config = {
        version = 7,
        currentStage = "LEVELING",
        autoStage = true,
    },

    ["BotName - RealmName"] = {
        
        -- ============================================
        -- ОБЩАЯ СТАТИСТИКА ПЕРСОНАЖА
        -- ============================================
        character = {
            firstSeen = 1710000000,
            totalPlayTime = 0,  -- Наш подсчет
            
            -- /played командой игры (для сверки)
            played = {
                total = 360000,      -- Общее время /played (сек)
                level = 180000,      -- Время на текущем уровне
                lastChecked = 1710000000,  -- Когда последний раз проверяли
            },
            
            -- ========================================
            -- ПРОГРЕСС УРОВНЕЙ (детально)
            -- ========================================
            levelProgress = {
                [15] = { 
                    duration = 36000,           -- 10 часов
                    xpGained = 15000,
                    mobsKilled = 500,
                    questsCompleted = 25,
                    deaths = 3,
                    stuckCount = 2,
                    -- По зонам
                    zones = {
                        [14] = { time = 18000, deaths = 2, stuck = 1, mobs = 250 },  -- Durotar
                        [17] = { time = 18000, deaths = 1, stuck = 1, mobs = 250 },  -- Barrens
                    },
                },
                [16] = { ... },
            },
            
            -- ========================================
            -- ПРОГРЕСС ПРОФЕССИЙ
            -- ========================================
            professionProgress = {
                ["Mining"] = {
                    [1] = { duration = 20000, pointsGained = 75, zones = { [14] = 10000 } },
                    [75] = { duration = 20000, pointsGained = 75 },
                },
            },
            
            -- ========================================
            -- ГЛОБАЛЬНАЯ СТАТИСТИКА ПО ЗОНАМ (все время)
            -- ========================================
            zoneStats = {
                [14] = {  -- Durotar
                    time = 72000,
                    deaths = 10,
                    stuck = 5,
                    mobsKilled = 1000,
                    quests = 50,
                },
                [17] = {  -- Barrens
                    time = 54000,
                    deaths = 5,
                    stuck = 3,
                    mobsKilled = 800,
                    quests = 30,
                },
            },
            
            -- ========================================
            -- ГЛОБАЛЬНАЯ СТАТИСТИКА ПО УРОВНЯМ
            -- ========================================
            levelStats = {
                deaths = { [15] = 3, [16] = 1, [17] = 2 },
                stuck = { [15] = 2, [16] = 1, [17] = 0 },
                mobs = { [15] = 500, [16] = 400, [17] = 600 },
                quests = { [15] = 25, [16] = 20, [17] = 30 },
            },
        },

        -- ============================================
        -- ТЕКУЩАЯ СЕССИЯ
        -- ============================================
        currentSession = {
            stage = "LEVELING",
            status = "active",
            
            startTime = 1710000000,
            loginTime = 1710001000,
            totalTime = 3600,
            currentDate = "2026-01-31",
            
            -- Anchor Points
            startLevel = 15,
            startXP = 150000,
            startGold = 5000000,
            startProfessions = {
                ["Mining"] = 50,
                ["Herbalism"] = 75,
            },
            
            -- Накопленные данные
            gainedXP = 5000,
            gainedGold = 1200,
            lootedValue = 5000,
            deaths = 2,
            mobsKilled = 150,
            questsCompleted = 12,
            stuckCount = 1,
            
            -- Текущая зона (для отслеживания времени)
            currentZone = 14,
            zoneEnterTime = 1710000000,
        },

        -- ============================================
        -- ИСТОРИЯ ПО ДНЯМ (детально)
        -- ============================================
        daily = {
            ["2026-01-31"] = {
                totalTime = 16200,
                stage = "LEVELING",
                
                -- Общие метрики
                xpGained = 25000,
                goldGained = 15000,
                mobsKilled = 80,
                questsCompleted = 15,
                deaths = 1,
                stuckCount = 0,
                
                -- ========================================
                -- ПО УРОВНЯМ (за этот день)
                -- ========================================
                levelProgress = {
                    [15] = { 
                        time = 3600, 
                        xpGained = 10000, 
                        deaths = 1, 
                        stuck = 0,
                        mobs = 40,
                        quests = 8,
                        -- По зонам за уровень
                        zones = {
                            [14] = { time = 1800, deaths = 1, stuck = 0, mobs = 20 },
                            [17] = { time = 1800, deaths = 0, stuck = 0, mobs = 20 },
                        },
                    },
                    [16] = { 
                        time = 3600, 
                        xpGained = 15000, 
                        deaths = 0,
                        stuck = 0,
                        mobs = 40,
                        quests = 7,
                        zones = { ... },
                    },
                },
                
                -- ========================================
                -- ПО ЗОНАМ (за этот день)
                -- ========================================
                zoneStats = {
                    [14] = { 
                        time = 7200, 
                        deaths = 1, 
                        stuck = 0, 
                        mobs = 50,
                        quests = 10,
                        -- По уровням в зоне
                        levels = {
                            [15] = { time = 1800, deaths = 1, stuck = 0, mobs = 20 },
                            [16] = { time = 1800, deaths = 0, stuck = 0, mobs = 15 },
                        },
                    },
                    [17] = { ... },
                },
                
                -- ========================================
                -- ПО ЧАСАМ (для графиков активности)
                -- ========================================
                hourly = {
                    [14] = { time = 3600, deaths = 1, xp = 5000 },  -- 14:00-15:00
                    [15] = { time = 3600, deaths = 0, xp = 8000 },  -- 15:00-16:00
                    [16] = { time = 3600, deaths = 0, xp = 7000 },  -- 16:00-17:00
                    [17] = { time = 1800, deaths = 0, xp = 5000 },  -- 17:00-17:30
                },
            },
        },

        -- ============================================
        -- СОБЫТИЯ (Events) - полный лог
        -- ============================================
        events = {
            { ts = 1710003600, type = "death", lvl = 15, zone = 14, mob = "Boar" },
            { ts = 1710007200, type = "stuck", lvl = 15, zone = 14, duration = 15 },
            { ts = 1710010800, type = "levelup", from = 15, to = 16, zone = 17 },
            { ts = 1710014400, type = "prof", name = "Mining", from = 50, to = 51 },
            { ts = 1710018000, type = "quest", id = 12345, lvl = 16, zone = 17 },
            { ts = 1710021600, type = "stuck", lvl = 16, zone = 17, duration = 20 },
            { ts = 1710025200, type = "death", lvl = 16, zone = 17, mob = "Lion" },
        },

        -- ============================================
        -- СТАТИСТИКА ПО ЭТАПАМ (агрегированная)
        -- ============================================
        statsByStage = {
            LEVELING = {
                totalTime = 72000,
                totalXP = 150000,
                totalDeaths = 5,
                totalMobs = 1000,
                totalQuests = 50,
                totalStuck = 8,
                avgXpPerHour = 7500,
                
                -- Время на каждый уровень
                levelTime = { [15] = 36000, [16] = 28800, [17] = 32400 },
                
                -- Смерти по уровням
                deathsByLevel = { [15] = 3, [16] = 1, [17] = 1 },
                
                -- Застревания по уровням
                stuckByLevel = { [15] = 2, [16] = 1, [17] = 0 },
                
                -- Смерти по зонам (MapID)
                deathsByZone = { [14] = 2, [17] = 3 },
                
                -- Застревания по зонам
                stuckByZone = { [14] = 3, [17] = 2, [141] = 3 },
                
                -- Мобы по зонам
                mobsByZone = { [14] = 500, [17] = 400, [141] = 100 },
                
                -- Квесты по зонам
                questsByZone = { [14] = 30, [17] = 20 },
            },
            PROFESSIONS = {
                totalTime = 36000,
                totalStuck = 2,
                professions = {
                    ["Mining"] = { 
                        pointsGained = 150, 
                        timeSpent = 18000,
                        avgPointsPerHour = 30,
                        stuckByZone = { [14] = 1, [17] = 1 },
                    },
                    ["Herbalism"] = { 
                        pointsGained = 150, 
                        timeSpent = 18000,
                        avgPointsPerHour = 30,
                        stuckByZone = { [14] = 0, [17] = 0 },
                    },
                },
            },
            FARMING = {
                totalTime = 54000,
                totalGold = 150000,
                totalStuck = 5,
                avgGPH = 10000,
                bestGPH = 15000,
                worstGPH = 5000,
                
                -- GPH по зонам
                gphByZone = { [1431] = 12000, [1446] = 8000 },
                
                -- Застревания по зонам
                stuckByZone = { [1431] = 2, [1446] = 3 },
                
                -- Смерти по зонам
                deathsByZone = { [1431] = 1, [1446] = 2 },
            },
        },
    }
}
```

---

## 3. Ценообразование (как в KiwiFarm)

### Приоритет источников цен:
1. **TSM DBMinBuyout** - если TSM API доступен
2. **TSM DBMarket** - fallback TSM
3. **VendorSell** - если TSM недоступен

### Реализация (из KiwiFarm):
```lua
local function GetItemPrice(itemLink)
    local itemID = tonumber(strmatch(itemLink, "item:(%d+):"))
    local _, _, rarity, _, _, _, _, _, _, _, vendorPrice = GetItemInfo(itemLink)
    
    local price = 0
    
    -- TSM API (приоритет: DBMinBuyout > DBMarket)
    if TSM_API and TSM_API.GetCustomPriceValue then
        price = TSM_API.GetCustomPriceValue("DBMinBuyout", "i:"..itemID) or 0
        if price == 0 then
            price = TSM_API.GetCustomPriceValue("DBMarket", "i:"..itemID) or 0
        end
    end
    
    -- Fallback на vendor price
    if price == 0 then
        price = vendorPrice or 0
    end
    
    return price
end
```

### Расчет GPH:
- `goldGained = (GetMoney() - startGold) / 10000` - золото в сумке
- `lootedValue = sum(itemPrice * count)` - стоимость лута по TSM
- `totalGold = goldGained + lootedValue`
- `gph = totalGold / (time / 3600)`

---

## 4. Полная аналитика (все разрезы)

### По дням (daily):
- Общие метрики (time, xp, gold, mobs, quests, deaths, stuck)
- По уровням + по зонам внутри уровня
- По зонам + по уровням внутри зоны
- По часам (для графиков активности)

### По уровням (character.levelProgress):
- duration, xp, mobs, quests, deaths, stuck
- zones: time, deaths, stuck, mobs в каждой зоне

### По зонам (character.zoneStats):
- time, deaths, stuck, mobs, quests (за все время)

### Глобально (character.levelStats):
- deathsByLevel, stuckByLevel, mobsByLevel, questsByLevel

### По этапам (statsByStage):
- Все метрики + разбивки по уровням и зонам
- stuckByLevel, stuckByZone для каждого этапа

### События (events):
- Полный лог с timestamp, типом, уровнем, зоной

---

## 4. Система застреваний (Stuck Detection)

```lua
-- Интеграция с существующим алгоритмом
-- Zone detection: C_Map.GetBestMapForUnit("player") автоматически определяет текущую зону
if isStuck and stuckTimer >= STUCK_THRESHOLD_TIME then
    -- Увеличиваем счетчики
    currentSession.stuckCount = (currentSession.stuckCount or 0) + 1
    
    -- Получаем текущие данные (автоматическое определение зоны)
    local level = UnitLevel("player")
    local mapID = C_Map.GetBestMapForUnit("player") or 0  -- Автоопределение зоны
    
    -- Записываем событие
    table.insert(events, {
        ts = time(),
        type = "stuck",
        lvl = level,
        zone = mapID,
        duration = STUCK_THRESHOLD_TIME
    })
    
    -- Обновляем статистику по уровню
    character.levelStats.stuck[level] = (character.levelStats.stuck[level] or 0) + 1
    
    -- Обновляем статистику по зоне
    character.zoneStats[mapID].stuck = (character.zoneStats[mapID].stuck or 0) + 1
    
    -- Обновляем daily
    daily[currentDate].stuckCount = (daily[currentDate].stuckCount or 0) + 1
    daily[currentDate].levelProgress[level].stuck = (daily[currentDate].levelProgress[level].stuck or 0) + 1
    daily[currentDate].zoneStats[mapID].stuck = (daily[currentDate].zoneStats[mapID].stuck or 0) + 1
    
    -- Обновляем statsByStage
    statsByStage[currentStage].totalStuck = (statsByStage[currentStage].totalStuck or 0) + 1
    statsByStage[currentStage].stuckByLevel[level] = (statsByStage[currentStage].stuckByLevel[level] or 0) + 1
    statsByStage[currentStage].stuckByZone[mapID] = (statsByStage[currentStage].stuckByZone[mapID] or 0) + 1
end
```

---

## 6. Примеры аналитики для дашбордов

### Гистограммы:
1. **Время на каждый уровень** (character.levelProgress[N].duration)
2. **Смерти по уровням** (character.levelStats.deaths)
3. **Застревания по уровням** (character.levelStats.stuck)
4. **Смерти по зонам** (character.zoneStats[zoneID].deaths)
5. **Застревания по зонам** (character.zoneStats[zoneID].stuck)
6. **GPH по зонам** (statsByStage.FARMING.gphByZone)

### Линейные графики:
1. **Прогресс XP за день** (daily[date].hourly[h].xp)
2. **Активность по часам** (daily[date].hourly[h].time)
3. **Смерти по часам** (daily[date].hourly[h].deaths)

### Тепловые карты:
1. **Смерти: Уровень × Зона**
2. **Застревания: Уровень × Зона**
3. **Время: Уровень × Зона**

### Таблицы:
1. **Сводка по дням** (daily)
2. **Сводка по уровням** (character.levelProgress)
3. **Сводка по зонам** (character.zoneStats)
4. **События** (events)

---

## 7. Pixel Bridge V7 - Структура блоков

### Общая схема (всего 21 блок, 16x21 пикселей):
```
[0] [1] [2] [3] [4] [5] [6] [7] [8] [9] [10] [11] [12] [13] [14] [15] [16] [17] [18] [19] [20]
```

### Блоки 0-12 (существующие из V6):
- **[0]** Header (Magenta) - синхронизация
- **[1]** Level/Status/LegacyStatus
- **[2]** XP Current (3 bytes)
- **[3]** XP Max (3 bytes)
- **[4]** Wallet Gold (3 bytes) - ⚠️ В V7: changed to Gained Gold
- **[5]** Session Loot Value (3 bytes)
- **[6]** Prof 1 Part A
- **[7]** Prof 1 Part B
- **[8]** Prof 2 Part A
- **[9]** Prof 2 Part B
- **[10]** MapID
- **[11]** Misc (bagSlots, durability, deaths)
- **[12]** Footer (Cyan)

### Блоки 13-20 (новые в V7):
```lua
-- [Block 13] Stage + Session Duration
-- R: StageID (1=LEVELING, 2=PROF, 3=FARMING, 0=IDLE)
-- G: SessionHours (capped at 255)
-- B: SessionMinutes

-- [Block 14] Gained Gold (2 bytes) - золото заработанное за сессию
-- R: high byte
-- G: low byte
-- B: fractional (copper / 100)

-- [Block 15] Gained XP (3 bytes)
-- R: byte 1 (low)
-- G: byte 2
-- B: byte 3 (high)

-- [Block 16] GPH - Gold Per Hour (2 bytes)
-- R: high byte
-- G: low byte
-- B: 0

-- [Block 17] Mobs Killed this session (2 bytes)
-- R: high byte
-- G: low byte
-- B: 0

-- [Block 18] Quests Completed (1 byte) + Deaths this session
-- R: quests (capped at 255)
-- G: deaths (capped at 255)
-- B: 0

-- [Block 19] StuckCount + Current Level + Played Hours
-- R: stuckCount this session
-- G: current Level
-- B: total played hours (capped at 255)

-- [Block 20] Current Zone (MapID, 2 bytes) + Event
-- R: MapID high byte
-- G: MapID low byte
-- B: last event type (0=none, 1=death, 2=levelup, 3=stuck, 4=quest)
```

### Итоговая ширина: 21 блоков × 16 пикселей = 336 пикселей

---

## 8. План разработки

### Этап 1: База данных (1 день)
- [ ] Database.lua - полная структура
- [ ] Session.lua - управление сессиями
- [ ] Автосохранение при логауте

### Этап 2: Этапы (1 день)
- [ ] StageManager.lua
- [ ] Автопереключение по условиям
- [ ] Slash commands (/tp stage)

### Этап 3: Архивация (1 день)
- [ ] DailyArchive.lua
- [ ] Проверка даты при логине
- [ ] Агрегация в daily (все разрезы)

### Этап 4: Метрики (2 дня)
- [ ] Metrics.lua
- [ ] Подсчет всех метрик
- [ ] Обновление всех разрезов (day/level/zone/stage)

### Этап 5: События и /played (1 день)
- [ ] EventTracker.lua
- [ ] Death, levelup, prof, stuck, quest
- [ ] Обновление всех счетчиков
- [ ] Запрос и сохранение /played (RequestTimePlayed)

### Этап 6: Pixel Bridge (1 день)
- [ ] Новые блоки 13-20
- [ ] Обновленные блоки 4-5

### Этап 7: UI панель статистики (1 день)
- [ ] StatsPanel.lua - окно статистики
- [ ] Вкладки: Общая, По уровням, По зонам, По дням, События
- [ ] Обновление в реальном времени
- [ ] Кнопка открытия: /tp stats или клик по иконке Titan Panel

### Этап 8: Интеграция (1 день)
- [ ] Сборка всех модулей
- [ ] Команды /tp
- [ ] Debug output

### Этап 9: Тестирование (2 дня)
- [ ] Тест всех разрезов статистики
- [ ] Тест застреваний
- [ ] Тест архивации
- [ ] Тест UI панели

---

## 9. Команды

```lua
/tp stage [leveling|professions|farming|idle|auto]
/tp status              -- Текущая статистика (в чат)
/tp stats               -- Открыть панель статистики
/tp daily               -- Статистика за сегодня (в чат)
/tp events [limit]      -- Последние события (в чат)
/tp levels              -- Прогресс по уровням (в чат)
/tp zones               -- Статистика по зонам (в чат)
/tp stuck               -- Статистика застреваний (в чат)
/tp played              -- Показать /played (в чат)
/tp reset               -- Сброс (осторожно!)
```

## 10. UI Панель статистики

### Описание:
Отдельное окно для визуализации всех данных в игре.

### Вкладки:
1. **Общая** - текущая сессия, этап, основные метрики
2. **По уровням** - таблица с временем, смертями, застреваниями на каждом уровне
3. **По зонам** - статистика по зонам (MapID)
4. **По дням** - история за последние N дней
5. **События** - лог событий (death, levelup, stuck, etc.)
6. **Графики** - простые визуальные графики (бары)

### Открытие:
- Команда: `/tp stats`
- Клик по иконке Titan Panel (опционально)
- Кнопка в меню Titan Panel

### Обновление:
- Автоматическое обновление каждые 5 секунд
- Или по событию (чтобы не нагружать)

---

## 11. Для Sync Agent

```json
{
  "character": "BotName - RealmName",
  "data": {
    "currentSession": { ... },
    "daily": { "2026-01-31": { ... } },
    "events": [ ... ],
    "statsByStage": { ... },
    "character": {
      "levelProgress": { ... },
      "zoneStats": { ... },
      "levelStats": { ... }
    }
  }
}
```
