# Подробный план тестирования TitanPerformance V7

## 1. Обзор архитектуры и тестируемости

Проект построен на архитектуре **Ports & Adapters (Hexagonal Architecture)** с четким разделением слоев:

```
┌─────────────────────────────────────────────────────────────┐
│  Внешний слой - Требует WoW                                 │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                  │
│  │ Adapters │  │ UI Layer │  │Bootstrap │                  │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘                  │
└───────┼─────────────┼─────────────┼─────────────────────────┘
        │             │             │
        └─────────────┴─────────────┘
                    │
┌───────────────────▼─────────────────────────────────────────┐
│  Внутренний слой - Тестируется без WoW                      │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  Domain Services (SessionService, StageService...)  │   │
│  └─────────────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  Ports (интерфейсы для мокирования)                 │   │
│  └─────────────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  Core (чистые функции: MetricsCalculator, Utils...) │   │
│  └─────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### Уровни тестируемости:

| Слой | Тестируемость | Требует WoW | Метод тестирования |
|------|---------------|-------------|-------------------|
| **Core** | ✅ Полная | ❌ Нет | Unit-тесты в любом Lua-окружении |
| **Ports** | ✅ Интерфейсы | ❌ Нет | Проверка контрактов |
| **Domain** | ✅ С моками | ❌ Нет | Unit + Integration с мок-адаптерами |
| **Adapters** | ⚠️ Частично | ✅ Да | Требует WoW или mock-фреймворк |
| **UI** | ⚠️ Ограниченно | ✅ Да | Визуальное тестирование в игре |
| **Integration** | ⚠️ Интеграционное | ✅ Да | End-to-end в реальной среде |

---

## 2. Unit-тесты для Core (чистые функции)

### 2.1 MetricsCalculator

**Файл:** `Core/MetricsCalculator.lua`

| Функция | Тест-кейсы | Граничные случаи |
|---------|------------|------------------|
| `CalculateGPH()` | 10000 copper / 3600s = 1 GPH | Zero time → 0, nil gold → 0 |
| `CalculateXPH()` | 3600 XP / 3600s = 3600 XPH | Zero time → 0, negative XP → 0 |
| `CalculateMPH()` | 60 mobs / 3600s = 60 MPH | Zero mobs → 0 |
| `CalculateGoldChange()` | С учетом торговых окон | Пустые окна, nil значения |
| `CalculateLevelETA()` | XP remaining / XPH | XPH = 0 → nil |

```lua
-- Пример теста
function TestCalculateGPH()
    assert(MetricsCalculator.CalculateGPH(10000, 3600) == 1)
    assert(MetricsCalculator.CalculateGPH(50000, 1800) == 10)
    assert(MetricsCalculator.CalculateGPH(10000, 0) == 0)  -- Edge case
    assert(MetricsCalculator.CalculateGPH(nil, 3600) == 0)  -- nil handling
end
```

### 2.2 SessionLogic

**Файл:** `Core/SessionLogic.lua`

| Функция | Тест-кейсы | Проверки |
|---------|------------|----------|
| `CreateNewSession()` | Создание сессии LEVELING | Все поля инициализированы |
| `ResumeSession()` | Возобновление paused сессии | status = "active", loginTime обновлен |
| `PauseSession()` | Приостановка active сессии | totalTime увеличен, status = "paused" |
| `UpdateXP()` | Добавление 500 XP | gainedXP += 500, leveledUp = false |
| `UpdateGold()` | Обновление с торговым окном | tradingWindows корректно обрабатываются |
| `AddMobKill()` | Убийство "Wolf" в зоне 1411 | mobsKilled++, zones[1411].mobs++ |
| `ShouldArchive()` | Сессия вчерашняя | true если дата != сегодня |

### 2.3 StageLogic

**Файл:** `Core/StageLogic.lua`

| Функция | Тест-кейсы | Сценарии |
|---------|------------|----------|
| `CheckAutoSwitch()` | LEVELING→PROFESSIONS при max level | playerLevel >= maxLevel |
| `AreAllProfessionsMaxed()` | Все профессии 300/300 | true, если count > 0 и все max |
| `CanSwitchToStage()` | Переключение на FARMING | Проверка валидности стадии |
| `CreateStageTransition()` | Переход LEVELING→PROFESSIONS | archiveRequired = true |

### 2.4 StuckDetector

**Файл:** `Core/StuckDetector.lua`

| Функция | Тест-кейсы | Алгоритм |
|---------|------------|----------|
| `CreateState()` | Инициализация | Все поля = 0/false |
| `UpdateVariantA()` | Движение без прогресса | isStuckA = true после 20s |
| `UpdateVariantB()` | Стояние на месте | isStuckB = true после 300s |
| `Update()` | Комбинированный алгоритм | isStuck = isStuckA or isStuckB |
| `IsStuck()` | Проверка состояния | true/false |

### 2.5 LevelLogic

**Файл:** `Core/LevelLogic.lua`

| Функция | Тест-кейсы | Проверки |
|---------|------------|----------|
| `CreateLevelStats()` | Создание для уровня 25 | Все поля = 0 |
| `UpdateLevelStats()` | Добавление дельты | Корректное суммирование |
| `CalculateLevelXPH()` | 3600 XP за 1 час | 3600 XPH |
| `GetTopZonesByTime()` | Топ 5 зон | Сортировка по убыванию |

### 2.6 ZoneLogic

**Файл:** `Core/ZoneLogic.lua`

| Функция | Тест-кейсы | Проверки |
|---------|------------|----------|
| `CreateZoneStats()` | Создание для зоны 1411 | zoneId, name установлены |
| `UpdateZoneStats()` | Добавление времени | time += delta.time |
| `CalculateZoneXPH()` | Расчет для зоны | xp / (time/3600) |
| `GetTopZones()` | Топ по метрике | Корректная сортировка |

### 2.7 HourlyLogic

**Файл:** `Core/HourlyLogic.lua`

| Функция | Тест-кейсы | Проверки |
|---------|------------|----------|
| `CreateHourlyStats()` | Создание для часа 14 | hour = 14, все поля = 0 |
| `UpdateHourlyStats()` | Добавление XP | xp += delta.xp |
| `MarkLevelUp()` | Повышение до 26 | hadLevelUp = true, levelUpTo = 26 |
| `GetActiveHours()` | Часы с time > 0 | Возвращает массив [0,1,2...] |

### 2.8 ProfessionLogic

**Файл:** `Core/ProfessionLogic.lua`

| Функция | Тест-кейсы | Проверки |
|---------|------------|----------|
| `CreateProfessionProgress()` | Создание для Mining | name = "Mining" |
| `AddMilestone()` | Добавление 75 скилла | milestones[75] создан |
| `CalculateProgressPercent()` | 150/300 = 50% | 50 |
| `CalculatePointsToNextRank()` | 150 → 225 | 75 очков |

### 2.9 Utils

**Файл:** `Core/Utils.lua`

| Функция | Тест-кейсы | Проверки |
|---------|------------|----------|
| `SafeCall()` | Успешный вызов | returns true, result |
| `DeepCopy()` | Копия вложенной таблицы | Оригинал не изменен |
| `DeepMerge()` | Рекурсивное слияние | Вложенные таблицы объединены |
| `TableCount()` | Подсчет элементов | Корректный count |

### 2.10 Formatters

**Файл:** `Core/Formatters.lua`

| Функция | Тест-кейсы | Ожидаемый результат |
|---------|------------|---------------------|
| `FormatNumber()` | 1500000 | "1.5M" |
| `FormatDuration()` | 3665 | "1h 1m 5s" |
| `FormatGold()` | 12345 | "1g 23s 45c" |
| `FormatPercent()` | 0.75 | "75.0%" |

---

## 3. Unit-тесты для Domain Services (с моками)

### 3.1 SessionService

**Файл:** `Domain/SessionService.lua`

**Зависимости для мокирования:**
- `database` → MockDatabasePort
- `wowApi` → MockWoWApiPort  
- `time` → MockTimePort
- `eventBus` → MockEventBusPort
- `logger` → MockLoggerPort

| Метод | Тест-кейс | Проверка |
|-------|-----------|----------|
| `Init()` | Новая сессия | CreateNewSession вызван, событие опубликовано |
| `Init()` | Смена дня | ArchiveSession вызван, новая сессия создана |
| `CreateNewSession()` | Создание | Корректные начальные значения |
| `ArchiveSession()` | Архивация | Daily и StageStats обновлены |
| `SwitchStage()` | Переключение | Старая архивирована, новая создана |

### 3.2 StageService

**Файл:** `Domain/StageService.lua`

| Метод | Тест-кейс | Проверка |
|-------|-----------|----------|
| `SetStage()` | LEVELING→PROFESSIONS | CanSwitchToStage проверено, событие отправлено |
| `SetStage()` | Невалидный переход | false, причина в логе |
| `CheckAutoSwitch()` | Достигнут max level | Переключение на PROFESSIONS |
| `SetAutoStage()` | Включение авто | Timer запущен |

### 3.3 StatsService

**Файл:** `Domain/StatsService.lua`

| Метод | Тест-кейс | Проверка |
|-------|-----------|----------|
| `GetSessionSummary()` | Активная сессия | Все метрики рассчитаны |
| `GetDailySummary()` | 7 дней | Агрегация корректна |
| `GetAllStagesSummary()` | Все стадии | Массив с данными |
| `GetTopZones()` | Топ 5 по времени | Сортировка корректна |

### 3.4 StuckService

**Файл:** `Domain/StuckService.lua`

| Метод | Тест-кейс | Проверка |
|-------|-----------|----------|
| `CheckStuck()` | Позиция не меняется | HandleStuckDetected вызван |
| `GetCurrentStatus()` | Все состояния | Корректный статус |
| `GetStatusColor()` | Застрял | RED color |

### 3.5 EventService

**Файл:** `Domain/EventService.lua`

| Метод | Тест-кейс | Проверка |
|-------|-----------|----------|
| `OnPlayerDead()` | Смерть игрока | AddDeath вызван |
| `OnLevelUp()` | Новый уровень | CheckAutoSwitch вызван |
| `OnQuestTurnedIn()` | Квест сдан | AddQuest вызван |

---

## 4. Интеграционные тесты

### 4.1 Поток событий

```
WoW API → EventService → SessionService → Database
                              ↓
                         EventBus → StatsPanelUI
```

| Сценарий | Шаги | Ожидаемый результат |
|----------|------|---------------------|
| Убийство моба | 1. COMBAT_LOG_EVENT<br>2. UNIT_DIED<br>3. Обновление сессии | mobsKilled +1, событие опубликовано |
| Повышение уровня | 1. PLAYER_LEVEL_UP<br>2. Обновление XP<br>3. Проверка авто-стадии | gainedXP, возможно переключение стадии |
| Смерть игрока | 1. PLAYER_DEAD<br>2. Поиск убийцы<br>3. Запись смерти | deaths +1, killer записан |
| Смена зоны | 1. ZONE_CHANGED<br>2. Обновление текущей зоны | currentZone обновлен |

### 4.2 Жизненный цикл сессии

| Этап | Действия | Проверки |
|------|----------|----------|
| Создание | Login, новая сессия | stage = LEVELING, status = active |
| Обновление | Убийство, XP, золото | Корректное накопление |
| Пауза | Logout | status = paused, totalTime сохранен |
| Возобновление | Login на следующий день | Новая сессия, старая архивирована |
| Архивация | Смена стадии | Данные в daily и stageStats |

### 4.3 Авто-переключение стадий

| Условие | Текущая | Результат |
|---------|---------|-----------|
| playerLevel >= maxLevel | LEVELING | PROFESSIONS |
| Все профессии maxed | PROFESSIONS | FARMING |
| Новая профессия изучена | FARMING | PROFESSIONS |

---

## 5. End-to-End тесты (требуют WoW)

### 5.1 Инициализация аддона

| Шаг | Действие | Проверка |
|-----|----------|----------|
| 1 | /reload | ADDON_LOADED событие |
| 2 | Login | PLAYER_LOGIN событие |
| 3 | Проверка консоли | "SessionService initializing" |
| 4 | Проверка UI | StatusIndicator отображается |

### 5.2 Slash-команды

| Команда | Ожидаемый результат |
|---------|---------------------|
| `/tp status` | Вывод текущей статистики |
| `/tp stage leveling` | Смена стадии на LEVELING |
| `/tp stage auto` | Включение авто-режима |
| `/tp stats` | Открытие панели статистики |
| `/tp help` | Список команд |

### 5.3 UI тестирование

| Элемент | Действие | Проверка |
|---------|----------|----------|
| StatsPanel | Открытие (/tp stats) | Панель видна, вкладки работают |
| StatsPanel | Переключение вкладок | Контент меняется |
| StatusIndicator | Правый клик | Скрытие/показ |
| StatusIndicator | Левый клик + drag | Перемещение |
| StatusIndicator | Цвет | Cyan = OK, Orange = Dead, Red = Stuck |

### 5.4 Детекция застревания

| Сценарий | Действие | Ожидаемый результат |
|----------|----------|---------------------|
| Застревание A | Бег в стену 20+ сек | Цвет индикатора = RED |
| Застревание B | Стояние на месте 5+ мин | Цвет индикатора = RED |
| Нормальное движение | Бег по открытой местности | Цвет индикатора = CYAN |
| Смерть | /die или убийство мобом | Цвет индикатора = ORANGE |

---

## 6. Граничные случаи и обработка ошибок

### 6.1 Граничные значения

| Компонент | Граничный случай | Обработка |
|-----------|------------------|-----------|
| MetricsCalculator | durationSeconds = 0 | Возврат 0 |
| MetricsCalculator | copper = nil | Возврат 0 |
| SessionLogic | currentXP < previousXP (level up) | leveledUp = true |
| StuckDetector | Отрицательное deltaTime | deltaTime = 0 |
| Formatters | seconds = nil | "0s" |

### 6.2 Обработка ошибок

| Сценарий | Ожидаемое поведение |
|----------|---------------------|
| Ошибка WoW API (SafeCall) | Логирование, default значение |
| Невалидная дата | "Invalid" или nil |
| Отсутствие TSM | Fallback на vendor price |
| nil session | Возврат nil/пустой таблицы |

### 6.3 Состояния гонки

| Сценарий | Проблема | Решение |
|----------|----------|---------|
| Быстрое переключение стадий | Потеря данных | Очередь операций |
| Одновременные события | Неконсистентность | pcall в обработчиках |
| Обновление во время архивации | Конфликт | Проверка статуса |

---

## 7. Мок-объекты для тестирования

### 7.1 MockDatabasePort

```lua
local MockDatabasePort = {
    data = {},
    sessions = {},
    
    GetConfig = function(self, key, default) return self.data[key] or default end,
    SetConfig = function(self, key, value) self.data[key] = value return true end,
    GetCurrentSession = function(self) return self.currentSession end,
    SaveCurrentSession = function(self, session) self.currentSession = session return true end,
    -- ... остальные методы
}
```

### 7.2 MockWoWApiPort

```lua
local MockWoWApiPort = {
    unitLevel = 25,
    unitXP = 5000,
    maxPlayerLevel = 80,
    money = 100000,
    
    GetUnitLevel = function(self) return self.unitLevel end,
    GetUnitXP = function(self) return self.unitXP end,
    GetMoney = function(self) return self.money end,
    -- ... остальные методы
}
```

### 7.3 MockTimePort

```lua
local MockTimePort = {
    timestamp = 1706822400,
    
    GetTimestamp = function(self) return self.timestamp end,
    GetDate = function(self) return "2026-02-01" end,
    AdvanceTime = function(self, seconds) self.timestamp = self.timestamp + seconds end,
}
```

### 7.4 MockEventBusPort

```lua
local MockEventBusPort = {
    subscribers = {},
    publishedEvents = {},
    
    Subscribe = function(self, event, callback) 
        self.subscribers[event] = callback
        return event .. "_1"
    end,
    Publish = function(self, event, data)
        table.insert(self.publishedEvents, {event = event, data = data})
        return 1
    end,
    GetPublishedEvents = function(self) return self.publishedEvents end,
}
```

---

## 8. Последовательность тестирования

### Фаза 1: Unit-тесты Core (без WoW)
1. MetricsCalculator
2. SessionLogic
3. StageLogic
4. StuckDetector
5. LevelLogic
6. ZoneLogic
7. HourlyLogic
8. ProfessionLogic
9. Utils
10. Formatters

### Фаза 2: Unit-тесты Domain (с моками)
1. SessionService
2. StageService
3. StatsService
4. StuckService
5. EventService

### Фаза 3: Интеграционные тесты (с моками)
1. Поток событий
2. Жизненный цикл сессии
3. Авто-переключение стадий

### Фаза 4: End-to-End (в WoW)
1. Инициализация аддона
2. Slash-команды
3. UI элементы
4. Детекция застревания
5. Длительные сессии (1+ час)

### Фаза 5: Нагрузочное тестирование
1. Быстрые события (100+ в секунду)
2. Долгосрочное хранение (60+ дней данных)
3. Множественные переключения стадий

---

## 9. Критерии приемки

### Функциональные
- [ ] Все Unit-тесты Core проходят
- [ ] Все Unit-тесты Domain с моками проходят
- [ ] Интеграционные тесты проходят
- [ ] End-to-end сценарии работают в игре

### Нефункциональные
- [ ] Нет ошибок в консоли при нормальной работе
- [ ] Время отклика UI < 100ms
- [ ] Потребление памяти стабильно (нет утечек)
- [ ] Корректная работа при /reload

### Покрытие кода
- [ ] Core: > 90%
- [ ] Domain: > 80%
- [ ] Adapters: > 60%
- [ ] UI: > 50% (ручное тестирование)

---

## 10. Инструменты тестирования

### Для Lua (без WoW)
- **LuaUnit** или **busted** - фреймворки для тестирования
- **luacov** - покрытие кода
- **lua-check** - статический анализ

### Для WoW
- **/console scriptErrors 1** - показ ошибок скриптов
- **/tp events** - просмотр событий
- **BugSack + BugGrabber** - отлов ошибок

### Ручное тестирование
- Макросы для симуляции событий
- Тестовые персонажи разных уровней
- Разные зоны и сценарии

---

## 11. Практическое тестирование в игре

### 11.1 Чек-лист перед релизом

#### Базовая функциональность
- [ ] Аддон загружается без ошибок
- [ ] Статус индикатор отображается
- [ ] Slash-команды работают
- [ ] Панель статистики открывается

#### Трекинг активности
- [ ] Убийство моба увеличивает счетчик
- [ ] Получение XP записывается
- [ ] Изменение золота отслеживается
- [ ] Смерть игрока записывается
- [ ] Квесты отслеживаются

#### Стадии
- [ ] Авто-переключение на PROFESSIONS при max level
- [ ] Ручное переключение стадий работает
- [ ] Архивация при смене стадии

#### Детекция застревания
- [ ] Цвет меняется на красный при застревании
- [ ] Цвет меняется на оранжевый при смерти
- [ ] Цвет возвращается к голубому при нормальном движении

#### Сохранение данных
- [ ] Данные сохраняются при /reload
- [ ] Данные сохраняются при logout
- [ ] Архивация работает при смене дня

### 11.2 Тестовые сценарии

#### Сценарий 1: Полный цикл фарма (30 мин)
1. Зайти в игру
2. Убить 20+ мобов
3. Получить XP
4. Собрать лут
5. Проверить статистику (/tp stats)
6. Ожидаемый результат: все метрики корректны

#### Сценарий 2: Смена зоны
1. Находиться в зоне A 5 минут
2. Перейти в зону B
3. Убить мобов в зоне B
4. Проверить статистику по зонам
5. Ожидаемый результат: данные разделены по зонам

#### Сценарий 3: Повышение уровня
1. Накопить XP до повышения
2. Получить level up
3. Проверить авто-переключение стадии
4. Ожидаемый результат: стадия переключена, данные архивированы

#### Сценарий 4: Долгая сессия
1. Играть 2+ часа
2. Проверить почасовую статистику
3. Проверить использование памяти
4. Ожидаемый результат: стабильная работа, нет утечек

---

Этот план обеспечивает полное покрытие функциональности TitanPerformance V7 с учетом архитектуры Ports & Adapters и разделения на тестируемые слои.
