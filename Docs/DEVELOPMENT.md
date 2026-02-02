# Руководство для разработчиков TitanPerformance V7

Руководство по разработке, отладке и расширению аддона в новой архитектуре Clean Architecture.

## Содержание

1. [Настройка окружения](#настройка-окружения)
2. [Структура проекта](#структура-проекта)
3. [Соглашения по коду](#соглашения-по-коду)
4. [Создание нового компонента](#создание-нового-компонента)
5. [Отладка](#отладка)
6. [Тестирование](#тестирование)
7. [Распространение](#распространение)
8. [Полезные ресурсы](#полезные-ресурсы)

---

## Настройка окружения

### Требования

- World of Warcraft (Retail или Classic)
- Текстовый редактор (VS Code, Sublime Text, Notepad++)
- Git (опционально, для контроля версий)
- Lua 5.1 (для тестирования Core без WoW)

### Установка для разработки

1. **Найдите папку аддонов:**
   ```
   Retail:  World of Warcraft\_retail_\Interface\AddOns\
   Classic: World of Warcraft\_classic_\Interface\AddOns\
   Era:     World of Warcraft\_classic_era_\Interface\AddOns\
   ```

2. **Создайте символическую ссылку (опционально):**
   ```powershell
   # Windows PowerShell (от администратора)
   New-Item -ItemType SymbolicLink -Path "C:\...\World of Warcraft\_retail_\Interface\AddOns\TitanPerformance" -Target "C:\...\TitanPerformance"
   ```

3. **Или скопируйте файлы:**
   ```
   xcopy /E /I TitanPerformance "C:\...\World of Warcraft\_retail_\Interface\AddOns\TitanPerformance"
   ```

### Настройка VS Code

Рекомендуемые расширения:
- **Lua** — подсветка синтаксиса Lua
- **WoW API** — автодополнение API WoW
- **GitLens** — интеграция с Git

Настройки `.vscode/settings.json`:
```json
{
    "lua.diagnostics.globals": [
        "TitanPerfDB",
        "TitanPerformanceV7",
        "TitanPanel",
        "LibStub",
        "C_Timer",
        "C_Map",
        "C_Item",
        "UnitLevel",
        "UnitXP",
        "GetMoney",
        "GetProfessions",
        "GetProfessionInfo",
        "CreateFrame",
        "GameTooltip",
        "CombatLogGetCurrentEventInfo"
    ]
}
```

---

## Структура проекта

```
TitanPerformance/
├── TitanPerformance.lua          # Оригинальный модуль (обратная совместимость)
├── TitanPerformance.toc            # Манифест
├── TitanPerformance.tga            # Иконка
│
├── Core/                           # Чистые функции
│   ├── Constants.lua
│   ├── Utils.lua
│   ├── Formatters.lua
│   ├── MetricsCalculator.lua
│   ├── SessionLogic.lua
│   ├── StageLogic.lua
│   └── StuckDetector.lua
│
├── Ports/                          # Интерфейсы
│   ├── DatabasePort.lua
│   ├── WoWApiPort.lua
│   ├── TimePort.lua
│   ├── EventBusPort.lua
│   └── LoggerPort.lua
│
├── Adapters/                       # Реализации
│   ├── SavedVariablesAdapter.lua
│   ├── WoWApiAdapter.lua
│   ├── SystemTimeAdapter.lua
│   ├── PrintLoggerAdapter.lua
│   └── EventBusAdapter.lua
│
├── Domain/                         # Сервисы
│   ├── SessionService.lua
│   ├── StageService.lua
│   ├── EventService.lua
│   ├── StuckService.lua
│   └── StatsService.lua
│
├── UI/                             # Интерфейс
│   ├── StatsPanelUI.lua
│   ├── StatusIndicatorUI.lua
│   └── SlashCommandsUI.lua
│
├── Integration/                    # Сборка
│   └── Bootstrap.lua
│
└── Docs/                           # Документация
    ├── README_V2.md
    ├── ARCHITECTURE.md
    ├── API.md
    ├── PORTS.md
    ├── DATA_STRUCTURE.md
    ├── EVENTS.md
    ├── MIGRATION.md
    ├── TESTING.md
    └── DEVELOPMENT.md
```

### Файл TOC

```
## Interface: 120001, 120000, 110207, 50503, 20505, 11508
## Title: Titan Panel [|cffeda55fPerformance|r] |cff00aa009.0.2|r
## Version: 9.0.2
## IconTexture: Interface\AddOns\TitanPerformance\TitanPerformance
## Notes: Adds FPS and Garbage collection information to Titan Panel
## Author: Titan Panel Development Team
## SavedVariables: TitanPerfDB
## Dependencies: Titan

# Core (чистые функции)
Core\Constants.lua
Core\Utils.lua
Core\Formatters.lua
Core\MetricsCalculator.lua
Core\SessionLogic.lua
Core\StageLogic.lua
Core\StuckDetector.lua

# Ports (интерфейсы)
Ports\DatabasePort.lua
Ports\WoWApiPort.lua
Ports\TimePort.lua
Ports\EventBusPort.lua
Ports\LoggerPort.lua

# Adapters (реализации)
Adapters\SavedVariablesAdapter.lua
Adapters\WoWApiAdapter.lua
Adapters\SystemTimeAdapter.lua
Adapters\PrintLoggerAdapter.lua
Adapters\EventBusAdapter.lua

# Domain (сервисы)
Domain\SessionService.lua
Domain\StageService.lua
Domain\EventService.lua
Domain\StuckService.lua
Domain\StatsService.lua

# UI
UI\StatsPanelUI.lua
UI\StatusIndicatorUI.lua
UI\SlashCommandsUI.lua

# Integration
Integration\Bootstrap.lua

# Legacy (обратная совместимость)
TitanPerformance.lua
```

---

## Соглашения по коду

### Стиль кода

#### Отступы
- Используйте 4 пробела (не табы)
- Максимальная длина строки: 100 символов

#### Именование

```lua
-- Модули: PascalCase
local MyService = {}
local MyService = require("Domain.MyService")

-- Функции: PascalCase для методов, camelCase для локальных
function MyService:DoSomething()      -- метод
function MyService.New()              -- конструктор
local function helperFunction()       -- локальная функция

-- Константы: UPPER_CASE с подчеркиванием
local MAX_LEVEL = 80
local UPDATE_INTERVAL = 5

-- Переменные: camelCase
local currentLevel = UnitLevel("player")
local totalTime = 0
```

#### Комментарии

```lua
-- ============================================================================
-- TitanPerformance V7 - Module Name
-- ============================================================================
-- Краткое описание модуля
-- ============================================================================

-- ============================================================================
-- Constants
-- ============================================================================
local CONSTANT = 100

-- ============================================================================
-- Local references (оптимизация доступа)
-- ============================================================================
local time = time
local UnitLevel = UnitLevel

-- ============================================================================
-- Public API
-- ============================================================================

---Описание функции
---@param param1 string Описание параметра
---@param param2 number Описание параметра
---@return boolean Описание возвращаемого значения
function MyService:FunctionName(param1, param2)
    -- Код
end

-- ============================================================================
-- Private functions
-- ============================================================================

local function privateFunction()
    -- Код
end
```

### Оптимизации

#### Локальные ссылки на функции

```lua
-- Плохо:
function MyService:Update()
    local now = time()  -- Глобальный поиск каждый вызов
    local level = UnitLevel("player")  -- Глобальный поиск
end

-- Хорошо:
local time = time
local UnitLevel = UnitLevel

function MyService:Update()
    local now = time()  -- Локальная ссылка
    local level = UnitLevel("player")
end
```

#### Таблицы

```lua
-- Плохо:
for i = 1, 100 do
    tinsert(myTable, i)  -- Глобальная функция
end

-- Хорошо:
local tinsert = table.insert
for i = 1, 100 do
    tinsert(myTable, i)
end
```

---

## Создание нового компонента

### Создание нового Core модуля

```lua
-- Core/MyLogic.lua
-- ============================================================================
-- Core/MyLogic.lua - Чистые функции для новой логики
-- ============================================================================

local MyLogic = {}

---Описание функции
---@param input number входное значение
---@return number результат
function MyLogic.CalculateSomething(input)
    -- Чистая функция - нет побочных эффектов
    return input * 2
end

return MyLogic
```

### Создание нового сервиса

```lua
-- Domain/MyService.lua
-- ============================================================================
-- Domain/MyService.lua - Сервис для новой функциональности
-- ============================================================================

local MyLogic = require("Core.MyLogic")
local Constants = require("Core.Constants")

local MyService = {}
MyService.__index = MyService

---Создает новый сервис
---@param deps table зависимости {database, wowApi, eventBus, logger}
---@return MyService
function MyService.New(deps)
    local self = setmetatable({}, MyService)
    
    -- Зависимости
    self.db = deps.database
    self.wowApi = deps.wowApi
    self.eventBus = deps.eventBus
    self.logger = deps.logger
    
    -- Состояние
    self.someState = 0
    
    return self
end

---Инициализирует сервис
---@return boolean успешность
function MyService:Init()
    if self.logger then
        self.logger:Info("MyService initializing")
    end
    
    -- Подписка на события
    if self.eventBus then
        self.eventBus:Subscribe("SOME_EVENT", function(data)
            self:HandleEvent(data)
        end)
    end
    
    return true
end

function MyService:Shutdown()
    -- Очистка
end

---Обрабатывает событие
---@param data table данные события
function MyService:HandleEvent(data)
    -- Используем Core для вычислений
    local result = MyLogic.CalculateSomething(data.value)
    
    -- Сохраняем через порт
    self.db:SetConfig("myKey", result)
    
    -- Публикуем событие
    self.eventBus:Publish("MY_EVENT", { result = result })
end

return MyService
```

### Регистрация в Bootstrap

```lua
-- Integration/Bootstrap.lua

function Bootstrap:CreateServices()
    -- ... существующие сервисы ...
    
    -- Новый сервис
    local MyService = require("Domain.MyService")
    self.services.myService = MyService.New({
        database = self.adapters.database,
        wowApi = self.adapters.wowApi,
        eventBus = self.adapters.eventBus,
        logger = self.adapters.logger,
    })
end

function Bootstrap:InitServices()
    -- ... существующие инициализации ...
    
    self.services.myService:Init()
end

function Bootstrap:OnPlayerLogout()
    -- ... существующие shutdown ...
    
    if self.services.myService then
        self.services.myService:Shutdown()
    end
end
```

### Создание нового адаптера

```lua
-- Ports/MyPort.lua (интерфейс)
local MyPort = {}

function MyPort.New()
    error("MyPort is an interface")
end

function MyPort:DoSomething(param)
    error("Method DoSomething must be implemented")
end

return MyPort
```

```lua
-- Adapters/MyAdapter.lua (реализация)
local MyAdapter = {}
MyAdapter.__index = MyAdapter

function MyAdapter.New()
    local self = setmetatable({}, MyAdapter)
    return self
end

function MyAdapter:DoSomething(param)
    -- Реализация
    return true
end

return MyAdapter
```

---

## Отладка

### Доступ к компонентам из консоли

```lua
-- Получить сервис
local session = TitanPerformanceV7.GetService("session")
local stage = TitanPerformanceV7.GetService("stage")
local stats = TitanPerformanceV7.GetService("stats")

-- Получить адаптер
local db = TitanPerformanceV7.GetAdapter("database")
local logger = TitanPerformanceV7.GetAdapter("logger")
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")

-- Получить UI
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")

-- Вызвать методы
print("Current GPH:", stats:GetSessionSummary().gph)
logger:SetLevel("DEBUG")
```

### Логирование

```lua
local logger = TitanPerformanceV7.GetAdapter("logger")

-- Уровни: DEBUG < INFO < WARN < ERROR < NONE
logger:SetLevel("DEBUG")  -- Включить детальное логирование

logger:Debug("Debug message", { key = "value" })
logger:Info("Info message")
logger:Warn("Warning!")
logger:Error("Error occurred", { error = err })

-- Форматированное логирование
logger:Logf("INFO", "Player level: %d, XP: %d/%d", level, xp, maxXp)
logger:LogTable("DEBUG", "Session data", session)
```

### Вывод в чат

```lua
-- Простой вывод
print("Debug message")

-- Форматированный вывод
print(string.format("Level: %d, XP: %d/%d", level, xp, maxXp))

-- Таблица
for k, v in pairs(myTable) do
    print(k, "=", v)
end
```

### Использование /dump

В игре используйте команду `/dump` для просмотра таблиц:

```
/dump TitanPerfDB
/dump TitanPerfDB.config
/dump TitanPerformanceV7.GetService("session"):GetCurrentSession()
```

### Проверка данных

```lua
-- Проверка существования
local session = TitanPerformanceV7.GetService("session")
if not session then
    print("ERROR: Session service not available")
    return
end

-- Проверка типа
local value = session:GetCurrentSession()
if type(value) ~= "table" then
    print("ERROR: Expected table, got", type(value))
    return
end
```

---

## Тестирование

### Тестирование Core (без WoW)

```lua
-- tests/Core/MyLogic_test.lua
local MyLogic = require("Core.MyLogic")

local function testCalculateSomething()
    local result = MyLogic.CalculateSomething(5)
    assert(result == 10, "Expected 10, got " .. result)
    print("✓ testCalculateSomething passed")
end

testCalculateSomething()
```

Запуск:
```bash
lua5.1 tests/Core/MyLogic_test.lua
```

### Тестирование с моками

См. подробное руководство в [TESTING.md](TESTING.md).

```lua
-- Создаем моки
local mockDb = MockDatabase.New()
local mockWowApi = MockWoWApi.New()
local mockEventBus = MockEventBus.New()
local mockLogger = MockLogger.New()

-- Создаем сервис
local MyService = require("Domain.MyService")
local service = MyService.New({
    database = mockDb,
    wowApi = mockWowApi,
    eventBus = mockEventBus,
    logger = mockLogger,
})

-- Тестируем
service:DoSomething()
assert(mockDb:GetConfig("myKey") == expectedValue)
```

### Ручное тестирование

#### Тест сессии
1. Войдите в игру
2. Проверьте сообщение "TitanPerformance V7 ready!"
3. Убейте несколько мобов
4. Выполните `/tp status`
5. Проверьте счетчики

#### Тест стадий
1. `/tp stage leveling`
2. Проверьте статус `/tp stage`
3. `/tp stage farming`
4. Проверьте архивацию

#### Тест событий
1. Умрите (проверка death event)
2. Выполните квест (проверка quest event)
3. Получите уровень (проверка levelup event)
4. `/tp events` — проверьте журнал

---

## Распространение

### Подготовка к публикации

1. **Проверьте версию:**
   ```
   ## Version: 9.0.2
   ```

2. **Обновите changelog:**
   ```
   ## Version: 9.0.2
   - Рефакторинг на Clean Architecture
   - Добавлена тестируемость
   - Улучшена производительность
   ```

3. **Проверьте TOC:**
   - Все файлы перечислены
   - Интерфейс актуален

4. **Создайте архив:**
   ```
   zip -r TitanPerformance-V9.0.2.zip TitanPerformance/
   ```

### Публикация

- CurseForge
- WoWInterface
- Wago
- GitHub Releases

---

## Полезные ресурсы

### Документация

- [WoW API Wiki](https://wowpedia.fandom.com/wiki/World_of_Warcraft_API)
- [Lua 5.1 Reference](https://www.lua.org/manual/5.1/)
- [Titan Panel Development](https://github.com/titan-panel)

### Инструменты

- [WoW Lua](https://www.wowace.com/projects/wowlua) — выполнение Lua в игре
- [ViragDevTool](https://www.curseforge.com/wow/addons/virag-devtool) — инспектор таблиц
- [BugSack](https://www.curseforge.com/wow/addons/bugsack) — сбор ошибок

### Сообщества

- [WoW AddOns Discord](https://discord.gg/wowaddons)
- [WoWInterface Forums](https://www.wowinterface.com/forums/)

---

## Чеклист разработчика

### Перед коммитом

- [ ] Код отформатирован (4 пробела)
- [ ] Комментарии добавлены
- [ ] Нет глобальных переменных (кроме TitanPerfDB)
- [ ] Локальные ссылки на часто используемые функции
- [ ] Проверка на nil
- [ ] Тестирование в игре

### Перед релизом

- [ ] Версия обновлена
- [ ] Changelog обновлен
- [ ] Документация актуальна
- [ ] Все модули загружаются без ошибок
- [ ] Тестирование на Retail и Classic
- [ ] Проверка миграции данных

---

## Устранение неполадок

### Аддон не загружается

1. Проверьте папку: `Interface\AddOns\TitanPerformance\`
2. Проверьте наличие `TitanPerformance.toc`
3. Проверьте ошибки в `Logs\FrameXML.log`

### Ошибки Lua

```
Message: ...\TitanPerformance\Domain\MyService.lua:10: attempt to index field '?' (a nil value)
```

**Решение:**
1. Проверьте инициализацию сервиса в Bootstrap
2. Добавьте проверки на nil
3. Используйте `/console scriptErrors 1` для показа ошибок

### Данные не сохраняются

1. Проверьте `SavedVariables: TitanPerfDB` в TOC
2. Убедитесь, что `TitanPerfDB` — глобальная переменная
3. Проверьте права доступа к папке WTF

### Проблемы с Titan Panel

1. Убедитесь, что Titan Panel установлен и включен
2. Проверьте `## Dependencies: Titan` в TOC
3. Проверьте наличие `TitanPanelPerformanceButton`

---

## Вклад в проект

### Как внести вклад

1. Форкните репозиторий
2. Создайте ветку для фичи
3. Внесите изменения
4. Протестируйте
5. Создайте Pull Request

### Сообщения коммитов

```
feat: добавлен новый сервис Analytics
fix: исправлен расчет GPH
docs: обновлена документация API
refactor: оптимизирован EventService
test: добавлены тесты для Core
```

---

## Лицензия

TitanPerformance V7 разрабатывается командой Titan Panel Development Team.

Права на код принадлежат авторам. Использование и модификация разрешены в соответствии с лицензией проекта.

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры
- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектура
- [PORTS.md](PORTS.md) — Описание портов
- [API.md](API.md) — Документация API
- [TESTING.md](TESTING.md) — Руководство по тестированию
- [MIGRATION.md](MIGRATION.md) — Миграция со старой архитектуры
