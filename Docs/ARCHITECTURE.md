# Архитектурная документация TitanPerformance V7 (Рефакторинг)

## Общая архитектура

После рефакторинга проект построен на **чистой архитектуре** с разделением на слои:

```
┌─────────────────────────────────────────────────────────────┐
│                         UI Layer                            │
│  (StatsPanelUI, StatusIndicatorUI, SlashCommandsUI)        │
├─────────────────────────────────────────────────────────────┤
│                      Domain Layer                           │
│  (SessionService, StageService, EventService, ...)         │
├─────────────────────────────────────────────────────────────┤
│                     Adapter Layer                           │
│  (SavedVariablesAdapter, WoWApiAdapter, ...)               │
├─────────────────────────────────────────────────────────────┤
│                      Core Layer                             │
│  (Constants, Utils, MetricsCalculator, SessionLogic, ...)  │
└─────────────────────────────────────────────────────────────┘
```

## Структура проекта

```
TitanPerformance/
├── Core/                          # Чистые функции (9 модулей)
│   ├── Constants.lua              # Все константы
│   ├── Utils.lua                  # Утилиты
│   ├── Formatters.lua             # Форматирование
│   ├── MetricsCalculator.lua      # Расчет метрик
│   ├── SessionLogic.lua           # Логика сессий
│   ├── StageLogic.lua             # Логика стадий
│   ├── StuckDetector.lua          # Детекция застревания
│   ├── LevelLogic.lua             # Статистика уровней (NEW V7)
│   ├── ZoneLogic.lua              # Статистика зон (NEW V7)
│   ├── ProfessionLogic.lua        # Прогресс профессий (NEW V7)
│   └── HourlyLogic.lua            # Почасовая статистика (NEW V7)
│
├── Ports/                         # Интерфейсы (контракты) - 5 портов
│   ├── DatabasePort.lua           # Интерфейс хранилища (расширен V7)
│   ├── WoWApiPort.lua             # Интерфейс WoW API
│   ├── TimePort.lua               # Интерфейс времени
│   ├── EventBusPort.lua           # Интерфейс шины событий
│   └── LoggerPort.lua             # Интерфейс логирования
│
├── Adapters/                      # Реализации интерфейсов - 6 адаптеров
│   ├── SavedVariablesAdapter.lua  # Хранение в SavedVariables (расширен V7)
│   ├── WoWApiAdapter.lua          # Реальные вызовы WoW API
│   ├── SystemTimeAdapter.lua      # Системное время
│   ├── PrintLoggerAdapter.lua     # Логирование через print
│   ├── EventBusAdapter.lua        # Шина событий
│   └── TSMPriceAdapter.lua        # Цены предметов (NEW V7)
│
├── Domain/                        # Сервисы (бизнес-логика) - 5 сервисов
│   ├── SessionService.lua         # Управление сессиями (расширен V7)
│   ├── StageService.lua           # Управление стадиями
│   ├── EventService.lua           # Обработка событий
│   ├── StuckService.lua           # Детекция застревания
│   └── StatsService.lua           # Статистика (расширен V7)
│
├── UI/                            # Пользовательский интерфейс - 3 модуля
│   ├── StatsPanelUI.lua           # Панель статистики (расширен V7)
│   ├── StatusIndicatorUI.lua      # Индикатор статуса
│   └── SlashCommandsUI.lua        # Команды чата (расширен V7)
│
├── Integration/                   # Сборка
│   └── Bootstrap.lua              # Инициализация и wiring (расширен V7)
│
└── TitanPerformance.lua           # Оригинальный модуль
```

## Принципы архитектуры

### 1. Разделение на слои

Каждый слой имеет четкую ответственность:

| Слой | Ответственность | Зависимости |
|------|-----------------|-------------|
| **Core** | Чистые вычисления, бизнес-логика | Нет зависимостей |
| **Ports** | Определение контрактов | Нет зависимостей |
| **Adapters** | Взаимодействие с внешним миром | WoW API, SavedVariables |
| **Domain** | Координация, управление состоянием | Ports, Core |
| **UI** | Отображение | Domain |
| **Integration** | Сборка компонентов | Все слои |

### 2. Зависимости направлены внутрь

```
UI → Domain → Adapters → Ports
                ↑
              Core
```

Внешние слои зависят от внутренних, но не наоборот.

### 3. Инверсия зависимостей

Сервисы зависят от абстракций (Ports), а не от конкретных реализаций:

```lua
-- Правильно: зависимость от интерфейса
function SessionService.New(deps)
    self.db = deps.database  -- DatabasePort, не SavedVariablesAdapter
end

-- Неправильно: зависимость от конкретики
function SessionService.New()
    self.db = SavedVariablesAdapter.New()  -- Жесткая связь!
end
```

### 4. Чистые функции в Core

Все функции в Core/:
- Не имеют побочных эффектов
- Не обращаются к глобальным переменным
- Не вызывают WoW API
- Результат зависит только от входных параметров

## Поток данных

### Инициализация

```
ADDON_LOADED
    │
    ▼
Bootstrap:OnAddonLoaded()
    │
    ├──► CreateAdapters()
    │       ├──► WoWApiAdapter
    │       ├──► SystemTimeAdapter
    │       ├──► PrintLoggerAdapter
    │       ├──► EventBusAdapter
    │       └──► SavedVariablesAdapter
    │
    └──► InitAdapters()
            └──► database:Init()

PLAYER_LOGIN
    │
    ▼
Bootstrap:OnPlayerLogin()
    │
    ├──► CreateServices()
    │       ├──► SessionService
    │       ├──► StageService
    │       ├──► EventService
    │       ├──► StuckService
    │       └──► StatsService
    │
    ├──► InitServices()
    │
    ├──► CreateUI()
    │       ├──► StatsPanelUI
    │       ├──► StatusIndicatorUI
    │       └──► SlashCommandsUI
    │
    └──► InitUI()
```

### Обработка события (например, убийство моба)

```
COMBAT_LOG_EVENT_UNFILTERED
    │
    ▼
EventService:OnCombatLogEvent()
    │
    ├──► Определяем, что игрок убил моба
    │
    ▼
SessionService:AddMobKill()
    │
    ├──► SessionLogic.AddMobKill()  -- чистая функция
    │
    ├──► database:SaveCurrentSession()
    │
    └──► eventBus:Publish("MOB_KILLED")
            │
            ▼
            StatsPanelUI (обновляет отображение)
```

## Тестируемость

### Тестирование Core (без WoW)

```lua
local MetricsCalculator = require("Core.MetricsCalculator")

function TestCalculateGPH()
    -- 10000 copper = 1 gold, 3600 seconds = 1 hour
    local result = MetricsCalculator.CalculateGPH(10000, 3600)
    assert(result == 1, "Expected 1 GPH, got " .. result)
end

function TestCalculateXPH()
    -- 3600 XP за 1 час
    local result = MetricsCalculator.CalculateXPH(3600, 3600)
    assert(result == 3600, "Expected 3600 XPH")
end
```

### Тестирование сервисов (с моками)

```lua
function TestSessionService()
    -- Создаем моки
    local mockDb = {
        session = nil,
        GetCurrentSession = function(self) return self.session end,
        SaveCurrentSession = function(self, s) self.session = s end,
    }
    
    local mockWowApi = {
        GetMoney = function() return 100000 end,
        GetUnitLevel = function() return 20 end,
        GetUnitXP = function() return 5000 end,
    }
    
    local mockTime = {
        GetTimestamp = function() return 1234567890 end,
    }
    
    -- Создаем сервис
    local SessionService = require("Domain.SessionService")
    local service = SessionService.New({
        database = mockDb,
        wowApi = mockWowApi,
        time = mockTime,
    })
    
    -- Тестируем
    local session = service:CreateNewSession("FARMING")
    assert(session.stage == "FARMING")
    assert(session.startGold == 100000)
    assert(session.startLevel == 20)
end
```

## Отладка

### Доступ к компонентам

```lua
-- Из консоли WoW можно получить доступ к любому компоненту:

-- Получить сервис
local session = TitanPerformanceV7.GetService("session")
local stage = TitanPerformanceV7.GetService("stage")

-- Получить адаптер
local db = TitanPerformanceV7.GetAdapter("database")
local logger = TitanPerformanceV7.GetAdapter("logger")

-- Получить UI
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")

-- Вызвать методы
print("Current GPH:", session:GetSummary().gph)
logger:SetLevel("DEBUG")
```

### Логирование

```lua
local logger = TitanPerformanceV7.GetAdapter("logger")

logger:SetLevel("DEBUG")  -- Включить детальное логирование

-- Уровни: DEBUG < INFO < WARN < ERROR < NONE
logger:Debug("Debug message", { key = "value" })
logger:Info("Info message")
logger:Warn("Warning!")
logger:Error("Error occurred", { error = err })
```

## Сравнение со старой архитектурой

| Аспект | Старая архитектура | Новая архитектура |
|--------|-------------------|-------------------|
| Зависимости | Неявные, через `addon.X` | Явные, через конструктор |
| WoW API | Разбросано по всему коду | Только в WoWApiAdapter |
| Тестирование | Невозможно без WoW | Core тестируется без WoW |
| Побочные эффекты | Везде | Только в Adapters |
| Связанность | Высокая | Низкая |
| Прозрачность | Сложно понять зависимости | Все видно в конструкторе |

## Миграция

Старые модули в `Modules/` оставлены для обратной совместимости.

Для полного перехода:
1. Удалить папку `Modules/`
2. Удалить старые строки из `TitanPerformance.toc`
3. Оставить только новую структуру в TOC

Подробнее см. [MIGRATION.md](MIGRATION.md)

## Дальнейшее развитие

### Добавление нового сервиса:

1. Создать файл в `Domain/`
2. Определить зависимости в конструкторе
3. Добавить создание в `Bootstrap:CreateServices()`
4. Добавить инициализацию в `Bootstrap:InitServices()`

### Добавление нового адаптера:

1. Создать интерфейс в `Ports/`
2. Создать реализацию в `Adapters/`
3. Добавить в `Bootstrap:CreateAdapters()`

### Замена реализации:

Например, замена хранилища с SavedVariables на файл:

```lua
-- Вместо SavedVariablesAdapter используем FileAdapter
self.adapters.database = FileAdapter.New(self.adapters.wowApi, self.adapters.logger)
```

Все сервисы продолжат работать без изменений!

## Детальная статистика V7

В версии V7 добавлена расширенная детальная статистика:

### Поток данных для levelStats

```
PLAYER_LEVEL_UP
    │
    ▼
EventService:OnLevelUp()
    │
    ├──► SessionService:UpdateXP()
    │       │
    │       ├──► LevelLogic.CreateLevelStats()  -- новая структура
    │       │
    │       └──► database:UpdateLevelStats()
    │
    └──► eventBus:Publish("LEVEL_STATS_UPDATED")
```

### Поток данных для zoneStats

```
ZONE_CHANGED
    │
    ▼
EventService:OnZoneChanged()
    │
    ├──► ZoneLogic.CreateZoneStats() / ZoneLogic.UpdateZoneStats()
    │
    ├──► ZoneLogic.CreateSubZoneStats()  -- если есть подзона
    │
    └──► database:UpdateDetailedZoneStats()
```

### Поток данных для professionProgress

```
CHAT_MSG_SKILL
    │
    ▼
EventService:OnChatMsgSkill()
    │
    ├──► ProfessionLogic.CreateSkillRecord()
    │
    ├──► ProfessionLogic.AddMilestone()
    │
    └──► database:UpdateProfessionProgress()
```

### Поток данных для hourly

```
Session Update Timer (каждую минуту)
    │
    ▼
SessionService:UpdateHourlyStats()
    │
    ├──► HourlyLogic.CreateHourlyStats()  -- если новый час
    │
    ├──► HourlyLogic.UpdateHourlyStats()  -- обновление текущего часа
    │
    └──► database:UpdateHourlyStats()
```

## Ссылки

- [README_V2.md](README_V2.md) — Обзор новой архитектуры
- [PORTS.md](PORTS.md) — Подробное описание портов
- [API.md](API.md) — Документация по API
- [MIGRATION.md](MIGRATION.md) — Миграция со старой архитектуры
- [TESTING.md](TESTING.md) — Руководство по тестированию
- [DEVELOPMENT.md](DEVELOPMENT.md) — Руководство для разработчиков
- [NEW_FEATURES.md](NEW_FEATURES.md) — Новые функции V7
