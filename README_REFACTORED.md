# TitanPerformance V7 - Рефакторинг для тестируемости

## Обзор

Произведен полный рефакторинг кода для достижения максимальной прозрачности и тестируемости. Код разделен на четкие слои с явными зависимостями.

## Новая структура проекта

```
TitanPerformance/
├── Core/                          # Чистые функции (без побочных эффектов)
│   ├── Constants.lua              # Все константы
│   ├── Utils.lua                  # Утилиты
│   ├── Formatters.lua             # Форматирование
│   ├── MetricsCalculator.lua      # Расчет метрик
│   ├── SessionLogic.lua           # Логика сессий
│   ├── StageLogic.lua             # Логика стадий
│   └── StuckDetector.lua          # Детекция застревания
│
├── Ports/                         # Интерфейсы (контракты)
│   ├── DatabasePort.lua           # Интерфейс хранилища
│   ├── WoWApiPort.lua             # Интерфейс WoW API
│   ├── TimePort.lua               # Интерфейс времени
│   ├── EventBusPort.lua           # Интерфейс шины событий
│   └── LoggerPort.lua             # Интерфейс логирования
│
├── Adapters/                      # Реализации интерфейсов
│   ├── SavedVariablesAdapter.lua  # Хранение в SavedVariables
│   ├── WoWApiAdapter.lua          # Реальные вызовы WoW API
│   ├── SystemTimeAdapter.lua      # Системное время
│   ├── PrintLoggerAdapter.lua     # Логирование через print
│   └── EventBusAdapter.lua        # Шина событий
│
├── Domain/                        # Сервисы (бизнес-логика)
│   ├── SessionService.lua         # Управление сессиями
│   ├── StageService.lua           # Управление стадиями
│   ├── EventService.lua           # Обработка событий
│   ├── StuckService.lua           # Детекция застревания
│   └── StatsService.lua           # Статистика
│
├── UI/                            # Пользовательский интерфейс
│   ├── StatsPanelUI.lua           # Панель статистики
│   ├── StatusIndicatorUI.lua      # Индикатор статуса
│   └── SlashCommandsUI.lua        # Команды чата
│
├── Integration/                   # Сборка
│   └── Bootstrap.lua              # Инициализация и wiring
│
└── TitanPerformance.lua           # Оригинальный модуль (для совместимости)
```

## Преимущества новой архитектуры

### 1. Чистые функции в Core/

Все функции в Core/:
- Не имеют побочных эффектов
- Не обращаются к WoW API
- Результат зависит только от входных параметров
- Могут быть протестированы без запуска WoW

Пример теста:
```lua
-- Тест без WoW!
local calc = require("Core.MetricsCalculator")

function TestGPH()
    local result = calc.CalculateGPH(10000, 3600)  -- 1 gold per hour
    assert(result == 1)
    print("✓ Test passed")
end
```

### 2. Явные зависимости

Все сервисы получают зависимости через конструктор:

```lua
function SessionService.New(deps)
    local self = setmetatable({}, SessionService)
    self.db = deps.database      -- можно подставить mock
    self.wowApi = deps.wowApi    -- можно подставить mock
    self.time = deps.time        -- можно подставить mock
    return self
end
```

### 3. Изоляция WoW API

Все вызовы WoW API (`UnitLevel`, `GetMoney` и т.д.) находятся только в `Adapters/WoWApiAdapter.lua`.

Для тестирования можно создать MockWoWApiAdapter:
```lua
local MockWoWApi = {}
function MockWoWApi:GetMoney() return 50000 end
function MockWoWApi:GetUnitLevel() return 50 end
-- ...
```

### 4. Четкое разделение ответственности

| Слой | Ответственность |
|------|-----------------|
| Core | Чистые вычисления, бизнес-логика |
| Ports | Контракты/интерфейсы |
| Adapters | Взаимодействие с внешним миром (WoW API, БД) |
| Domain | Координация, управление состоянием |
| UI | Отображение |
| Integration | Сборка компонентов |

### 5. Централизованная сборка

`Integration/Bootstrap.lua` создает все компоненты и связывает их:

```lua
-- Создаем адаптеры
self.adapters.wowApi = WoWApiAdapter.New()
self.adapters.database = SavedVariablesAdapter.New(self.adapters.wowApi)

-- Создаем сервисы с явными зависимостями
self.services.session = SessionService.New({
    database = self.adapters.database,
    wowApi = self.adapters.wowApi,
    -- ...
})
```

## Как тестировать

### Тест чистой функции:
```lua
local SessionLogic = require("Core.SessionLogic")

function TestSessionCreation()
    local session = SessionLogic.CreateNewSession(
        "LEVELING",
        1234567890,
        { level = 10, xp = 1000, gold = 50000 }
    )
    
    assert(session.stage == "LEVELING")
    assert(session.startLevel == 10)
    assert(session.startXP == 1000)
    print("✓ Session creation test passed")
end
```

### Тест сервиса с моками:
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
    }
    
    -- Создаем сервис с моками
    local service = SessionService.New({
        database = mockDb,
        wowApi = mockWowApi,
        -- ...
    })
    
    -- Тестируем
    local session = service:CreateNewSession("FARMING")
    assert(session.stage == "FARMING")
    assert(session.startGold == 100000)
    print("✓ SessionService test passed")
end
```

## Отладка

### Доступ к компонентам из консоли:

```lua
-- Получить сервис
local session = TitanPerformanceV7.GetService("session")
local stage = TitanPerformanceV7.GetService("stage")

-- Получить адаптер
local db = TitanPerformanceV7.GetAdapter("database")

-- Получить UI
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")

-- Вызвать метод
print(session:GetSummary().gph)
```

### Логирование:

```lua
local logger = TitanPerformanceV7.GetAdapter("logger")
logger:SetLevel("DEBUG")
logger:Debug("Debug message", { key = "value" })
```

## Миграция со старого кода

Старые модули в `Modules/` оставлены для обратной совместимости.
Новый код загружается через `Integration/Bootstrap.lua`.

Для полного перехода:
1. Удалить старые модули из `Modules/`
2. Удалить их из `TitanPerformance.toc`
3. Оставить только новую структуру

## Результат

После рефакторинга:
- ✅ Каждый модуль можно тестировать изолированно
- ✅ Чистые функции тестируются без WoW
- ✅ Ясно что от чего зависит (все в конструкторе)
- ✅ Легко отлаживать (доступ к каждому слою)
- ✅ Понятно где что искать (структура отражает назначение)
