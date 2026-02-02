# План реализации TitanPerformance V7 (Architecture "Black Box")

## 1. Обзор задачи

### 1.1 Цель
Перенос логики агрегации, хранения истории и управления сессиями внутрь аддона. Превращение аддона в автономный "Черный Ящик", который сохраняет все данные на диск.

### 1.2 Новая парадигма
- **Аддон (Master of Data):** Сам считает время, сессии, золото, опыт. Хранит историю (Log) внутри файла `SavedVariables`
- **Pixel Bridge (Real-Time):** Передает только мгновенные статусы для реакции бота (Застрял, Мертв, Бой) и текущие "счетчики" для оверлея
- **Sync Agent (Offline):** Отдельный скрипт парсит файл `WTF/.../TitanPerformance.lua`, извлекает оттуда готовую историю сессий и заливает в БД

---

## 2. Анализ текущего состояния

### 2.1 Текущий TitanPerformance.lua
- Стандартный аддон для Titan Panel, отображает FPS, Latency, Memory
- Имеет Pixel Bridge V6 для передачи данных через цветные пиксели
- **Отсутствует:** SavedVariables, учет сессий, история фарма, золото/XP за сессию

### 2.2 KiwiFarm (референс)
- Отличный пример работы с `SavedVariables: KiwiFarmDB`
- Структура: `root -> server -> config -> session/total/daily/zone`
- Паттерн: `InitDB()`, `CreateDB()`, `AddDB()` для работы с данными
- Сессии: startTime, duration, накопление статистики
- История: daily (по дням), zone (по зонам), total (всего)

---

## 3. Структура данных (TitanPerfDB)

```lua
TitanPerfDB = {
    -- Глобальные настройки
    config = {
        version = 7,
        autoStartSession = true,
        autoFinishOnLogout = false,
    },

    -- Данные по персонажам (Key = "Name - Realm")
    ["BotName - RealmName"] = {
        -- ТЕКУЩАЯ АКТИВНАЯ СЕССИЯ (State)
        currentSession = {
            status = "active",      -- active | paused
            startTime = 1710000000, -- UNIX timestamp первого старта
            totalTime = 3600,       -- Накопленное время (секунды) до текущего входа
            
            -- Снапшоты на начало сессии (Anchor Points)
            startXP = 150000,
            startGold = 5000000, -- В меди
            
            -- Накопленное (Cache)
            gainedXP = 5000,
            gainedGold = 1200,
            lootedValue = 5000,
            deaths = 2
        },

        -- ИСТОРИЯ (Архив)
        -- Сюда данные попадают после команды "Reset Session" или раз в день
        history = {
            [1] = {
                date = "2026-01-31",
                duration = 18000, -- 5 часов
                xp = 500000,
                gold = 15000,
                lootVal = 45000,
                deaths = 5
            },
            -- ...
        }
    }
}
```

---

## 4. Компоненты реализации

### 4.1 Изменения в .toc файле
```
## SavedVariables: TitanPerfDB
```

### 4.2 Модули для добавления

#### Модуль 1: Database Manager
- Инициализация `TitanPerfDB` при `ADDON_LOADED`
- Создание структуры данных для текущего персонажа
- Миграция данных при обновлении версии

#### Модуль 2: Session Manager
- **PLAYER_LOGIN:**
  - Проверка `currentSession`
  - Resume mode: запомнить `LoginTime = time()`
  - New mode: создать новую сессию, зафиксировать `startXP`, `startGold`
  
- **OnUpdate (1 сек):**
  - `SessionDuration = currentSession.totalTime + (time() - LoginTime)`
  - `CurrentGainedGold = GetMoney() - currentSession.startGold`
  - `CurrentGainedXP = UnitXP("player") - currentSession.startXP`
  
- **PLAYER_LOGOUT:**
  - Вычислить дельту времени: `delta = time() - LoginTime`
  - Добавить к общему: `currentSession.totalTime += delta`
  - Сохранить накопленные `gainedXP`, `gainedGold`

#### Модуль 3: Pixel Bridge V7
Изменения в текущем Pixel Bridge:
- **Блок 4 (Золото):** Передавать `currentSession.gainedGold` (нафармлено за сессию), а не всего голды
- **Блок 5 (Лут):** Передавать `currentSession.lootedValue`
- Добавить новые блоки при необходимости

#### Модуль 4: Slash Commands
```lua
/tp reset      -- Сброс сессии (перенос в history, создание новой)
/tp status     -- Показать текущую статистику
/tp history    -- Показать историю сессий
```

#### Модуль 5: Event Tracker
- `CHAT_MSG_LOOT` - отслеживание лута с ценами (TSM/vendor)
- `PLAYER_DEAD` - счетчик смертей
- `CHAT_MSG_MONEY` - подбор золота с земли
- `QUEST_TURNED_IN` - награды за квесты

---

## 5. Логика сессии (State Machine)

```mermaid
stateDiagram-v2
    [*] --> NoSession : First Login
    [*] --> ActiveSession : Has currentSession
    
    NoSession --> SessionRunning : Create New Session
    ActiveSession --> SessionRunning : Resume (LoginTime = now)
    
    SessionRunning --> SessionPaused : /tp stop OR Logout
    SessionPaused --> SessionRunning : /tp start OR Login
    
    SessionPaused --> SessionArchived : /tp reset
    SessionRunning --> SessionArchived : /tp reset
    
    SessionArchived --> NoSession : Create New Session
```

---

## 6. Преимущества V7

1. **Устойчивость к релогам:** Статистика "Голд в час" и "Время сессии" будет идеально точной
2. **Офлайн-аналитика:** Можно выключить бота, забрать файл `SavedVariables` и построить отчет
3. **Простота сканера:** Сканер видит готовые данные, не нужно считать дельты

---

## 7. План внедрения

### Этап 1: Базовая структура
1. Обновить `.toc` - добавить `SavedVariables: TitanPerfDB`
2. Создать модуль инициализации БД
3. Реализовать создание/восстановление сессии при логине

### Этап 2: Сессионный трекер
1. Реализовать подсчет времени сессии
2. Реализовать подсчет золота (gainedGold)
3. Реализовать подсчет XP (gainedXP)
4. Реализовать сохранение при логауте

### Этап 3: Pixel Bridge V7
1. Модифицировать Block 4 - передавать gainedGold вместо total gold
2. Модифицировать Block 5 - передавать lootedValue
3. Добавить debug-вывод для проверки

### Этап 4: История и команды
1. Реализовать архивацию сессии в history
2. Добавить slash commands (/tp reset, /tp status)
3. Добавить отображение статистики в tooltip

### Этап 5: Тестирование
1. Тест релогов (сохранение/восстановление)
2. Тест сброса сессии
3. Тест Pixel Bridge (правильность передаваемых значений)

---

## 8. Вопросы для уточнения

1. **Сохранение истории:**
   - Как часто архивировать сессию? (только по /tp reset или автоматически?)
   - Нужно ли ограничивать размер history?

2. **Pixel Bridge:**
   - Нужно ли добавлять новые блоки для передачи gainedXP, sessionDuration?
   - Какие именно данные нужны сканеру в реальном времени?

3. **TSM интеграция:**
   - Использовать такую же логику ценообразования как в KiwiFarm?
   - Какие источники цен приоритетны? (DBMarket, VendorSell, etc.)

4. **UI:**
   - Нужно ли добавлять отдельное окно статистики или достаточно tooltip?
   - Нужен ли индикатор активной сессии на панели Titan?

5. **Совместимость:**
   - Какие версии WoW должны поддерживаться? (Retail, Classic, etc.)
   - Нужно ли сохранять обратную совместимость с V6?
