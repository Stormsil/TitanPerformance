# Архитектурная документация TitanPerformance V7

## Общая архитектура

TitanPerformance V7 построен на модульной архитектуре с использованием паттерна пространства имен (namespace pattern). Все модули организованы внутри глобальной таблицы `addon`, которая служит контейнером для всех компонентов.

## Структура проекта

```
TitanPerformance/
├── TitanPerformance.lua      # Основной файл (Titan Panel интеграция)
├── TitanPerformance.toc        # Манифест аддона
├── TitanPerformance.tga        # Иконка аддона
├── Modules/
│   ├── Integration.lua         # Точка входа, lifecycle management
│   ├── Database.lua            # Управление данными и сохранением
│   ├── Session.lua             # Управление игровыми сессиями
│   ├── StageManager.lua        # Управление стадиями игры
│   ├── EventTracker.lua        # Отслеживание игровых событий
│   ├── Metrics.lua             # Расчет метрик и форматирование
│   ├── DailyArchive.lua        # Архивация и очистка данных
│   ├── StatsPanel.lua          # UI панель статистики
│   ├── StatusIndicator.lua     # Визуальный индикатор статуса
│   └── SlashCommands.lua       # Обработка slash-команд
└── Docs/                       # Документация
```

## Диаграмма зависимостей модулей

```
                    ┌─────────────────┐
                    │   Integration   │
                    │   (Entry Point) │
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
              ▼              ▼              ▼
       ┌──────────┐   ┌──────────┐   ┌──────────┐
       │ Database │   │  Session │   │StageManager│
       └────┬─────┘   └────┬─────┘   └────┬─────┘
            │              │              │
            │    ┌─────────┴─────────┐    │
            │    │                   │    │
            ▼    ▼                   ▼    ▼
       ┌──────────┐             ┌──────────┐
       │DailyArchive│           │EventTracker│
       └──────────┘             └────┬─────┘
                                     │
              ┌──────────────────────┼──────────────────────┐
              │                      │                      │
              ▼                      ▼                      ▼
       ┌──────────┐           ┌──────────┐          ┌──────────┐
       │  Metrics │           │StatusIndicator│     │StatsPanel│
       └──────────┘           └──────────┘          └────┬─────┘
                                                         │
                                                         ▼
                                                  ┌──────────┐
                                                  │SlashCommands│
                                                  └──────────┘
```

## Поток данных

### Инициализация

```
ADDON_LOADED
    │
    ▼
Integration:OnAddonLoaded()
    │
    ▼
Database:Init() ──► Создание/миграция базы данных
    │
PLAYER_LOGIN
    │
    ▼
Integration:OnPlayerLogin()
    │
    ├──► Session:Init() ──► Восстановление/создание сессии
    ├──► StageManager:Init() ──► Запуск авто-детекции
    ├──► EventTracker:Init() ──► Регистрация событий
    ├──► StatusIndicator:Init() ──► Создание UI
    ├──► StatsPanel:Init() ──► Создание панели
    └──► SlashCommands:Init() ──► Регистрация команд
```

### Обработка событий

```
Игровое событие (например, COMBAT_LOG_EVENT_UNFILTERED)
    │
    ▼
EventTracker:OnEvent(event, ...)
    │
    ├──► PLAYER_DEAD ──► Session:AddDeath()
    ├──► UNIT_DIED ──► Session:AddMobKill()
    ├──► QUEST_TURNED_IN ──► Session:AddQuest()
    ├──► CHAT_MSG_LOOT ──► Session:AddLootValue()
    └──► PLAYER_LEVEL_UP ──► Session:HandleLevelUp()
```

### Обновление сессии

```
C_Timer (каждые 5 секунд)
    │
    ▼
Session:Update()
    │
    ├──► Обновление XP
    ├──► Обновление золота (с проверкой торговых окон)
    ├──► Обновление времени в зоне
    ├──► UpdateHourlyStats() ──► Почасовая статистика
    └──► Database:SaveCurrentSession()
```

## Пространство имен (Namespace)

Все модули используют общую таблицу `addon`:

```lua
local _, addon = ...

-- Каждый модуль добавляет свои функции:
addon.Database = {}
addon.Session = {}
addon.EventTracker = {}
-- и т.д.
```

### Преимущества подхода:
1. **Изоляция** — нет загрязнения глобального пространства имен
2. **Взаимодействие** — модули могут обращаться друг к другу через `addon.ModuleName`
3. **Тестируемость** — легко подменять модули для тестирования
4. **Расширяемость** — просто добавлять новые модули

## Жизненный цикл аддона

### 1. Загрузка (ADDON_LOADED)
- Загрузка TOC файла
- Инициализация базы данных
- Миграция данных при необходимости

### 2. Вход в игру (PLAYER_LOGIN)
- Инициализация всех модулей
- Восстановление сессии
- Запуск таймеров
- Регистрация событий

### 3. Работа (Runtime)
- Обработка игровых событий
- Периодическое обновление статистики
- Отслеживание stuck состояния
- Архивация данных

### 4. Выход (PLAYER_LOGOUT)
- Пауза сессии
- Сохранение данных
- Остановка таймеров
- Финальный отчет

## Паттерны проектирования

### 1. Модульный паттерн
Каждый модуль — самодостаточная единица с четким API:

```lua
local _, addon = ...
addon.ModuleName = {}

function addon.ModuleName:Init()
    -- Инициализация
end

function addon.ModuleName:PublicMethod()
    -- Публичный API
end

local function privateFunction()
    -- Приватная функция
end
```

### 2. Наблюдатель (Observer)
EventTracker использует систему событий WoW:

```lua
frame:RegisterEvent("EVENT_NAME")
frame:SetScript("OnEvent", function(_, event, ...)
    self:OnEvent(event, ...)
end)
```

### 3. Фабрика (Factory)
Database создает объекты сессий:

```lua
function addon.Database:CreateNewSession()
    return {
        -- структура сессии
    }
end
```

### 4. Синглтон
Глобальная база данных `TitanPerfDB` — единственный источник данных:

```lua
TitanPerfDB = {
    config = {},
    ["Player - Realm"] = {
        character = {},
        currentSession = {},
        daily = {},
        events = {},
    }
}
```

## Взаимодействие с API WoW

### Используемые API

#### Информация о персонаже
- `UnitLevel("player")` — уровень персонажа
- `UnitXP("player")` / `UnitXPMax("player")` — опыт
- `GetMoney()` — золото
- `GetProfessions()` / `GetProfessionInfo()` — профессии

#### Карта и зоны
- `C_Map.GetBestMapForUnit("player")` — ID текущей зоны
- `C_Map.GetMapInfo(mapID)` — информация о зоне
- `GetSubZoneText()` — подзона

#### События
- `CombatLogGetCurrentEventInfo()` — combat log
- `UnitGUID("player")` — GUID персонажа
- `UnitIsDeadOrGhost("player")` — статус смерти

#### Таймеры
- `C_Timer.NewTicker(interval, callback)` — периодические таймеры
- `time()` — Unix timestamp
- `date(format, timestamp)` — форматирование времени

### Интеграция с Titan Panel

```lua
-- Регистрация плагина
TitanPanelRightClickMenu_AddButton(info, level)
TitanGetVar(id, var)
TitanSetVar(id, var, value)

-- Обновление текста кнопки
local function GetButtonText(id)
    return label, text, label2, text2, ...
end
```

## Производительность

### Оптимизации
1. **Периодические обновления** — не каждый кадр, а каждые 5 секунд
2. **Лимит событий** — хранится только последние 1000 событий
3. **Очистка данных** — автоматическая очистка старых записей (60 дней)
4. **Ленивая инициализация** — UI создается только при необходимости

### Мониторинг
- Отслеживание FPS через `GetFramerate()`
- Мониторинг памяти через `gcinfo()`
- Задержка сети через `GetNetStats()`

## Безопасность данных

### Сохранение
- Использование `SavedVariables` в TOC
- Атомарные обновления через `SaveCurrentSession()`
- Валидация данных при загрузке

### Миграция
```lua
function addon.Database:Migrate(oldVersion)
    if oldVersion < 7 then
        -- Код миграции
    end
end
```

## Расширяемость

### Добавление нового модуля

1. Создать файл `Modules/NewModule.lua`:
```lua
local _, addon = ...
addon.NewModule = {}

function addon.NewModule:Init()
    -- Инициализация
end
```

2. Добавить в `TitanPerformance.toc`:
```
Modules\NewModule.lua
```

3. Инициализировать в `Integration.lua`:
```lua
if addon.NewModule then
    addon.NewModule:Init()
end
```

### Добавление новой стадии

```lua
local STAGES = {
    NEW_STAGE = {
        id = "NEW_STAGE",
        name = "New Stage",
        track = true,
        metrics = { "metric1", "metric2" },
    },
}
```

### Добавление нового события

```lua
function addon.EventTracker:OnNewEvent(...)
    addon.Session:HandleNewEvent(...)
    addon.Database:AddEvent("newevent", data)
end