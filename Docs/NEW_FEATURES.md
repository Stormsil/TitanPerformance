# Новые функции TitanPerformance V7 (Restoration)

Подробное описание всех новых функций, добавленных в V7 restoration.

## Содержание

1. [Обзор изменений](#обзор-изменений)
2. [Новые команды](#новые-команды)
3. [Детальная статистика](#детальная-статистика)
4. [Почасовая статистика](#почасовая-статистика)
5. [Статистика профессий](#статистика-профессий)
6. [Статистика /played](#статистика-played)
7. [TSM интеграция](#tsm-интеграция)
8. [Новые UI вкладки](#новые-ui-вкладки)
9. [Примеры вывода](#примеры-вывода)

---

## Обзор изменений

Версия V7 restoration восстанавливает и расширяет функционал, добавляя:

- **4 новых Core модуля**: LevelLogic, ZoneLogic, ProfessionLogic, HourlyLogic
- **Расширенная статистика**: levelStats, zoneStats с подзонами, professionProgress
- **Почасовая статистика**: Отслеживание по часам (0-23)
- **TSM интеграция**: Автоматический расчет стоимости добычи
- **Новые команды**: `/tp hourly`, `/tp professions`, `/tp mobs`, `/tp played`
- **Расширенная панель статистики**: 8 вкладок вместо 5

---

## Новые команды

### `/tp hourly` - Почасовая статистика

Показывает статистику по часам за текущий день.

```
[TitanPerf] Hourly Stats for 2026-02-01
═══════════════════════════════════════
Hour │ Time  │ XP     │ Gold   │ Mobs │ Deaths
─────┼───────┼────────┼────────┼──────┼───────
10   │ 1h 0m │ 15,000 │ 2g 50s │  50  │   0
11   │ 30m   │ 8,000  │ 1g 20s │  25  │   1
14   │ 1h 0m │ 20,000 │ 3g 0s  │  60  │   0
─────┴───────┴────────┴────────┴──────┴───────
Total: 2h 30m, 43,000 XP, 6g 70s, 135 mobs
```

**Колонки:**
- `Hour` - Час (0-23)
- `Time` - Время, проведенное в игре
- `XP` - Получено опыта
- `Gold` - Получено золота
- `Mobs` - Убито мобов
- `Deaths` - Смертей

---

### `/tp professions` - Статистика профессий

Показывает прогресс всех профессий.

```
[TitanPerf] Profession Progress
═══════════════════════════════════════════════════
Mining
  Current: 225/300 (Artisan)
  Milestones: 75(Journeyman), 150(Expert), 225(Artisan)
  Time spent: 2h 15m

Blacksmithing
  Current: 65/75 (Apprentice)
  Milestones: 50(Apprentice)
  Time spent: 45m

═══════════════════════════════════════════════════
Total professions: 2
```

---

### `/tp mobs` - Статистика по мобам

Показывает статистику убийств мобов.

```
[TitanPerf] Mob Statistics
═══════════════════════════════════════════════════
Current Session
  Total killed: 150
  Kills per minute: 2.5
  
Top Mobs:
  1. Wolf (Durotar)     - 45 kills
  2. Scorpid (Durotar)  - 38 kills
  3. Boar (Durotar)     - 32 kills
  4. Harpy (Barrens)    - 25 kills
  5. Lion (Barrens)     - 10 kills

═══════════════════════════════════════════════════
```

---

### `/tp played` - Статистика /played

Показывает статистику времени игры.

```
[TitanPerf] Played Statistics
═══════════════════════════════════════════════════
Total Played: 3d 12h 30m
This Level:   2h 15m
Session:      1h 45m

Level Progress:
  Level 24: 2h 0m
  Level 25: 2h 15m (current)

═══════════════════════════════════════════════════
```

---

## Детальная статистика

### Статистика по уровням (levelStats)

Каждый уровень персонажа теперь имеет детальную статистику:

```lua
levelStats[25] = {
    level = 25,
    duration = 8100,           -- 2h 15m
    xpGained = 38000,
    mobsKilled = 100,
    questsCompleted = 10,
    deaths = 0,
    stuckCount = 1,
    zones = {
        [1411] = 3600,         -- 1h в Durotar
        [1412] = 4500,         -- 1h 15m в Barrens
    },
}
```

**Доступ через API:**
```lua
local stats = TitanPerformanceV7.GetService("stats")
local level25 = stats:GetLevelStats(25)
print("Time on level 25:", level25.duration)
print("Mobs killed:", level25.mobsKilled)
```

---

### Статистика по зонам (zoneStats) с подзонами

Зоны теперь имеют детальную статистику с подзонами:

```lua
zoneStats[1411] = {
    zoneId = 1411,
    name = "Durotar",
    time = 7200,
    deaths = 2,
    stuck = 1,
    mobsKilled = 150,
    quests = 10,
    goldGained = 50000,
    subZones = {
        ["Valley of Trials"] = {
            time = 1800,
            deaths = 0,
            mobsKilled = 20,
        },
        ["Razor Hill"] = {
            time = 1200,
            deaths = 1,
            mobsKilled = 15,
        },
        ["Sen'jin Village"] = {
            time = 900,
            deaths = 0,
            mobsKilled = 10,
        },
    },
}
```

**Доступ через API:**
```lua
local db = TitanPerformanceV7.GetAdapter("database")
local durotar = db:GetDetailedZoneStats(1411)
print("Time in Durotar:", durotar.time)

-- Подзоны
for subZoneName, stats in pairs(durotar.subZones) do
    print(subZoneName, ":", stats.mobsKilled, "mobs")
end
```

---

### Прогресс профессий (professionProgress)

Отслеживается каждое повышение скилла профессии:

```lua
professionProgress["Mining"] = {
    name = "Mining",
    milestones = {
        [75] = { skill = 75, maxRank = 150, timestamp = 1706790000 },
        [150] = { skill = 150, maxRank = 225, timestamp = 1706800000 },
        [225] = { skill = 225, maxRank = 300, timestamp = 1706810000 },
    },
    currentSkill = 225,
    maxSkill = 300,
}
```

**Доступ через API:**
```lua
local stats = TitanPerformanceV7.GetService("stats")
local mining = stats:GetProfessionProgress("Mining")
print("Current skill:", mining.currentSkill)

-- Все milestones
for skill, milestone in pairs(mining.milestones) do
    print("Reached", skill, "at", date("%Y-%m-%d", milestone.timestamp))
end
```

---

## Почасовая статистика

Каждый час (0-23) имеет свою статистику:

```lua
hourly[14] = {  -- 14:00 - 15:00
    hour = 14,
    time = 3600,
    level = 25,
    xp = 20000,
    gold = 30000,
    mobs = 60,
    deaths = 0,
    stuck = 1,
    stage = "LEVELING",
    hadLevelUp = false,
}
```

**Особенности:**
- Отслеживается только время в игре (AFK не считается)
- Можно видеть продуктивность по часам
- Показывает level up события

**Доступ через API:**
```lua
local stats = TitanPerformanceV7.GetService("stats")
local hourly = stats:GetHourlyStats("2026-02-01", 14)
print("XP at 14:00:", hourly.xp)
print("Mobs killed:", hourly.mobs)
```

---

## Статистика профессий

### Отслеживаемые профессии

**Собирательские:**
- Mining (Горное дело)
- Herbalism (Травничество)
- Skinning (Снятие шкур)

**Крафтовые:**
- Alchemy (Алхимия)
- Blacksmithing (Кузнечное дело)
- Enchanting (Наложение чар)
- Engineering (Инженерное дело)
- Inscription (Начертание)
- Jewelcrafting (Ювелирное дело)
- Leatherworking (Кожевничество)
- Tailoring (Портняжное дело)

### Milestones

Каждое достижение нового максимума скилла записывается:
- 75 (Apprentice / Подмастерье)
- 150 (Journeyman / Ученик)
- 225 (Expert / Эксперт)
- 300 (Artisan / Мастер)
- 375 (Master)
- 450 (Grand Master)

---

## Статистика /played

Отслеживается общее время игры персонажа:

```lua
character.played = {
    total = 302400,      -- 3d 12h (в секундах)
    level = 8100,        -- 2h 15m на текущем уровне
    lastChecked = 1706793600,
}
```

**Обновляется:**
- При каждом обновлении сессии
- При выходе из игры
- По команде `/tp played`

---

## TSM интеграция

Если установлен TradeSkillMaster (TSM), аддон автоматически использует цены из TSM для расчета стоимости добычи.

### Источники цен (по приоритету)

1. `DBMinBuyout` - Минимальная цена покупки
2. `DBMarket` - Рыночная цена
3. `DBHistorical` - Историческая цена
4. Vendor price (если TSM не доступен)

### Пример использования

```lua
local tsmPrice = TitanPerformanceV7.GetAdapter("tsmPrice")
local itemLink = "|cff1eff00|Hitem:774:::::::|h[Malachite]|h|r"
local price = tsmPrice:GetItemPrice(itemLink)
print("Item price:", price, "copper")
```

### Проверка доступности

```lua
local tsmPrice = TitanPerformanceV7.GetAdapter("tsmPrice")
if tsmPrice.hasTSM then
    print("TSM is available!")
else
    print("TSM not found, using vendor prices")
end
```

---

## Новые UI вкладки

Панель статистики расширена до 8 вкладок:

| Вкладка | Описание |
|---------|----------|
| `General` | Общая статистика сессии |
| `Levels` | Статистика по уровням (NEW) |
| `Zones` | Статистика по зонам и подзонам (NEW) |
| `Hourly` | Почасовая статистика (NEW) |
| `Professions` | Прогресс профессий (NEW) |
| `Mobs` | Статистика по мобам (NEW) |
| `Daily` | Дневная статистика |
| `Events` | Журнал событий |

**Переключение вкладок:**
```lua
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")
statsPanel:SwitchTab("levels")   -- Показать статистику уровней
statsPanel:SwitchTab("hourly")   -- Показать почасовую статистику
```

---

## Примеры вывода

### Статистика уровней (/tp levels)

```
[TitanPerf] Level Statistics
═══════════════════════════════════════════════════
Level │ Time    │ XP     │ Mobs │ Quests │ Deaths
──────┼─────────┼────────┼──────┼────────┼───────
24    │ 2h 0m   │ 35,000 │ 120  │   12   │   1
25    │ 2h 15m  │ 38,000 │ 100  │   10   │   0
──────┴─────────┴────────┴──────┴────────┴───────
Total: 4h 15m, 73,000 XP, 220 mobs, 22 quests
```

### Статистика зон (/tp zones)

```
[TitanPerf] Zone Statistics
═══════════════════════════════════════════════════
Durotar (1411)
  Time: 2h 0m, Deaths: 2, Mobs: 150
  Sub-zones:
    - Valley of Trials: 30m, 20 mobs
    - Razor Hill: 20m, 15 mobs
    - Sen'jin Village: 15m, 10 mobs
    - Other: 55m, 105 mobs

The Barrens (1412)
  Time: 2h 15m, Deaths: 0, Mobs: 120
  Sub-zones:
    - The Crossroads: 1h 0m, 60 mobs
    - Other: 1h 15m, 60 mobs

═══════════════════════════════════════════════════
Total zones: 2
```

### Общая статистика (/tp stats)

```
[TitanPerf] Session Statistics
═══════════════════════════════════════════════════
Stage: LEVELING
Duration: 4h 15m

Progress:
  XP: 73,000 (17,250 XP/h)
  Gold: 12g 50s (2g 94s/h)
  Mobs: 220 (52/h)
  Quests: 22
  Deaths: 1

Zones visited: 2
Current zone: The Barrens

═══════════════════════════════════════════════════
```

---

## Ссылки

- [README_V2.md](README_V2.md) — Обзор архитектуры
- [DATA_STRUCTURE.md](DATA_STRUCTURE.md) — Структуры данных
- [API.md](API.md) — Документация API
- [EVENTS.md](EVENTS.md) — Система событий
