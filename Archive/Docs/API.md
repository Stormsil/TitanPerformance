# API Documentation TitanPerformance V7

Полная документация всех публичных функций аддона.

## Содержание
- [Database API](#database-api)
- [Session API](#session-api)
- [StageManager API](#stagemanager-api)
- [EventTracker API](#eventtracker-api)
- [Metrics API](#metrics-api)
- [DailyArchive API](#dailyarchive-api)
- [StatsPanel API](#statspanel-api)
- [StatusIndicator API](#statusindicator-api)
- [SlashCommands API](#slashcommands-api)

---

## Database API

### Инициализация и управление

#### `addon.Database:Init()`
Инициализирует базу данных при загрузке аддона.

```lua
-- Вызывается автоматически при ADDON_LOADED
addon.Database:Init()
```

**Описание:**
- Создает глобальную таблицу `TitanPerfDB` если не существует
- Инициализирует конфигурацию
- Выполняет миграцию данных при необходимости
- Создает структуры данных для персонажа

---

#### `addon.Database:CreateNewSession()`
Создает новую игровую сессию.

```lua
local session = addon.Database:CreateNewSession()
-- Returns: table с полями сессии
```

**Возвращает:**
| Поле | Тип | Описание |
|------|-----|----------|
| `stage` | string | Текущая стадия |
| `status` | string | "active" или "paused" |
| `startTime` | number | Unix timestamp начала |
| `loginTime` | number | Unix timestamp входа |
| `totalTime` | number | Общее время сессии (сек) |
| `startLevel` | number | Уровень при старте |
| `startXP` | number | XP при старте |
| `startGold` | number | Золото при старте (медь) |
| `gainedXP` | number | Полученный XP |
| `gainedGold` | number | Полученное золото (медь) |
| `lootedValue` | number | Стоимость добычи (медь) |
| `mobsKilled` | number | Убито мобов |
| `questsCompleted` | number | Завершено квестов |
| `deaths` | number | Смертей |
| `stuckCount` | number | Застреваний |

---

#### `addon.Database:GetCharData()`
Возвращает данные текущего персонажа.

```lua
local charData = addon.Database:GetCharData()
```

**Возвращает:** `table` или `nil` — данные персонажа

---

#### `addon.Database:GetCurrentSession()`
Возвращает текущую активную сессию.

```lua
local session = addon.Database:GetCurrentSession()
if session then
    print("Stage:", session.stage)
end
```

**Возвращает:** `table` или `nil` — текущая сессия

---

#### `addon.Database:SaveCurrentSession(session)`
Сохраняет сессию в базу данных.

```lua
addon.Database:SaveCurrentSession(session)
```

**Параметры:**
- `session` (table) — объект сессии для сохранения

---

#### `addon.Database:GetConfig()`
Возвращает конфигурацию аддона.

```lua
local config = addon.Database:GetConfig()
print("Current stage:", config.currentStage)
print("Auto stage:", config.autoStage)
```

**Возвращает:** `table` с полями:
- `version` (number) — версия базы данных
- `currentStage` (string) — текущая стадия
- `autoStage` (boolean) — авто-переключение стадий

---

#### `addon.Database:SetConfig(key, value)`
Устанавливает значение конфигурации.

```lua
addon.Database:SetConfig("currentStage", "FARMING")
addon.Database:SetConfig("autoStage", true)
```

**Параметры:**
- `key` (string) — ключ конфигурации
- `value` (any) — значение

---

#### `addon.Database:AddEvent(eventType, data)`
Добавляет событие в журнал.

```lua
addon.Database:AddEvent("custom", {
    message = "Something happened",
    value = 42
})
```

**Параметры:**
- `eventType` (string) — тип события
- `data` (table, optional) — дополнительные данные

**Автоматически добавляет:**
- `ts` — timestamp
- `lvl` — текущий уровень
- `zone` — ID зоны
- `zoneName` — название зоны
- `stage` — текущая стадия

---

#### `addon.Database:GetOrCreateDaily(dateKey)`
Возвращает или создает дневную статистику.

```lua
local daily = addon.Database:GetOrCreateDaily("2026-02-01")
-- или
local daily = addon.Database:GetOrCreateDaily(date("%Y-%m-%d"))
```

**Параметры:**
- `dateKey` (string) — дата в формате "YYYY-MM-DD"

**Возвращает:** `table` — дневная статистика

---

#### `addon.Database:UpdateZoneStats(mapID, stats)`
Обновляет статистику по зоне.

```lua
addon.Database:UpdateZoneStats(1411, {
    time = 300,      -- 5 минут
    deaths = 1,
    mobsKilled = 5
})
```

**Параметры:**
- `mapID` (number) — ID зоны
- `stats` (table) — статистика для обновления

---

#### `addon.Database:GetTodayKey()`
Возвращает ключ для текущей даты.

```lua
local today = addon.Database:GetTodayKey() -- "2026-02-01"
```

**Возвращает:** `string` — дата в формате "YYYY-MM-DD"

---

#### `addon.Database:PrintSummary()`
Выводит сводку по базе данных в чат.

```lua
addon.Database:PrintSummary()
-- Выводит:
-- === TitanPerformance V7 Database Summary ===
-- Character: Player - Realm
-- First seen: 2026-02-01 10:30
-- Total play time: 5 hours
-- Current stage: LEVELING
-- Events recorded: 150
```

---

## Session API

### Управление сессией

#### `addon.Session:Init()`
Инициализирует или возобновляет сессию.

```lua
local session = addon.Session:Init()
```

**Возвращает:** `table` — текущая сессия

**Описание:**
- Создает новую сессию если нет сохраненной
- Возобновляет существующую сессию
- Проверяет смену даты
- Запускает таймер обновления

---

#### `addon.Session:Update()`
Обновляет данные сессии (вызывается автоматически).

```lua
-- Вызывается каждые 5 секунд автоматически
addon.Session:Update()
```

**Обновляет:**
- Текущий XP
- Золото (с учетом торговых окон)
- Время в зоне
- Почасовую статистику

---

#### `addon.Session:Pause()`
Приостанавливает сессию (при выходе из игры).

```lua
-- Вызывается автоматически при PLAYER_LOGOUT
addon.Session:Pause()
```

---

#### `addon.Session:Resume()`
Возобновляет сессию (при входе в игру).

```lua
-- Алиас для Init()
addon.Session:Resume()
```

---

#### `addon.Session:GetDuration()`
Возвращает длительность текущей сессии.

```lua
local seconds = addon.Session:GetDuration()
print("Session time:", math.floor(seconds / 60), "minutes")
```

**Возвращает:** `number` — секунды

---

#### `addon.Session:GetGPH()`
Возвращает Gold Per Hour для текущей сессии.

```lua
local gph = addon.Session:GetGPH()
print("Gold per hour:", gph)
```

**Возвращает:** `number` — золото в час

---

### Отслеживание активности

#### `addon.Session:AddMobKill(mobName)`
Регистрирует убийство моба.

```lua
addon.Session:AddMobKill("Wolf")
addon.Session:AddMobKill() -- без имени
```

**Параметры:**
- `mobName` (string, optional) — имя моба

---

#### `addon.Session:AddQuest()`
Регистрирует завершение квеста.

```lua
addon.Session:AddQuest()
```

---

#### `addon.Session:AddDeath(deathInfo)`
Регистрирует смерть персонажа.

```lua
addon.Session:AddDeath({
    type = "mob",
    name = "Elite Wolf"
})
```

**Параметры:**
- `deathInfo` (table) — информация о смерти:
  - `type` (string): "player", "mob", "environment", "unknown"
  - `name` (string) — имя убийцы

---

#### `addon.Session:AddStuck(duration)`
Регистрирует застревание.

```lua
addon.Session:AddStuck(20)  -- 20 секунд застревания
```

**Параметры:**
- `duration` (number) — длительность в секундах

---

#### `addon.Session:AddLootValue(value)`
Добавляет стоимость добычи.

```lua
-- value в меди (copper)
addon.Session:AddLootValue(50000)  -- 5 золотых
```

**Параметры:**
- `value` (number) — стоимость в меди

---

#### `addon.Session:UpdateHourlyXP(xpAmount)`
Обновляет почасовую статистику XP.

```lua
addon.Session:UpdateHourlyXP(100)
```

---

#### `addon.Session:UpdateHourlyGold(goldAmount)`
Обновляет почасовую статистику золота.

```lua
-- goldAmount в меди
addon.Session:UpdateHourlyGold(10000)  -- 1 золотой
```

---

## StageManager API

### Управление стадиями

#### `addon.StageManager:Init()`
Инициализирует менеджер стадий.

```lua
addon.StageManager:Init()
```

---

#### `addon.StageManager:GetCurrentStage()`
Возвращает текущую стадию.

```lua
local stage = addon.StageManager:GetCurrentStage()
-- Returns: "LEVELING", "PROFESSIONS", "FARMING", или "IDLE"
```

**Возвращает:** `string` — ID стадии

---

#### `addon.StageManager:SetStage(newStage, force)`
Устанавливает новую стадию.

```lua
addon.StageManager:SetStage("FARMING")
addon.StageManager:SetStage("LEVELING", true)  -- force switch
```

**Параметры:**
- `newStage` (string) — ID новой стадии
- `force` (boolean, optional) — принудительная смена

**Возвращает:** `boolean` — true если стадия изменена

---

#### `addon.StageManager:CheckAutoSwitch()`
Проверяет и выполняет авто-переключение стадии.

```lua
-- Вызывается автоматически каждые 10 секунд
local switched = addon.StageManager:CheckAutoSwitch()
```

**Возвращает:** `boolean` — true если произошло переключение

---

#### `addon.StageManager:SetAutoStage(enabled)`
Включает/выключает авто-переключение.

```lua
addon.StageManager:SetAutoStage(true)   -- включить
addon.StageManager:SetAutoStage(false)  -- выключить
```

---

#### `addon.StageManager:GetStageInfo(stageId)`
Возвращает информацию о стадии.

```lua
local info = addon.StageManager:GetStageInfo("LEVELING")
print(info.name)      -- "Leveling"
print(info.track)     -- true
```

**Параметры:**
- `stageId` (string, optional) — ID стадии (по умолчанию текущая)

**Возвращает:** `table` — информация о стадии

---

#### `addon.StageManager:GetAllStages()`
Возвращает все доступные стадии.

```lua
local stages = addon.StageManager:GetAllStages()
for id, info in pairs(stages) do
    print(id, info.name)
end
```

**Возвращает:** `table` — все стадии

---

#### `addon.StageManager:GetProfessionsInfo()`
Возвращает информацию о профессиях.

```lua
local profs = addon.StageManager:GetProfessionsInfo()
for _, prof in ipairs(profs) do
    print(prof.name, prof.rank .. "/" .. prof.maxRank)
end
```

**Возвращает:** `table` — массив профессий:
- `name` (string) — название
- `rank` (number) — текущий уровень
- `maxRank` (number) — максимальный уровень
- `isMaxed` (boolean) — достигнут максимум

---

#### `addon.StageManager:AreAllProfessionsMaxed()`
Проверяет, все ли профессии прокачаны.

```lua
if addon.StageManager:AreAllProfessionsMaxed() then
    print("All professions maxed!")
end
```

**Возвращает:** `boolean`

---

#### `addon.StageManager:HandleProfessionSkillUp(profName, newRank, maxRank)`
Обрабатывает повышение навыка профессии.

```lua
addon.StageManager:HandleProfessionSkillUp("Mining", 75, 150)
```

---

#### `addon.StageManager:PrintStatus()`
Выводит статус стадии в чат.

```lua
addon.StageManager:PrintStatus()
-- Выводит:
-- === Stage Status ===
-- Current: Leveling (LEVELING)
-- Auto-switch: ON
-- Level: 25/80
```

---

## EventTracker API

### Инициализация

#### `addon.EventTracker:Init()`
Инициализирует трекер событий.

```lua
addon.EventTracker:Init()
```

---

### Проверки состояния

#### `addon.EventTracker:IsTradingWindowOpen()`
Проверяет, открыто ли торговое окно.

```lua
if addon.EventTracker:IsTradingWindowOpen() then
    -- Не отслеживать золото
end
```

**Возвращает:** `boolean`

---

#### `addon.EventTracker:IsValidForGoldTracking()`
Проверяет, можно ли отслеживать золото.

```lua
if addon.EventTracker:IsValidForGoldTracking() then
    -- Безопасно отслеживать золото
end
```

**Возвращает:** `boolean`

---

#### `addon.EventTracker:IsExcludedFromStuckDetection()`
Проверяет, исключен ли игрок из детекции застревания.

```lua
if addon.EventTracker:IsExcludedFromStuckDetection() then
    -- Не проверять на stuck
end
```

**Возвращает:** `boolean` — true если в бою, касте, у торговца и т.д.

---

#### `addon.EventTracker:HasResurrectionSickness()`
Проверяет наличие болезни воскрешения.

```lua
if addon.EventTracker:HasResurrectionSickness() then
    -- Игрок ослаблен
end
```

**Возвращает:** `boolean`

---

#### `addon.EventTracker:IsPlayerCasting()`
Проверяет, кастует ли игрок.

```lua
if addon.EventTracker:IsPlayerCasting() then
    -- Игрок занят кастом
end
```

**Возвращает:** `boolean`

---

### Обработчики событий

#### `addon.EventTracker:OnCombatLogEvent(...)`
Обрабатывает combat log события.

```lua
-- Вызывается автоматически
```

---

#### `addon.EventTracker:OnPlayerDead()`
Обрабатывает смерть игрока.

```lua
-- Вызывается автоматически при PLAYER_DEAD
```

---

#### `addon.EventTracker:OnLevelUp(newLevel)`
Обрабатывает повышение уровня.

```lua
-- Вызывается автоматически при PLAYER_LEVEL_UP
```

---

#### `addon.EventTracker:OnQuestTurnedIn(questID, xpReward, moneyReward)`
Обрабатывает сдачу квеста.

```lua
-- Вызывается автоматически при QUEST_TURNED_IN
```

---

#### `addon.EventTracker:OnChatMsgLoot(msg)`
Обрабатывает сообщение о добыче.

```lua
-- Вызывается автоматически при CHAT_MSG_LOOT
```

---

#### `addon.EventTracker:OnChatMsgMoney(msg)`
Обрабатывает сообщение о деньгах.

```lua
-- Вызывается автоматически при CHAT_MSG_MONEY
```

---

#### `addon.EventTracker:OnChatMsgSkill(msg)`
Обрабатывает повышение навыка.

```lua
-- Вызывается автоматически при CHAT_MSG_SKILL
```

---

## Metrics API

### Расчет метрик

#### `addon.Metrics:CalculateGPH(copper, duration)`
Рассчитывает Gold Per Hour.

```lua
local gph = addon.Metrics:CalculateGPH(50000, 3600)  -- 5g за 1 час
-- Returns: 5
```

**Параметры:**
- `copper` (number) — золото в меди
- `duration` (number) — время в секундах

**Возвращает:** `number` — GPH

---

#### `addon.Metrics:CalculateXPH(xp, duration)`
Рассчитывает XP Per Hour.

```lua
local xph = addon.Metrics:CalculateXPH(10000, 3600)
```

**Параметры:**
- `xp` (number) — полученный опыт
- `duration` (number) — время в секундах

**Возвращает:** `number` — XPH

---

#### `addon.Metrics:CalculateMPH(mobs, duration)`
Рассчитывает Mobs Per Hour.

```lua
local mph = addon.Metrics:CalculateMPH(60, 3600)  -- 60 мобов за час
```

**Параметры:**
- `mobs` (number) — количество убитых мобов
- `duration` (number) — время в секундах

**Возвращает:** `number` — MPH

---

### Форматирование

#### `addon.Metrics:FormatDuration(seconds)`
Форматирует длительность.

```lua
print(addon.Metrics:FormatDuration(3665))  -- "1h 1m"
print(addon.Metrics:FormatDuration(300))   -- "5m"
```

**Параметры:**
- `seconds` (number) — секунды

**Возвращает:** `string` — отформатированное время

---

#### `addon.Metrics:FormatGold(copper)`
Форматирует золото.

```lua
print(addon.Metrics:FormatGold(55000))   -- "5g 50s"
print(addon.Metrics:FormatGold(50))      -- "0s" (только серебро)
```

**Параметры:**
- `copper` (number) — золото в меди

**Возвращает:** `string` — отформатированное золото

---

#### `addon.Metrics:FormatNumber(num)`
Форматирует большие числа.

```lua
print(addon.Metrics:FormatNumber(1500000))  -- "1.5M"
print(addon.Metrics:FormatNumber(1500))     -- "1.5K"
print(addon.Metrics:FormatNumber(150))      -- "150"
```

**Параметры:**
- `num` (number) — число

**Возвращает:** `string`

---

### Стоимость предметов

#### `addon.Metrics:GetItemPrice(itemLink)`
Получает цену предмета.

```lua
local price = addon.Metrics:GetItemPrice("|cff9d9d9d|...|r")
-- Проверяет TSM API, затем vendor price
```

**Параметры:**
- `itemLink` (string) — ссылка на предмет

**Возвращает:** `number` — цена в меди

---

#### `addon.Metrics:CalculateLootValue(itemLink, count)`
Рассчитывает стоимость добычи.

```lua
local value = addon.Metrics:CalculateLootValue(itemLink, 5)
```

**Параметры:**
- `itemLink` (string) — ссылка на предмет
- `count` (number, optional) — количество (по умолчанию 1)

**Возвращает:** `number` — общая стоимость в меди

---

### Сводки

#### `addon.Metrics:GetSessionSummary()`
Возвращает сводку текущей сессии.

```lua
local summary = addon.Metrics:GetSessionSummary()
print(summary.xp, summary.gold, summary.mobs)
```

**Возвращает:** `table` с полями:
- `stage`, `duration`, `durationFormatted`
- `xp`, `xph`
- `gold`, `gainedGold`, `lootedValue`, `gph`
- `mobs`, `mph`
- `quests`, `deaths`, `stuck`

---

#### `addon.Metrics:GetDailySummary(dateKey)`
Возвращает сводку за день.

```lua
local daily = addon.Metrics:GetDailySummary("2026-02-01")
```

**Параметры:**
- `dateKey` (string, optional) — дата (по умолчанию сегодня)

---

#### `addon.Metrics:GetStageSummary(stage)`
Возвращает сводку по стадии.

```lua
local stats = addon.Metrics:GetStageSummary("LEVELING")
```

---

#### `addon.Metrics:GetCharacterSummary()`
Возвращает сводку по персонажу.

```lua
local char = addon.Metrics:GetCharacterSummary()
print(char.totalPlayTimeFormatted)
```

---

#### `addon.Metrics:GetTopZones(metric, limit)`
Возвращает топ зон по метрике.

```lua
local topZones = addon.Metrics:GetTopZones("time", 5)
local dangerZones = addon.Metrics:GetTopZones("deaths", 5)
```

**Параметры:**
- `metric` (string) — метрика ("time", "deaths", "mobsKilled")
- `limit` (number, optional) — количество (по умолчанию 5)

---

## DailyArchive API

### Архивация

#### `addon.DailyArchive:ArchiveSession(session)`
Архивирует сессию в дневную статистику.

```lua
local session = addon.Database:GetCurrentSession()
addon.DailyArchive:ArchiveSession(session)
```

---

#### `addon.DailyArchive:CheckDateChange()`
Проверяет смену даты и архивирует при необходимости.

```lua
local changed = addon.DailyArchive:CheckDateChange()
```

**Возвращает:** `boolean` — true если дата изменилась

---

### Статистика

#### `addon.DailyArchive:GetStatsForRange(days)`
Возвращает статистику за период.

```lua
local stats = addon.DailyArchive:GetStatsForRange(7)  -- последние 7 дней
```

**Параметры:**
- `days` (number) — количество дней

**Возвращает:** `table` — статистика по дням

---

#### `addon.DailyArchive:GetTotalForRange(days)`
Возвращает суммарную статистику за период.

```lua
local total = addon.DailyArchive:GetTotalForRange(7)
print("Total XP:", total.xp)
print("Total gold:", total.gold)
```

**Возвращает:** `table` с полями: `time`, `xp`, `gold`, `mobs`, `quests`, `deaths`, `stuck`

---

### Очистка

#### `addon.DailyArchive:CleanOldData(keepDays)`
Очищает старые данные.

```lua
addon.DailyArchive:CleanOldData(60)  -- хранить 60 дней
```

**Параметры:**
- `keepDays` (number, optional) — дней для хранения (по умолчанию 60)

---

#### `addon.DailyArchive:PrintDailySummary(dateKey)`
Выводит дневную сводку.

```lua
addon.DailyArchive:PrintDailySummary()  -- сегодня
addon.DailyArchive:PrintDailySummary("2026-02-01")
```

---

## StatsPanel API

### Управление панелью

#### `addon.StatsPanel:Init()`
Инициализирует панель статистики.

```lua
addon.StatsPanel:Init()
```

---

#### `addon.StatsPanel:Toggle()`
Показывает/скрывает панель.

```lua
addon.StatsPanel:Toggle()
```

---

#### `addon.StatsPanel:Show()`
Показывает панель.

```lua
addon.StatsPanel:Show()
```

---

#### `addon.StatsPanel:Hide()`
Скрывает панель.

```lua
addon.StatsPanel:Hide()
```

---

#### `addon.StatsPanel:SwitchTab(tabId)`
Переключает вкладку.

```lua
addon.StatsPanel:SwitchTab("general")   -- Общая
addon.StatsPanel:SwitchTab("levels")    -- Уровни
addon.StatsPanel:SwitchTab("zones")     -- Зоны
addon.StatsPanel:SwitchTab("daily")     -- Дневная
addon.StatsPanel:SwitchTab("events")    -- События
```

**Параметры:**
- `tabId` (string) — ID вкладки

---

#### `addon.StatsPanel:UpdateContent()`
Обновляет содержимое панели.

```lua
-- Вызывается автоматически при переключении вкладок
addon.StatsPanel:UpdateContent()
```

---

## StatusIndicator API

### Управление индикатором

#### `addon.StatusIndicator:Init()`
Инициализирует индикатор статуса.

```lua
addon.StatusIndicator:Init()
```

---

#### `addon.StatusIndicator:SetStatus(status)`
Устанавливает визуальный статус.

```lua
addon.StatusIndicator:SetStatus("normal")  -- Циан (OK)
addon.StatusIndicator:SetStatus("dead")    -- Оранжевый
addon.StatusIndicator:SetStatus("ghost")   -- Оранжевый
addon.StatusIndicator:SetStatus("stuck")   -- Красный
```

**Параметры:**
- `status` (string) — статус

---

#### `addon.StatusIndicator:CheckStatus()`
Проверяет текущий статус игрока.

```lua
local status = addon.StatusIndicator:CheckStatus()
-- Returns: "normal", "dead", "ghost", или "stuck"
```

---

#### `addon.StatusIndicator:CheckStuck()`
Проверяет, застрял ли игрок (двойной алгоритм).

```lua
local isStuck = addon.StatusIndicator:CheckStuck()
```

**Возвращает:** `boolean`

---

#### `addon.StatusIndicator:ToggleVisibility()`
Переключает видимость индикатора.

```lua
addon.StatusIndicator:ToggleVisibility()
```

---

#### `addon.StatusIndicator:Show()`
Показывает индикатор.

```lua
addon.StatusIndicator:Show()
```

---

#### `addon.StatusIndicator:Hide()`
Скрывает индикатор.

```lua
addon.StatusIndicator:Hide()
```

---

#### `addon.StatusIndicator:Shutdown()`
Завершает работу индикатора (при выходе).

```lua
addon.StatusIndicator:Shutdown()
```

---

## SlashCommands API

### Обработка команд

#### `addon.SlashCommands:Init()`
Инициализирует slash-команды.

```lua
addon.SlashCommands:Init()
-- Регистрирует /tp команду
```

---

#### `addon.SlashCommands:HandleCommand(msg)`
Обрабатывает команду.

```lua
addon.SlashCommands:HandleCommand("status")
addon.SlashCommands:HandleCommand("stage farming")
```

**Параметры:**
- `msg` (string) — текст команды

---

### Команды

Все команды доступны через `/tp`:

| Команда | Описание |
|---------|----------|
| `/tp` или `/tp status` | Текущий статус |
| `/tp stage` | Показать текущую стадию |
| `/tp stage leveling` | Установить стадию LEVELING |
| `/tp stage professions` | Установить стадию PROFESSIONS |
| `/tp stage farming` | Установить стадию FARMING |
| `/tp stage auto` | Включить авто-переключение |
| `/tp stage manual` | Выключить авто-переключение |
| `/tp stats` | Открыть панель статистики |
| `/tp daily` | Показать дневную статистику |
| `/tp events [N]` | Показать последние N событий |
| `/tp levels` | Показать прогресс по уровням |
| `/tp zones` | Показать статистику по зонам |
| `/tp stuck` | Показать статистику застреваний |
| `/tp played` | Показать время игры |
| `/tp indicator` | Переключить индикатор |
| `/tp help` | Справка по командам |