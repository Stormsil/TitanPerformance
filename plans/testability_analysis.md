# Анализ тестируемости и прозрачности кода TitanPerformance V7

## Общая оценка

После детального анализа кода выявлены **существенные проблемы с тестируемостью и прозрачностью**. Код работает, но его сложно отлаживать по методике из-за запутанных зависимостей, скрытых состояний и отсутствия четких границ между компонентами.

---

## 🔴 Критические проблемы

### 1. Глобальное состояние и "магические" зависимости

**Проблема:** Модули напрямую обращаются к глобальным переменным и друг к другу через `addon.XYZ`.

```lua
-- Пример из Session.lua (строка 172)
if addon.EventTracker and addon.EventTracker.IsValidForGoldTracking then
    local success, result = SafeCall(addon.EventTracker.IsValidForGoldTracking, addon.EventTracker)
```

**Почему это плохо для тестирования:**
- Невозможно замокировать зависимости
- Нельзя протестировать модуль изолированно
- Непредсказуемое поведение при изменении порядка загрузки

### 2. Неявные побочные эффекты везде

**Проблема:** Функции делают слишком много - и читают, и пишут, и вызывают API, и меняют состояние.

```lua
-- Пример из DailyArchive.lua (строка 70-131)
function addon.DailyArchive:ArchiveSession(session)
    -- Читает из session
    -- Пишет в TitanPerfDB
    -- Вызывает UnitLevel("player") - WoW API!
    -- Вызывает self:UpdateStageStats(session) - еще один побочный эффект
    -- Делает print() - вывод в консоль
end
```

**Почему это плохо:**
- Нельзя проверить логику без запуска WoW
- Невозможно проверить что именно записалось в базу
- Сложно отследить цепочку изменений

### 3. Жесткая связь с WoW API

**Проблема:** Прямые вызовы `UnitLevel()`, `GetMoney()`, `C_Map.GetBestMapForUnit()` разбросаны по всему коду.

```lua
-- Пример из Database.lua (строка 156-163)
local success, charName = SafeCall(UnitName, "player")
local success2, realmName = SafeCall(GetRealmName)

if success and success2 and charName and realmName then
    addon.charKey = charName .. " - " .. realmName
else
    addon.charKey = "Unknown - Unknown"
end
```

**Почему это плохо:**
- Тесты требуют запущенного клиента WoW
- Нельзя подставить тестовые данные
- Сложно симулировать разные сценарии

### 4. Циклические и неявные зависимости между модулями

```
Integration -> Database -> (все модули через addon.X)
Session -> EventTracker -> Session (косвенно через addon)
StageManager -> DailyArchive -> Database -> ...
```

**Проблема:** Нет четкого направления потока данных. Любой модуль может обратиться к любому другому.

### 5. Отсутствие интерфейсов/контрактов

**Проблема:** Нет явного определения что модуль принимает и что возвращает. Функции возвращают `nil` в случае ошибки, но это не документировано.

---

## 🟡 Средние проблемы

### 6. Дублирование кода

**SafeCall** скопирован в каждый модуль:
- `Modules/Integration.lua` (строка 41)
- `Modules/Database.lua` (строка 67)
- `Modules/Session.lua` (строка 62)
- `Modules/EventTracker.lua` (строка 86)
- И так далее...

### 7. Неявное состояние в замыканиях

```lua
-- Modules/Session.lua
local lastValidGold = 0
local inTradingWindow = false
```

Эти переменные невидимы извне, но влияют на поведение. Невозможно проверить их значение в тесте.

### 8. Смешение UI-логики и бизнес-логики

`StatsPanel.lua` и `StatusIndicator.lua` содержат и создание фреймов, и расчеты, и форматирование.

---

## 📊 Диаграмма текущих зависимостей

```mermaid
graph TD
    TP[TitanPerformance.lua<br/>Оригинальный плагин] -.->|через глобальные переменные| V7[V7 Модули]
    
    subgraph "V7 Модули (запутанные зависимости)"
        I[Integration] --> D[Database]
        I --> S[Session]
        I --> SM[StageManager]
        I --> ET[EventTracker]
        I --> SI[StatusIndicator]
        I --> SP[StatsPanel]
        I --> SC[SlashCommands]
        
        S -.->|addon.EventTracker| ET
        S -.->|addon.Database| D
        ET -.->|addon.Session| S
        SM -.->|addon.DailyArchive| DA
        DA -.->|addon.Database| D
        SP -.->|addon.Metrics| M
        SP -.->|addon.StageManager| SM
        SC -.->|все модули| ALL[Все модули]
    end
    
    D --> WoW[(WoW API)]
    S --> WoW
    ET --> WoW
    SM --> WoW
    DA --> WoW
```

---

## ✅ Целевая тестируемая архитектура

### Принципы:

1. **Чистые функции** - выход зависит только от входа, нет побочных эффектов
2. **Явные зависимости** - все зависимости передаются через параметры
3. **Разделение слоев**:
   - Domain (чистая логика)
   - Application (координация)
   - Infrastructure (WoW API, UI)
4. **Инверсия зависимостей** - модули зависят от абстракций, не от конкретики

### Целевая структура:

```
TitanPerformance/
├── Core/                          # Чистые функции, тестируемые без WoW
│   ├── SessionLogic.lua           # Расчеты сессий (чистые функции)
│   ├── MetricsCalculator.lua      # Расчет метрик (чистые функции)
│   ├── StageLogic.lua             # Логика стадий (чистые функции)
│   └── EventProcessor.lua         # Обработка событий (чистые функции)
│
├── Domain/                        # Бизнес-логика с явными зависимостями
│   ├── SessionService.lua         # Управление сессиями
│   ├── StageService.lua           # Управление стадиями
│   └── EventService.lua           # Обработка событий
│
├── Ports/                         # Интерфейсы (контракты)
│   ├── DatabasePort.lua           # Интерфейс хранилища
│   ├── WoWApiPort.lua             # Интерфейс WoW API
│   └── TimePort.lua               # Интерфейс времени
│
├── Adapters/                      # Реализации интерфейсов
│   ├── SavedVariablesAdapter.lua  # Реализация DatabasePort
│   ├── WoWApiAdapter.lua          # Реализация WoWApiPort
│   └── SystemTimeAdapter.lua      # Реализация TimePort
│
├── UI/                            # Пользовательский интерфейс
│   ├── StatsPanelUI.lua           # Только отображение
│   ├── StatusIndicatorUI.lua      # Только отображение
│   └── SlashCommandsUI.lua        # Только обработка команд
│
├── Integration/                   # Сборка и wiring
│   └── Bootstrap.lua              # Создание объектов и связей
│
└── TitanPerformance.lua           # Точка входа (минимальная)
```

---

## 🔄 Пример рефакторинга

### Было (Session.lua):
```lua
function addon.Session:UpdateGoldTracking()
    local session = addon.Database:GetCurrentSession()
    if not session then return end
    
    local currentGold = GetMoney()  -- Прямой вызов WoW API!
    local isTrading = self:IsGoldTrackingPaused()  -- Неявная зависимость
    
    if isTrading then
        inTradingWindow = true  -- Скрытое состояние
        return
    end
    
    -- ... логика расчета
    session.gainedGold = currentGold - session.startGold
    addon.Database:SaveCurrentSession(session)  -- Побочный эффект
end
```

### Стало (разделено на чистую логику и адаптер):

**Core/GoldCalculator.lua (чистая функция, легко тестировать):**
```lua
local GoldCalculator = {}

-- ЧИСТАЯ ФУНКЦИЯ: нет побочных эффектов, результат зависит только от входа
function GoldCalculator.CalculateGainedGold(startGold, currentGold, tradingWindows)
    -- tradingWindows - массив периодов когда торговля была активна
    -- можно протестировать без WoW!
    
    if not startGold or not currentGold then
        return { success = false, error = "Missing gold values" }
    end
    
    -- Логика расчета с учетом торговых окон
    local effectiveGold = currentGold
    for _, window in ipairs(tradingWindows or {}) do
        effectiveGold = effectiveGold - window.delta
    end
    
    local gained = effectiveGold - startGold
    
    return {
        success = true,
        gainedGold = gained,
        rawDelta = currentGold - startGold,
        tradingAdjustments = tradingWindows
    }
end

return GoldCalculator
```

**Domain/SessionService.lua (координация с явными зависимостями):**
```lua
local SessionService = {}
SessionService.__index = SessionService

-- ЯВНЫЕ ЗАВИСИМОСТИ через конструктор - можно подставить моки
function SessionService.New(deps)
    local self = setmetatable({}, SessionService)
    self.db = deps.database      -- DatabasePort интерфейс
    self.wowApi = deps.wowApi    -- WoWApiPort интерфейс
    self.time = deps.time        -- TimePort интерфейс
    self.goldCalc = deps.goldCalculator
    return self
end

function SessionService:UpdateGoldTracking()
    local session = self.db:GetCurrentSession()
    if not session then
        return { success = false, error = "No active session" }
    end
    
    -- Читаем через интерфейс (можно замокировать)
    local currentGold = self.wowApi:GetMoney()
    local isTrading = self:IsGoldTrackingPaused()
    
    -- Вызываем чистую функцию для расчета
    local result = self.goldCalc.CalculateGainedGold(
        session.startGold,
        currentGold,
        session.tradingWindows
    )
    
    if not result.success then
        return result
    end
    
    -- Обновляем сессию
    session.gainedGold = result.gainedGold
    self.db:SaveCurrentSession(session)
    
    return { success = true, delta = result.gainedGold }
end

return SessionService
```

**Adapters/WoWApiAdapter.lua (изоляция WoW API):**
```lua
local WoWApiAdapter = {}

function WoWApiAdapter.New()
    return {
        GetMoney = function() return GetMoney() end,
        UnitLevel = function(unit) return UnitLevel(unit) end,
        UnitXP = function(unit) return UnitXP(unit) end,
        -- ... все остальные WoW API вызовы
    }
end

return WoWApiAdapter
```

---

## 🧪 Как это упрощает тестирование

### Тест чистой функции (без WoW):
```lua
-- Тест GoldCalculator
function TestGoldCalculator()
    local calc = require("Core.GoldCalculator")
    
    -- Тест 1: Простой расчет
    local result = calc.CalculateGainedGold(100, 150, {})
    assert(result.success == true)
    assert(result.gainedGold == 50)
    print("✓ Test 1 passed")
    
    -- Тест 2: С учетом торгового окна
    local result = calc.CalculateGainedGold(100, 200, {
        { delta = 50 }  -- Купили что-то за 50
    })
    assert(result.gainedGold == 50)  -- 200 - 100 - 50 = 50
    print("✓ Test 2 passed")
    
    -- Тест 3: Ошибка при отсутствии данных
    local result = calc.CalculateGainedGold(nil, 100, {})
    assert(result.success == false)
    print("✓ Test 3 passed")
end
```

### Тест сервиса с моками:
```lua
-- Тест SessionService с поддельными зависимостями
function TestSessionService()
    -- Создаем моки (поддельные объекты)
    local mockDb = {
        session = { startGold = 100 },
        GetCurrentSession = function(self) return self.session end,
        SaveCurrentSession = function(self, s) self.saved = s end
    }
    
    local mockWowApi = {
        GetMoney = function() return 150 end
    }
    
    local mockGoldCalc = {
        CalculateGainedGold = function(s, c, t)
            return { success = true, gainedGold = c - s }
        end
    }
    
    -- Создаем сервис с моками
    local service = SessionService.New({
        database = mockDb,
        wowApi = mockWowApi,
        goldCalculator = mockGoldCalc
    })
    
    -- Тестируем
    local result = service:UpdateGoldTracking()
    
    assert(result.success == true)
    assert(result.delta == 50)
    assert(mockDb.saved.gainedGold == 50)
    print("✓ SessionService test passed")
end
```

---

## 📋 План рефакторинга (по шагам)

### Фаза 1: Создание интерфейсов (Ports)
1. Создать `Ports/DatabasePort.lua` - контракт для хранилища
2. Создать `Ports/WoWApiPort.lua` - контракт для WoW API
3. Создать `Ports/TimePort.lua` - контракт для времени

### Фаза 2: Выделение чистых функций (Core)
1. Перенести расчеты из Metrics в Core/MetricsCalculator
2. Перенести логику сессий в Core/SessionLogic
3. Перенести логику стадий в Core/StageLogic

### Фаза 3: Создание адаптеров (Adapters)
1. Реализовать SavedVariablesAdapter
2. Реализовать WoWApiAdapter
3. Реализовать SystemTimeAdapter

### Фаза 4: Рефакторинг сервисов (Domain)
1. Переписать Session с явными зависимостями
2. Переписать StageManager с явными зависимостями
3. Переписать EventTracker с явными зависимостями

### Фаза 5: Разделение UI
1. Вынести всю логику из StatsPanel в сервисы
2. Оставить в StatsPanel только отображение
3. То же для StatusIndicator

### Фаза 6: Bootstrap
1. Создать централизованную сборку всех компонентов
2. Удалить глобальные переменные
3. Сделать точку входа минимальной

---

## 🎯 Результат

После рефакторинга:

1. **Каждый модуль можно тестировать изолированно** - через подстановку моков
2. **Чистые функции тестируются без запуска WoW** - простым вызовом функций
3. **Ясно что от чего зависит** - все зависимости видны в конструкторе
4. **Легко отлаживать** - можно проверить каждый слой отдельно
5. **Понятно где что искать** - структура отражает назначение

---

## 💡 Дополнительные рекомендации

### Добавить логирование/трассировку:
```lua
-- В каждом сервисе добавить возможность трассировки
function SessionService:UpdateGoldTracking()
    self:Trace("UpdateGoldTracking", "start")
    
    local session = self.db:GetCurrentSession()
    if not session then
        self:Trace("UpdateGoldTracking", "no session")
        return { success = false }
    end
    
    -- ... логика
    
    self:Trace("UpdateGoldTracking", "end", { gained = result.gainedGold })
    return result
end
```

### Добавить валидацию входных данных:
```lua
function SessionService:UpdateGoldTracking()
    local session = self.db:GetCurrentSession()
    assert(session, "Session must exist")
    assert(type(session.startGold) == "number", "startGold must be number")
    -- ...
end
```

### Создать отдельный модуль для констант:
```lua
-- Core/Constants.lua
return {
    STAGES = {
        IDLE = { id = "IDLE", track = false },
        LEVELING = { id = "LEVELING", track = true },
        -- ...
    },
    DEFAULT_MAX_LEVEL = 80,
    DATA_CLEANUP_DAYS = 60,
    -- ...
}
```
