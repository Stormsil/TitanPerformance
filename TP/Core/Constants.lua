--[[
    ============================================================================
    Core/Constants.lua - Константы аддона
    ============================================================================
    
    Все константы в одном месте для легкого изменения и тестирования.
    Чистые данные - нет побочных эффектов.
    ============================================================================
]]

local Constants = {}

-- ============================================================================
-- ВЕРСИИ
-- ============================================================================

Constants.VERSION = {
    DB = 7,                    -- Версия базы данных
    ADDON = "7.0.0",          -- Версия аддона
}

-- ============================================================================
-- СТАДИИ ИГРЫ
-- ============================================================================

Constants.STAGES = {
    IDLE = {
        id = "IDLE",
        name = "Idle",
        track = false,
        metrics = {},
    },
    LEVELING = {
        id = "LEVELING",
        name = "Leveling",
        track = true,
        metrics = { "xp", "levels", "mobs", "deaths", "quests", "time", "stuck" },
    },
    PROFESSIONS = {
        id = "PROFESSIONS",
        name = "Professions",
        track = true,
        metrics = { "professionPoints", "time", "materials", "stuck" },
    },
    FARMING = {
        id = "FARMING",
        name = "Farming",
        track = true,
        metrics = { "gold", "lootValue", "gph", "mobs", "time", "stuck" },
    },
}

-- Список всех стадий для итерации
Constants.STAGE_LIST = { "IDLE", "LEVELING", "PROFESSIONS", "FARMING" }

-- ============================================================================
-- ИГРОВЫЕ КОНСТАНТЫ
-- ============================================================================

Constants.GAME = {
    MAX_LEVEL_DEFAULT = 80,           -- Максимальный уровень по умолчанию
    COPPER_PER_SILVER = 100,          -- Меди в серебре
    COPPER_PER_GOLD = 10000,          -- Меди в золоте
    SILVER_PER_GOLD = 100,            -- Серебра в золоте
    SECONDS_PER_HOUR = 3600,          -- Секунд в часе
    SECONDS_PER_DAY = 86400,          -- Секунд в сутках
}

-- ============================================================================
-- ПРОФЕССИИ
-- ============================================================================

Constants.PROFESSIONS = {
    MAIN = {
        -- Собирательские
        ["Mining"] = true,
        ["Herbalism"] = true,
        ["Skinning"] = true,
        -- Крафтовые
        ["Alchemy"] = true,
        ["Blacksmithing"] = true,
        ["Enchanting"] = true,
        ["Engineering"] = true,
        ["Inscription"] = true,
        ["Jewelcrafting"] = true,
        ["Leatherworking"] = true,
        ["Tailoring"] = true,
    },
    MAX_SKILL = {
        CLASSIC = 300,
        TBC = 375,
        WOTLK = 450,
        CATA = 525,
        MOP = 600,
        WOD = 700,
        LEGION = 800,
        BFA = 175,
        SHADOWLANDS = 150,
        DRAGONFLIGHT = 100,
        TWW = 300,
    }
}

-- ============================================================================
-- ИНТЕРВАЛЫ И ТАЙМИНГИ
-- ============================================================================

Constants.INTERVALS = {
    -- Обновление данных
    SESSION_UPDATE = 5,               -- Обновление сессии (сек)
    STATS_PANEL_UPDATE = 5,           -- Обновление панели статистики (сек)
    STATUS_REPORT = 120,              -- Отчет о статусе (сек)
    STUCK_CHECK = 1,                  -- Проверка застревания (сек)
    AUTO_DETECT = 10,                 -- Авто-определение стадии (сек)
    
    -- Пороги застревания
    STUCK_A_TIME = 20,                -- Время для детекции A (сек)
    STUCK_A_DISTANCE = 0.016,         -- Минимальное движение для детекции A
    STUCK_B_TIME = 300,               -- Время для детекции B (сек) - 5 минут
    
    -- История
    DAMAGE_HISTORY = 30,              -- Время хранения истории урона (сек)
    MAX_EVENTS = 1000,                -- Максимальное количество событий
}

-- ============================================================================
-- ДАННЫЕ
-- ============================================================================

Constants.DATA = {
    CLEANUP_DAYS = 60,                -- Дней для хранения данных
    DEFAULT_KEEP_DAYS = 60,           -- По умолчанию хранить 60 дней
}

-- ============================================================================
-- UI
-- ============================================================================

Constants.UI = {
    STATS_PANEL = {
        WIDTH = 500,
        HEIGHT = 400,
        TAB_WIDTH = 80,
        TAB_HEIGHT = 25,
    },
    STATUS_INDICATOR = {
        SIZE = 32,
        LIGHT_SIZE = 24,
    },
}

-- ============================================================================
-- ЦВЕТА (для UI)
-- ============================================================================

Constants.COLORS = {
    -- WoW цвета
    GREEN = "|cff00ff00",
    RED = "|cffff0000",
    YELLOW = "|cffffff00",
    MAGENTA = "|cffff00ff",
    GRAY = "|cff888888",
    RESET = "|r",
    
    -- RGB для StatusIndicator
    STATUS = {
        CYAN = { r = 0, g = 0.7, b = 1 },      -- Нормальный
        ORANGE = { r = 1, g = 0.5, b = 0 },    -- Мертв/Призрак
        RED = { r = 1, g = 0, b = 0 },         -- Застрял
    }
}

-- ============================================================================
-- СОБЫТИЯ
-- ============================================================================

Constants.EVENTS = {
    -- Системные
    ADDON_LOADED = "ADDON_LOADED",
    PLAYER_LOGIN = "PLAYER_LOGIN",
    PLAYER_LOGOUT = "PLAYER_LOGOUT",
    
    -- Игровые
    PLAYER_DEAD = "PLAYER_DEAD",
    UNIT_DIED = "UNIT_DIED",
    QUEST_TURNED_IN = "QUEST_TURNED_IN",
    CHAT_MSG_LOOT = "CHAT_MSG_LOOT",
    CHAT_MSG_MONEY = "CHAT_MSG_MONEY",
    CHAT_MSG_SKILL = "CHAT_MSG_SKILL",
    ZONE_CHANGED = "ZONE_CHANGED",
    PLAYER_LEVEL_UP = "PLAYER_LEVEL_UP",
    COMBAT_LOG_EVENT_UNFILTERED = "COMBAT_LOG_EVENT_UNFILTERED",
    
    -- Кастомные (внутренние)
    SESSION_STARTED = "SESSION_STARTED",
    SESSION_PAUSED = "SESSION_PAUSED",
    SESSION_RESUMED = "SESSION_RESUMED",
    STAGE_CHANGED = "STAGE_CHANGED",
    STUCK_DETECTED = "STUCK_DETECTED",
    DEATH_RECORDED = "DEATH_RECORDED",
    MOB_KILLED = "MOB_KILLED",
    QUEST_COMPLETED = "QUEST_COMPLETED",
    LOOT_RECEIVED = "LOOT_RECEIVED",
    GOLD_CHANGED = "GOLD_CHANGED",
    SKILL_INCREASED = "SKILL_INCREASED",
}

-- ============================================================================
-- ТИПЫ СОБЫТИЙ ДЛЯ ЖУРНАЛА
-- ============================================================================

Constants.EVENT_TYPES = {
    DEATH = "death",
    MOB_KILL = "mob_kill",
    QUEST = "quest",
    LOOT = "loot",
    LEVEL_UP = "level_up",
    SKILL_UP = "skill_up",
    STUCK = "stuck",
    STAGE_CHANGE = "stage_change",
}

-- ============================================================================
-- ФОРМАТЫ ДАТ
-- ============================================================================

Constants.DATE_FORMATS = {
    ISO = "%Y-%m-%d",                 -- 2026-02-01
    ISO_DATETIME = "%Y-%m-%d %H:%M:%S",
    TIME = "%H:%M:%S",
    COMPACT = "%Y%m%d",
}

-- ============================================================================
-- ПОРОГОВЫЕ ЗНАЧЕНИЯ
-- ============================================================================

Constants.THRESHOLDS = {
    FPS = {
        Values = { 20, 30 },
        Colors = { "RED", "NORMAL", "GREEN" },
    },
    LATENCY = {
        Values = { 300, 600 },
        Colors = { "GREEN", "NORMAL", "RED" },
    },
    MEMORY_RATE = {
        Values = { 1, 2 },
        Colors = { "GREEN", "NORMAL", "RED" },
    },
}

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ДЛЯ КОНСТАНТ
-- ============================================================================

--- Проверяет, является ли стадия валидной
--- @param stage string идентификатор стадии
--- @return boolean true если стадия валидна
function Constants.IsValidStage(stage)
    return Constants.STAGES[stage] ~= nil
end

--- Получает список метрик для стадии
--- @param stage string идентификатор стадии
--- @return table массив метрик
function Constants.GetStageMetrics(stage)
    local stageData = Constants.STAGES[stage]
    return stageData and stageData.metrics or {}
end

--- Проверяет, отслеживается ли стадия
--- @param stage string идентификатор стадии
--- @return boolean true если стадия отслеживается
function Constants.IsStageTracked(stage)
    local stageData = Constants.STAGES[stage]
    return stageData and stageData.track or false
end

--- Проверяет, является ли профессия основной
--- @param professionName string название профессии
--- @return boolean true если профессия основная
function Constants.IsMainProfession(professionName)
    return Constants.PROFESSIONS.MAIN[professionName] or false
end

--- Конвертирует медь в золото
--- @param copper number количество меди
--- @return number золото (с дробной частью)
function Constants.CopperToGold(copper)
    return (copper or 0) / Constants.GAME.COPPER_PER_GOLD
end

--- Конвертирует золото в медь
--- @param gold number количество золота
--- @return number медь
function Constants.GoldToCopper(gold)
    return (gold or 0) * Constants.GAME.COPPER_PER_GOLD
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_Core_Constants = Constants

return Constants
