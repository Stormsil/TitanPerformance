# Описание модулей TitanPerformance V7

Подробное описание каждого модуля аддона.

## Содержание
1. [Integration](#integration-module)
2. [Database](#database-module)
3. [Session](#session-module)
4. [StageManager](#stagemanager-module)
5. [EventTracker](#eventtracker-module)
6. [Metrics](#metrics-module)
7. [DailyArchive](#dailyarchive-module)
8. [StatsPanel](#statspanel-module)
9. [StatusIndicator](#statusindicator-module)
10. [SlashCommands](#slashcommands-module)

---

## Integration Module

**Файл:** `Modules/Integration.lua`

### Назначение
Точка входа в аддон. Управляет жизненным циклом, инициализирует все модули при загрузке.

### Основные функции

#### Жизненный цикл

```lua
-- События, которые обрабатывает Integration:
ADDON_LOADED     → addon:OnAddonLoaded()
PLAYER_LOGIN     → addon:OnPlayerLogin()
PLAYER_LOGOUT    → addon:OnPlayerLogout()
```

#### Порядок инициализации

```
OnAddonLoaded:
  └─ Database:Init()

OnPlayerLogin:
  ├─ Session:Init()
  ├─ StageManager:Init()
  ├─ EventTracker:Init()
  ├─ StatusIndicator:Init()
  ├─ StatsPanel:Init()
  ├─ SlashCommands:Init()
  ├─ DailyArchive:CheckDateChange()
  └─ DailyArchive:CleanOldData(60)

OnPlayerLogout:
  ├─ Session:Pause()
  └─ StageManager:StopAutoDetection()
```

### Зависимости
- Все остальные модули

### Примечания
- Не имеет публичного API
- Создает фрейм для обработки событий
- Выводит сообщение "TitanPerformance V7: Ready!" при готовности

---

## Database Module

**Файл:** `Modules/Database.lua`

### Назначение
Управление сохранением и загрузкой всех данных аддона. Центральное хранилище информации.

### Структура данных

```lua
TitanPerfDB = {
    -- Глобальная конфигурация
    config = {
        version = 7,
        currentStage = "LEVELING",
        autoStage = true,
    },
    
    -- Данные персонажей ["Имя - Сервер"]
    ["Player - Realm"] = {
        character = { ... },
        currentSession = { ... },
        daily = { ... },
        events = { ... },
        statsByStage = { ... },
    }
}
```

### Основные функции

#### Инициализация
- `Init()` — создание структур данных
- `Migrate(oldVersion)` — миграция между версиями

#### Управление сессиями
- `CreateNewSession()` — создание новой сессии
- `GetCurrentSession()` — получение текущей сессии
- `SaveCurrentSession(session)` — сохранение сессии

#### Управление данными
- `GetCharData()` — данные персонажа
- `GetConfig()` / `SetConfig(key, value)` — конфигурация
- `AddEvent(eventType, data)` — добавление события
- `GetOrCreateDaily(dateKey)` — дневная статистика
- `UpdateZoneStats(mapID, stats)` — обновление зон

### Зависимости
- API WoW: `UnitLevel`, `UnitXP`, `GetMoney`, `GetRealmName`, `UnitName`
- API WoW: `C_Map.GetBestMapForUnit`, `C_Map.GetMapInfo`

### Особенности
- Использует `SavedVariables: TitanPerfDB`
- Автоматическая миграция при обновлении версии
- Лимит событий: последние 1000

---

## Session Module

**Файл:** `Modules/Session.lua`

### Назначение
Управление игровыми сессиями. Отслеживает прогресс в реальном времени.

### Что отслеживается
- Опыт (XP)
- Золото (с умной фильтрацией торговых окон)
- Убитые мобы
- Завершенные квесты
- Смерти
- Застревания
- Время в зонах

### Основные функции

#### Управление сессией
- `Init()` — инициализация/возобновление
- `Update()` — обновление данных (каждые 5 сек)
- `Pause()` — пауза при выходе
- `Resume()` — возобновление

#### Отслеживание активности
- `AddMobKill(mobName)` — убийство моба
- `AddQuest()` — квест выполнен
- `AddDeath(deathInfo)` — смерть
- `AddStuck(duration)` — застревание
- `AddLootValue(value)` — добыча

#### Почасовая статистика
- `UpdateHourlyStats()` — обновление часовой статистики
- `UpdateHourlyXP(xpAmount)` — XP за час
- `UpdateHourlyGold(goldAmount)` — золото за час
- `UpdateHourlyDeath()` — смерти за час
- `UpdateHourlyQuest()` — квесты за час
- `UpdateHourlyStuck()` — застревания за час
- `UpdateHourlyMob()` — мобы за час

#### Умное отслеживание золота
```lua
-- Не отслеживает золото когда открыты:
- Почта (MailFrame)
- Аукцион (AuctionFrame)
- Банк гильдии (GuildBankFrame)
- Банк (BankFrame)
- Торговец (MerchantFrame)
- Диалог (GossipFrame)
```

### Зависимости
- `addon.Database`
- `addon.EventTracker` (для проверки торговых окон)

### Таймеры
- Обновление: каждые 5 секунд (`C_Timer.NewTicker`)

---

## StageManager Module

**Файл:** `Modules/StageManager.lua`

### Назначение
Управление игровыми стадиями (LEVELING, PROFESSIONS, FARMING, IDLE).

### Стадии

```lua
STAGES = {
    IDLE = {
        id = "IDLE",
        name = "Idle",
        track = false,  -- Не отслеживать статистику
    },
    
    LEVELING = {
        id = "LEVELING",
        name = "Leveling",
        track = true,
        metrics = { "xp", "levels", "mobs", "deaths", "quests", "time", "stuck" },
    },
    
    PROFESSIONS = {
        id = "PROFESSIONS",
        name = "Professions",
        track = true,
        metrics = { "professionPoints", "time", "materials", "stuck" },
    },
    
    FARMING = {
        id = "FARMING",
        name = "Farming",
        track = true,
        metrics = { "gold", "lootValue", "gph", "mobs", "time", "stuck" },
    },
}
```

### Авто-переключение

```
LEVELING → PROFESSIONS: когда уровень >= максимального
PROFESSIONS → FARMING: когда все профессии максимальны
FARMING → PROFESSIONS: когда изучена новая профессия
```

### Основные функции

- `Init()` — инициализация и запуск авто-детекции
- `GetCurrentStage()` — текущая стадия
- `SetStage(newStage, force)` — установить стадию
- `CheckAutoSwitch()` — проверить авто-переключение
- `SetAutoStage(enabled)` — вкл/выкл авто-режим
- `GetStageInfo(stageId)` — информация о стадии
- `GetAllStages()` — все стадии
- `GetProfessionsInfo()` — информация о профессиях
- `AreAllProfessionsMaxed()` — проверка профессий
- `HandleProfessionSkillUp(profName, newRank, maxRank)` — обработка прокачки
- `PrintStatus()` — вывод статуса

### Зависимости
- `addon.Database`
- `addon.DailyArchive` (для архивации при смене стадии)

### Таймеры
- Проверка авто-переключения: каждые 10 секунд

---

## EventTracker Module

**Файл:** `Modules/EventTracker.lua`

### Назначение
Отслеживание игровых событий через систему событий WoW.

### Отслеживаемые события

```lua
-- Боевые события
COMBAT_LOG_EVENT_UNFILTERED  -- Убийства мобов, смерть
PLAYER_DEAD                  -- Смерть игрока

-- Прогресс
PLAYER_LEVEL_UP              -- Повышение уровня
QUEST_TURNED_IN              -- Сдача квеста
CHAT_MSG_SKILL               -- Повышение навыка

-- Добыча
CHAT_MSG_LOOT                -- Получение предмета
CHAT_MSG_MONEY               -- Получение денег

-- Зоны
ZONE_CHANGED_NEW_AREA        -- Смена зоны

-- Время
TIME_PLAYED_MSG              -- Статистика времени
```

### Основные функции

#### Инициализация
- `Init()` — создание фрейма, регистрация событий
- `RegisterEvents()` — регистрация всех событий
- `OnEvent(event, ...)` — диспетчер событий

#### Проверки состояния
- `IsTradingWindowOpen()` — открыто ли торговое окно
- `IsMailOpen()` — открыта ли почта
- `IsAuctionOpen()` — открыт ли аукцион
- `IsGuildBankOpen()` — открыт ли банк гильдии
- `IsBankOpen()` — открыт ли банк
- `IsMerchantOpen()` — открыт ли торговец
- `IsGossipOpen()` — открыт ли диалог
- `IsValidForGoldTracking()` — можно ли отслеживать золото
- `IsExcludedFromStuckDetection()` — исключить из stuck detection
- `HasResurrectionSickness()` — болезнь воскрешения
- `IsPlayerCasting()` — кастует ли игрок

#### Обработчики событий
- `OnCombatLogEvent(...)` — Combat Log (убийства, урон)
- `OnPlayerDead()` — смерть игрока
- `OnLevelUp(newLevel)` — повышение уровня
- `OnQuestTurnedIn(questID, xpReward, moneyReward)` — квест
- `OnChatMsgLoot(msg)` — добыча предметов
- `OnChatMsgMoney(msg)` — добыча денег
- `OnChatMsgSkill(msg)` — повышение навыка
- `OnZoneChanged()` — смена зоны
- `OnTimePlayedMsg(...)` — время игры

### Детекция убийств

```lua
-- Алгоритм:
1. Отслеживать нанесенный урон по NPC
2. Запоминать GUID врагов, которых атаковал игрок
3. При UNIT_DIED проверять, наш ли это был враг
4. Засчитывать убийство если:
   - Враг был в списке отслеживаемых
   - Игрок/пет нанес последний удар
```

### Детекция смерти

```lua
-- Определение убийцы:
1. Анализировать последние 30 секунд combat log
2. Найти источник наибольшего урона
3. Определить тип: Player, Creature, Environment
4. Сохранить имя убийцы
```

### Профессии

```lua
-- Основные профессии (отслеживаются):
MAIN_PROFESSIONS = {
    -- Сбор
    ["Mining"] = true,
    ["Herbalism"] = true,
    ["Skinning"] = true,
    -- Крафт
    ["Alchemy"] = true,
    ["Blacksmithing"] = true,
    ["Enchanting"] = true,
    ["Engineering"] = true,
    ["Inscription"] = true,
    ["Jewelcrafting"] = true,
    ["Leatherworking"] = true,
    ["Tailoring"] = true,
}
```

### Зависимости
- `addon.Session`
- `addon.Database`
- `addon.StageManager`
- `addon.Metrics`

---

## Metrics Module

**Файл:** `Modules/Metrics.lua`

### Назначение
Расчет игровых метрик и форматирование данных для отображения.

### Расчет метрик

#### Gold Per Hour (GPH)
```lua
function addon.Metrics:CalculateGPH(copper, duration)
    -- copper: золото в меди
    -- duration: время в секундах
    -- returns: золото в час
end

-- Пример:
CalculateGPH(50000, 3600)  -- 5g за 1 час → 5
```

#### XP Per Hour (XPH)
```lua
function addon.Metrics:CalculateXPH(xp, duration)
    -- xp: полученный опыт
    -- duration: время в секундах
    -- returns: XP в час
end
```

#### Mobs Per Hour (MPH)
```lua
function addon.Metrics:CalculateMPH(mobs, duration)
    -- mobs: количество убитых
    -- duration: время в секундах
    -- returns: мобы в час
end
```

### Форматирование

#### Время
```lua
FormatDuration(3665)  -- "1h 1m"
FormatDuration(300)   -- "5m"
FormatDuration(60)    -- "1m"
```

#### Золото
```lua
FormatGold(55000)   -- "5g 50s"
FormatGold(10000)   -- "1g"
FormatGold(50)      -- "0s"
```

#### Числа
```lua
FormatNumber(1500000)  -- "1.5M"
FormatNumber(1500)     -- "1.5K"
FormatNumber(150)      -- "150"
```

### Цены предметов

#### Получение цены
```lua
function addon.Metrics:GetItemPrice(itemLink)
    -- Приоритет:
    1. TSM API (DBMinBuyout)
    2. TSM API (DBMarket)
    3. Vendor price
    
    -- returns: цена в меди
end
```

#### Расчет стоимости добычи
```lua
function addon.Metrics:CalculateLootValue(itemLink, count)
    -- returns: общая стоимость в меди
end
```

### Сводки

#### Сессия
```lua
local summary = addon.Metrics:GetSessionSummary()
-- returns: {
--     stage, duration, durationFormatted,
--     xp, xph,
--     gold, gainedGold, lootedValue, gph,
--     mobs, mph,
--     quests, deaths, stuck
-- }
```

#### День
```lua
local daily = addon.Metrics:GetDailySummary("2026-02-01")
```

#### Стадия
```lua
local stageStats = addon.Metrics:GetStageSummary("LEVELING")
```

#### Персонаж
```lua
local charStats = addon.Metrics:GetCharacterSummary()
```

#### Топ зон
```lua
local topZones = addon.Metrics:GetTopZones("time", 5)
local dangerZones = addon.Metrics:GetTopZones("deaths", 5)
```

### Зависимости
- TSM API (опционально): `TSM_API.GetCustomPriceValue`
- API WoW: `GetItemInfo` / `C_Item.GetItemInfo`

---

## DailyArchive Module

**Файл:** `Modules/DailyArchive.lua`

### Назначение
Архивация сессий и управление историческими данными.

### Архивация

При архивации сессии:
1. Данные суммируются в дневную статистику
2. Обновляется статистика по стадиям
3. Записывается прогресс по уровням
4. Создается новая сессия

### Основные функции

#### Архивация
- `ArchiveSession(session)` — архивировать сессию
- `CheckDateChange()` — проверить смену даты

#### Статистика
- `GetStatsForRange(days)` — статистика за период
- `GetTotalForRange(days)` — суммарная статистика
- `PrintDailySummary(dateKey)` — вывод сводки

#### Очистка
- `CleanOldData(keepDays)` — удалить старые данные (по умолчанию 60 дней)

### Структура архива

```lua
daily["2026-02-01"] = {
    totalTime = 3600,
    stage = "LEVELING",
    xpGained = 50000,
    goldGained = 10000,
    mobsKilled = 100,
    questsCompleted = 5,
    deaths = 1,
    stuckCount = 0,
    levelProgress = { ... },
    zoneStats = { ... },
    hourly = { ... },
}
```

### Зависимости
- `addon.Database`

---

## StatsPanel Module

**Файл:** `Modules/StatsPanel.lua`

### Назначение
Графический интерфейс для просмотра статистики.

### Интерфейс

```
┌─────────────────────────────────────────────┐
│ TitanPerformance V7 - Statistics      [_][X]│
├─────────────────────────────────────────────┤
│ [General][Levels][Zones][Daily][Events]     │
├─────────────────────────────────────────────┤
│                                             │
│  === Current Session ===                    │
│  Stage: LEVELING                            │
│  Duration: 2h 30m                           │
│                                             │
│  === Progress ===                           │
│  XP: 50K (20K/h)                            │
│  Gold: 100g (40g/h)                         │
│  ...                                        │
│                                             │
└─────────────────────────────────────────────┘
```

### Вкладки

1. **General** — текущая сессия, прогресс, персонаж
2. **Levels** — статистика по уровням, время прокачки
3. **Zones** — время в зонах, опасные зоны
4. **Daily** — дневная статистика, почасовые данные
5. **Events** — история событий

### Основные функции

#### Управление панелью
- `Init()` — создание UI
- `CreatePanel()` — создание окна
- `CreateTabs()` — создание вкладок
- `CreateContent()` — создание содержимого

#### Навигация
- `Toggle()` — показать/скрыть
- `Show()` / `Hide()` — управление видимостью
- `SwitchTab(tabId)` — переключение вкладки

#### Обновление
- `UpdateContent()` — обновление содержимого
- `GetGeneralContent()` — содержимое General
- `GetLevelsContent()` — содержимое Levels
- `GetZonesContent()` — содержимое Zones
- `GetDailyContent()` — содержимое Daily
- `GetEventsContent()` — содержимое Events

### Зависимости
- `addon.Metrics`
- `addon.StageManager`
- `addon.Database`

---

## StatusIndicator Module

**Файл:** `Modules/StatusIndicator.lua`

### Назначение
Визуальный индикатор состояния персонажа для быстрой диагностики.

### Внешний вид

```
    ╭──────╮
    │  ⚫  │  ← Круглый индикатор в левом верхнем углу
    ╰──────╯
```

### Цветовая схема

| Цвет | Состояние | Значение |
|------|-----------|----------|
| Циан (Cyan) | Нормальный | Все хорошо |
| Оранжевый | Мертв/Призрак | Требуется воскрешение |
| Красный | Застрял | Проблема с навигацией |

### Двойной алгоритм stuck detection

#### Вариант A: "Движется, но не прогрессирует"
```lua
-- Обнаруживает: врезание в стену, дерево
-- Условия:
--   - Скорость > 0 (пытается двигаться)
--   - Расстояние от якоря < 0.016 (не продвигается)
--   - Время > 20 секунд
```

#### Вариант B: "Стоит на месте"
```lua
-- Обнаруживает: сломанная навигация
-- Условия:
--   - Позиция не меняется
--   - Время > 5 минут (300 сек)
```

### Исключения из детекции

Stuck detection не работает когда:
- Игрок в бою
- Игрок кастует
- Открыт торговец
- Открыт диалог
- Есть болезнь воскрешения

### Основные функции

#### Инициализация
- `Init()` — создание фрейма
- `CreateFrame()` — создание индикатора

#### Управление
- `SetStatus(status)` — установить статус
- `CheckStatus()` — проверить текущий статус
- `CheckStuck()` — проверить застревание
- `ToggleVisibility()` — переключить видимость
- `Show()` / `Hide()` — управление видимостью

#### Таймеры
- `StartTimers()` — запуск таймеров
- `StopTimers()` — остановка таймеров
- `ReportStatus()` — отчет о статусе (каждые 2 мин)

#### Завершение
- `Shutdown()` — очистка при выходе

### Зависимости
- `addon.EventTracker` (для проверок исключений)
- `addon.Session` (для регистрации stuck)

### Таймеры
- Проверка stuck: каждую секунду
- Отчет статуса: каждые 2 минуты

---

## SlashCommands Module

**Файл:** `Modules/SlashCommands.lua`

### Назначение
Обработка текстовых команд пользователя.

### Команды

#### Управление стадиями
```
/tp stage                    Показать текущую стадию
/tp stage leveling           Переключиться на LEVELING
/tp stage professions        Переключиться на PROFESSIONS
/tp stage farming            Переключиться на FARMING
/tp stage idle               Переключиться на IDLE
/tp stage auto               Включить авто-переключение
/tp stage manual             Выключить авто-переключение
```

#### Статус и статистика
```
/tp status                   Текущий статус сессии
/tp stats                    Открыть панель статистики
/tp daily                    Дневная статистика
```

#### История
```
/tp events [N]               Последние N событий (по умолчанию 10)
/tp levels                   Прогресс по уровням
/tp zones                    Статистика по зонам
/tp stuck                    Статистика застреваний
/tp played                   Время игры
```

#### Интерфейс
```
/tp indicator                Переключить видимость индикатора
```

#### Системные
```
/tp help                     Справка по командам
/tp reset                    Сброс данных (требует подтверждения)
```

### Основные функции

- `Init()` — регистрация slash команд
- `HandleCommand(msg)` — обработка команды
- `HandleStageCommand(stage)` — обработка stage
- `HandleStatusCommand()` — вывод статуса
- `HandleDailyCommand()` — дневная статистика
- `HandleEventsCommand(limit)` — история событий
- `HandleLevelsCommand()` — прогресс уровней
- `HandleZonesCommand()` — статистика зон
- `HandleStuckCommand()` — статистика stuck
- `HandlePlayedCommand()` — время игры
- `HandleResetCommand()` — сброс данных
- `PrintHelp()` — справка

### Зависимости
- `addon.StageManager`
- `addon.Metrics`
- `addon.StatsPanel`
- `addon.DailyArchive`
- `addon.StatusIndicator`
- `addon.Database`

---

## Сводная таблица зависимостей

| Модуль | Зависит от | Используется в |
|--------|-----------|----------------|
| Integration | Все | — |
| Database | — | Все |
| Session | Database, EventTracker | Integration |
| StageManager | Database, DailyArchive | Integration, EventTracker |
| EventTracker | Session, Database, StageManager, Metrics | Integration |
| Metrics | — | EventTracker, StatsPanel, SlashCommands |
| DailyArchive | Database | StageManager, Integration, SlashCommands |
| StatsPanel | Metrics, StageManager, Database | Integration, SlashCommands |
| StatusIndicator | EventTracker, Session | Integration |
| SlashCommands | StageManager, Metrics, StatsPanel, DailyArchive, StatusIndicator, Database | Integration |