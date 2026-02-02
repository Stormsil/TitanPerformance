# Тестирование TitanPerformance

## Быстрый старт

### Вариант 1: Запуск через VS Code (рекомендуется)

1. Установи расширение **"Lua"** от sumneko (в поиске расширений VS Code)
2. Открой файл `Tests/run_tests.lua`
3. Нажми F5 или используй "Run" → "Run Without Debugging"

### Вариант 2: Запуск через командную строку

```bash
# Если Lua в PATH
lua Tests/run_tests.lua

# Или с полным путем
C:\Lua\lua.exe Tests/run_tests.lua
```

Если Lua не установлен:

```bash
# Windows (через Chocolatey)
choco install lua

# Или используй install_lua_windows.bat
cd Tests
install_lua_windows.bat
```

### Вариант 3: Запуск через .bat файл

Дважды кликни на `Tests/simple_test_runner.bat`

## Структура тестов

```
Tests/
├── run_tests.lua              # Главный файл с тестами (152 теста)
├── simple_test_runner.bat     # Windows runner
├── install_lua_windows.bat    # Установщик Lua для Windows
├── README.md                  # Этот файл
└── mocks/                     # Mock-объекты для портов
    ├── init.lua               # Инициализация всех моков
    ├── MockDatabasePort.lua   # Мок для DatabasePort
    ├── MockWoWApiPort.lua     # Мок для WoWApiPort
    ├── MockTimePort.lua       # Мок для TimePort
    ├── MockEventBusPort.lua   # Мок для EventBusPort
    └── MockLoggerPort.lua     # Мок для LoggerPort
```

## Что тестируется

### Core модули (без зависимостей от WoW API)

- ✅ **MetricsCalculator** - расчет GPH, XPH, MPH, GoldPerMob, XPPerMob, DeathsPerHour
- ✅ **SessionLogic** - создание, обновление, пауза сессий
- ✅ **StageLogic** - переключение стадий, авто-режим
- ✅ **StuckDetector** - детекция застревания
- ✅ **Formatters** - форматирование чисел, времени, золота
- ✅ **Utils** - SafeCall, DeepCopy, DeepMerge, TableCount
- ✅ **LevelLogic** - статистика по уровням
- ✅ **ZoneLogic** - статистика по зонам
- ✅ **HourlyLogic** - почасовая статистика
- ✅ **ProfessionLogic** - прогресс профессий

### Domain Services (с моками)

- ✅ **SessionService** - инициализация, создание сессий, архивация
- ✅ **StageService** - управление стадиями, авто-переключение
- ✅ **StatsService** - получение статистики сессий, дней, стадий
- ✅ **StuckService** - детекция застревания, статус, цвета

### Интеграционные тесты

- ✅ Создание сессии и обновление статистики
- ✅ Архивация при смене дня
- ✅ Переключение стадий
- ✅ Авто-переключение при достижении максимального уровня

## Использование моков в тестах

```lua
-- Загрузка моков
local Mocks = require("Tests.mocks.init")

-- Создание полного набора моков
local mocks = Mocks.CreateFullSet()

-- Настройка моков перед тестом
mocks.wowApi:SetUnitLevel(80)
mocks.wowApi:SetMoney(100000)
mocks.time:SetDate("2026-02-01")
mocks.database:SetConfig("autoStage", true)

-- Создание сервиса с моками
local service = SessionService.New(mocks)
service:Init()

-- Проверка опубликованных событий
assertTrue(mocks.eventBus:WasEventPublished("SESSION_STARTED"))

-- Проверка логов
assertTrue(mocks.logger:WasLogged("SessionService initializing"))
```

## Добавление новых тестов

```lua
describe("ModuleName", function()
    
    it("should do something", function()
        -- Arrange
        local mocks = Mocks.CreateFullSet()
        local service = MyService.New(mocks)
        
        -- Act
        local result = service:DoSomething()
        
        -- Assert
        assertEqual(result, "expected")
        assertTrue(mocks.database:GetConfig("key"))
    end)
    
end)
```

## Доступные assert функции

- `assertEqual(actual, expected, message)` - проверка равенства
- `assertTrue(value, message)` - проверка на true
- `assertFalse(value, message)` - проверка на false
- `assertNil(value, message)` - проверка на nil
- `assertNotNil(value, message)` - проверка на не-nil
- `assertGreaterThan(value, threshold, message)` - проверка value > threshold
- `assertLessThan(value, threshold, message)` - проверка value < threshold
- `assertTableContains(table, key, message)` - проверка наличия ключа в таблице

## Mock WoW API

В `run_tests.lua` уже определены mock-функции для WoW API:

```lua
-- Функции времени
_G.time()                          -- возвращает os.time()
_G.date(format, timestamp)         -- возвращает os.date()
_G.difftime(t2, t1)                -- возвращает t2 - t1

-- Функции строк
string.trim(str)                   -- обрезка пробелов

-- Функции таблиц
_G.CopyTable(tbl)                  -- глубокое копирование

-- WoW API
_G.UnitLevel("player")             -- возвращает 25
_G.UnitXP("player")                -- возвращает 5000
_G.GetMoney()                      -- возвращает 100000
_G.GetRealZoneText()               -- возвращает "Test Zone"
```

## Интерпретация результатов

### Успешный запуск:
```
======================================================================
TEST SUMMARY
======================================================================
Passed: 152
Failed: 0
Total:  152

✓ All tests passed!
```

### При ошибках:
```
======================================================================
TEST SUMMARY
======================================================================
Passed: 150
Failed: 2
Total:  152

Failed tests:
  - SuiteName / test name
    Error message
```

## Непрерывная интеграция

Для CI/CD можно использовать:

```bash
# Выход с кодом ошибки при падении тестов
lua Tests/run_tests.lua || exit 1
```

## Архитектура тестов

Тесты построены по принципу **Ports & Adapters**:

1. **Core тесты** - тестируют чистые функции без побочных эффектов
2. **Domain Service тесты** - используют моки для портов
3. **Интеграционные тесты** - проверяют взаимодействие сервисов

Все тесты изолированы и не зависят от состояния друг друга.
