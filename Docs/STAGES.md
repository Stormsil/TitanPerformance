# Система стадий TitanPerformance V7

Подробное описание системы стадий игры и автоматического переключения.

## Содержание
1. [Общая концепция](#общая-концепция)
2. [Типы стадий](#типы-стадий)
3. [Авто-переключение](#авто-переключение)
4. [Ручное управление](#ручное-управление)
5. [Статистика по стадиям](#статистика-по-стадиям)
6. [Интеграция с модулями](#интеграция-с-модулями)

---

## Общая концепция

Система стадий позволяет отслеживать различные аспекты игрового процесса в зависимости от текущей активности. Каждая стадия имеет свой набор отслеживаемых метрик и поведение.

### Зачем нужны стадии?

1. **Специализация метрик** — разные метрики важны для разных активностей
2. **Автоматизация** — автоматическое переключение при достижении целей
3. **Аналитика** — сравнение эффективности в разных стадиях
4. **Архивация** — раздельное хранение статистики

### Жизненный цикл стадий

```
LEVELING → PROFESSIONS → FARMING
    ↑           ↑
    └───────────┘
   (можно вернуться)
```

---

## Типы стадий

### 1. IDLE (Ожидание)

**ID:** `"IDLE"`

**Описание:** Режим ожидания, когда игрок не активен.

**Характеристики:**
```lua
IDLE = {
    id = "IDLE",
    name = "Idle",
    track = false,  -- Статистика не отслеживается
}
```

**Когда использовать:**
- Пауза между сессиями
- AFK режим
- Ожидание группы/рейда

**Метрики:** Не отслеживаются

---

### 2. LEVELING (Прокачка)

**ID:** `"LEVELING"`

**Описание:** Основная стадия прокачки персонажа.

**Характеристики:**
```lua
LEVELING = {
    id = "LEVELING",
    name = "Leveling",
    track = true,
    metrics = { 
        "xp",           -- Опыт
        "levels",       -- Уровни
        "mobs",         -- Убитые мобы
        "deaths",       -- Смерти
        "quests",       -- Квесты
        "time",         -- Время
        "stuck"         -- Застревания
    },
}
```

**Когда использовать:**
- Прокачка с 1 по максимальный уровень
- Выполнение квестов
- Убийство мобов для XP

**Ключевые метрики:**
- XP Per Hour (XPH)
- Время на уровень
- Смерти на уровень
- Застревания на уровень

**Авто-переключение:**
- Переключается на PROFESSIONS при достижении максимального уровня

---

### 3. PROFESSIONS (Профессии)

**ID:** `"PROFESSIONS"`

**Описание:** Развитие профессий после достижения максимального уровня.

**Характеристики:**
```lua
PROFESSIONS = {
    id = "PROFESSIONS",
    name = "Professions",
    track = true,
    metrics = { 
        "professionPoints",  -- Очки профессий
        "time",              -- Время
        "materials",         -- Материалы
        "stuck"              -- Застревания
    },
}
```

**Когда использовать:**
- Прокачка основных профессий
- Сбор ресурсов (Mining, Herbalism, Skinning)
- Крафт предметов

**Ключевые метрики:**
- Skill points per hour
- Время на прокачку профессии
- Затраты материалов

**Авто-переключение:**
- Переключается на FARMING когда все профессии максимальны
- Возвращается из FARMING при изучении новой профессии

**Отслеживаемые профессии:**

| Профессия | Тип |
|-----------|-----|
| Mining | Сбор |
| Herbalism | Сбор |
| Skinning | Сбор |
| Alchemy | Крафт |
| Blacksmithing | Крафт |
| Enchanting | Крафт |
| Engineering | Крафт |
| Inscription | Крафт |
| Jewelcrafting | Крафт |
| Leatherworking | Крафт |
| Tailoring | Крафт |

**Не отслеживаются:**
- Вторичные профессии (Cooking, First Aid, Fishing)
- Оружейные навыки
- Защитные навыки

---

### 4. FARMING (Фарм)

**ID:** `"FARMING"`

**Описание:** Фарм золота и ресурсов.

**Характеристики:**
```lua
FARMING = {
    id = "FARMING",
    name = "Farming",
    track = true,
    metrics = { 
        "gold",       -- Золото
        "lootValue",  -- Стоимость добычи
        "gph",        -- Gold Per Hour
        "mobs",       -- Убитые мобы
        "time",       -- Время
        "stuck"       -- Застревания
    },
}
```

**Когда использовать:**
- Фарм золота
- Фарм ресурсов для продажи
- Фарм редких предметов

**Ключевые метрики:**
- Gold Per Hour (GPH)
- Стоимость добычи
- Мобы в час
- Эффективность по зонам

**Авто-переключение:**
- Возвращается на PROFESSIONS при изучении новой профессии

---

## Авто-переключение

### Алгоритм авто-переключения

```lua
function addon.StageManager:CheckAutoSwitch()
    -- Проверяем, включено ли авто-переключение
    if not config.autoStage then
        return false
    end
    
    local currentStage = self:GetCurrentStage()
    local playerLevel = UnitLevel("player")
    local maxLevel = GetMaxPlayerLevel()
    
    -- LEVELING → PROFESSIONS
    if currentStage == "LEVELING" and playerLevel >= maxLevel then
        self:SetStage("PROFESSIONS")
        return true
    end
    
    -- PROFESSIONS → FARMING
    if currentStage == "PROFESSIONS" then
        if self:AreAllProfessionsMaxed() then
            self:SetStage("FARMING")
            return true
        end
    end
    
    return false
end
```

### Условия переключения

| От | К | Условие |
|----|---|---------|
| LEVELING | PROFESSIONS | Уровень >= максимальный |
| PROFESSIONS | FARMING | Все профессии максимальны |
| FARMING | PROFESSIONS | Изучена новая профессия |

### Проверка профессий

```lua
function addon.StageManager:AreAllProfessionsMaxed()
    local prof1, prof2 = GetProfessions()
    local allMaxed = true
    
    if prof1 then
        local _, _, rank, maxRank = GetProfessionInfo(prof1)
        if rank < maxRank then
            allMaxed = false
        end
    end
    
    if prof2 then
        local _, _, rank, maxRank = GetProfessionInfo(prof2)
        if rank < maxRank then
            allMaxed = false
        end
    end
    
    return allMaxed
end
```

### Частота проверки

Проверка выполняется каждые **10 секунд** через `C_Timer.NewTicker`.

---

## Ручное управление

### Команды

```bash
# Показать текущую стадию
/tp stage

# Установить стадию
/tp stage leveling
/tp stage professions
/tp stage farming
/tp stage idle

# Управление авто-переключением
/tp stage auto      # Включить
/tp stage manual    # Выключить
```

### API

#### Получение текущей стадии

```lua
local stage = addon.StageManager:GetCurrentStage()
print("Current stage:", stage)  -- "LEVELING"
```

#### Установка стадии

```lua
-- Установить стадию (с архивацией текущей)
addon.StageManager:SetStage("FARMING")

-- Принудительная установка (даже если та же стадия)
addon.StageManager:SetStage("LEVELING", true)
```

#### Управление авто-режимом

```lua
-- Включить авто-переключение
addon.StageManager:SetAutoStage(true)

-- Выключить авто-переключение
addon.StageManager:SetAutoStage(false)
```

#### Получение информации о стадии

```lua
local info = addon.StageManager:GetStageInfo("LEVELING")
print(info.name)      -- "Leveling"
print(info.track)     -- true

-- Получить все стадии
local stages = addon.StageManager:GetAllStages()
for id, stageInfo in pairs(stages) do
    print(id, stageInfo.name)
end
```

---

## Статистика по стадиям

### Структура данных

```lua
statsByStage = {
    LEVELING = {
        totalTime = 86400,
        totalXP = 500000,
        totalDeaths = 5,
        totalMobs = 1000,
        totalQuests = 50,
        totalStuck = 10,
        avgXpPerHour = 20000,
        levelTime = {
            [24] = 7200,
            [25] = 6800,
        },
        deathsByLevel = { ... },
        stuckByLevel = { ... },
        deathsByZone = { ... },
        stuckByZone = { ... },
        mobsByZone = { ... },
        questsByZone = { ... },
    },
    
    PROFESSIONS = {
        totalTime = 7200,
        totalStuck = 2,
        professions = {
            ["Mining"] = {
                skillUps = 50,
                timeSpent = 3600,
            },
        },
    },
    
    FARMING = {
        totalTime = 14400,
        totalGold = 500000,
        totalStuck = 5,
        avgGPH = 125,
        bestGPH = 200,
        worstGPH = 50,
        gphByZone = { ... },
        stuckByZone = { ... },
        deathsByZone = { ... },
    },
}
```

### Получение статистики

```lua
-- Получить сводку по стадии
local summary = addon.Metrics:GetStageSummary("LEVELING")
print("Total time:", summary.timeFormatted)
print("Total XP:", summary.xp)
print("Avg XP/h:", summary.xph)

-- Получить сводку по текущей стадии
local current = addon.Metrics:GetStageSummary()
```

### Вывод статистики

```
/tp status

=== TitanPerformance V7 Status ===
Stage: LEVELING (2h 30m)
XP: 50K (20K/h)
Gold: 100g (40g/h)
Mobs: 100 (40/h)
Quests: 5 | Deaths: 0 | Stuck: 1
===================================
```

---

## Интеграция с модулями

### Session

При смене стадии:
1. Текущая сессия архивируется
2. Создается новая сессия с новой стадией
3. Счетчики сбрасываются

```lua
function addon.StageManager:SetStage(newStage, force)
    -- Архивируем текущую сессию
    local session = addon.Database:GetCurrentSession()
    if session then
        addon.DailyArchive:ArchiveSession(session)
    end
    
    -- Обновляем конфиг
    addon.Database:SetConfig("currentStage", newStage)
    
    -- Создаем новую сессию
    local newSession = addon.Database:CreateNewSession()
    addon.Database:SaveCurrentSession(newSession)
end
```

### EventTracker

События записываются с текущей стадией:

```lua
addon.Database:AddEvent("death", {
    killerType = "mob",
    killerName = "Wolf"
})
-- Автоматически добавляет: stage = "LEVELING"
```

### DailyArchive

Архивация раздельная по стадиям:

```lua
-- При архивации обновляется statsByStage[session.stage]
addon.DailyArchive:ArchiveSession(session)
```

### StatusIndicator

Индикатор работает одинаково во всех стадиях, но stuck события записываются в статистику текущей стадии.

---

## Примеры использования

### Ручное переключение для фарма

```lua
-- Игрок хочет пофармить золото, переключаем вручную
addon.StageManager:SetStage("FARMING")
print("Switched to FARMING mode")

-- После фарма возвращаем авто-режим
addon.StageManager:SetAutoStage(true)
```

### Проверка прогресса профессий

```lua
local profs = addon.StageManager:GetProfessionsInfo()
for _, prof in ipairs(profs) do
    local percent = (prof.rank / prof.maxRank) * 100
    print(string.format("%s: %d/%d (%.1f%%)%s",
        prof.name,
        prof.rank,
        prof.maxRank,
        percent,
        prof.isMaxed and " [MAX]" or ""
    ))
end
```

### Отслеживание прокачки профессии

```lua
function addon.StageManager:HandleProfessionSkillUp(profName, newRank, maxRank)
    -- Записываем прогресс
    local charData = addon.Database:GetCharData()
    if not charData.character.professionProgress[profName] then
        charData.character.professionProgress[profName] = {}
    end
    
    charData.character.professionProgress[profName][newRank] = {
        timestamp = time(),
        maxRank = maxRank,
    }
    
    -- Проверяем авто-переключение
    if currentStage == "FARMING" and config.autoStage then
        if newRank < maxRank then
            self:SetStage("PROFESSIONS")
        end
    end
end
```

### Сравнение эффективности

```lua
-- Сравниваем GPH в разных зонах во время фарма
local stageStats = charData.statsByStage.FARMING
for zoneID, gph in pairs(stageStats.gphByZone) do
    print("Zone", zoneID, ":", gph, "g/h")
end

-- Находим лучшую зону
local bestZone = nil
local bestGPH = 0
for zoneID, gph in pairs(stageStats.gphByZone) do
    if gph > bestGPH then
        bestGPH = gph
        bestZone = zoneID
    end
end
print("Best farming zone:", bestZone, "with", bestGPH, "g/h")
```

---

## Рекомендации по использованию

### Когда использовать авто-режим

- **Новички:** Рекомендуется включить для автоматического отслеживания
- **Опытные игроки:** Можно отключить для ручного контроля

### Когда переключать вручную

- Переключение на фарм до максимума профессий
- Временный AFK (переключить на IDLE)
- Тестирование разных активностей

### Оптимизация фарма

1. Переключитесь на FARMING вручную
2. Пофармите в разных зонах
3. Сравните GPH через `/tp zones`
4. Выберите лучшую зону для регулярного фарма