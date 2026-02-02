# TitanPerformance V7 - Анализ аналитики

## Сводка анализа

Дата анализа: 2026-01-31
Версия аддона: V7

---

## 1. Структура SavedVariables (TitanPerfDB)

### 1.1 Глобальная структура

```lua
TitanPerfDB = {
    config = {
        version = 7,
        currentStage = "LEVELING",  -- LEVELING | PROFESSIONS | FARMING | IDLE
        autoStage = true,
    },
    
    -- Данные по персонажам (Key = "Name - Realm")
    ["BotName - RealmName"] = {
        -- Текущая сессия
        currentSession = { ... },
        
        -- Данные персонажа
        character = { ... },
        
        -- Ежедневная статистика
        daily = { ... },
        
        -- События
        events = { ... },
        
        -- Статистика по этапам
        statsByStage = { ... },
    }
}
```

### 1.2 Структура currentSession

| Поле | Тип | Описание |
|------|-----|----------|
| stage | string | Текущий этап (LEVELING/PROFESSIONS/FARMING) |
| status | string | active \| paused |
| startTime | number | UNIX timestamp начала сессии |
| loginTime | number | UNIX timestamp входа в игру |
| totalTime | number | Накопленное время (секунды) |
| currentDate | string | Дата сессии (YYYY-MM-DD) |
| startLevel | number | Уровень на начало сессии |
| startXP | number | Опыт на начало сессии |
| startGold | number | Золото на начало сессии (меди) |
| startProfessions | table | { [name] = rank } |
| gainedXP | number | Получено опыта |
| gainedGold | number | Получено золота (из торговли) |
| lootedValue | number | Стоимость лута (золото) |
| deaths | number | Количество смертей |
| mobsKilled | number | Убито мобов |
| questsCompleted | number | Выполнено квестов |
| stuckCount | number | Количество застреваний |
| currentZone | number | ID текущей зоны (mapID) |
| zoneEnterTime | number | Время входа в зону |
| killedMobs | table | { [mobName] = count } |

### 1.3 Структура character

| Поле | Тип | Описание |
|------|-----|----------|
| firstSeen | number | UNIX timestamp первого входа |
| totalPlayTime | number | Общее время игры (секунды) |
| played.total | number | /played общее |
| played.level | number | /played на текущем уровне |
| played.lastChecked | number | Время последней проверки /played |
| levelProgress | table | { [level] = { duration, xpGained, deaths, stuck, mobs, quests } } |
| professionProgress | table | { [profName] = { [rank] = { timestamp, maxRank } } } |
| zoneStats | table | { [mapID] = { name, time, deaths, stuck, mobsKilled, quests, goldGained, subZones } } |
| levelStats | table | { deaths = {}, stuck = {}, mobs = {}, quests = {} } |

### 1.4 Структура daily

```lua
daily["YYYY-MM-DD"] = {
    totalTime = 0,           -- Общее время
    stage = "LEVELING",      -- Основной этап дня
    xpGained = 0,            -- Получено опыта
    goldGained = 0,          -- Получено золота
    mobsKilled = 0,          -- Убито мобов
    questsCompleted = 0,     -- Выполнено квестов
    deaths = 0,              -- Смертей
    stuckCount = 0,          -- Застреваний
    levelProgress = {},      -- Прогресс по уровням
    zoneStats = {},          -- Статистика по зонам
    hourly = {               -- Почасовая статистика
        [0-23] = {
            time = 0,
            deaths = 0,
            xp = 0,
            gold = 0,
            mobs = 0,
            quests = 0,
            stuck = 0,
            level = 0,
            stage = "",
            professions = {},
            gph = 0,
        }
    },
}
```

### 1.5 Структура events

```lua
events = {
    [1] = {
        ts = 1710000000,     -- Timestamp
        type = "death",      -- death | levelup | quest | prof | stuck
        lvl = 25,            -- Уровень персонажа
        zone = 123,          -- Map ID
        zoneName = "Zone",   -- Название зоны
        stage = "LEVELING",  -- Текущий этап
        -- Дополнительные поля по типу события:
        -- death: killerType, killerName
        -- levelup: from, to
        -- prof: name, rank, maxRank
        -- stuck: duration
        -- quest: id
    }
}
```

### 1.6 Структура statsByStage

```lua
statsByStage = {
    LEVELING = {
        totalTime = 0,
        totalXP = 0,
        totalDeaths = 0,
        totalMobs = 0,
        totalQuests = 0,
        totalStuck = 0,
        levelTime = {},        -- { [level] = time }
        deathsByLevel = {},    -- { [level] = count }
        stuckByLevel = {},     -- { [level] = count }
        deathsByZone = {},     -- { [mapID] = count }
        stuckByZone = {},      -- { [mapID] = count }
        mobsByZone = {},       -- { [mapID] = count }
        questsByZone = {},     -- { [mapID] = count }
    },
    PROFESSIONS = {
        totalTime = 0,
        totalStuck = 0,
        professions = {},      -- { [name] = { time, skillUps } }
    },
    FARMING = {
        totalTime = 0,
        totalGold = 0,
        totalStuck = 0,
        avgGPH = 0,
        bestGPH = 0,
        worstGPH = 0,
        gphByZone = {},        -- { [mapID] = gph }
        stuckByZone = {},      -- { [mapID] = count }
        deathsByZone = {},     -- { [mapID] = count }
    }
}
```

---

## 2. Реализованная аналитика по этапам

### 2.1 ЭТАП: LEVELING (Прокачка)

#### ✅ Реализованные метрики

| Метрика | Где хранится | Как собирается |
|---------|--------------|----------------|
| **Время на уровень** | character.levelProgress[level].duration | Session:HandleLevelUp() |
| **XP получено** | currentSession.gainedXP, daily.xpGained | Session:Update() каждые 5 сек |
| **XP/час (XPH)** | Расчетное | Metrics:CalculateXPH() |
| **Смерти по уровням** | levelStats.deaths[level], deathsByLevel | Session:AddDeath() |
| **Застревания по уровням** | levelStats.stuck[level], stuckByLevel | Session:AddStuck() |
| **Убито мобов** | session.mobsKilled, levelStats.mobs[level] | EventTracker:OnCombatLogEvent() |
| **Мобы/час (MPH)** | Расчетное | Metrics:CalculateMPH() |
| **Выполнено квестов** | session.questsCompleted, levelStats.quests[level] | EventTracker:OnQuestTurnedIn() |
| **Время в зонах** | character.zoneStats[mapID].time | Session:Update() |
| **Смерти в зонах** | zoneStats[mapID].deaths | Session:AddDeath() |
| **Почасовая активность** | daily.hourly[hour] | Session:UpdateHourlyStats() |
| **Прогресс по уровням** | character.levelProgress[level] | Session:HandleLevelUp() |
| **Список убитых мобов** | session.killedMobs[mobName] | Session:AddMobKill() |

#### 📊 Расчетные метрики

| Метрика | Формула | Где используется |
|---------|---------|------------------|
| XPH | xp / (time / 3600) | Metrics:CalculateXPH() |
| MPH | mobs / (time / 3600) | Metrics:CalculateMPH() |
| Среднее время на уровень | totalLevelTime / levelCount | StatsPanel:GetLevelsContent() |

---

### 2.2 ЭТАП: PROFESSIONS (Профессии)

#### ✅ Реализованные метрики

| Метрика | Где хранится | Как собирается |
|---------|--------------|----------------|
| **Время на этапе** | statsByStage.PROFESSIONS.totalTime | DailyArchive:UpdateStageStats() |
| **Прогресс профессий** | character.professionProgress[profName] | StageManager:HandleProfessionSkillUp() |
| **Текущий ранг профессий** | session.startProfessions | Database:CreateNewSession() |
| **Застревания** | statsByStage.PROFESSIONS.totalStuck | Session:AddStuck() |
| **Авто-переключение этапов** | config.autoStage | StageManager:CheckAutoSwitch() |

#### ⚠️ Частично реализовано

| Метрика | Статус | Примечание |
|---------|--------|------------|
| **Материалы** | ❌ Не реализовано | Нет отслеживания собранных материалов |
| **Время на прокачку профессии** | ⚠️ Частично | Есть timestamp для каждого rank, но нет агрегации |
| **GPH для профессий** | ❌ Не реализовано | Нет отслеживания дохода от профессий |

---

### 2.3 ЭТАП: FARMING (Фарм)

#### ✅ Реализованные метрики

| Метрика | Где хранится | Как собирается |
|---------|--------------|----------------|
| **Время на этапе** | statsByStage.FARMING.totalTime | DailyArchive:UpdateStageStats() |
| **Золото получено** | session.gainedGold + session.lootedValue | Session:Update(), Session:AddLootValue() |
| **Золото/час (GPH)** | Расчетное | Metrics:CalculateGPH() |
| **Средний GPH** | statsByStage.FARMING.avgGPH | DailyArchive:UpdateStageStats() |
| **Лучший GPH** | statsByStage.FARMING.bestGPH | DailyArchive:UpdateStageStats() |
| **Худший GPH** | statsByStage.FARMING.worstGPH | DailyArchive:UpdateStageStats() |
| **GPH по зонам** | statsByStage.FARMING.gphByZone[mapID] | DailyArchive:UpdateStageStats() |
| **Смерти в зонах** | statsByStage.FARMING.deathsByZone[mapID] | Session:AddDeath() |
| **Застревания в зонах** | statsByStage.FARMING.stuckByZone[mapID] | Session:AddStuck() |
| **Стоимость лута** | session.lootedValue | EventTracker:OnChatMsgLoot() |

#### 📊 Расчетные метрики

| Метрика | Формула | Где используется |
|---------|---------|------------------|
| GPH | gold / (time / 3600) | Metrics:CalculateGPH() |
| Средний GPH | totalGold / (totalTime / 3600) | DailyArchive:UpdateStageStats() |

---

## 3. Сравнение с PRD: Что реализовано vs Что планировалось

### 3.1 Сессии и время

| Требование PRD | Статус | Реализация |
|----------------|--------|------------|
| currentSession.status | ✅ | Реализовано (active \| paused) |
| currentSession.startTime | ✅ | Реализовано |
| currentSession.totalTime | ✅ | Реализовано |
| startXP, startGold anchor points | ✅ | Реализовано |
| gainedXP, gainedGold, lootedValue | ✅ | Реализовано |
| deaths | ✅ | Реализовано |
| Resume session on login | ✅ | Session:Init() |
| New session on first run | ✅ | Session:Init() |
| Archive on date change | ✅ | DailyArchive:CheckDateChange() |
| Reset command (/tp reset) | ✅ | SlashCommands:HandleResetCommand() |

### 3.2 История (history)

| Требование PRD | Статус | Реализация |
|----------------|--------|------------|
| history массив с сессиями | ⚠️ Частично | Используется daily вместо history |
| date, duration, xp, gold, lootVal, deaths | ✅ | В daily архиве |
| Автоматическая архивация | ✅ | DailyArchive:ArchiveSession() |

**Примечание:** В PRD планировался массив `history`, но в реализации используется более продвинутая структура `daily` с почасовой детализацией.

### 3.3 Pixel Bridge (Real-Time)

| Требование PRD | Статус | Примечание |
|----------------|--------|------------|
| Блок 1: StatusCode | ✅ | StatusIndicator модуль |
| Блок 4: gainedGold | ✅ | Передается в пиксели |
| Блок 5: lootedValue | ✅ | Передается в пиксели |
| Счетчики сессии (не сырые данные) | ✅ | Реализовано |

---

## 4. Чего не хватает для полной аналитики

### 4.1 Критические недостающие метрики

#### 🔴 LEVELING

| Метрика | Приоритет | Описание |
|---------|-----------|----------|
| **XP до следующего уровня** | Высокий | Не отслеживается оставшийся XP |
| **Время до апгрейда (ETA)** | Высокий | Нет расчета времени до следующего уровня |
| **Эффективность квестов vs гринда** | Средний | Нет сравнения XP/час от квестов и мобов |
| **Смерти от PvP vs PvE** | Средний | Есть killerType, но нет агрегации |
| **Сложность зон** | Средний | Нет индекса смертей/час по зонам |

#### 🔴 PROFESSIONS

| Метрика | Приоритет | Описание |
|---------|-----------|----------|
| **Материалы собрано** | Высокий | Нет отслеживания количества материалов |
| **Время на 1 skill point** | Высокий | Нет расчета эффективности прокачки |
| **Золото потрачено на материалы** | Средний | Нет отслеживания расходов |
| **Прибыль от крафта** | Средний | Нет отслеживания созданных предметов |
| **Эффективность по профессиям** | Низкий | Нет сравнения разных профессий |

#### 🔴 FARMING

| Метрика | Приоритет | Описание |
|---------|-----------|----------|
| **Детализация лута** | Высокий | Нет списка конкретных предметов |
| **Редкие дропы** | Средний | Нет отслеживания редких предметов |
| **Сравнение GPH по времени суток** | Средний | Нет анализа эффективности по часам |
| **ROI по зонам** | Средний | Нет учета времени на перемещение |
| **Статистика по типам мобов** | Низкий | Нет анализа что лучше фармить |

### 4.2 Отсутствующие функции анализа

| Функция | Приоритет | Описание |
|---------|-----------|----------|
| **Тренды за неделю/месяц** | Высокий | Нет долгосрочной аналитики |
| **Сравнение персонажей** | Средний | Нет сравнения между ботами |
| **Прогнозирование** | Средний | Нет прогноза времени до цели |
| **Экспорт данных** | Высокий | Нет JSON/CSV экспорта для внешнего анализа |
| **Оповещения** | Средний | Нет алертов при низком GPH/XPH |
| **Heatmap зон** | Низкий | Нет визуализации эффективности зон |

---

## 5. Рекомендации по доработке

### 5.1 Приоритет: Высокий

#### 1. Добавить отслеживание материалов (PROFESSIONS)
```lua
-- В Database.lua добавить в daily:
materialsGathered = {
    [itemID] = {
        name = "Copper Ore",
        count = 150,
        sessions = 5,
    }
}
```

#### 2. Добавить ETA до следующего уровня (LEVELING)
```lua
-- В Metrics.lua добавить:
function addon.Metrics:CalculateLevelETA()
    local currentXP = UnitXP("player")
    local maxXP = UnitXPMax("player")
    local remainingXP = maxXP - currentXP
    local xph = self:GetCurrentXPH()
    return remainingXP / (xph / 3600)  -- секунд до апа
end
```

#### 3. Добавить экспорт данных
```lua
-- В SlashCommands.lua добавить:
/tp export json  -- экспорт в JSON
/tp export csv   -- экспорт в CSV
```

#### 4. Детализация лута (FARMING)
```lua
-- В Database.lua добавить:
lootDetails = {
    [itemID] = {
        name = "",
        count = 0,
        totalValue = 0,
        sessions = {},
    }
}
```

### 5.2 Приоритет: Средний

#### 5. Добавить алерты
```lua
-- В новом модуле Alerts.lua:
- Низкий GPH (ниже порога)
- Высокая смертность (больше X смертей/час)
- Долгое застревание
- Низкий XPH
```

#### 6. Улучшить аналитику профессий
```lua
-- В statsByStage.PROFESSIONS добавить:
professions = {
    [name] = {
        timeSpent = 0,
        skillUps = 0,
        materialsUsed = {},
        avgTimePerPoint = 0,
    }
}
```

#### 7. Добавить сравнение сессий
```lua
-- В Metrics.lua добавить:
function addon.Metrics:CompareSessions(date1, date2)
    -- Сравнение метрик между днями
end
```

### 5.3 Приоритет: Низкий

#### 8. Визуальные улучшения UI
- Графики трендов (требует библиотеки)
- Heatmap зон
- Прогресс-бары для уровней/профессий

#### 9. Интеграция с внешними сервисами
- Отправка данных на сервер (HTTP API)
- Discord webhook для алертов
- Синхронизация между устройствами

#### 10. Оптимизации
- Сжатие старых данных
- Авто-очистка событий старше N дней
- Агрегация почасовых данных в дневные

---

## 6. Итоговая таблица покрытия метрик

| Этап | Метрик планировалось | Метрик реализовано | Покрытие |
|------|---------------------|-------------------|----------|
| LEVELING | 12 | 13 | 108% ✅ |
| PROFESSIONS | 8 | 5 | 63% ⚠️ |
| FARMING | 10 | 10 | 100% ✅ |
| **ИТОГО** | **30** | **28** | **93%** |

### Легенда:
- ✅ Полностью реализовано
- ⚠️ Частично реализовано
- ❌ Не реализовано

---

## 7. Структура файлов модуля

```
TitanPerformance/
├── TitanPerformance.toc          # Манифест (SavedVariables: TitanPerfDB)
├── TitanPerformance.lua          # Основной файл (Titan Panel интеграция)
├── Modules/
│   ├── Database.lua              # Структура БД, инициализация
│   ├── Session.lua               # Управление сессиями, обновление метрик
│   ├── StageManager.lua          # Управление этапами (LEVELING/PROFESSIONS/FARMING)
│   ├── EventTracker.lua          # Отслеживание событий WoW
│   ├── Metrics.lua               # Расчетные метрики (GPH, XPH, MPH)
│   ├── DailyArchive.lua          # Архивация сессий по дням
│   ├── StatsPanel.lua            # UI панель статистики
│   ├── StatusIndicator.lua       # Индикатор статуса для Pixel Bridge
│   ├── SlashCommands.lua         # Команды /tp
│   └── Integration.lua           # Интеграция с другими аддонами
```

---

## 8. Выводы

### Что сделано отлично:
1. **Архитектура "Черного Ящика"** - аддон полностью автономен
2. **Стабильность сессий** - корректная работа при релогах
3. **Детализация LEVELING** - исчерпывающая аналитика прокачки
4. **Почасовая статистика** - гранулярность данных
5. **Зональная аналитика** - отслеживание по локациям
6. **Событийная модель** - полный лог действий

### Что требует доработки:
1. **PROFESSIONS** - недостаточно метрик для анализа эффективности
2. **Отслеживание материалов** - критично для профессий
3. **Экспорт данных** - необходим для внешней аналитики
4. **ETA и прогнозы** - важно для планирования
5. **Алерты** - нужны для оперативного реагирования

### Общая оценка: **8/10**
- LEVELING: 10/10 ✅
- PROFESSIONS: 5/10 ⚠️
- FARMING: 9/10 ✅
