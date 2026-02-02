# Руководство по миграции TitanPerformance V7

## Обзор

Это руководство поможет перейти от старой архитектуры (модули в `Modules/`) к новой Clean Architecture (слои `Core/`, `Ports/`, `Adapters/`, `Domain/`, `UI/`).

## Содержание

1. [Соответствие компонентов](#соответствие-компонентов)
2. [Примеры замены вызовов](#примеры-замены-вызовов)
3. [Чеклист миграции](#чеклист-миграции)
4. [Распространенные проблемы](#распространенные-проблемы)

---

## Соответствие компонентов

### Модули → Новая структура

| Старый модуль | Новый компонент | Слой |
|---------------|-----------------|------|
| `Modules/Integration.lua` | `Integration/Bootstrap.lua` | Integration |
| `Modules/Database.lua` | `Adapters/SavedVariablesAdapter.lua` | Adapters |
| `Modules/Session.lua` | `Domain/SessionService.lua` + `Core/SessionLogic.lua` | Domain + Core |
| `Modules/StageManager.lua` | `Domain/StageService.lua` + `Core/StageLogic.lua` | Domain + Core |
| `Modules/EventTracker.lua` | `Domain/EventService.lua` | Domain |
| `Modules/Metrics.lua` | `Core/MetricsCalculator.lua` + `Domain/StatsService.lua` | Core + Domain |
| `Modules/DailyArchive.lua` | Встроено в `Domain/SessionService.lua` | Domain |
| `Modules/StatsPanel.lua` | `UI/StatsPanelUI.lua` | UI |
| `Modules/StatusIndicator.lua` | `UI/StatusIndicatorUI.lua` + `Domain/StuckService.lua` | UI + Domain |
| `Modules/SlashCommands.lua` | `UI/SlashCommandsUI.lua` | UI |

### Глобальные переменные → Сервисы

| Старая переменная | Новый доступ |
|-------------------|--------------|
| `addon.Session` | `TitanPerformanceV7.GetService("session")` |
| `addon.StageManager` | `TitanPerformanceV7.GetService("stage")` |
| `addon.Database` | `TitanPerformanceV7.GetAdapter("database")` |
| `addon.EventTracker` | `TitanPerformanceV7.GetService("event")` |
| `addon.Metrics` | `TitanPerformanceV7.GetService("stats")` |
| `addon.StatsPanel` | `TitanPerformanceV7.GetUI("statsPanel")` |
| `addon.StatusIndicator` | `TitanPerformanceV7.GetUI("statusIndicator")` |
| `addon.SlashCommands` | `TitanPerformanceV7.GetUI("slashCommands")` |

---

## Примеры замены вызовов

### 1. Работа с сессией

#### Старый код:
```lua
-- Получение текущей сессии
local session = addon.Database:GetCurrentSession()

-- Обновление сессии
addon.Session:UpdateXP(xpGained)
addon.Session:AddMobKill(mobName)

-- Получение сводки
local summary = addon.Metrics:GetSessionSummary()
```

#### Новый код:
```lua
-- Получаем сервисы
local sessionService = TitanPerformanceV7.GetService("session")
local statsService = TitanPerformanceV7.GetService("stats")

-- Получение текущей сессии
local session = sessionService:GetCurrentSession()

-- Обновление через сервис
sessionService:AddXP(xpGained)
sessionService:AddMobKill(mobName)

-- Получение сводки
local summary = statsService:GetSessionSummary()
```

### 2. Работа со стадиями

#### Старый код:
```lua
-- Получение текущей стадии
local stage = addon.StageManager:GetCurrentStage()

-- Установка стадии
addon.StageManager:SetStage("FARMING")

-- Авто-переключение
addon.StageManager:CheckAutoSwitch()
```

#### Новый код:
```lua
-- Получаем сервис
local stageService = TitanPerformanceV7.GetService("stage")

-- Получение текущей стадии
local stage = stageService:GetCurrentStage()

-- Установка стадии
stageService:SetStage("FARMING")

-- Авто-переключение запускается автоматически
-- Но можно проверить вручную:
local shouldSwitch = stageService:CheckAutoSwitch()
```

### 3. Работа с базой данных

#### Старый код:
```lua
-- Получение конфигурации
local stage = addon.Database:GetConfig("currentStage", "LEVELING")

-- Сохранение конфигурации
addon.Database:SetConfig("autoStage", true)

-- Получение данных персонажа
local charData = addon.Database:GetCharData()

-- Добавление события
addon.Database:AddEvent("death", { killerType = "mob" })
```

#### Новый код:
```lua
-- Получаем адаптер
local db = TitanPerformanceV7.GetAdapter("database")

-- Получение конфигурации
local stage = db:GetConfig("currentStage", "LEVELING")

-- Сохранение конфигурации
db:SetConfig("autoStage", true)

-- Получение данных персонажа
local charData = db:GetCharData()

-- Добавление события
db:AddEvent("death", { killerType = "mob" })
```

### 4. Обработка событий

#### Старый код:
```lua
-- Подписка на событие
addon.Session.OnMobKilled = function(mobName)
    print("Killed:", mobName)
end

-- Или через глобальные колбэки
addon.Session.callbacks.mobKilled = callback
```

#### Новый код:
```lua
-- Получаем EventBus
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")

-- Подписка на событие
local subscriptionId = eventBus:Subscribe("MOB_KILLED", function(data)
    print("Killed:", data.mobName)
end)

-- Отписка когда не нужно
eventBus:Unsubscribe(subscriptionId)
```

### 5. Логирование

#### Старый код:
```lua
-- Простой print
print("[TitanPerf] Something happened")

-- Или через модуль
addon.Database:DebugPrint(data, "Debug")
```

#### Новый код:
```lua
-- Получаем логгер
local logger = TitanPerformanceV7.GetAdapter("logger")

-- Разные уровни логирования
logger:Debug("Debug message", { key = "value" })
logger:Info("Something happened")
logger:Warn("Warning!")
logger:Error("Error occurred", { error = err })

-- Настройка уровня
logger:SetLevel("DEBUG")
```

### 6. Форматирование

#### Старый код:
```lua
-- Через Metrics модуль
local formatted = addon.Metrics:FormatGold(10000)
local duration = addon.Metrics:FormatDuration(3600)
```

#### Новый код:
```lua
-- Через Core (чистые функции)
local Formatters = require("Core.Formatters")

local formatted = Formatters.FormatGold(10000)
local duration = Formatters.FormatDuration(3600)

-- Или через сервис
local statsService = TitanPerformanceV7.GetService("stats")
local summary = statsService:GetSessionSummary()
-- summary уже содержит отформатированные поля
```

### 7. Расчет метрик

#### Старый код:
```lua
-- Через Metrics модуль
local gph = addon.Metrics:CalculateGPH(gold, time)
local xph = addon.Metrics:CalculateXPH(xp, time)
```

#### Новый код:
```lua
-- Через Core (чистые функции)
local MetricsCalculator = require("Core.MetricsCalculator")

local gph = MetricsCalculator.CalculateGPH(gold, time)
local xph = MetricsCalculator.CalculateXPH(xp, time)
```

### 8. Детекция застревания

#### Старый код:
```lua
-- Через StatusIndicator
addon.StatusIndicator:CheckStuck()
local isStuck = addon.StatusIndicator.isStuck
```

#### Новый код:
```lua
-- Получаем сервис
local stuckService = TitanPerformanceV7.GetService("stuck")

-- Проверка выполняется автоматически
-- Получение состояния:
local isStuck = stuckService:IsStuck()
local stuckType = stuckService:GetStuckType()
```

---

## Чеклист миграции

### Подготовка

- [ ] Создать резервную копию `TitanPerfDB` (WTF папка)
- [ ] Убедиться, что старые модули работают
- [ ] Прочитать документацию по новой архитектуре

### Обновление TOC

- [ ] Удалить старые модули из TOC:
  ```
  # Удалить эти строки:
  Modules\Database.lua
  Modules\Session.lua
  Modules\StageManager.lua
  Modules\Metrics.lua
  Modules\EventTracker.lua
  Modules\DailyArchive.lua
  Modules\StatsPanel.lua
  Modules\StatusIndicator.lua
  Modules\SlashCommands.lua
  Modules\Integration.lua
  ```

- [ ] Добавить новую структуру в TOC:
  ```
  # Добавить эти строки:
  Core\Constants.lua
  Core\Utils.lua
  Core\Formatters.lua
  Core\MetricsCalculator.lua
  Core\SessionLogic.lua
  Core\StageLogic.lua
  Core\StuckDetector.lua
  
  Ports\DatabasePort.lua
  Ports\WoWApiPort.lua
  Ports\TimePort.lua
  Ports\EventBusPort.lua
  Ports\LoggerPort.lua
  
  Adapters\SavedVariablesAdapter.lua
  Adapters\WoWApiAdapter.lua
  Adapters\SystemTimeAdapter.lua
  Adapters\PrintLoggerAdapter.lua
  Adapters\EventBusAdapter.lua
  
  Domain\SessionService.lua
  Domain\StageService.lua
  Domain\EventService.lua
  Domain\StuckService.lua
  Domain\StatsService.lua
  
  UI\StatsPanelUI.lua
  UI\StatusIndicatorUI.lua
  UI\SlashCommandsUI.lua
  
  Integration\Bootstrap.lua
  ```

### Тестирование

- [ ] Запустить игру с новой структурой
- [ ] Проверить сообщение "TitanPerformance V7 ready!"
- [ ] Проверить `/tp status`
- [ ] Проверить `/tp stats`
- [ ] Проверить смену стадий `/tp stage farming`
- [ ] Убить моба, проверить счетчик
- [ ] Проверить детекцию застревания
- [ ] Выйти из игры и зайти снова (проверить сохранение)

### Откат (если нужно)

- [ ] Восстановить старый TOC
- [ ] Убедиться, что старые модули загружаются
- [ ] Проверить целостность данных

---

## Распространенные проблемы

### Проблема: "attempt to index field '?' (a nil value)"

**Причина:** Сервис еще не инициализирован.

**Решение:**
```lua
-- Проверяем доступность перед использованием
local sessionService = TitanPerformanceV7.GetService("session")
if sessionService then
    sessionService:DoSomething()
end
```

### Проблема: Данные не сохраняются

**Причина:** Новый адаптер использует ту же структуру `TitanPerfDB`, но могут быть проблемы с миграцией.

**Решение:**
```lua
-- Проверить версию базы данных
local db = TitanPerformanceV7.GetAdapter("database")
print("DB Version:", db:GetVersion())  -- Должно быть 7

-- Если меньше 7, выполнить миграцию вручную
```

### Проблема: EventBus события не работают

**Причина:** Неправильное имя события или подписка после публикации.

**Решение:**
```lua
-- Проверьте имя события
local Constants = require("Core.Constants")
print(Constants.EVENTS.MOB_KILLED)  -- "MOB_KILLED"

-- Подписывайтесь до публикации
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")
eventBus:Subscribe("MOB_KILLED", handler)  -- Подписка
-- ... позже ...
eventBus:Publish("MOB_KILLED", data)  -- Публикация
```

### Проблема: Старый код не работает с новой структурой

**Причина:** Старые модули используют `addon.XYZ`, которых больше нет.

**Решение:**
```lua
-- Для обратной совместимости можно создать прокси
local _, addon = ...

-- Прокси для старого API
addon.Session = {
    GetCurrentSession = function()
        local service = TitanPerformanceV7.GetService("session")
        return service and service:GetCurrentSession()
    end,
    -- ... другие методы ...
}
```

---

## Полная миграция кода

### Пример: Миграция кастомного модуля

#### Было (старая архитектура):
```lua
-- MyCustomModule.lua
local _, addon = ...
addon.MyCustomModule = {}

function addon.MyCustomModule:Init()
    -- Доступ к другим модулям через addon
    self.session = addon.Session
    self.db = addon.Database
    
    -- Прямой доступ к WoW API
    local level = UnitLevel("player")
    
    -- Подписка на события через колбэки
    addon.Session.callbacks.mobKilled = function(...) self:OnMobKilled(...) end
end

function addon.MyCustomModule:OnMobKilled(mobName)
    local session = self.db:GetCurrentSession()
    print("Killed", mobName, "Total:", session.mobsKilled)
end
```

#### Стало (новая архитектура):
```lua
-- MyCustomModule.lua
local _, addon = ...
addon.MyCustomModule = {}

-- Зависимости передаются через конструктор
function addon.MyCustomModule.New(deps)
    local self = setmetatable({}, addon.MyCustomModule)
    
    self.sessionService = deps.sessionService
    self.db = deps.database
    self.eventBus = deps.eventBus
    self.logger = deps.logger
    
    self.subscription = nil
    
    return self
end

function addon.MyCustomModule:Init()
    -- Подписка на события через EventBus
    self.subscription = self.eventBus:Subscribe("MOB_KILLED", function(data)
        self:OnMobKilled(data)
    end)
    
    self.logger:Info("MyCustomModule initialized")
end

function addon.MyCustomModule:OnMobKilled(data)
    local session = self.db:GetCurrentSession()
    self.logger:Info("Mob killed", { 
        mobName = data.mobName, 
        total = session.mobsKilled 
    })
end

function addon.MyCustomModule:Shutdown()
    -- Отписка от событий
    if self.subscription then
        self.eventBus:Unsubscribe(self.subscription)
    end
end
```

#### Регистрация в Bootstrap:
```lua
-- В Bootstrap:CreateServices()
self.services.myCustom = MyCustomModule.New({
    sessionService = self.services.session,
    database = self.adapters.database,
    eventBus = self.adapters.eventBus,
    logger = self.adapters.logger,
})

-- В Bootstrap:InitServices()
self.services.myCustom:Init()

-- В Bootstrap:OnPlayerLogout()
self.services.myCustom:Shutdown()
```

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор новой архитектуры
- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектура
- [PORTS.md](PORTS.md) — Описание портов
- [API.md](API.md) — Документация API
- [TESTING.md](TESTING.md) — Тестирование
