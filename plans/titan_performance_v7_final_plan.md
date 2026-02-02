# TitanPerformance V7 - Финальный план реализации

## 1. Концепция "Этапы" (Stages/Life Stages)

Бот проходит через жизненные этапы, которые меняются автоматически по достижению целей.

### Этапы:
1. **LEVELING** - прокачка до максимального уровня
2. **PROFESSIONS** - прокачка профессий до максимума
3. **FARMING** - фарм золота
4. **IDLE** - простой

### Автоматическое переключение этапов:
- **LEVELING → PROFESSIONS:** когда `playerLevel == maxLevel`
- **PROFESSIONS → FARMING:** когда ВСЕ изученные профессии == maxRank
- **PROFESSIONS остается:** если изучена новая профессия (не maxRank)
- **FARMING:** финальный этап

### Ручное управление:
```lua
/tp stage leveling      -- Принудительно переключить
/tp stage professions
/tp stage farming
/tp stage idle          -- Пауза
/tp stage auto          -- Вернуть автоопределение
```

---

## 2. Оптимизированная структура БД (TitanPerfDB)

**Принцип:** Только агрегированные данные, нет детального лута/мобов.

```lua
TitanPerfDB = {
    config = {
        version = 7,
        currentStage = "LEVELING",
        autoStage = true,  -- Автопереключение этапов
    },

    ["BotName - RealmName"] = {
        
        -- ============================================
        -- ОБЩАЯ СТАТИСТИКА ПЕРСОНАЖА
        -- ============================================
        character = {
            firstSeen = 1710000000,
            totalPlayTime = 0,
            
            -- Прогресс уровней: время на каждый уровень
            levelProgress = {
                [15] = { 
                    duration = 36000,           -- 10 часов
                    xpGained = 15000,
                    mobsKilled = 500,
                    questsCompleted = 25,
                    deaths = 3,
                    deathsByZone = { ["Durotar"] = 2, ["Barrens"] = 1 },
                },
                [16] = { ... },
            },
            
            -- Прогресс профессий
            professionProgress = {
                ["Mining"] = {
                    [1] = { duration = 20000, pointsGained = 75 },
                    [75] = { duration = 20000, pointsGained = 75 },
                },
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
            stuckCount = 1,  -- Счетчик застреваний
        },

        -- ============================================
        -- ИСТОРИЯ ПО ДНЯМ
        -- ============================================
        daily = {
            ["2026-01-31"] = {
                totalTime = 16200,      -- 4.5 часов
                stage = "LEVELING",
                
                -- Метрики дня
                xpGained = 25000,
                goldGained = 15000,
                mobsKilled = 80,
                questsCompleted = 15,
                deaths = 1,
                stuckCount = 0,
                
                -- По уровням (если качнул несколько)
                levelProgress = {
                    [15] = { time = 3600, xpGained = 10000, deaths = 1, mobsKilled = 40 },
                    [16] = { time = 3600, xpGained = 15000, deaths = 0, mobsKilled = 40 },
                },
                
                -- По зонам (MapID)
                zoneStats = {
                    [14] = { time = 7200, deaths = 1, mobsKilled = 50 },  -- Durotar
                    [17] = { time = 5400, deaths = 0, mobsKilled = 30 },  -- Barrens
                },
            },
        },

        -- ============================================
        -- СОБЫТИЯ (Events) - только важные
        -- ============================================
        events = {
            { ts = 1710003600, type = "death", lvl = 15, zone = 14 },
            { ts = 1710010800, type = "levelup", from = 15, to = 16 },
            { ts = 1710014400, type = "prof", name = "Mining", from = 50, to = 51 },
            { ts = 1710018000, type = "stuck", zone = 14, duration = 15 },
            { ts = 1710021600, type = "quest", id = 12345, lvl = 16 },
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
                avgXpPerHour = 7500,
                -- Время на каждый уровень
                levelTime = { [15] = 36000, [16] = 28800, [17] = 32400 },
                -- Смерти по уровням
                deathsByLevel = { [15] = 3, [16] = 1, [17] = 1 },
                -- Смерти по зонам (MapID)
                deathsByZone = { [14] = 2, [17] = 3 },
            },
            PROFESSIONS = {
                totalTime = 36000,
                professions = {
                    ["Mining"] = { pointsGained = 150, timeSpent = 18000 },
                    ["Herbalism"] = { pointsGained = 150, timeSpent = 18000 },
                },
            },
            FARMING = {
                totalTime = 54000,
                totalGold = 150000,
                avgGPH = 10000,
                bestGPH = 15000,
                worstGPH = 5000,
                gphByZone = { [1431] = 12000, [1446] = 8000 },  -- Зоны фарма
            },
        },
    }
}
```

---

## 3. Отслеживаемые метрики

### По дням (daily):
- `totalTime` - время игры
- `xpGained` - опыт
- `goldGained` - золото
- `mobsKilled` - мобов убито
- `questsCompleted` - квестов выполнено
- `deaths` - смертей
- `stuckCount` - застреваний
- `levelProgress` - по уровням
- `zoneStats` - по зонам (MapID)

### По уровням (character.levelProgress):
- `duration` - время на уровень
- `xpGained` - опыт получен
- `mobsKilled` - мобов убито
- `questsCompleted` - квестов
- `deaths` - смертей
- `deathsByZone` - смерти по зонам

### События (events):
- `death` - смерть (уровень, зона)
- `levelup` - повышение уровня
- `prof` - повышение профессии
- `stuck` - застревание (зона, длительность)
- `quest` - выполнение квеста

---

## 4. Система застреваний (Stuck Detection)

Используется существующий алгоритм в Pixel Bridge V6:

```lua
-- Существующий код (lines 1007-1043)
if isStuck then
    stuckTimer = stuckTimer + UPDATE_INTERVAL
    if stuckTimer >= STUCK_THRESHOLD_TIME then
        -- ЗАСТРЕЛ!
        currentSession.stuckCount = (currentSession.stuckCount or 0) + 1
        
        -- Записать событие
        table.insert(events, {
            ts = time(),
            type = "stuck",
            zone = mapID,
            duration = STUCK_THRESHOLD_TIME
        })
    end
end
```

---

## 5. Pixel Bridge V7

### Блоки 0-12: как в V6

### Новые блоки:
```lua
-- [Block 13] Stage + Session Duration
-- R: StageID (1=LEVELING, 2=PROF, 3=FARMING, 0=IDLE)
-- G: SessionHours (capped at 255)
-- B: SessionMinutes

-- [Block 14] Gained Gold (2 bytes)

-- [Block 15] Gained XP (3 bytes)

-- [Block 16] GPH (2 bytes)

-- [Block 17] Mobs Killed (2 bytes)

-- [Block 18] Quests Completed (1 byte)

-- [Block 19] Deaths + StuckCount
-- R: Deaths (capped at 255)
-- G: StuckCount (capped at 255)
-- B: Current Level
```

---

## 6. План разработки

### Этап 1: База данных (1 день)
- [ ] Database.lua - инициализация структуры
- [ ] Session.lua - управление сессиями
- [ ] Автосохранение при логауте

### Этап 2: Этапы (1 день)
- [ ] StageManager.lua
- [ ] Автопереключение по условиям
- [ ] Slash commands (/tp stage)

### Этап 3: Архивация (1 день)
- [ ] DailyArchive.lua
- [ ] Проверка даты при логине
- [ ] Агрегация в daily

### Этап 4: Метрики (2 дня)
- [ ] Metrics.lua
- [ ] Подсчет XP, золота, мобов, квестов
- [ ] Расчет GPH, XP/hour
- [ ] Статистика по уровням и зонам

### Этап 5: События (1 день)
- [ ] EventTracker.lua
- [ ] Death, levelup, prof, stuck, quest
- [ ] Счетчик застреваний

### Этап 6: Pixel Bridge (1 день)
- [ ] Новые блоки 13-19
- [ ] Обновленные блоки 4-5 (gained вместо total)

### Этап 7: Интеграция (1 день)
- [ ] Сборка всех модулей
- [ ] Команды /tp
- [ ] Debug output

### Этап 8: Тестирование (2 дня)
- [ ] Тест этапов и автопереключения
- [ ] Тест архивации по дням
- [ ] Тест событий

---

## 7. Команды

```lua
/tp stage [leveling|professions|farming|idle|auto]
/tp status              -- Текущая статистика
/tp daily               -- Статистика за сегодня
/tp events [limit]      -- Последние события
/tp levels              -- Прогресс по уровням
/tp zones               -- Статистика по зонам
/tp reset               -- Сброс (осторожно!)
```

---

## 8. Для Sync Agent

```json
{
  "character": "BotName - RealmName",
  "data": {
    "currentSession": { ... },
    "daily": { "2026-01-31": { ... } },
    "events": [ ... ],
    "statsByStage": { ... }
  }
}
```

---

## 9. Примеры аналитики

### Гистограммы:
- Время на каждый уровень
- Смерти по уровням
- Смерти по зонам (MapID)
- GPH по зонам

### Линейные графики:
- Прогресс XP за день
- Накопленное золото

### Таблицы:
- Сводка по дням
- События (смерти, застревания)
