# Руководство по тестированию TitanPerformance V7

## Обзор

Новая архитектура TitanPerformance V7 построена с учетом тестируемости. Благодаря разделению на слои и использованию портов (интерфейсов), большая часть кода может быть протестирована без запущенного клиента World of Warcraft.

## Содержание

1. [Тестирование Core (чистые функции)](#тестирование-core)
2. [Тестирование с моками](#тестирование-с-моками)
3. [Примеры тестов](#примеры-тестов)
4. [Интеграционное тестирование](#интеграционное-тестирование)
5. [Запуск тестов](#запуск-тестов)

---

## Тестирование Core

### Почему Core тестируется легко?

Модули в `Core/` — это **чистые функции**:
- Нет побочных эффектов
- Нет зависимостей от WoW API
- Результат зависит только от входных параметров
- Можно запускать в любом Lua-окружении

### Тестирование MetricsCalculator

```lua
-- tests/Core/MetricsCalculator_test.lua
local MetricsCalculator = require("Core.MetricsCalculator")

-- Простой фреймворк для тестов
local function assertEquals(expected, actual, message)
    if expected ~= actual then
        error(string.format("%s: expected %s, got %s", 
            message or "Assertion failed", 
            tostring(expected), 
            tostring(actual)))
    end
end

-- Тест: CalculateGPH
local function testCalculateGPH()
    -- 10000 copper = 1 gold, 3600 seconds = 1 hour
    local result = MetricsCalculator.CalculateGPH(10000, 3600)
    assertEquals(1, result, "GPH calculation")
    
    -- 50000 copper = 5 gold, 1800 seconds = 0.5 hour
    result = MetricsCalculator.CalculateGPH(50000, 1800)
    assertEquals(10, result, "GPH calculation for 30 min")
    
    -- Edge case: zero time
    result = MetricsCalculator.CalculateGPH(10000, 0)
    assertEquals(0, result, "GPH with zero time")
    
    -- Edge case: nil values
    result = MetricsCalculator.CalculateGPH(nil, 3600)
    assertEquals(0, result, "GPH with nil gold")
    
    print("✓ testCalculateGPH passed")
end

-- Тест: CalculateXPH
local function testCalculateXPH()
    -- 3600 XP за 1 час
    local result = MetricsCalculator.CalculateXPH(3600, 3600)
    assertEquals(3600, result, "XPH calculation")
    
    -- 1800 XP за 30 минут
    result = MetricsCalculator.CalculateXPH(1800, 1800)
    assertEquals(3600, result, "XPH calculation for 30 min")
    
    print("✓ testCalculateXPH passed")
end

-- Тест: CalculateLevelProgress
local function testCalculateLevelProgress()
    -- 5000 XP из 10000 = 50%
    local result = MetricsCalculator.CalculateLevelProgress(5000, 10000)
    assertEquals(50, result, "Level progress 50%")
    
    -- 0 XP = 0%
    result = MetricsCalculator.CalculateLevelProgress(0, 10000)
    assertEquals(0, result, "Level progress 0%")
    
    -- 10000 XP = 100%
    result = MetricsCalculator.CalculateLevelProgress(10000, 10000)
    assertEquals(100, result, "Level progress 100%")
    
    print("✓ testCalculateLevelProgress passed")
end

-- Запуск всех тестов
local function runAllTests()
    print("=== Testing MetricsCalculator ===")
    testCalculateGPH()
    testCalculateXPH()
    testCalculateLevelProgress()
    print("=== All tests passed! ===")
end

runAllTests()
```

### Тестирование SessionLogic

```lua
-- tests/Core/SessionLogic_test.lua
local SessionLogic = require("Core.SessionLogic")

local function testCreateNewSession()
    local playerData = {
        level = 25,
        xp = 5000,
        gold = 100000,
        professions = { Mining = 75 }
    }
    
    local session = SessionLogic.CreateNewSession("LEVELING", 1234567890, playerData)
    
    -- Проверяем структуру
    assert(session.stage == "LEVELING", "Stage should be LEVELING")
    assert(session.startLevel == 25, "Start level should be 25")
    assert(session.startXP == 5000, "Start XP should be 5000")
    assert(session.startGold == 100000, "Start gold should be 100000")
    assert(session.status == "active", "Status should be active")
    assert(session.mobsKilled == 0, "Mobs killed should be 0")
    
    print("✓ testCreateNewSession passed")
end

local function testAddMobKill()
    local session = SessionLogic.CreateNewSession("LEVELING", 1234567890, {})
    
    -- Добавляем убийство
    local updated = SessionLogic.AddMobKill(session, "Wolf", 1411)
    
    assert(updated.mobsKilled == 1, "Mobs killed should be 1")
    assert(updated.killedMobs["Wolf"] == 1, "Wolf count should be 1")
    assert(updated.zones[1411].mobs == 1, "Zone mob count should be 1")
    
    -- Добавляем еще одно
    updated = SessionLogic.AddMobKill(updated, "Wolf", 1411)
    assert(updated.killedMobs["Wolf"] == 2, "Wolf count should be 2")
    
    print("✓ testAddMobKill passed")
end

local function testShouldArchive()
    -- Сессия сегодня - не архивировать
    local sessionToday = {
        currentDate = os.date("%Y-%m-%d")
    }
    assert(not SessionLogic.ShouldArchive(sessionToday, os.date("%Y-%m-%d")), 
        "Today's session should not be archived")
    
    -- Сессия вчера - архивировать
    local sessionYesterday = {
        currentDate = "2026-01-31"
    }
    assert(SessionLogic.ShouldArchive(sessionYesterday, "2026-02-01"), 
        "Yesterday's session should be archived")
    
    print("✓ testShouldArchive passed")
end

-- Запуск
print("=== Testing SessionLogic ===")
testCreateNewSession()
testAddMobKill()
testShouldArchive()
print("=== All tests passed! ===")
```

### Тестирование Formatters

```lua
-- tests/Core/Formatters_test.lua
local Formatters = require("Core.Formatters")

local function testFormatDuration()
    assert(Formatters.FormatDuration(3665) == "1h 1m 5s", "Duration 1h 1m 5s")
    assert(Formatters.FormatDuration(65) == "1m 5s", "Duration 1m 5s")
    assert(Formatters.FormatDuration(5) == "5s", "Duration 5s")
    assert(Formatters.FormatDuration(0) == "0s", "Duration 0s")
    
    print("✓ testFormatDuration passed")
end

local function testFormatGold()
    assert(Formatters.FormatGold(10000) == "1g 00s 00c", "Gold 1g")
    assert(Formatters.FormatGold(5000) == "0g 50s 00c", "Gold 50s")
    assert(Formatters.FormatGold(25) == "0g 00s 25c", "Gold 25c")
    
    print("✓ testFormatGold passed")
end

local function testFormatNumber()
    assert(Formatters.FormatNumber(1000000) == "1.0M", "Number 1M")
    assert(Formatters.FormatNumber(1500) == "1.5k", "Number 1.5k")
    assert(Formatters.FormatNumber(500) == "500", "Number 500")
    
    print("✓ testFormatNumber passed")
end

print("=== Testing Formatters ===")
testFormatDuration()
testFormatGold()
testFormatNumber()
print("=== All tests passed! ===")
```

---

## Тестирование с моками

### Создание моков

Моки — это фейковые реализации портов, которые имитируют поведение реальных зависимостей.

#### Mock Database

```lua
-- tests/mocks/MockDatabase.lua
local MockDatabase = {}
MockDatabase.__index = MockDatabase

function MockDatabase.New()
    local self = setmetatable({}, MockDatabase)
    self.config = {}
    self.sessions = {}
    self.events = {}
    self.charData = {
        character = {},
        daily = {},
        events = {},
        statsByStage = {}
    }
    return self
end

-- Конфигурация
function MockDatabase:GetConfig(key, default)
    return self.config[key] or default
end

function MockDatabase:SetConfig(key, value)
    self.config[key] = value
    return true
end

-- Сессии
function MockDatabase:GetCurrentSession()
    return self.sessions.current
end

function MockDatabase:SaveCurrentSession(session)
    self.sessions.current = session
    return true
end

function MockDatabase:CreateNewSession(stage)
    return {
        stage = stage,
        status = "active",
        startTime = 1234567890,
        mobsKilled = 0,
    }
end

-- Данные персонажа
function MockDatabase:GetCharData()
    return self.charData
end

function MockDatabase:GetOrCreateDaily(dateKey)
    if not self.charData.daily[dateKey] then
        self.charData.daily[dateKey] = {
            totalTime = 0,
            mobsKilled = 0,
        }
    end
    return self.charData.daily[dateKey]
end

function MockDatabase:UpdateZoneStats(zoneId, stats)
    if not self.charData.zoneStats then
        self.charData.zoneStats = {}
    end
    if not self.charData.zoneStats[zoneId] then
        self.charData.zoneStats[zoneId] = {}
    end
    for k, v in pairs(stats) do
        self.charData.zoneStats[zoneId][k] = v
    end
    return true
end

-- События
function MockDatabase:AddEvent(eventType, data)
    table.insert(self.charData.events, {
        type = eventType,
        ts = 1234567890,
        data = data,
    })
    return true
end

function MockDatabase:GetEvents(limit, eventType)
    local result = {}
    for _, event in ipairs(self.charData.events) do
        if not eventType or event.type == eventType then
            table.insert(result, event)
            if #result >= limit then
                break
            end
        end
    end
    return result
end

-- Статистика стадий
function MockDatabase:GetStageStats(stage)
    return self.charData.statsByStage[stage] or {}
end

function MockDatabase:UpdateStageStats(stage, stats)
    if not self.charData.statsByStage[stage] then
        self.charData.statsByStage[stage] = {}
    end
    for k, v in pairs(stats) do
        self.charData.statsByStage[stage][k] = v
    end
    return true
end

-- Управление
function MockDatabase:Init()
    return true
end

function MockDatabase:GetVersion()
    return 7
end

return MockDatabase
```

#### Mock WoWApi

```lua
-- tests/mocks/MockWoWApi.lua
local MockWoWApi = {}
MockWoWApi.__index = MockWoWApi

function MockWoWApi.New()
    local self = setmetatable({}, MockWoWApi)
    self.level = 25
    self.xp = 5000
    self.maxXp = 10000
    self.gold = 100000
    self.professions = {}
    self.position = { x = 0.5, y = 0.5, mapId = 1411 }
    self.isDead = false
    self.isGhost = false
    self.inCombat = false
    return self
end

-- Сеттеры для настройки мока
function MockWoWApi:SetLevel(level)
    self.level = level
end

function MockWoWApi:SetXP(xp, maxXp)
    self.xp = xp
    if maxXp then
        self.maxXp = maxXp
    end
end

function MockWoWApi:SetGold(gold)
    self.gold = gold
end

function MockWoWApi:SetPosition(x, y, mapId)
    self.position = { x = x, y = y, mapId = mapId }
end

-- Реализация WoWApiPort
function MockWoWApi:GetUnitName(unit)
    return "TestPlayer"
end

function MockWoWApi:GetRealmName()
    return "TestRealm"
end

function MockWoWApi:GetUnitLevel(unit)
    return self.level
end

function MockWoWApi:GetUnitXP(unit)
    return self.xp
end

function MockWoWApi:GetUnitXPMax(unit)
    return self.maxXp
end

function MockWoWApi:GetMaxPlayerLevel()
    return 80
end

function MockWoWApi:IsUnitDeadOrGhost(unit)
    return self.isDead
end

function MockWoWApi:IsUnitGhost(unit)
    return self.isGhost
end

function MockWoWApi:IsUnitInCombat(unit)
    return self.inCombat
end

function MockWoWApi:GetUnitGUID(unit)
    return "Player-1234-00000001"
end

function MockWoWApi:GetMoney()
    return self.gold
end

function MockWoWApi:GetProfessions()
    return 1, 2, nil, nil, nil  -- 2 основные профессии
end

function MockWoWApi:GetProfessionInfo(index)
    local profs = {
        [1] = { "Mining", "icon", 150, 300 },
        [2] = { "Blacksmithing", "icon", 100, 300 },
    }
    return unpack(profs[index] or { "Unknown", "", 0, 0 })
end

function MockWoWApi:GetBestMapForUnit(unit)
    return self.position.mapId
end

function MockWoWApi:GetPlayerMapPosition(mapId, unit)
    return {
        GetXY = function()
            return self.position.x, self.position.y
        end
    }
end

function MockWoWApi:GetSubZoneText()
    return "Test SubZone"
end

function MockWoWApi:GetZoneText()
    return "Test Zone"
end

function MockWoWApi:GetUnitSpeed(unit)
    return 1.0  -- Бег
end

function MockWoWApi:GetFramerate()
    return 60
end

function MockWoWApi:GetNetStats()
    return 50, 50  -- latencyHome, latencyWorld
end

return MockWoWApi
```

#### Mock Time

```lua
-- tests/mocks/MockTime.lua
local MockTime = {}
MockTime.__index = MockTime

function MockTime.New()
    local self = setmetatable({}, MockTime)
    self.timestamp = 1234567890
    self.date = "2026-02-01"
    return self
end

function MockTime:SetTimestamp(timestamp)
    self.timestamp = timestamp
end

function MockTime:SetDate(date)
    self.date = date
end

function MockTime:GetTimestamp()
    return self.timestamp
end

function MockTime:GetDate(format)
    return self.date
end

function MockTime:GetTime(format)
    return "12:00:00"
end

function MockTime:GetDateTime()
    return self.date .. " 12:00:00"
end

function MockTime:FormatDate(timestamp, format)
    return "2026-02-01"
end

function MockTime:FormatTime(timestamp, format)
    return "12:00:00"
end

function MockTime:FormatDuration(seconds)
    return tostring(seconds) .. "s"
end

function MockTime:GetTimeDiff(startTime, endTime)
    return (endTime or self.timestamp) - startTime
end

function MockTime:IsNewDay(lastDate)
    return lastDate ~= self.date
end

return MockTime
```

#### Mock EventBus

```lua
-- tests/mocks/MockEventBus.lua
local MockEventBus = {}
MockEventBus.__index = MockEventBus

function MockEventBus.New()
    local self = setmetatable({}, MockEventBus)
    self.subscribers = {}
    self.publishedEvents = {}
    return self
end

function MockEventBus:Subscribe(eventName, callback)
    if not self.subscribers[eventName] then
        self.subscribers[eventName] = {}
    end
    local id = eventName .. "_" .. #self.subscribers[eventName] + 1
    self.subscribers[eventName][id] = callback
    return id
end

function MockEventBus:Unsubscribe(subscriptionId)
    return true
end

function MockEventBus:Publish(eventName, eventData)
    table.insert(self.publishedEvents, {
        name = eventName,
        data = eventData,
    })
    
    local count = 0
    if self.subscribers[eventName] then
        for _, callback in pairs(self.subscribers[eventName]) do
            callback(eventData)
            count = count + 1
        end
    end
    return count
end

function MockEventBus:PublishAsync(eventName, eventData)
    return self:Publish(eventName, eventData)
end

function MockEventBus:HasSubscribers(eventName)
    return self.subscribers[eventName] ~= nil
end

function MockEventBus:GetPublishedEvents()
    return self.publishedEvents
end

function MockEventBus:Clear()
    self.subscribers = {}
    self.publishedEvents = {}
end

return MockEventBus
```

#### Mock Logger

```lua
-- tests/mocks/MockLogger.lua
local MockLogger = {}
MockLogger.__index = MockLogger

function MockLogger.New()
    local self = setmetatable({}, MockLogger)
    self.logs = {}
    self.level = 1  -- DEBUG
    return self
end

function MockLogger:Log(level, message, context)
    table.insert(self.logs, {
        level = level,
        message = message,
        context = context,
    })
end

function MockLogger:Debug(message, context)
    self:Log("DEBUG", message, context)
end

function MockLogger:Info(message, context)
    self:Log("INFO", message, context)
end

function MockLogger:Warn(message, context)
    self:Log("WARN", message, context)
end

function MockLogger:Error(message, context)
    self:Log("ERROR", message, context)
end

function MockLogger:SetLevel(level)
    self.level = level
end

function MockLogger:GetLogs()
    return self.logs
end

function MockLogger:Clear()
    self.logs = {}
end

return MockLogger
```

---

## Примеры тестов

### Тестирование SessionService

```lua
-- tests/Domain/SessionService_test.lua
local SessionService = require("Domain.SessionService")
local MockDatabase = require("tests.mocks.MockDatabase")
local MockWoWApi = require("tests.mocks.MockWoWApi")
local MockTime = require("tests.mocks.MockTime")
local MockEventBus = require("tests.mocks.MockEventBus")
local MockLogger = require("tests.mocks.MockLogger")

local function createTestService()
    return SessionService.New({
        database = MockDatabase.New(),
        wowApi = MockWoWApi.New(),
        time = MockTime.New(),
        eventBus = MockEventBus.New(),
        logger = MockLogger.New(),
    })
end

local function testCreateNewSession()
    local service = createTestService()
    
    -- Настраиваем мок
    service.wowApi:SetLevel(25)
    service.wowApi:SetXP(5000, 10000)
    service.wowApi:SetGold(100000)
    
    -- Создаем сессию
    local session = service:CreateNewSession("LEVELING")
    
    -- Проверяем
    assert(session.stage == "LEVELING", "Stage should be LEVELING")
    assert(session.startLevel == 25, "Start level should be 25")
    assert(session.startGold == 100000, "Start gold should be 100000")
    
    -- Проверяем что событие опубликовано
    local events = service.eventBus:GetPublishedEvents()
    assert(#events == 1, "Should publish one event")
    assert(events[1].name == "SESSION_STARTED", "Should publish SESSION_STARTED")
    
    print("✓ testCreateNewSession passed")
end

local function testAddMobKill()
    local service = createTestService()
    
    -- Создаем сессию
    service:CreateNewSession("LEVELING")
    
    -- Добавляем убийство
    service:AddMobKill("Wolf", 1411)
    
    -- Проверяем
    local session = service.db:GetCurrentSession()
    assert(session.mobsKilled == 1, "Mobs killed should be 1")
    
    -- Проверяем событие
    local events = service.eventBus:GetPublishedEvents()
    local foundMobKilled = false
    for _, e in ipairs(events) do
        if e.name == "MOB_KILLED" then
            foundMobKilled = true
            break
        end
    end
    assert(foundMobKilled, "Should publish MOB_KILLED event")
    
    print("✓ testAddMobKill passed")
end

local function testAddDeath()
    local service = createTestService()
    service:CreateNewSession("LEVELING")
    
    -- Добавляем смерть
    service:AddDeath({ type = "mob", name = "Elite Wolf" })
    
    -- Проверяем
    local session = service.db:GetCurrentSession()
    assert(session.deaths == 1, "Deaths should be 1")
    
    -- Проверяем что событие записано в базу
    local events = service.db:GetEvents(10, "death")
    assert(#events == 1, "Should have one death event")
    
    print("✓ testAddDeath passed")
end

print("=== Testing SessionService ===")
testCreateNewSession()
testAddMobKill()
testAddDeath()
print("=== All tests passed! ===")
```

### Тестирование StageService

```lua
-- tests/Domain/StageService_test.lua
local StageService = require("Domain.StageService")
local MockDatabase = require("tests.mocks.MockDatabase")
local MockWoWApi = require("tests.mocks.MockWoWApi")
local MockEventBus = require("tests.mocks.MockEventBus")
local MockLogger = require("tests.mocks.MockLogger")

local function createTestService()
    return StageService.New({
        database = MockDatabase.New(),
        wowApi = MockWoWApi.New(),
        eventBus = MockEventBus.New(),
        logger = MockLogger.New(),
        sessionService = nil,  -- Можно добавить мок
    })
end

local function testGetCurrentStage()
    local service = createTestService()
    
    -- По умолчанию LEVELING
    local stage = service:GetCurrentStage()
    assert(stage == "LEVELING", "Default stage should be LEVELING")
    
    print("✓ testGetCurrentStage passed")
end

local function testSetStage()
    local service = createTestService()
    
    -- Устанавливаем стадию
    local result = service:SetStage("FARMING", true)
    assert(result, "Should successfully set stage")
    
    -- Проверяем
    local stage = service:GetCurrentStage()
    assert(stage == "FARMING", "Stage should be FARMING")
    
    -- Проверяем событие
    local events = service.eventBus:GetPublishedEvents()
    assert(#events > 0, "Should publish event")
    
    print("✓ testSetStage passed")
end

local function testAutoSwitchLevelingToProfessions()
    local service = createTestService()
    
    -- Устанавливаем максимальный уровень
    service.wowApi:SetLevel(80)
    service.db:SetConfig("autoStage", true)
    service.db:SetConfig("currentStage", "LEVELING")
    
    -- Проверяем авто-переключение
    local shouldSwitch = service:CheckAutoSwitch()
    
    -- Должно предложить переключение на PROFESSIONS
    assert(shouldSwitch.shouldSwitch, "Should suggest switch to PROFESSIONS")
    assert(shouldSwitch.newStage == "PROFESSIONS", "Should suggest PROFESSIONS")
    
    print("✓ testAutoSwitchLevelingToProfessions passed")
end

print("=== Testing StageService ===")
testGetCurrentStage()
testSetStage()
testAutoSwitchLevelingToProfessions()
print("=== All tests passed! ===")
```

---

## Интеграционное тестирование

Интеграционные тесты проверяют взаимодействие нескольких компонентов.

```lua
-- tests/integration/SessionFlow_test.lua
local Bootstrap = require("Integration.Bootstrap")
local MockDatabase = require("tests.mocks.MockDatabase")
local MockWoWApi = require("tests.mocks.MockWoWApi")
local MockTime = require("tests.mocks.MockTime")
local MockEventBus = require("tests.mocks.MockEventBus")
local MockLogger = require("tests.mocks.MockLogger")

local function testFullSessionFlow()
    -- Создаем bootstrap с моками
    local bootstrap = Bootstrap.New()
    
    -- Заменяем адаптеры на моки
    bootstrap.adapters.database = MockDatabase.New()
    bootstrap.adapters.wowApi = MockWoWApi.New()
    bootstrap.adapters.time = MockTime.New()
    bootstrap.adapters.eventBus = MockEventBus.New()
    bootstrap.adapters.logger = MockLogger.New()
    
    -- Настраиваем начальное состояние
    bootstrap.adapters.wowApi:SetLevel(25)
    bootstrap.adapters.wowApi:SetXP(5000, 10000)
    bootstrap.adapters.wowApi:SetGold(100000)
    
    -- Создаем сервисы
    bootstrap:CreateServices()
    bootstrap:InitServices()
    
    -- Проверяем что сессия создана
    local session = bootstrap.adapters.database:GetCurrentSession()
    assert(session ~= nil, "Session should be created")
    assert(session.stage == "LEVELING", "Stage should be LEVELING")
    
    -- Симулируем убийство моба
    bootstrap.services.session:AddMobKill("Wolf", 1411)
    
    -- Проверяем что статистика обновилась
    session = bootstrap.adapters.database:GetCurrentSession()
    assert(session.mobsKilled == 1, "Mobs killed should be 1")
    
    -- Симулируем получение XP
    bootstrap.adapters.wowApi:SetXP(6000, 10000)
    bootstrap.services.session:UpdateXP()
    
    session = bootstrap.adapters.database:GetCurrentSession()
    assert(session.gainedXP == 1000, "Gained XP should be 1000")
    
    print("✓ testFullSessionFlow passed")
end

print("=== Integration Tests ===")
testFullSessionFlow()
print("=== All tests passed! ===")
```

---

## Запуск тестов

### Запуск в WoW

```lua
-- tests/run_tests.lua
local function runTests()
    print("=== TitanPerformance V7 Tests ===")
    
    -- Core tests
    dofile("tests/Core/MetricsCalculator_test.lua")
    dofile("tests/Core/SessionLogic_test.lua")
    dofile("tests/Core/Formatters_test.lua")
    
    -- Domain tests
    dofile("tests/Domain/SessionService_test.lua")
    dofile("tests/Domain/StageService_test.lua")
    
    -- Integration tests
    dofile("tests/integration/SessionFlow_test.lua")
    
    print("=== All tests completed! ===")
end

-- Добавить команду
SLASH_TPTEST1 = "/tptest"
SlashCmdList["TPTEST"] = runTests
```

### Запуск вне WoW (с Lua 5.1)

```bash
# Установить Lua 5.1
# Linux: sudo apt-get install lua5.1
# macOS: brew install lua@5.1
# Windows: скачать с https://luabinaries.sourceforge.net/

# Запустить тесты
lua5.1 tests/Core/MetricsCalculator_test.lua
lua5.1 tests/Core/SessionLogic_test.lua
```

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры
- [PORTS.md](PORTS.md) — Описание портов
- [MIGRATION.md](MIGRATION.md) — Миграция со старой архитектуры
- [API.md](API.md) — Документация API
