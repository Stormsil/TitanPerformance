# TitanPerformance V7 - Рефакторинг (Clean Architecture)

## Обзор проекта

**TitanPerformance V7** — это аддон для World of Warcraft, полностью переработанный с использованием принципов **Clean Architecture** (Чистой архитектуры). Новая версия обеспечивает:

- **Тестируемость** — бизнес-логика отделена от WoW API
- **Прозрачность** — явные зависимости через конструкторы
- **Гибкость** — легко заменять реализации (моки, разные хранилища)
- **Поддерживаемость** — четкое разделение ответственности

## Новая структура архитектуры

```
TitanPerformance/
├── Core/                          # Чистые функции (без побочных эффектов)
│   ├── Constants.lua              # Все константы
│   ├── Utils.lua                  # Утилиты
│   ├── Formatters.lua             # Форматирование
│   ├── MetricsCalculator.lua      # Расчет метрик
│   ├── SessionLogic.lua           # Логика сессий
│   ├── StageLogic.lua             # Логика стадий
│   └── StuckDetector.lua          # Детекция застревания
│
├── Ports/                         # Интерфейсы (контракты)
│   ├── DatabasePort.lua           # Интерфейс хранилища
│   ├── WoWApiPort.lua             # Интерфейс WoW API
│   ├── TimePort.lua               # Интерфейс времени
│   ├── EventBusPort.lua           # Интерфейс шины событий
│   └── LoggerPort.lua             # Интерфейс логирования
│
├── Adapters/                      # Реализации портов
│   ├── SavedVariablesAdapter.lua  # Хранение в SavedVariables
│   ├── WoWApiAdapter.lua          # Реальные вызовы WoW API
│   ├── SystemTimeAdapter.lua      # Системное время
│   ├── PrintLoggerAdapter.lua     # Логирование через print
│   └── EventBusAdapter.lua        # Шина событий
│
├── Domain/                        # Сервисы (бизнес-логика)
│   ├── SessionService.lua         # Управление сессиями
│   ├── StageService.lua           # Управление стадиями
│   ├── EventService.lua           # Обработка событий
│   ├── StuckService.lua           # Детекция застревания
│   └── StatsService.lua           # Статистика
│
├── UI/                            # Пользовательский интерфейс
│   ├── StatsPanelUI.lua           # Панель статистики
│   ├── StatusIndicatorUI.lua      # Индикатор статуса
│   └── SlashCommandsUI.lua        # Команды чата
│
├── Integration/                   # Сборка приложения
│   └── Bootstrap.lua              # Инициализация и wiring
│
└── TitanPerformance.lua           # Оригинальный модуль (обратная совместимость)
```

## Описание слоев

### 1. Core Layer (Чистые функции)

**Назначение:** Бизнес-логика без побочных эффектов.

**Принципы:**
- Не использует WoW API
- Не обращается к глобальным переменным
- Результат зависит только от входных параметров
- Можно тестировать без запущенного WoW

**Пример:**
```lua
local MetricsCalculator = require("Core.MetricsCalculator")

-- Чистая функция - всегда возвращает одинаковый результат для одних входных данных
local gph = MetricsCalculator.CalculateGPH(10000, 3600)  -- 1 золото/час
```

### 2. Ports Layer (Интерфейсы)

**Назначение:** Определение контрактов для внешних зависимостей.

**Принципы:**
- Только сигнатуры методов
- Нет реализации
- Позволяют подменять реализации

**Пример:**
```lua
-- DatabasePort определяет контракт, но не реализацию
function DatabasePort:GetCurrentSession()  -- interface
    error("Method GetCurrentSession must be implemented")
end
```

### 3. Adapters Layer (Адаптеры)

**Назначение:** Реализация портов для конкретных технологий.

**Принципы:**
- Единственное место с прямыми вызовами WoW API
- Реализация интерфейсов из Ports/
- Можно заменить для тестирования

**Пример:**
```lua
-- WoWApiAdapter реализует WoWApiPort
function WoWApiAdapter:GetUnitLevel(unit)
    local success, result = pcall(UnitLevel, unit)
    return success and result or 1
end
```

### 4. Domain Layer (Сервисы)

**Назначение:** Координация бизнес-логики и управление состоянием.

**Принципы:**
- Зависят от портов, не от конкретных реализаций
- Используют Core для вычислений
- Публикуют события через EventBus

**Пример:**
```lua
function SessionService:CreateNewSession(stage)
    -- Используем Core для создания сессии
    local session = SessionLogic.CreateNewSession(
        stage,
        self.time:GetTimestamp(),
        self:GetPlayerData()
    )
    
    -- Сохраняем через порт
    self.db:SaveCurrentSession(session)
    
    -- Публикуем событие
    self.eventBus:Publish("SESSION_STARTED", { stage = stage })
    
    return session
end
```

### 5. UI Layer (Интерфейс)

**Назначение:** Отображение данных и обработка ввода.

**Принципы:**
- Только отображение, нет бизнес-логики
- Получают данные из Domain сервисов
- Не зависят от Adapters напрямую

**Пример:**
```lua
function StatsPanelUI:UpdateDisplay()
    -- Получаем данные из сервиса
    local summary = self.statsService:GetSessionSummary()
    
    -- Отображаем
    self.xpText:SetText("XP: " .. Formatters.FormatNumber(summary.xp))
end
```

### 6. Integration Layer (Сборка)

**Назначение:** Создание и связывание всех компонентов.

**Принципы:**
- Единственное место создания объектов
- Явное связывание зависимостей
- Управление жизненным циклом

**Пример:**
```lua
function Bootstrap:CreateServices()
    self.services.session = SessionService.New({
        database = self.adapters.database,  -- Зависимость от порта
        wowApi = self.adapters.wowApi,
        time = self.adapters.time,
        eventBus = self.adapters.eventBus,
        logger = self.adapters.logger,
    })
end
```

## Быстрый старт

### Использование Bootstrap

Bootstrap автоматически инициализирует все компоненты:

```lua
-- Integration/Bootstrap.lua запускается автоматически
-- При загрузке аддона:
-- 1. Создаются адаптеры
-- 2. Создаются сервисы
-- 3. Создается UI
-- 4. Все компоненты инициализируются
```

### Доступ к компонентам из консоли

```lua
-- Получить сервис
local session = TitanPerformanceV7.GetService("session")
local stage = TitanPerformanceV7.GetService("stage")
local stats = TitanPerformanceV7.GetService("stats")

-- Получить адаптер
local db = TitanPerformanceV7.GetAdapter("database")
local logger = TitanPerformanceV7.GetAdapter("logger")

-- Получить UI
local statsPanel = TitanPerformanceV7.GetUI("statsPanel")

-- Использовать
print("Current GPH:", stats:GetSessionSummary().gph)
logger:SetLevel("DEBUG")
```

### Команды чата

```
/tp status          -- Показать текущий статус
/tp stats           -- Открыть панель статистики
/tp stage           -- Управление стадиями
/tp daily           -- Дневная статистика
/tp events          -- Журнал событий
/tp levels          -- Статистика по уровням (NEW V7)
/tp zones           -- Статистика по зонам (NEW V7)
/tp hourly          -- Почасовая статистика (NEW V7)
/tp professions     -- Статистика профессий (NEW V7)
/tp mobs            -- Статистика по мобам (NEW V7)
/tp played          -- /played статистика (NEW V7)
/tp stuck           -- Проверить stuck статус
/tp indicator       -- Управление индикатором
/tp reset           -- Сброс данных
/tp help            -- Список всех команд
```

## Восстановленный функционал V7

В V7 restoration восстановлены и расширены следующие функции:

### Детальная статистика

- **levelStats** — Статистика по каждому уровню (время, XP, мобы, смерти)
- **zoneStats** — Статистика по зонам с подзонами
- **professionProgress** — Отслеживание прогресса профессий с milestones
- **hourly** — Почасовая статистика (0-23)
- **played** — Отслеживание /played времени

### Новые Core модули

```
Core/
  ├── LevelLogic.lua        -- Статистика уровней
  ├── ZoneLogic.lua         -- Статистика зон и подзон
  ├── ProfessionLogic.lua   -- Прогресс профессий
  └── HourlyLogic.lua       -- Почасовая статистика
```

### Расширенная панель статистики

8 вкладок вместо 5:
1. **General** — Общая статистика
2. **Levels** — Статистика по уровням
3. **Zones** — Статистика по зонам и подзонам
4. **Hourly** — Почасовая статистика
5. **Professions** — Прогресс профессий
6. **Mobs** — Статистика по мобам
7. **Daily** — Дневная статистика
8. **Events** — Журнал событий

### TSM интеграция

Автоматический расчет стоимости добычи:
- Использует TSM API если доступен
- Fallback на цену торговца
- Поддержка DBMinBuyout, DBMarket, DBHistorical

### Новые методы API

```lua
-- Статистика уровней
stats:GetLevelStats(level)
stats:GetAllLevelStats()

-- Статистика зон
stats:GetDetailedZoneStats(zoneId)
stats:GetSubZoneStats(zoneId, subZoneName)

-- Профессии
stats:GetProfessionProgress(professionName)
stats:GetAllProfessionProgress()

-- Почасовая статистика
stats:GetHourlyStats(dateKey, hour)
stats:GetAllHourlyStats(dateKey)

-- /played
stats:GetPlayedStats()

-- TSM цены
tsmPrice:GetItemPrice(itemLink)
```

## Ссылки на документацию

- [ARCHITECTURE.md](ARCHITECTURE.md) — Детальная архитектурная документация
- [API.md](API.md) — Документация по API всех слоев
- [PORTS.md](PORTS.md) — Подробное описание всех портов
- [DATA_STRUCTURE.md](DATA_STRUCTURE.md) — Структура данных
- [EVENTS.md](EVENTS.md) — Система событий и EventBus
- [NEW_FEATURES.md](NEW_FEATURES.md) — Новые функции V7 restoration
- [MIGRATION_GUIDE.md](MIGRATION_GUIDE.md) — Руководство по миграции V6 → V7
- [TESTING.md](TESTING.md) — Руководство по тестированию
- [MIGRATION.md](MIGRATION.md) — Миграция со старой архитектуры
- [DEVELOPMENT.md](DEVELOPMENT.md) — Руководство для разработчиков

## Преимущества новой архитектуры

| Аспект | Старая архитектура | Новая архитектура |
|--------|-------------------|-------------------|
| Зависимости | Неявные через `addon.X` | Явные через конструктор |
| WoW API | Разбросано по коду | Только в WoWApiAdapter |
| Тестирование | Невозможно без WoW | Core тестируется без WoW |
| Побочные эффекты | Везде | Только в Adapters |
| Связанность | Высокая | Низкая |
| Подмена реализаций | Сложно | Легко через порты |
| Детальная статистика | Ограниченная | Полная (уровни, зоны, профессии) |
| Почасовая статистика | Нет | Да |
| TSM интеграция | Нет | Да |
| Подзоны | Нет | Да |

## Требования

- World of Warcraft (Retail/Classic/Classic Era)
- Titan Panel (обязательная зависимость)
- Опционально: TSM (TradeSkillMaster) для цен

## Миграция с V6

Если вы использовали V6, см. [MIGRATION_GUIDE.md](MIGRATION_GUIDE.md) для подробной инструкции по миграции.

## Лицензия

TitanPerformance V7 разрабатывается командой Titan Panel Development Team.

## Версия

Текущая версия: **V7.0 Restoration**

### Что нового в V7 Restoration

- ✅ Восстановлена детальная статистика по уровням
- ✅ Восстановлена статистика по зонам с подзонами
- ✅ Восстановлен прогресс профессий с milestones
- ✅ Добавлена почасовая статистика (0-23)
- ✅ Добавлена статистика /played
- ✅ Добавлена TSM интеграция для цен
- ✅ Расширена панель статистики до 8 вкладок
- ✅ 4 новых Core модуля для расширенной статистики
- ✅ Новые команды: `/tp hourly`, `/tp professions`, `/tp mobs`, `/tp played`
