--[[
    ============================================================================
    MockWoWApiPort - Мок для WoWApiPort
    ============================================================================
    
    Используется для тестирования Domain Services без клиента WoW.
    Позволяет симулировать различные игровые ситуации.
    ============================================================================
]]

local MockWoWApiPort = {}
MockWoWApiPort.__index = MockWoWApiPort

--- Создает новый мок WoWApiPort
function MockWoWApiPort.New()
    local self = setmetatable({}, MockWoWApiPort)
    
    -- Значения по умолчанию
    self.unitName = "TestPlayer"
    self.realmName = "TestRealm"
    self.unitLevel = 25
    self.unitXP = 5000
    self.unitXPMax = 10000
    self.maxPlayerLevel = 80
    self.money = 100000  -- 10 gold in copper
    self.isDead = false
    self.isGhost = false
    self.inCombat = false
    self.unitGUID = "Player-1234-567890AB"
    
    -- Позиция
    self.mapId = 1411
    self.posX = 0.5
    self.posY = 0.5
    self.unitSpeed = 0
    
    -- Профессии
    self.professions = {}
    
    -- Зона
    self.zoneText = "Durotar"
    self.subZoneText = "Valley of Trials"
    self.realZoneText = "Durotar"
    
    return self
end

-- ============================================================================
-- ИНФОРМАЦИЯ О ПЕРСОНАЖЕ
-- ============================================================================

function MockWoWApiPort:GetUnitName(unit)
    return self.unitName
end

function MockWoWApiPort:GetRealmName()
    return self.realmName
end

function MockWoWApiPort:GetUnitLevel(unit)
    return self.unitLevel
end

function MockWoWApiPort:GetUnitXP(unit)
    return self.unitXP
end

function MockWoWApiPort:GetUnitXPMax(unit)
    return self.unitXPMax
end

function MockWoWApiPort:GetMaxPlayerLevel()
    return self.maxPlayerLevel
end

function MockWoWApiPort:IsUnitDeadOrGhost(unit)
    return self.isDead
end

function MockWoWApiPort:IsUnitGhost(unit)
    return self.isGhost
end

function MockWoWApiPort:IsUnitInCombat(unit)
    return self.inCombat
end

function MockWoWApiPort:GetUnitGUID(unit)
    return self.unitGUID
end

-- ============================================================================
-- ВАЛЮТА
-- ============================================================================

function MockWoWApiPort:GetMoney()
    return self.money
end

-- ============================================================================
-- ПОЗИЦИЯ И ПЕРЕДВИЖЕНИЕ
-- ============================================================================

function MockWoWApiPort:GetBestMapForUnit(unit)
    return self.mapId
end

function MockWoWApiPort:GetPlayerMapPosition(mapId, unit)
    -- Возвращаем объект с методом GetXY как в WoW API
    return {
        GetXY = function()
            return self.posX, self.posY
        end
    }
end

function MockWoWApiPort:GetUnitSpeed(unit)
    return self.unitSpeed
end

-- ============================================================================
-- ЗОНА
-- ============================================================================

function MockWoWApiPort:GetZoneText()
    return self.zoneText
end

function MockWoWApiPort:GetSubZoneText()
    return self.subZoneText
end

function MockWoWApiPort:GetRealZoneText()
    return self.realZoneText
end

-- ============================================================================
-- ПРОФЕССИИ
-- ============================================================================

function MockWoWApiPort:GetProfessions()
    return self.professions
end

function MockWoWApiPort:GetProfessionInfo(profession)
    return self.professions[profession] or { skill = 0, maxSkill = 0 }
end

-- ============================================================================
-- ВРЕМЯ
-- ============================================================================

function MockWoWApiPort:GetTime()
    return os.time()
end

-- ============================================================================
-- ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ ТЕСТОВ
-- ============================================================================

--- Устанавливает уровень персонажа
function MockWoWApiPort:SetUnitLevel(level)
    self.unitLevel = level
end

--- Устанавливает XP
function MockWoWApiPort:SetUnitXP(xp)
    self.unitXP = xp
end

--- Устанавливает золото
function MockWoWApiPort:SetMoney(copper)
    self.money = copper
end

--- Устанавливает состояние смерти
function MockWoWApiPort:SetDead(isDead)
    self.isDead = isDead
end

--- Устанавливает состояние призрака
function MockWoWApiPort:SetGhost(isGhost)
    self.isGhost = isGhost
end

--- Устанавливает позицию
function MockWoWApiPort:SetPosition(x, y)
    self.posX = x
    self.posY = y
end

--- Устанавливает скорость
function MockWoWApiPort:SetSpeed(speed)
    self.unitSpeed = speed
end

--- Устанавливает зону
function MockWoWApiPort:SetZone(zone, subZone)
    self.zoneText = zone
    self.subZoneText = subZone or ""
    self.realZoneText = zone
end

--- Устанавливает профессии
function MockWoWApiPort:SetProfessions(profs)
    self.professions = profs or {}
end

--- Добавляет профессию
function MockWoWApiPort:AddProfession(name, skill, maxSkill)
    self.professions[name] = { skill = skill, maxSkill = maxSkill }
end

--- Устанавливает боевое состояние
function MockWoWApiPort:SetInCombat(inCombat)
    self.inCombat = inCombat
end

--- Сбрасывает все значения к дефолтным
function MockWoWApiPort:Reset()
    self.unitName = "TestPlayer"
    self.realmName = "TestRealm"
    self.unitLevel = 25
    self.unitXP = 5000
    self.unitXPMax = 10000
    self.maxPlayerLevel = 80
    self.money = 100000
    self.isDead = false
    self.isGhost = false
    self.inCombat = false
    self.unitGUID = "Player-1234-567890AB"
    self.mapId = 1411
    self.posX = 0.5
    self.posY = 0.5
    self.unitSpeed = 0
    self.professions = {}
    self.zoneText = "Durotar"
    self.subZoneText = "Valley of Trials"
    self.realZoneText = "Durotar"
end

return MockWoWApiPort
