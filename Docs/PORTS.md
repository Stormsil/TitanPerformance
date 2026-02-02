# Документация по портам (интерфейсам) TitanPerformance V7

## Обзор

**Порты** — это интерфейсы (контракты), которые определяют, как приложение взаимодействует с внешним миром. Они позволяют:

- Абстрагироваться от конкретных реализаций
- Легко подменять реализации (для тестирования)
- Четко определить границы системы

## Содержание

1. [DatabasePort](#databaseport) — Хранение данных
2. [WoWApiPort](#wowapiport) — World of Warcraft API
3. [TimePort](#timeport) — Работа со временем
4. [EventBusPort](#eventbusport) — Шина событий
5. [LoggerPort](#loggerport) — Логирование

---

## DatabasePort

**Назначение:** Абстракция для хранения и получения данных.

**Реализация:** [`SavedVariablesAdapter.lua`](../Adapters/SavedVariablesAdapter.lua)

### Конфигурация

```lua
--- Получает значение из конфигурации
--- @param key string ключ конфигурации
--- @param default any значение по умолчанию
--- @return any значение конфигурации
function DatabasePort:GetConfig(key, default)

--- Устанавливает значение конфигурации
--- @param key string ключ конфигурации
--- @param value any значение для установки
--- @return boolean успешность операции
function DatabasePort:SetConfig(key, value)
```

**Пример использования:**
```lua
local currentStage = db:GetConfig("currentStage", "LEVELING")
db:SetConfig("autoStage", true)
```

### Сессии

```lua
--- Получает текущую активную сессию
--- @return table|nil объект сессии или nil
function DatabasePort:GetCurrentSession()

--- Сохраняет текущую сессию
--- @param session table объект сессии
--- @return boolean успешность операции
function DatabasePort:SaveCurrentSession(session)

--- Создает новую сессию с начальными значениями
--- @param stage string стадия сессии
--- @return table объект новой сессии
function DatabasePort:CreateNewSession(stage)
```

**Пример использования:**
```lua
local session = db:GetCurrentSession()
if not session then
    session = db:CreateNewSession("LEVELING")
end
session.mobsKilled = session.mobsKilled + 1
db:SaveCurrentSession(session)
```

### Данные персонажа

```lua
--- Получает данные текущего персонажа
--- @return table|nil данные персонажа или nil
function DatabasePort:GetCharData()

--- Получает или создает дневную статистику
--- @param dateKey string дата в формате "YYYY-MM-DD"
--- @return table объект дневной статистики
function DatabasePort:GetOrCreateDaily(dateKey)

--- Обновляет статистику по зоне
--- @param zoneId number|string идентификатор зоны
--- @param stats table статистика для обновления
--- @return boolean успешность операции
function DatabasePort:UpdateZoneStats(zoneId, stats)
```

**Пример использования:**
```lua
local charData = db:GetCharData()
local today = db:GetOrCreateDaily("2026-02-01")
db:UpdateZoneStats(1411, { mobsKilled = 10, time = 3600 })
```

### События

```lua
--- Добавляет событие в журнал
--- @param eventType string тип события
--- @param data table данные события
--- @return boolean успешность операции
function DatabasePort:AddEvent(eventType, data)

--- Получает список событий
--- @param limit number максимальное количество событий
--- @param eventType string|nil фильтр по типу (опционально)
--- @return table массив событий
function DatabasePort:GetEvents(limit, eventType)
```

**Пример использования:**
```lua
db:AddEvent("death", { killerType = "mob", killerName = "Wolf" })
local recentDeaths = db:GetEvents(10, "death")
```

### Статистика стадий

```lua
--- Получает статистику по стадии
--- @param stage string идентификатор стадии
--- @return table объект статистики стадии
function DatabasePort:GetStageStats(stage)

--- Обновляет статистику стадии
--- @param stage string идентификатор стадии
--- @param stats table данные для обновления
--- @return boolean успешность операции
function DatabasePort:UpdateStageStats(stage, stats)
```

### Управление

```lua
--- Инициализирует хранилище
--- @return boolean успешность инициализации
function DatabasePort:Init()

--- Выполняет миграцию данных при обновлении версии
--- @param fromVersion number текущая версия данных
--- @param toVersion number целевая версия
--- @return boolean успешность миграции
function DatabasePort:Migrate(fromVersion, toVersion)

--- Получает версию базы данных
--- @return number версия
function DatabasePort:GetVersion()
```

---

## WoWApiPort

**Назначение:** Абстракция для всех вызовов World of Warcraft API.

**Реализация:** [`WoWApiAdapter.lua`](../Adapters/WoWApiAdapter.lua)

### Информация о персонаже

```lua
--- Получает имя персонажа
--- @param unit string|nil unit ID (по умолчанию "player")
--- @return string имя персонажа
function WoWApiPort:GetUnitName(unit)

--- Получает имя сервера
--- @return string имя сервера
function WoWApiPort:GetRealmName()

--- Получает уровень персонажа
--- @param unit string|nil unit ID
--- @return number уровень
function WoWApiPort:GetUnitLevel(unit)

--- Получает текущий опыт
--- @param unit string|nil unit ID
--- @return number текущий XP
function WoWApiPort:GetUnitXP(unit)

--- Получает максимальный опыт для текущего уровня
--- @param unit string|nil unit ID
--- @return number максимальный XP
function WoWApiPort:GetUnitXPMax(unit)

--- Получает максимальный уровень для текущей версии игры
--- @return number максимальный уровень
function WoWApiPort:GetMaxPlayerLevel()

--- Проверяет, мертв ли персонаж
--- @param unit string|nil unit ID
--- @return boolean true если мертв
function WoWApiPort:IsUnitDeadOrGhost(unit)

--- Проверяет, является ли персонаж призраком
--- @param unit string|nil unit ID
--- @return boolean true если призрак
function WoWApiPort:IsUnitGhost(unit)

--- Проверяет, находится ли персонаж в бою
--- @param unit string|nil unit ID
--- @return boolean true если в бою
function WoWApiPort:IsUnitInCombat(unit)

--- Получает GUID юнита
--- @param unit string|nil unit ID
--- @return string GUID
function WoWApiPort:GetUnitGUID(unit)
```

**Пример использования:**
```lua
local level = wowApi:GetUnitLevel("player")
local xp = wowApi:GetUnitXP("player")
local maxXp = wowApi:GetUnitXPMax("player")
local progress = (xp / maxXp) * 100
```

### Валюта

```lua
--- Получает текущее количество денег (в меди)
--- @return number количество меди
function WoWApiPort:GetMoney()
```

### Профессии

```lua
--- Получает список профессий персонажа
--- @return number|nil, number|nil, number|nil, number|nil индексы профессий
function WoWApiPort:GetProfessions()

--- Получает информацию о профессии
--- @param professionIndex number индекс профессии
--- @return string name, string texture, number rank, number maxRank, ...
function WoWApiPort:GetProfessionInfo(professionIndex)
```

**Пример использования:**
```lua
local prof1, prof2, archaeology, fishing, cooking = wowApi:GetProfessions()
if prof1 then
    local name, _, rank, maxRank = wowApi:GetProfessionInfo(prof1)
    print(name .. ": " .. rank .. "/" .. maxRank)
end
```

### Карта и позиция

```lua
--- Получает ID текущей карты для юнита
--- @param unit string|nil unit ID
--- @return number|nil ID карты
function WoWApiPort:GetBestMapForUnit(unit)

--- Получает позицию игрока на карте
--- @param mapId number ID карты
--- @param unit string|nil unit ID
--- @return table|nil объект с методами GetXY()
function WoWApiPort:GetPlayerMapPosition(mapId, unit)

--- Получает название подзоны
--- @return string название подзоны
function WoWApiPort:GetSubZoneText()

--- Получает название зоны
--- @return string название зоны
function WoWApiPort:GetZoneText()
```

**Пример использования:**
```lua
local mapId = wowApi:GetBestMapForUnit("player")
local position = wowApi:GetPlayerMapPosition(mapId, "player")
if position then
    local x, y = position:GetXY()
    print(string.format("Position: %.2f, %.2f", x * 100, y * 100))
end
```

### Передвижение

```lua
--- Получает скорость движения юнита
--- @param unit string|nil unit ID
--- @return number скорость (0 = стоит, 1 = бег, 1.4 = спринт)
function WoWApiPort:GetUnitSpeed(unit)
```

### Заклинания

```lua
--- Проверяет, читает ли юнит заклинание
--- @param unit string|nil unit ID
--- @return string|nil название заклинания
function WoWApiPort:GetUnitCastingInfo(unit)

--- Проверяет, поддерживает ли юнит канал
--- @param unit string|nil unit ID
--- @return string|nil название канала
function WoWApiPort:GetUnitChannelInfo(unit)
```

### Дебаффы

```lua
--- Получает информацию о дебаффе
--- @param unit string unit ID
--- @param index number индекс дебаффа
--- @return string|nil name, string|nil icon, number|nil count, ...
function WoWApiPort:GetUnitDebuff(unit, index)
```

### Предметы

```lua
--- Получает информацию о предмете
--- @param itemLink string ссылка на предмет
--- @return string name, string link, number quality, number iLevel, ...
function WoWApiPort:GetItemInfo(itemLink)

--- Получает ID предмета из ссылки
--- @param itemLink string ссылка на предмет
--- @return number|nil ID предмета
function WoWApiPort:GetItemIdFromLink(itemLink)
```

### UI фреймы

```lua
function WoWApiPort:IsMailFrameShown()        -- boolean
function WoWApiPort:IsAuctionFrameShown()     -- boolean
function WoWApiPort:IsGuildBankFrameShown()   -- boolean
function WoWApiPort:IsBankFrameShown()        -- boolean
function WoWApiPort:IsMerchantFrameShown()    -- boolean
function WoWApiPort:IsGossipFrameShown()      -- boolean
function WoWApiPort:IsTradeFrameShown()       -- boolean
```

### Система

```lua
--- Получает текущий FPS
--- @return number FPS
function WoWApiPort:GetFramerate()

--- Получает статистику сети
--- @return number latencyHome, number latencyWorld
function WoWApiPort:GetNetStats()

--- Получает информацию о сборке мусора
--- @return number usedKB, number totalKB
function WoWApiPort:GetGcInfo()

--- Получает игровое время
--- @return number время в секундах
function WoWApiPort:GetTime()
```

---

## TimePort

**Назначение:** Абстракция для работы со временем.

**Реализация:** [`SystemTimeAdapter.lua`](../Adapters/SystemTimeAdapter.lua)

### Получение времени

```lua
--- Получает текущее время в формате Unix timestamp
--- @return number Unix timestamp
function TimePort:GetTimestamp()

--- Получает текущую дату в формате строки
--- @param format string|nil формат даты (по умолчанию "%Y-%m-%d")
--- @return string отформатированная дата
function TimePort:GetDate(format)

--- Получает текущее время
--- @param format string|nil формат времени (по умолчанию "%H:%M:%S")
--- @return string отформатированное время
function TimePort:GetTime(format)

--- Получает текущую дату и время
--- @return string дата в формате "YYYY-MM-DD HH:MM:SS"
function TimePort:GetDateTime()
```

**Пример использования:**
```lua
local now = timePort:GetTimestamp()
local today = timePort:GetDate()  -- "2026-02-01"
local currentTime = timePort:GetTime()  -- "14:30:00"
```

### Форматирование

```lua
--- Форматирует timestamp в строку даты
--- @param timestamp number Unix timestamp
--- @param format string|nil формат
--- @return string отформатированная дата
function TimePort:FormatDate(timestamp, format)

--- Форматирует timestamp в строку времени
--- @param timestamp number Unix timestamp
--- @param format string|nil формат
--- @return string отформатированное время
function TimePort:FormatTime(timestamp, format)

--- Форматирует длительность в секундах в читаемый формат
--- @param seconds number длительность в секундах
--- @return string отформатированная длительность
function TimePort:FormatDuration(seconds)

--- Форматирует длительность в компактный формат
--- @param seconds number длительность в секундах
--- @return string отформатированная длительность
function TimePort:FormatDurationCompact(seconds)
```

**Пример использования:**
```lua
local formatted = timePort:FormatDate(1706793600)  -- "2026-02-01"
local duration = timePort:FormatDuration(3665)  -- "1h 1m 5s"
```

### Расчеты

```lua
--- Вычисляет разницу между двумя timestamp
--- @param startTime number начальное время
--- @param endTime number|nil конечное время (nil = текущее)
--- @return number разница в секундах
function TimePort:GetTimeDiff(startTime, endTime)

--- Проверяет, наступил ли следующий день
--- @param lastDate string дата в формате "YYYY-MM-DD"
--- @return boolean true если наступил новый день
function TimePort:IsNewDay(lastDate)

--- Получает начало текущего дня (00:00:00)
--- @return number Unix timestamp начала дня
function TimePort:GetStartOfDay()

--- Получает конец текущего дня (23:59:59)
--- @return number Unix timestamp конца дня
function TimePort:GetEndOfDay()

--- Добавляет дни к дате
--- @param dateStr string дата в формате "YYYY-MM-DD"
--- @param days number количество дней
--- @return string новая дата
function TimePort:AddDays(dateStr, days)

--- Вычисляет разницу в днях между датами
--- @param date1 string дата в формате "YYYY-MM-DD"
--- @param date2 string дата в формате "YYYY-MM-DD"
--- @return number разница в днях
function TimePort:DaysBetween(date1, date2)
```

### Парсинг

```lua
--- Парсит строку даты в timestamp
--- @param dateStr string дата в формате "YYYY-MM-DD"
--- @return number|nil Unix timestamp или nil если невалидно
function TimePort:ParseDate(dateStr)

--- Проверяет валидность формата даты
--- @param dateStr string строка для проверки
--- @return boolean true если формат корректен
function TimePort:IsValidDateFormat(dateStr)
```

---

## EventBusPort

**Назначение:** Шина событий для связи компонентов без прямых зависимостей.

**Реализация:** [`EventBusAdapter.lua`](../Adapters/EventBusAdapter.lua)

### Подписка

```lua
--- Подписывается на событие
--- @param eventName string имя события
--- @param callback function функция-обработчик (получает eventData)
--- @return string subscriptionId уникальный ID подписки
function EventBusPort:Subscribe(eventName, callback)

--- Отписывается от события
--- @param subscriptionId string ID подписки
--- @return boolean успешность операции
function EventBusPort:Unsubscribe(subscriptionId)

--- Отписывает все обработчики от события
--- @param eventName string имя события
--- @return number количество удаленных подписок
function EventBusPort:UnsubscribeAll(eventName)
```

**Пример использования:**
```lua
-- Подписка на событие
local subId = eventBus:Subscribe("MOB_KILLED", function(data)
    print("Killed:", data.mobName)
end)

-- Отписка
eventBus:Unsubscribe(subId)
```

### Публикация

```lua
--- Публикует событие (синхронно)
--- @param eventName string имя события
--- @param eventData table данные события
--- @return number количество вызванных обработчиков
function EventBusPort:Publish(eventName, eventData)

--- Публикует событие (асинхронно, в следующем кадре)
--- @param eventName string имя события
--- @param eventData table данные события
function EventBusPort:PublishAsync(eventName, eventData)
```

**Пример использования:**
```lua
-- Публикация события
sessionService.eventBus:Publish("SESSION_STARTED", {
    stage = "LEVELING",
    timestamp = timePort:GetTimestamp()
})

-- Асинхронная публикация
eventBus:PublishAsync("STAGE_CHANGED", { from = "IDLE", to = "FARMING" })
```

### Управление

```lua
--- Проверяет, есть ли подписчики на событие
--- @param eventName string имя события
--- @return boolean true если есть подписчики
function EventBusPort:HasSubscribers(eventName)

--- Получает количество подписчиков события
--- @param eventName string имя события
--- @return number количество подписчиков
function EventBusPort:GetSubscriberCount(eventName)

--- Получает список всех событий с подписчиками
--- @return table массив имен событий
function EventBusPort:GetEventNames()

--- Очищает все подписки
function EventBusPort:Clear()
```

### Отладка

```lua
--- Включает/выключает логирование событий
--- @param enabled boolean включить логирование
function EventBusPort:SetDebugMode(enabled)

--- Получает историю событий (если включен debug mode)
--- @param limit number|nil максимальное количество записей
--- @return table массив событий
function EventBusPort:GetEventHistory(limit)
```

### Стандартные события

| Событие | Описание | Данные |
|---------|----------|--------|
| `SESSION_STARTED` | Сессия начата | `{ stage, timestamp }` |
| `SESSION_PAUSED` | Сессия приостановлена | `{ timestamp }` |
| `SESSION_RESUMED` | Сессия возобновлена | `{ timestamp }` |
| `STAGE_CHANGED` | Стадия изменена | `{ from, to, reason }` |
| `STUCK_DETECTED` | Обнаружено застревание | `{ type, duration }` |
| `DEATH_RECORDED` | Записана смерть | `{ killerType, killerName }` |
| `MOB_KILLED` | Убит моб | `{ mobName, zoneId }` |
| `QUEST_COMPLETED` | Квест выполнен | `{ questId, xpReward, goldReward }` |
| `LOOT_RECEIVED` | Получена добыча | `{ itemLink, value }` |
| `GOLD_CHANGED` | Изменилось золото | `{ oldAmount, newAmount }` |
| `SKILL_INCREASED` | Повышен навык | `{ skillName, newRank }` |
| `ADDON_READY` | Аддон готов | `{ version }` |

---

## LoggerPort

**Назначение:** Абстракция для логирования.

**Реализация:** [`PrintLoggerAdapter.lua`](../Adapters/PrintLoggerAdapter.lua)

### Уровни логирования

```lua
LoggerPort.LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4,
    NONE = 5
}
```

### Базовое логирование

```lua
--- Логирует сообщение уровня DEBUG
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Debug(message, context)

--- Логирует сообщение уровня INFO
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Info(message, context)

--- Логирует сообщение уровня WARN
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Warn(message, context)

--- Логирует сообщение уровня ERROR
--- @param message string сообщение
--- @param context table|nil дополнительный контекст
function LoggerPort:Error(message, context)
```

**Пример использования:**
```lua
logger:Debug("Session created", { stage = "LEVELING" })
logger:Info("Player leveled up", { from = 24, to = 25 })
logger:Warn("Low gold", { amount = 100 })
logger:Error("Failed to save", { error = errMsg })
```

### Форматированное логирование

```lua
--- Логирует отформатированное сообщение
--- @param level string уровень логирования
--- @param format string формат строки
--- @param ... any аргументы для форматирования
function LoggerPort:Logf(level, format, ...)

--- Логирует таблицу/объект
--- @param level string уровень логирования
--- @param label string метка
--- @param data table данные для логирования
function LoggerPort:LogTable(level, label, data)
```

**Пример использования:**
```lua
logger:Logf("INFO", "Player level: %d, XP: %d/%d", level, xp, maxXp)
logger:LogTable("DEBUG", "Session data", session)
```

### Настройка

```lua
--- Устанавливает минимальный уровень логирования
--- @param level number|string уровень из LEVELS
function LoggerPort:SetLevel(level)

--- Получает текущий уровень логирования
--- @return number текущий уровень
function LoggerPort:GetLevel()

--- Устанавливает префикс для всех сообщений
--- @param prefix string префикс
function LoggerPort:SetPrefix(prefix)

--- Включает/выключает вывод времени
--- @param enabled boolean
function LoggerPort:SetShowTimestamp(enabled)
```

**Пример использования:**
```lua
logger:SetLevel("DEBUG")  -- Показывать все сообщения
logger:SetPrefix("[MyAddon]")
logger:SetShowTimestamp(true)
```

### Контекст

```lua
--- Устанавливает глобальный контекст для всех сообщений
--- @param context table контекст
function LoggerPort:SetGlobalContext(context)

--- Добавляет контекст к текущему
--- @param context table контекст для добавления
function LoggerPort:AddContext(context)

--- Очищает глобальный контекст
function LoggerPort:ClearContext()
```

**Пример использования:**
```lua
logger:SetGlobalContext({ character = "Player", realm = "Server" })
-- Все сообщения будут включать character и realm
```

### Отладка

```lua
--- Начинает трассировку выполнения функции
--- @param functionName string имя функции
--- @param args table|nil аргументы
--- @return string traceId идентификатор трассировки
function LoggerPort:TraceStart(functionName, args)

--- Завершает трассировку
--- @param traceId string идентификатор трассировки
--- @param result table|nil результат
function LoggerPort:TraceEnd(traceId, result)

--- Логирует время выполнения участка кода
--- @param label string метка
--- @param startTime number время начала (GetTime())
function LoggerPort:LogTiming(label, startTime)
```

**Пример использования:**
```lua
local traceId = logger:TraceStart("CalculateMetrics", { sessionId = 1 })
-- ... код ...
logger:TraceEnd(traceId, { result = metrics })

local start = GetTime()
-- ... код ...
logger:LogTiming("Heavy operation", start)
```

---

## Создание собственной реализации порта

### Пример: Mock Database для тестирования

```lua
local MockDatabase = {}
MockDatabase.__index = MockDatabase

function MockDatabase.New()
    local self = setmetatable({}, MockDatabase)
    self.data = {}
    self.sessions = {}
    return self
end

-- Реализация DatabasePort
function MockDatabase:GetConfig(key, default)
    return self.data[key] or default
end

function MockDatabase:SetConfig(key, value)
    self.data[key] = value
    return true
end

function MockDatabase:GetCurrentSession()
    return self.sessions.current
end

function MockDatabase:SaveCurrentSession(session)
    self.sessions.current = session
    return true
end

-- ... остальные методы ...

return MockDatabase
```

### Использование mock в тестах

```lua
local mockDb = MockDatabase.New()
local mockWowApi = MockWoWApi.New()
local mockTime = MockTime.New()

local sessionService = SessionService.New({
    database = mockDb,
    wowApi = mockWowApi,
    time = mockTime,
    eventBus = MockEventBus.New(),
    logger = MockLogger.New(),
})

-- Тестируем без реального WoW
mockWowApi:SetLevel(25)
mockWowApi:SetXP(5000)
mockTime:SetTimestamp(1234567890)

local session = sessionService:CreateNewSession("LEVELING")
assert(session.startLevel == 25)
assert(session.startXP == 5000)
```

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор новой архитектуры
- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектурная документация
- [API.md](API.md) — Документация по API всех слоев
- [TESTING.md](TESTING.md) — Руководство по тестированию
