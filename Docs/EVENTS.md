# Документация по событиям TitanPerformance V7

Подробное описание системы событий и EventBus в новой архитектуре.

## Содержание

1. [Обзор системы событий](#обзор)
2. [EventBus — шина событий](#eventbus)
3. [Игровые события WoW](#игровые-события-wow)
4. [Кастомные события аддона](#кастомные-события-аддона)
5. [Журнал событий](#журнал-событий)
6. [Примеры использования](#примеры-использования)

---

## Обзор

В новой архитектуре TitanPerformance V7 используется двухуровневая система событий:

1. **Игровые события WoW** — стандартные события игры (COMBAT_LOG_EVENT_UNFILTERED, PLAYER_DEAD, и т.д.)
2. **Кастомные события** — события аддона, публикуемые через EventBus

### Архитектура обработки событий

```
WoW Event (COMBAT_LOG_EVENT_UNFILTERED)
    │
    ▼
EventService:OnCombatLogEvent()
    │
    ├──► Анализ события
    │
    ├──► Обновление сессии через SessionService
    │
    └──► Публикация кастомного события через EventBus
            │
            ├──► StatsPanelUI (обновление UI)
            ├──► Другие подписчики
            └──► Запись в журнал событий
```

---

## EventBus

**EventBus** — это централизованная шина событий, позволяющая компонентам общаться друг с другом без прямых зависимостей.

### Получение EventBus

```lua
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")
```

### Подписка на события

```lua
-- Простая подписка
local subscriptionId = eventBus:Subscribe("MOB_KILLED", function(data)
    print("Killed:", data.mobName)
end)

-- Подписка с контекстом
local subscriptionId = eventBus:Subscribe("STAGE_CHANGED", function(data)
    print(string.format("Stage changed: %s -> %s", data.from, data.to))
end)
```

### Отписка от событий

```lua
-- Отписка по ID
eventBus:Unsubscribe(subscriptionId)

-- Отписка всех обработчиков от события
local removed = eventBus:UnsubscribeAll("MOB_KILLED")
print("Removed " .. removed .. " subscriptions")
```

### Публикация событий

```lua
-- Синхронная публикация (обработчики вызываются сразу)
local handlersCalled = eventBus:Publish("MOB_KILLED", {
    mobName = "Wolf",
    zoneId = 1411,
    timestamp = time()
})

-- Асинхронная публикация (в следующем кадре)
eventBus:PublishAsync("STAGE_CHANGED", {
    from = "LEVELING",
    to = "FARMING",
    reason = "Player request"
})
```

### Отладка

```lua
-- Включить логирование событий
eventBus:SetDebugMode(true)

-- Получить историю событий
local history = eventBus:GetEventHistory(10)  -- Последние 10 событий
for _, event in ipairs(history) do
    print(event.name, event.timestamp)
end

-- Очистить историю
eventBus:Clear()
```

---

## Игровые события WoW

### Регистрация событий

EventService автоматически регистрирует и обрабатывает следующие события:

```lua
local EVENTS = {
    "PLAYER_DEAD",
    "PLAYER_LEVEL_UP",
    "QUEST_TURNED_IN",
    "CHAT_MSG_LOOT",
    "CHAT_MSG_MONEY",
    "CHAT_MSG_SKILL",
    "ZONE_CHANGED",
    "ZONE_CHANGED_NEW_AREA",
    "COMBAT_LOG_EVENT_UNFILTERED",
}
```

### COMBAT_LOG_EVENT_UNFILTERED

Главное событие для отслеживания боевых действий.

**Отслеживается:**
- Убийства мобов (UNIT_DIED)
- Урон по игроку (для определения убийцы)
- Урон от игрока (для отслеживания целей)

**Обработчик:** `EventService:OnCombatLogEvent(...)`

**Пример использования:**
```lua
function EventService:OnCombatLogEvent(...)
    local timestamp, eventType, hideCaster, sourceGUID, sourceName, 
          sourceFlags, sourceRaidFlags, destGUID, destName, 
          destFlags, destRaidFlags = CombatLogGetCurrentEventInfo()
    
    if eventType == "UNIT_DIED" then
        -- Обработка смерти
        self:ProcessUnitDied(destGUID, destName, sourceGUID)
    elseif eventType == "SWING_DAMAGE" or eventType == "SPELL_DAMAGE" then
        -- Обработка урона
        self:ProcessDamage(sourceGUID, sourceName, destGUID, amount)
    end
end
```

**Типы combat events:**

| Event Type | Описание |
|------------|----------|
| `UNIT_DIED` | Существо умерло |
| `SWING_DAMAGE` | Урон от автоатаки |
| `SPELL_DAMAGE` | Урон от способности |
| `RANGE_DAMAGE` | Урон от дальнего боя |
| `SPELL_PERIODIC_DAMAGE` | Периодический урон (DoT) |
| `ENVIRONMENTAL_DAMAGE` | Урон от окружения |

### PLAYER_DEAD

**Описание:** Игрок умер.

**Обработчик:** `EventService:OnPlayerDead()`

**Действия:**
1. Получение информации о смерти из combat log
2. Определение типа убийцы (player/mob/environment)
3. Запись в сессию: `SessionService:AddDeath(deathInfo)`
4. Публикация события: `eventBus:Publish("DEATH_RECORDED", data)`
5. Добавление события в журнал

**Структура deathInfo:**
```lua
{
    type = "mob",           -- "player" | "mob" | "environment" | "unknown"
    name = "Wolf",          -- Имя убийцы
}
```

### PLAYER_LEVEL_UP

**Описание:** Игрок получил новый уровень.

**Обработчик:** `EventService:OnLevelUp(newLevel)`

**Действия:**
1. Архивация XP перед повышением уровня
2. Обновление статистики по уровню
3. Сброс счетчиков сессии для нового уровня
4. Публикация события: `eventBus:Publish("SKILL_INCREASED", data)`
5. Добавление события в журнал

**Параметры:**
- `newLevel` (number) — новый уровень персонажа

### QUEST_TURNED_IN

**Описание:** Квест сдан (завершен).

**Обработчик:** `EventService:OnQuestTurnedIn(questID, xpReward, moneyReward)`

**Действия:**
1. Увеличение счетчика квестов в сессии
2. Обновление XP (если есть награда)
3. Обновление золота (если есть награда)
4. Публикация события: `eventBus:Publish("QUEST_COMPLETED", data)`
5. Добавление события в журнал

**Параметры:**
- `questID` (number) — ID квеста
- `xpReward` (number) — Награда XP
- `moneyReward` (number) — Награда в меди

### CHAT_MSG_LOOT

**Описание:** Получена добыча (предмет).

**Обработчик:** `EventService:OnChatMsgLoot(msg)`

**Действия:**
1. Парсинг сообщения о добыче
2. Получение ссылки на предмет
3. Расчет стоимости через TSM API (если доступен)
4. Добавление стоимости к сессии
5. Публикация события: `eventBus:Publish("LOOT_RECEIVED", data)`

**Форматы сообщений:**
```
"You receive loot: [Item Name]"
"You receive loot: [Item Name]x5"
```

### CHAT_MSG_MONEY

**Описание:** Получены деньги (с моба или квеста).

**Обработчик:** `EventService:OnChatMsgMoney(msg)`

**Действия:**
1. Парсинг сообщения о деньгах
2. Конвертация в медь
3. Добавление к сессии

**Форматы сообщений:**
```
"You loot 5 Gold, 50 Silver"
"You loot 10 Silver"
```

### CHAT_MSG_SKILL

**Описание:** Повышение навыка профессии.

**Обработчик:** `EventService:OnChatMsgSkill(msg)`

**Действия:**
1. Парсинг сообщения о повышении
2. Проверка, является ли основной профессией
3. Обновление прогресса профессий
4. Проверка авто-переключения стадии
5. Публикация события: `eventBus:Publish("SKILL_INCREASED", data)`
6. Добавление события в журнал

**Формат сообщения:**
```
"Your skill in Mining has increased to 75."
```

**Основные профессии (отслеживаются):**
- Mining, Herbalism, Skinning
- Alchemy, Blacksmithing, Enchanting
- Engineering, Inscription, Jewelcrafting
- Leatherworking, Tailoring

### ZONE_CHANGED / ZONE_CHANGED_NEW_AREA

**Описание:** Игрок перешел в новую зону.

**Обработчик:** `EventService:OnZoneChanged()`

**Действия:**
1. Обновление времени в предыдущей зоне
2. Переключение на новую зону в сессии
3. Обновление статистики зон

### Периодические обновления (C_Timer)

**Описание:** Не события WoW, но важные периодические обновления.

#### Обновление сессии (каждые 5 секунд)

```lua
C_Timer.NewTicker(5, function()
    sessionService:Update()
end)
```

**Действия:**
- Обновление XP
- Обновление золота
- Обновление времени в зоне
- Обновление почасовой статистики

#### Проверка stuck (каждую секунду)

```lua
C_Timer.NewTicker(1, function()
    stuckService:CheckStuck()
end)
```

**Действия:**
- Проверка позиции игрока
- Двойной алгоритм stuck detection
- Обновление визуального индикатора
- Публикация `STUCK_DETECTED` при необходимости

#### Авто-переключение стадий (каждые 10 секунд)

```lua
C_Timer.NewTicker(10, function()
    stageService:CheckAutoSwitch()
end)
```

**Действия:**
- Проверка уровня
- Проверка профессий
- Авто-переключение при необходимости

---

## Кастомные события аддона

### Список событий

| Событие | Описание | Данные | Источник |
|---------|----------|--------|----------|
| `SESSION_STARTED` | Сессия начата | `{ stage, timestamp }` | SessionService |
| `SESSION_PAUSED` | Сессия приостановлена | `{ timestamp }` | SessionService |
| `SESSION_RESUMED` | Сессия возобновлена | `{ timestamp }` | SessionService |
| `STAGE_CHANGED` | Стадия изменена | `{ from, to, reason }` | StageService |
| `STUCK_DETECTED` | Обнаружено застревание | `{ type, duration }` | StuckService |
| `DEATH_RECORDED` | Записана смерть | `{ killerType, killerName, zoneId }` | EventService |
| `MOB_KILLED` | Убит моб | `{ mobName, zoneId, timestamp }` | EventService |
| `QUEST_COMPLETED` | Квест выполнен | `{ questId, xpReward, goldReward }` | EventService |
| `LOOT_RECEIVED` | Получена добыча | `{ itemLink, value }` | EventService |
| `GOLD_CHANGED` | Изменилось золото | `{ oldAmount, newAmount, delta }` | SessionService |
| `SKILL_INCREASED` | Повышен навык | `{ skillName, newRank, maxRank }` | EventService |
| `LEVEL_UP` | Повышение уровня | `{ from, to }` | EventService |
| `ZONE_CHANGED` | Смена зоны | `{ fromZone, toZone }` | EventService |
| `ADDON_READY` | Аддон готов | `{ version }` | Bootstrap |
| `XP_GAIN` | Получен опыт | `{ amount, source, zoneId }` | EventService (NEW V7) |
| `GOLD_GAIN` | Получено золото | `{ amount, source }` | EventService (NEW V7) |
| `PROFESSION_SKILL_UP` | Повышение профессии | `{ profession, skill, maxRank }` | EventService (NEW V7) |
| `LEVEL_STATS_UPDATED` | Обновлена статистика уровня | `{ level, stats }` | StatsService (NEW V7) |
| `ZONE_STATS_UPDATED` | Обновлена статистика зоны | `{ zoneId, stats }` | StatsService (NEW V7) |
| `HOURLY_STATS_UPDATED` | Обновлена почасовая статистика | `{ hour, stats }` | SessionService (NEW V7) |

### Примеры подписки

```lua
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")

-- Сессия
local sessionSub = eventBus:Subscribe("SESSION_STARTED", function(data)
    print("Session started:", data.stage)
end)

-- Стадии
local stageSub = eventBus:Subscribe("STAGE_CHANGED", function(data)
    print(string.format("Stage: %s -> %s (%s)", data.from, data.to, data.reason))
end)

-- Смерти
local deathSub = eventBus:Subscribe("DEATH_RECORDED", function(data)
    print("Died by:", data.killerName, "(", data.killerType, ")")
end)

-- Мобы
local mobSub = eventBus:Subscribe("MOB_KILLED", function(data)
    print("Killed:", data.mobName, "in zone", data.zoneId)
end)

-- Квесты
local questSub = eventBus:Subscribe("QUEST_COMPLETED", function(data)
    print("Quest completed:", data.questId, "XP:", data.xpReward)
end)

-- Застревание
local stuckSub = eventBus:Subscribe("STUCK_DETECTED", function(data)
    print("STUCK! Type:", data.type, "Duration:", data.duration)
end)

-- Новые события V7

-- Получение опыта
local xpSub = eventBus:Subscribe("XP_GAIN", function(data)
    print("Gained", data.amount, "XP from", data.source)
end)

-- Получение золота
local goldSub = eventBus:Subscribe("GOLD_GAIN", function(data)
    print("Gained", data.amount, "copper from", data.source)
end)

-- Повышение профессии
local profSub = eventBus:Subscribe("PROFESSION_SKILL_UP", function(data)
    print(data.profession, "skill increased to", data.skill)
end)

-- Обновление статистики уровня
local levelStatsSub = eventBus:Subscribe("LEVEL_STATS_UPDATED", function(data)
    print("Level", data.level, "stats updated:", data.stats)
end)

-- Обновление статистики зоны
local zoneStatsSub = eventBus:Subscribe("ZONE_STATS_UPDATED", function(data)
    print("Zone", data.zoneId, "stats updated")
end)
```

---

## Журнал событий

Аддон ведет собственный журнал важных событий (максимум 1000 записей).

### Структура события

```lua
{
    ts = 1706793600,          -- Timestamp
    type = "death",           -- Тип события
    lvl = 25,                 -- Уровень персонажа
    zone = 1411,              -- ID зоны
    zoneName = "Durotar",     -- Название зоны
    stage = "LEVELING",       -- Текущая стадия
    
    -- Специфичные поля в зависимости от типа
    killerType = "mob",
    killerName = "Wolf",
}
```

### Доступ к журналу

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Добавление события
db:AddEvent("death", {
    killerType = "mob",
    killerName = "Elite Wolf"
})

-- Получение событий
local recent = db:GetEvents(10)           -- Последние 10
local deaths = db:GetEvents(10, "death")  -- Последние 10 смертей

-- Вывод в чат
SLASH_TPEVENTS1 = "/tpevents"
SlashCmdList["TPEVENTS"] = function(msg)
    local limit = tonumber(msg) or 10
    local events = db:GetEvents(limit)
    
    print("=== Recent Events ===")
    for _, event in ipairs(events) do
        local timeStr = date("%H:%M:%S", event.ts)
        print(string.format("%s - %s [L%d, %s]",
            timeStr,
            event.type:upper(),
            event.lvl,
            event.zoneName or "Unknown"
        ))
    end
    print("=====================")
end
```

### Типы событий журнала

| Тип | Описание | Доп. поля |
|-----|----------|-----------|
| `death` | Смерть | `killerType`, `killerName` |
| `levelup` | Повышение уровня | `from`, `to` |
| `quest` | Квест выполнен | `id`, `xpReward`, `moneyReward` |
| `profession` | Профессия повышена | `profession`, `rank`, `maxRank` |
| `stuck` | Застревание | `stuckType`, `duration` |
| `stage_change` | Смена стадии | `from`, `to` |
| `mob_kill` | Убийство моба | `mobName`, `zoneId` |
| `xp_gain` | Получение опыта | `amount`, `source` |
| `gold_gain` | Получение золота | `amount`, `source` |

---

## Примеры использования

### Подписка на событие из другого аддона

```lua
-- Создание фрейма для событий
local myFrame = CreateFrame("Frame")
myFrame:RegisterEvent("PLAYER_LEVEL_UP")
myFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LEVEL_UP" then
        local newLevel = ...
        print("Congratulations! Level", newLevel)
    end
end)
```

### Подписка на кастомные события TitanPerformance

```lua
local eventBus = TitanPerformanceV7.GetAdapter("eventBus")

-- Подписка на все события сессии
local function onSessionEvent(eventType)
    return function(data)
        print("Session event:", eventType, data)
    end
end

eventBus:Subscribe("SESSION_STARTED", onSessionEvent("started"))
eventBus:Subscribe("SESSION_PAUSED", onSessionEvent("paused"))
eventBus:Subscribe("SESSION_RESUMED", onSessionEvent("resumed"))
```

### Проверка событий из журнала

```lua
local db = TitanPerformanceV7.GetAdapter("database")

-- Статистика смертей
local deathCount = 0
local pvpDeaths = 0
local mobDeaths = 0

local events = db:GetEvents(1000)
for _, event in ipairs(events) do
    if event.type == "death" then
        deathCount = deathCount + 1
        if event.killerType == "player" then
            pvpDeaths = pvpDeaths + 1
        elseif event.killerType == "mob" then
            mobDeaths = mobDeaths + 1
        end
    end
end

print("Total deaths:", deathCount)
print("PvP deaths:", pvpDeaths)
print("Mob deaths:", mobDeaths)
```

### Фильтрация событий по зоне

```lua
local db = TitanPerformanceV7.GetAdapter("database")

local zoneDeaths = {}
local events = db:GetEvents(1000, "death")

for _, event in ipairs(events) do
    if event.zoneName then
        zoneDeaths[event.zoneName] = (zoneDeaths[event.zoneName] or 0) + 1
    end
end

print("Deaths by zone:")
for zoneName, count in pairs(zoneDeaths) do
    print("  " .. zoneName .. ": " .. count)
end
```

### Создание собственного обработчика

```lua
-- Создаем модуль реагирующий на события
local MyModule = {}

function MyModule.Init()
    local eventBus = TitanPerformanceV7.GetAdapter("eventBus")
    
    -- Подписываемся на события
    MyModule.subscriptions = {
        eventBus:Subscribe("MOB_KILLED", MyModule.OnMobKilled),
        eventBus:Subscribe("DEATH_RECORDED", MyModule.OnDeath),
        eventBus:Subscribe("QUEST_COMPLETED", MyModule.OnQuestCompleted),
    }
end

function MyModule.OnMobKilled(data)
    -- Обработка убийства моба
    print("MyModule: Mob killed -", data.mobName)
end

function MyModule.OnDeath(data)
    -- Обработка смерти
    print("MyModule: Died -", data.killerName)
end

function MyModule.OnQuestCompleted(data)
    -- Обработка квеста
    print("MyModule: Quest completed -", data.questId)
end

function MyModule.Shutdown()
    local eventBus = TitanPerformanceV7.GetAdapter("eventBus")
    
    -- Отписываемся
    for _, subId in ipairs(MyModule.subscriptions) do
        eventBus:Unsubscribe(subId)
    end
end

-- Инициализация
MyModule.Init()
```

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры
- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектура
- [PORTS.md](PORTS.md) — Описание EventBusPort
- [DATA_STRUCTURE.md](DATA_STRUCTURE.md) — Структура данных
- [API.md](API.md) — Документация API
