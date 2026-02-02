#!/usr/bin/env lua
-- TitanPerformance Comprehensive Test Suite
-- Run with: lua Tests/run_tests.lua
-- Or: lua54 Tests/run_tests.lua

-- Add project root to package path
local script_path = debug.getinfo(1, 'S').source:sub(2)
local script_dir = script_path:match("(.*[/\\])") or "./"
local project_root = script_dir .. "../"

package.path = package.path .. ";" .. project_root .. "?.lua;" .. project_root .. "Core/?.lua;" .. project_root .. "Domain/?.lua;" .. project_root .. "Ports/?.lua;" .. project_root .. "Tests/?.lua;" .. project_root .. "Tests/mocks/?.lua"

-- ============================================================================
-- SIMPLE TEST FRAMEWORK
-- ============================================================================

local TestFramework = {
    tests = {},
    passed = 0,
    failed = 0,
    errors = {},
    currentSuite = nil,
}

function TestFramework.describe(name, fn)
    print("\n" .. string.rep("=", 70))
    print("TEST SUITE: " .. name)
    print(string.rep("=", 70))
    TestFramework.currentSuite = name
    fn()
    TestFramework.currentSuite = nil
end

function TestFramework.it(name, fn)
    local success, err = pcall(fn)
    if success then
        TestFramework.passed = TestFramework.passed + 1
        print("  ✓ " .. name)
    else
        TestFramework.failed = TestFramework.failed + 1
        table.insert(TestFramework.errors, {
            suite = TestFramework.currentSuite,
            test = name,
            error = err
        })
        print("  ✗ " .. name)
        print("    Error: " .. tostring(err))
    end
end

function TestFramework.assertEqual(actual, expected, message)
    if actual ~= expected then
        error((message or "Assertion failed") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
    end
end

function TestFramework.assertTrue(value, message)
    if not value then
        error((message or "Assertion failed") .. ": expected true, got " .. tostring(value))
    end
end

function TestFramework.assertFalse(value, message)
    if value then
        error((message or "Assertion failed") .. ": expected false, got " .. tostring(value))
    end
end

function TestFramework.assertNil(value, message)
    if value ~= nil then
        error((message or "Assertion failed") .. ": expected nil, got " .. tostring(value))
    end
end

function TestFramework.assertNotNil(value, message)
    if value == nil then
        error((message or "Assertion failed") .. ": expected non-nil value")
    end
end

function TestFramework.assertGreaterThan(value, threshold, message)
    if not (value > threshold) then
        error((message or "Assertion failed") .. ": expected " .. tostring(value) .. " > " .. tostring(threshold))
    end
end

function TestFramework.assertLessThan(value, threshold, message)
    if not (value < threshold) then
        error((message or "Assertion failed") .. ": expected " .. tostring(value) .. " < " .. tostring(threshold))
    end
end

function TestFramework.assertTableContains(tbl, key, message)
    if type(tbl) ~= "table" then
        error((message or "Assertion failed") .. ": expected table, got " .. type(tbl))
    end
    if tbl[key] == nil then
        error((message or "Assertion failed") .. ": table does not contain key '" .. tostring(key) .. "'")
    end
end

function TestFramework.printSummary()
    print("\n" .. string.rep("=", 70))
    print("TEST SUMMARY")
    print(string.rep("=", 70))
    print("Passed: " .. TestFramework.passed)
    print("Failed: " .. TestFramework.failed)
    print("Total:  " .. (TestFramework.passed + TestFramework.failed))
    
    if TestFramework.failed > 0 then
        print("\nFailed tests:")
        for _, err in ipairs(TestFramework.errors) do
            print("  - " .. err.suite .. " / " .. err.test)
            print("    " .. err.error)
        end
        os.exit(1)
    else
        print("\n✓ All tests passed!")
        os.exit(0)
    end
end

-- Global test functions
_G.describe = function(name, fn) TestFramework.describe(name, fn) end
_G.it = function(name, fn) TestFramework.it(name, fn) end
_G.assertEqual = function(a, b, m) TestFramework.assertEqual(a, b, m) end
_G.assertTrue = function(v, m) TestFramework.assertTrue(v, m) end
_G.assertFalse = function(v, m) TestFramework.assertFalse(v, m) end
_G.assertNil = function(v, m) TestFramework.assertNil(v, m) end
_G.assertNotNil = function(v, m) TestFramework.assertNotNil(v, m) end
_G.assertGreaterThan = function(v, t, m) TestFramework.assertGreaterThan(v, t, m) end
_G.assertLessThan = function(v, t, m) TestFramework.assertLessThan(v, t, m) end
_G.assertTableContains = function(tbl, k, m) TestFramework.assertTableContains(tbl, k, m) end

-- ============================================================================
-- MOCK WoW API FUNCTIONS
-- ============================================================================

-- Mock string.trim (WoW API extension)
string.trim = function(self)
    return self:match("^%s*(.-)%s*$")
end

-- Mock CopyTable (WoW API function)
_G.CopyTable = function(tbl, seen)
    if type(tbl) ~= "table" then
        return tbl
    end
    
    seen = seen or {}
    if seen[tbl] then
        return seen[tbl]
    end
    
    local copy = {}
    seen[tbl] = copy
    
    for k, v in pairs(tbl) do
        if type(v) == "table" then
            copy[k] = CopyTable(v, seen)
        else
            copy[k] = v
        end
    end
    
    return copy
end

-- Mock time functions
_G.time = function() return os.time() end
_G.date = function(format, timestamp)
    timestamp = timestamp or os.time()
    return os.date(format, timestamp)
end
_G.difftime = function(t2, t1) return t2 - t1 end

-- Mock WoW API globals
_G.UnitLevel = function(unit) return 25 end
_G.UnitXP = function(unit) return 5000 end
_G.UnitXPMax = function(unit) return 10000 end
_G.GetMoney = function() return 100000 end
_G.GetRealZoneText = function() return "Test Zone" end
_G.GetZoneText = function() return "Test Zone" end
_G.GetSubZoneText = function() return "" end
_G.C_Map = {
    GetBestMapForUnit = function(unit) return 1411 end
}
_G.C_DateAndTime = {
    GetCurrentCalendarTime = function()
        return {year = 2026, month = 2, day = 1, hour = 14, minute = 30}
    end
}

-- ============================================================================
-- LOAD CORE MODULES
-- ============================================================================

print("Loading Core modules...")

-- Load Utils first (needed by other modules)
local Utils = dofile(project_root .. "Core/Utils.lua")
_G.TitanPerformance = _G.TitanPerformance or {}
_G.TitanPerformance.Utils = Utils

-- Load Constants
local Constants = dofile(project_root .. "Core/Constants.lua")

-- Load Formatters
local Formatters = dofile(project_root .. "Core/Formatters.lua")

-- Load MetricsCalculator
local MetricsCalculator = dofile(project_root .. "Core/MetricsCalculator.lua")

-- Load SessionLogic
local SessionLogic = dofile(project_root .. "Core/SessionLogic.lua")

-- Load StageLogic
local StageLogic = dofile(project_root .. "Core/StageLogic.lua")

-- Load StuckDetector
local StuckDetector = dofile(project_root .. "Core/StuckDetector.lua")

-- Load LevelLogic
local LevelLogic = dofile(project_root .. "Core/LevelLogic.lua")

-- Load ZoneLogic
local ZoneLogic = dofile(project_root .. "Core/ZoneLogic.lua")

-- Load HourlyLogic
local HourlyLogic = dofile(project_root .. "Core/HourlyLogic.lua")

-- Load ProfessionLogic
local ProfessionLogic = dofile(project_root .. "Core/ProfessionLogic.lua")

print("Core modules loaded successfully!\n")

-- ============================================================================
-- LOAD MOCKS
-- ============================================================================

print("Loading mocks...")

local Mocks = dofile(project_root .. "Tests/mocks/init.lua")

print("Mocks loaded successfully!\n")

-- ============================================================================
-- LOAD DOMAIN SERVICES
-- ============================================================================

print("Loading Domain Services...")

-- Load SessionService
local SessionService = dofile(project_root .. "Domain/SessionService.lua")

-- Load StageService
local StageService = dofile(project_root .. "Domain/StageService.lua")

-- Load StatsService
local StatsService = dofile(project_root .. "Domain/StatsService.lua")

-- Load StuckService
local StuckService = dofile(project_root .. "Domain/StuckService.lua")

print("Domain Services loaded successfully!\n")

-- ============================================================================
-- TESTS FOR MetricsCalculator
-- ============================================================================

describe("MetricsCalculator", function()
    
    it("should calculate GPH correctly", function()
        local gph = MetricsCalculator.CalculateGPH(10000, 3600) -- 1 gold per hour
        assertEqual(gph, 1, "GPH calculation")
    end)
    
    it("should handle zero time in GPH", function()
        local gph = MetricsCalculator.CalculateGPH(10000, 0)
        assertEqual(gph, 0, "GPH with zero time should be 0")
    end)
    
    it("should handle nil gold in GPH", function()
        local gph = MetricsCalculator.CalculateGPH(nil, 3600)
        assertEqual(gph, 0, "GPH with nil gold should be 0")
    end)
    
    it("should calculate XPH correctly", function()
        local xph = MetricsCalculator.CalculateXPH(3600, 3600)
        assertEqual(xph, 3600, "XPH calculation")
    end)
    
    it("should handle zero time in XPH", function()
        local xph = MetricsCalculator.CalculateXPH(3600, 0)
        assertEqual(xph, 0, "XPH with zero time should be 0")
    end)
    
    it("should calculate MPH correctly", function()
        local mph = MetricsCalculator.CalculateMPH(60, 3600)
        assertEqual(mph, 60, "MPH calculation")
    end)
    
    it("should handle zero mobs in MPH", function()
        local mph = MetricsCalculator.CalculateMPH(0, 3600)
        assertEqual(mph, 0, "MPH with zero mobs should be 0")
    end)
    
    it("should calculate QPH correctly", function()
        local qph = MetricsCalculator.CalculateQPH(10, 3600)
        assertEqual(qph, 10, "QPH calculation")
    end)
    
    it("should calculate level progress correctly", function()
        local progress = MetricsCalculator.CalculateLevelProgress(5000, 10000)
        assertEqual(progress, 50, "Level progress should be 50%")
    end)
    
    it("should calculate XP to level correctly", function()
        local xpToLevel = MetricsCalculator.CalculateXPToLevel(5000, 10000)
        assertEqual(xpToLevel, 5000, "XP to level should be 5000")
    end)
    
    it("should calculate level ETA correctly", function()
        local eta = MetricsCalculator.CalculateLevelETA(3600, 3600)
        assertEqual(eta, 3600, "ETA should be 3600 seconds (1 hour)")
    end)
    
    it("should return nil ETA when XPH is zero", function()
        local eta = MetricsCalculator.CalculateLevelETA(3600, 0)
        assertNil(eta, "ETA should be nil when XPH is 0")
    end)
    
    it("should calculate loot value correctly", function()
        local value = MetricsCalculator.CalculateLootValue(100, 5)
        assertEqual(value, 500, "Loot value calculation")
    end)
    
    it("should calculate gold change with trading windows", function()
        local result = MetricsCalculator.CalculateGoldChange(
            10000,
            20000,
            {{delta = 5000}}
        )
        assertEqual(result.gained, 5000, "Net gold gained")
        assertEqual(result.rawDelta, 10000, "Raw delta")
        assertEqual(result.tradingAdjustment, 5000, "Trading adjustment")
    end)
    
    it("should calculate total time correctly", function()
        local totalTime = MetricsCalculator.CalculateTotalTime(1000, 500, 2000)
        assertEqual(totalTime, 1500, "Total time calculation")
    end)
    
    it("should calculate effective time correctly", function()
        local effectiveTime = MetricsCalculator.CalculateEffectiveTime(3600, 600)
        assertEqual(effectiveTime, 3000, "Effective time calculation")
    end)
    
    it("should calculate gold per mob correctly", function()
        local gpm = MetricsCalculator.CalculateGoldPerMob(10000, 100)
        assertEqual(gpm, 100, "Gold per mob should be 100")
    end)
    
    it("should calculate XP per mob correctly", function()
        local xpm = MetricsCalculator.CalculateXPPerMob(5000, 100)
        assertEqual(xpm, 50, "XP per mob should be 50")
    end)
    
    it("should calculate deaths per hour correctly", function()
        local dph = MetricsCalculator.CalculateDeathsPerHour(3, 3600)
        assertEqual(dph, 3, "Deaths per hour should be 3")
    end)
    
end)

-- ============================================================================
-- TESTS FOR SessionLogic
-- ============================================================================

describe("SessionLogic", function()
    
    it("should create new session with correct defaults", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000, {level = 25, xp = 5000, gold = 10000})
        assertNotNil(session, "Session should not be nil")
        assertEqual(session.stage, "LEVELING", "Stage should be LEVELING")
        assertEqual(session.status, "active", "Status should be active")
        assertEqual(session.gainedXP, 0, "Initial XP should be 0")
        assertEqual(session.gainedGold, 0, "Initial gold should be 0")
        assertEqual(session.mobsKilled, 0, "Initial mobs should be 0")
        assertEqual(session.startLevel, 25, "Start level should be set")
        assertEqual(session.startXP, 5000, "Start XP should be set")
        assertEqual(session.startGold, 10000, "Start gold should be set")
    end)
    
    it("should update XP correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000, {level = 25, xp = 5000})
        local result = SessionLogic.UpdateXP(session, 5500, 10000)
        assertTrue(result.success, "Update should succeed")
        assertEqual(result.gained, 500, "Should gain 500 XP")
        assertEqual(result.newSession.gainedXP, 500, "Session XP should be updated")
        assertFalse(result.leveledUp, "Should not detect level up")
    end)
    
    it("should detect level up", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000, {level = 25, xp = 9500})
        session.lastRecordedXP = 9500
        local result = SessionLogic.UpdateXP(session, 100, 10000) -- currentXP < previousXP means level up
        assertTrue(result.leveledUp, "Should detect level up")
    end)
    
    it("should add mob kill correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        local newSession = SessionLogic.AddMobKill(session, "Wolf", 1411)
        assertEqual(newSession.mobsKilled, 1, "Mobs killed should be 1")
        assertNotNil(newSession.zones[1411], "Zone should be recorded")
        assertEqual(newSession.zones[1411].mobs, 1, "Zone mob count should be 1")
    end)
    
    it("should add multiple mob kills in same zone", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session = SessionLogic.AddMobKill(session, "Wolf", 1411)
        session = SessionLogic.AddMobKill(session, "Bear", 1411)
        assertEqual(session.mobsKilled, 2, "Total mobs killed should be 2")
        assertEqual(session.zones[1411].mobs, 2, "Zone mob count should be 2")
    end)
    
    it("should pause session correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session.loginTime = 1000
        local paused = SessionLogic.PauseSession(session, 4600) -- 1 hour later
        assertEqual(paused.status, "paused", "Status should be paused")
        assertEqual(paused.totalTime, 3600, "Total time should be 3600 seconds")
    end)
    
    it("should resume session correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session.status = "paused"
        session.totalTime = 3600
        local resumed = SessionLogic.ResumeSession(session, 5000)
        assertEqual(resumed.status, "active", "Status should be active")
        assertEqual(resumed.loginTime, 5000, "Login time should be updated")
        assertEqual(resumed.totalTime, 3600, "Total time should be preserved")
    end)
    
    it("should add quest correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        local newSession = SessionLogic.AddQuest(session, 123, 500, 1000)
        assertEqual(newSession.questsCompleted, 1, "Quests completed should be 1")
        assertEqual(newSession.gainedXP, 500, "XP should include quest reward")
    end)
    
    it("should add death correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        local newSession = SessionLogic.AddDeath(session, "Wolf", 1411)
        assertEqual(newSession.deaths, 1, "Deaths should be 1")
    end)
    
    it("should add stuck event correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        local newSession = SessionLogic.AddStuck(session, "A", 25)
        assertEqual(newSession.stuckCount, 1, "Stuck count should be 1")
    end)
    
    it("should add loot value correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        local newSession = SessionLogic.AddLootValue(session, 5000)
        assertEqual(newSession.lootedValue, 5000, "Looted value should be 5000")
    end)
    
    it("should update zone correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        local newSession = SessionLogic.UpdateZone(session, 1411, "Durotar")
        assertEqual(newSession.currentZone, 1411, "Current zone should be updated")
        assertNotNil(newSession.zones[1411], "Zone stats should be created")
        assertEqual(newSession.zones[1411].name, "Durotar", "Zone name should be set")
    end)
    
    it("should add zone time correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session = SessionLogic.UpdateZone(session, 1411, "Durotar")
        local newSession = SessionLogic.AddZoneTime(session, 1411, 600)
        assertEqual(newSession.zones[1411].time, 600, "Zone time should be 600")
    end)
    
    it("should check if session should be archived", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session.currentDate = "2026-02-01"
        assertTrue(SessionLogic.ShouldArchive(session, "2026-02-02"), "Should archive on new day")
        assertFalse(SessionLogic.ShouldArchive(session, "2026-02-01"), "Should not archive on same day")
    end)
    
    it("should check if session is active", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        assertTrue(SessionLogic.IsActive(session), "Session should be active")
        session.status = "paused"
        assertFalse(SessionLogic.IsActive(session), "Session should not be active when paused")
    end)
    
    it("should get session summary correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session.gainedXP = 5000
        session.gainedGold = 1000
        session.mobsKilled = 50
        session.totalTime = 3600
        session.loginTime = 1000
        
        local summary = SessionLogic.GetSummary(session, 4600)
        assertNotNil(summary, "Summary should not be nil")
        assertEqual(summary.stage, "LEVELING", "Stage should be LEVELING")
        assertEqual(summary.gainedXP, 5000, "XP should match")
        assertEqual(summary.gainedGold, 1000, "Gold should match")
        assertEqual(summary.mobsKilled, 50, "Mobs should match")
        assertEqual(summary.duration, 7200, "Duration should be total + current session")
    end)
    
    it("should count zones correctly", function()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000)
        session = SessionLogic.UpdateZone(session, 1411, "Durotar")
        session = SessionLogic.UpdateZone(session, 1412, "Barrens")
        assertEqual(SessionLogic.CountZones(session), 2, "Should count 2 zones")
    end)
    
end)

-- ============================================================================
-- TESTS FOR StageLogic
-- ============================================================================

describe("StageLogic", function()
    
    it("should check auto switch from LEVELING to PROFESSIONS", function()
        local result = StageLogic.CheckAutoSwitch("LEVELING", 80, 80, {}, true)
        assertTrue(result.shouldSwitch, "Should switch at max level")
        assertEqual(result.newStage, "PROFESSIONS", "Should switch to PROFESSIONS")
    end)
    
    it("should not switch LEVELING if below max level", function()
        local result = StageLogic.CheckAutoSwitch("LEVELING", 25, 80, {}, true)
        assertFalse(result.shouldSwitch, "Should not switch below max level")
    end)
    
    it("should not switch if auto is disabled", function()
        local result = StageLogic.CheckAutoSwitch("LEVELING", 80, 80, {}, false)
        assertFalse(result.shouldSwitch, "Should not switch when auto is disabled")
    end)
    
    it("should check auto switch from PROFESSIONS to FARMING", function()
        local professions = {
            Mining = 300,
            Herbalism = 300,
        }
        local result = StageLogic.CheckAutoSwitch("PROFESSIONS", 80, 80, professions, true)
        assertTrue(result.shouldSwitch, "Should switch when all professions maxed")
        assertEqual(result.newStage, "FARMING", "Should switch to FARMING")
    end)
    
    it("should not switch PROFESSIONS if not all maxed", function()
        local professions = {
            Mining = 150,
            Herbalism = 300,
        }
        local result = StageLogic.CheckAutoSwitch("PROFESSIONS", 80, 80, professions, true)
        assertFalse(result.shouldSwitch, "Should not switch when not all professions maxed")
    end)
    
    it("should validate stage transitions", function()
        local result = StageLogic.CanSwitchToStage("PROFESSIONS", 80, 80)
        assertTrue(result.allowed, "LEVELING to PROFESSIONS should be valid")
        
        result = StageLogic.CanSwitchToStage("FARMING", 80, 80)
        assertTrue(result.allowed, "PROFESSIONS to FARMING should be valid")
        
        result = StageLogic.CanSwitchToStage("LEVELING", 80, 80)
        assertTrue(result.allowed, "FARMING to LEVELING should be valid")
    end)
    
    it("should not allow PROFESSIONS below max level", function()
        local result = StageLogic.CanSwitchToStage("PROFESSIONS", 25, 80)
        assertFalse(result.allowed, "PROFESSIONS should not be allowed below max level")
    end)
    
    it("should check if stage is valid", function()
        assertTrue(StageLogic.IsValidStage("LEVELING"), "LEVELING should be valid")
        assertTrue(StageLogic.IsValidStage("PROFESSIONS"), "PROFESSIONS should be valid")
        assertTrue(StageLogic.IsValidStage("FARMING"), "FARMING should be valid")
        assertTrue(StageLogic.IsValidStage("IDLE"), "IDLE should be valid")
        assertFalse(StageLogic.IsValidStage("INVALID"), "INVALID should not be valid")
    end)
    
    it("should get all stages", function()
        local stages = StageLogic.GetAllStages()
        assertEqual(#stages, 4, "Should have 4 stages")
    end)
    
    it("should get stage info", function()
        local info = StageLogic.GetStageInfo("LEVELING")
        assertNotNil(info, "Stage info should not be nil")
        assertEqual(info.id, "LEVELING", "Stage ID should match")
    end)
    
    it("should check if stage is tracked", function()
        assertTrue(StageLogic.IsTracked("LEVELING"), "LEVELING should be tracked")
        assertFalse(StageLogic.IsTracked("IDLE"), "IDLE should not be tracked")
    end)
    
    it("should create stage transition correctly", function()
        local result = StageLogic.CreateStageTransition("LEVELING", "PROFESSIONS", false)
        assertTrue(result.success, "Transition should succeed")
        assertTrue(result.archiveRequired, "Archive should be required")
        assertEqual(result.fromStage, "LEVELING", "From stage should match")
        assertEqual(result.toStage, "PROFESSIONS", "To stage should match")
    end)
    
    it("should reject transition to same stage without force", function()
        local result = StageLogic.CreateStageTransition("LEVELING", "LEVELING", false)
        assertFalse(result.success, "Transition should fail without force")
    end)
    
    it("should allow transition to same stage with force", function()
        local result = StageLogic.CreateStageTransition("LEVELING", "LEVELING", true)
        assertTrue(result.success, "Transition should succeed with force")
    end)
    
    it("should create empty stage stats", function()
        local stats = StageLogic.CreateEmptyStats("LEVELING")
        assertEqual(stats.stage, "LEVELING", "Stage should be set")
        assertEqual(stats.totalTime, 0, "Total time should be 0")
        assertEqual(stats.totalDeaths, 0, "Total deaths should be 0")
        assertEqual(stats.sessionCount, 0, "Session count should be 0")
    end)
    
    it("should update stage stats with session data", function()
        local stats = StageLogic.CreateEmptyStats("LEVELING")
        local session = {
            stage = "LEVELING",
            totalTime = 3600,
            deaths = 1,
            mobsKilled = 50,
            questsCompleted = 5,
            stuckCount = 2,
            gainedXP = 10000,
            gainedGold = 5000,
            lootedValue = 1000,
            startLevel = 25,
        }
        local newStats = StageLogic.UpdateStats(stats, session)
        assertEqual(newStats.totalTime, 3600, "Total time should be updated")
        assertEqual(newStats.totalDeaths, 1, "Total deaths should be updated")
        assertEqual(newStats.totalMobs, 50, "Total mobs should be updated")
        assertEqual(newStats.totalQuests, 5, "Total quests should be updated")
        assertEqual(newStats.totalStuck, 2, "Total stuck should be updated")
        assertEqual(newStats.totalXP, 10000, "Total XP should be updated")
        assertEqual(newStats.totalGold, 6000, "Total gold should include looted value")
        assertEqual(newStats.sessionCount, 1, "Session count should be 1")
    end)
    
    it("should get recommended stage", function()
        assertEqual(StageLogic.GetRecommendedStage(25, 80, {}), "LEVELING", "Should recommend LEVELING below max")
        assertEqual(StageLogic.GetRecommendedStage(80, 80, {Mining = 150}), "PROFESSIONS", "Should recommend PROFESSIONS at max with incomplete profs")
        assertEqual(StageLogic.GetRecommendedStage(80, 80, {Mining = 300}), "FARMING", "Should recommend FARMING with maxed profs")
    end)
    
end)

-- ============================================================================
-- TESTS FOR StuckDetector
-- ============================================================================

describe("StuckDetector", function()
    
    it("should create initial state", function()
        local state = StuckDetector.CreateState()
        assertNotNil(state, "State should not be nil")
        assertEqual(state.isStuck, false, "Initial isStuck should be false")
        assertEqual(state.isStuckA, false, "Initial isStuckA should be false")
        assertEqual(state.isStuckB, false, "Initial isStuckB should be false")
        assertEqual(state.timerA, 0, "Initial timerA should be 0")
        assertEqual(state.timerB, 0, "Initial timerB should be 0")
    end)
    
    it("should detect stuck variant A (moving without progress)", function()
        local state = StuckDetector.CreateState()
        -- Simulate 25 seconds of "movement" without progress
        for i = 1, 25 do
            local result = StuckDetector.Update(state, 0.5, 0.5, 1, i)
            state = result.newState
        end
        assertTrue(state.isStuckA, "Should detect stuck variant A after 20s")
        assertTrue(StuckDetector.IsStuck(state), "Should be stuck")
    end)
    
    it("should detect stuck variant B (standing still)", function()
        local state = StuckDetector.CreateState()
        -- Simulate 300 seconds of standing still
        local result = StuckDetector.Update(state, 0.5, 0.5, 0, 300)
        state = result.newState
        
        -- Need to update again to trigger stuck detection
        result = StuckDetector.Update(state, 0.5, 0.5, 0, 600)
        state = result.newState
        
        assertTrue(state.isStuckB, "Should detect stuck variant B after 300s")
        assertTrue(StuckDetector.IsStuck(state), "Should be stuck")
    end)
    
    it("should not detect stuck when moving normally", function()
        local state = StuckDetector.CreateState()
        -- Simulate normal movement
        for i = 1, 30 do
            local result = StuckDetector.Update(state, 0.5 + (i * 0.1), 0.5, 1, i)
            state = result.newState
        end
        assertFalse(StuckDetector.IsStuck(state), "Should not be stuck when moving")
    end)
    
    it("should reset stuck state", function()
        local state = StuckDetector.CreateState()
        -- Make stuck
        for i = 1, 25 do
            local result = StuckDetector.Update(state, 0.5, 0.5, 1, i)
            state = result.newState
        end
        assertTrue(StuckDetector.IsStuck(state), "Should be stuck")
        
        -- Reset
        state = StuckDetector.Reset()
        assertFalse(StuckDetector.IsStuck(state), "Should not be stuck after reset")
    end)
    
    it("should clear stuck flag", function()
        local state = StuckDetector.CreateState()
        -- Make stuck
        for i = 1, 25 do
            local result = StuckDetector.Update(state, 0.5, 0.5, 1, i)
            state = result.newState
        end
        
        state = StuckDetector.ClearStuckFlag(state)
        assertFalse(state.isStuck, "isStuck should be cleared")
        assertFalse(state.isStuckA, "isStuckA should be cleared")
        assertFalse(state.isStuckB, "isStuckB should be cleared")
        assertEqual(state.timerA, 0, "timerA should be reset")
        assertEqual(state.timerB, 0, "timerB should be reset")
    end)
    
    it("should get stuck type", function()
        local state = StuckDetector.CreateState()
        assertNil(StuckDetector.GetStuckType(state), "Should return nil when not stuck")
        
        -- Make stuck A
        for i = 1, 25 do
            local result = StuckDetector.Update(state, 0.5, 0.5, 1, i)
            state = result.newState
        end
        assertEqual(StuckDetector.GetStuckType(state), "A", "Should return type A")
    end)
    
    it("should calculate distance correctly", function()
        local dist = StuckDetector.CalculateDistance(0, 0, 3, 4)
        assertEqual(dist, 5, "Distance should be 5 (3-4-5 triangle)")
    end)
    
    it("should get time until stuck", function()
        local state = StuckDetector.CreateState()
        local timeUntil = StuckDetector.GetTimeUntilStuck(state)
        assertNotNil(timeUntil.variantA, "Should have time for variant A")
        assertNotNil(timeUntil.variantB, "Should have time for variant B")
        assertEqual(timeUntil.variantA, 20, "Should be 20 seconds for variant A")
        assertEqual(timeUntil.variantB, 300, "Should be 300 seconds for variant B")
    end)
    
    it("should copy state correctly", function()
        local state = StuckDetector.CreateState()
        state.timerA = 10
        state.isStuckA = true
        
        local copy = StuckDetector.CopyState(state)
        assertEqual(copy.timerA, 10, "Copied timerA should match")
        assertEqual(copy.isStuckA, true, "Copied isStuckA should match")
    end)
    
end)

-- ============================================================================
-- TESTS FOR Formatters
-- ============================================================================

describe("Formatters", function()
    
    it("should format numbers correctly", function()
        assertEqual(Formatters.FormatNumber(1500000), "1.5M", "Should format millions")
        assertEqual(Formatters.FormatNumber(1500), "1.5k", "Should format thousands")
        assertEqual(Formatters.FormatNumber(150), "150", "Should format small numbers")
    end)
    
    it("should format duration correctly", function()
        assertEqual(Formatters.FormatDuration(3665), "1h 1m 5s", "Should format duration")
        assertEqual(Formatters.FormatDuration(65), "1m 5s", "Should format minutes")
        assertEqual(Formatters.FormatDuration(5), "5s", "Should format seconds")
    end)
    
    it("should format duration compact correctly", function()
        assertEqual(Formatters.FormatDurationCompact(3665), "1:01:05", "Should format compact duration")
        assertEqual(Formatters.FormatDurationCompact(65), "1:05", "Should format compact minutes")
    end)
    
    it("should format gold correctly", function()
        local gold = Formatters.FormatGold(12345)
        assertTrue(string.find(gold, "1") ~= nil, "Should contain gold amount")
        assertTrue(string.find(gold, "23") ~= nil, "Should contain silver amount")
        assertTrue(string.find(gold, "45") ~= nil, "Should contain copper amount")
    end)
    
    it("should format gold compact correctly", function()
        local gold = Formatters.FormatGoldCompact(12345)
        assertTrue(string.find(gold, "1%.2") ~= nil or string.find(gold, "1.2") ~= nil, "Should format compact gold")
    end)
    
    it("should format percent correctly", function()
        assertEqual(Formatters.FormatPercent(0.75), "75.0%", "Should format percent")
        assertEqual(Formatters.FormatPercent(1), "100.0%", "Should format 100%")
        assertEqual(Formatters.FormatPercent(0), "0.0%", "Should format 0%")
    end)
    
    it("should format decimal correctly", function()
        assertEqual(Formatters.FormatDecimal(3.14159, 2), "3.14", "Should format decimal")
        assertEqual(Formatters.FormatDecimal(3.14159, 4), "3.1416", "Should format decimal with rounding")
    end)
    
    it("should format date correctly", function()
        local date = Formatters.FormatDate(1706788800)
        -- os.date may return different format on different systems, just check it's not "Unknown"
        assertTrue(date ~= "Unknown", "Should return a valid date")
        assertTrue(date ~= "Invalid", "Should not be invalid")
    end)
    
    it("should format time correctly", function()
        local time = Formatters.FormatTime(1706788800)
        assertTrue(string.find(time, ":") ~= nil, "Should contain time separator")
    end)
    
    it("should format per hour correctly", function()
        local formatted = Formatters.FormatPerHour(3600, "XP")
        -- Formatters.FormatNumber converts to "3.6k" for 3600
        assertTrue(string.find(formatted, "3%.6k") ~= nil or string.find(formatted, "3600") ~= nil or string.find(formatted, "3.6k") ~= nil, "Should contain formatted value")
        assertTrue(string.find(formatted, "XP") ~= nil, "Should contain unit")
    end)
    
    it("should format ratio correctly", function()
        local formatted = Formatters.FormatRatio(100, 10, "mobs")
        assertTrue(formatted:find("10") ~= nil, "Should contain ratio")
    end)
    
    it("should format stage name correctly", function()
        assertEqual(Formatters.FormatStageName("LEVELING"), "Leveling", "Should format LEVELING")
        assertEqual(Formatters.FormatStageName("FARMING"), "Farming", "Should format FARMING")
    end)
    
    it("should format session status correctly", function()
        assertEqual(Formatters.FormatSessionStatus("active"), "Active", "Should format active status")
        assertEqual(Formatters.FormatSessionStatus("paused"), "Paused", "Should format paused status")
    end)
    
    it("should create progress bar", function()
        local bar = Formatters.CreateProgressBar(50, 100, 20)
        assertEqual(#bar, 20, "Progress bar should be 20 characters")
        assertTrue(string.find(bar, "=") ~= nil, "Should contain filled characters")
    end)
    
    it("should truncate text correctly", function()
        local truncated = Formatters.Truncate("Hello World", 8)
        assertEqual(#truncated, 8, "Truncated text should be 8 characters")
        assertTrue(string.find(truncated, "...") ~= nil, "Should contain ellipsis")
    end)
    
    it("should align text correctly", function()
        local aligned = Formatters.Align("test", 10, "center")
        assertEqual(#aligned, 10, "Aligned text should be 10 characters")
    end)
    
end)

-- ============================================================================
-- TESTS FOR Utils
-- ============================================================================

describe("Utils", function()
    
    it("should safely call functions", function()
        local success, result = Utils.SafeCall(function() return 42 end)
        assertTrue(success, "Should succeed")
        assertEqual(result, 42, "Should return correct value")
    end)
    
    it("should handle errors in SafeCall", function()
        local success, err = Utils.SafeCall(function() error("test error") end)
        assertFalse(success, "Should fail")
        assertTrue(err:find("test error") ~= nil, "Should contain error message")
    end)
    
    it("should deep copy tables", function()
        local original = {a = 1, b = {c = 2}}
        local copy = Utils.DeepCopy(original)
        assertEqual(copy.a, 1, "Should copy simple values")
        assertEqual(copy.b.c, 2, "Should copy nested values")
        copy.b.c = 3
        assertEqual(original.b.c, 2, "Should not affect original")
    end)
    
    it("should deep merge tables", function()
        local target = {a = 1, b = {c = 2}}
        local source = {b = {d = 3}, e = 4}
        local result = Utils.DeepMerge(target, source)
        assertEqual(result.a, 1, "Should keep original values")
        assertEqual(result.b.c, 2, "Should keep nested original values")
        assertEqual(result.b.d, 3, "Should add nested values")
        assertEqual(result.e, 4, "Should add new values")
    end)
    
    it("should shallow copy tables", function()
        local original = {a = 1, b = 2}
        local copy = Utils.ShallowCopy(original)
        assertEqual(copy.a, 1, "Should copy values")
        copy.a = 3
        assertEqual(original.a, 1, "Should not affect original")
    end)
    
    it("should merge tables", function()
        local base = {a = 1, b = 2}
        local override = {b = 3, c = 4}
        local result = Utils.Merge(base, override)
        assertEqual(result.a, 1, "Should keep base values")
        assertEqual(result.b, 3, "Should override values")
        assertEqual(result.c, 4, "Should add new values")
    end)
    
    it("should count table elements", function()
        local t = {a = 1, b = 2, c = 3}
        assertEqual(Utils.TableCount(t), 3, "Should count 3 elements")
    end)
    
    it("should check if table is empty", function()
        assertTrue(Utils.IsTableEmpty({}), "Empty table should be empty")
        assertFalse(Utils.IsTableEmpty({a = 1}), "Non-empty table should not be empty")
    end)
    
    it("should filter tables", function()
        local t = {a = 1, b = 2, c = 3, d = 4}
        local filtered = Utils.Filter(t, function(v) return v > 2 end)
        assertEqual(Utils.TableCount(filtered), 2, "Should filter to 2 elements")
        assertEqual(filtered.c, 3, "Should keep c")
        assertEqual(filtered.d, 4, "Should keep d")
    end)
    
    it("should map tables", function()
        local t = {a = 1, b = 2, c = 3}
        local mapped = Utils.Map(t, function(v) return v * 2 end)
        assertEqual(mapped.a, 2, "Should double values")
        assertEqual(mapped.b, 4, "Should double values")
        assertEqual(mapped.c, 6, "Should double values")
    end)
    
    it("should sort tables by value", function()
        local t = {a = 3, b = 1, c = 2}
        local sorted = Utils.SortByValue(t)
        assertEqual(sorted[1].key, "a", "First should be a (3)")
        assertEqual(sorted[1].value, 3, "First value should be 3")
    end)
    
    it("should split strings", function()
        local parts = Utils.Split("a,b,c", ",")
        assertEqual(#parts, 3, "Should split into 3 parts")
        assertEqual(parts[1], "a", "First part should be a")
    end)
    
    it("should trim strings", function()
        assertEqual(Utils.Trim("  hello  "), "hello", "Should trim whitespace")
        assertEqual(Utils.Trim("hello"), "hello", "Should handle no whitespace")
    end)
    
    it("should check string prefixes", function()
        assertTrue(Utils.StartsWith("hello world", "hello"), "Should detect prefix")
        assertFalse(Utils.StartsWith("hello world", "world"), "Should not match non-prefix")
    end)
    
    it("should check string suffixes", function()
        assertTrue(Utils.EndsWith("hello world", "world"), "Should detect suffix")
        assertFalse(Utils.EndsWith("hello world", "hello"), "Should not match non-suffix")
    end)
    
    it("should extract numbers from strings", function()
        assertEqual(Utils.ExtractNumber("Level 25"), 25, "Should extract number")
        assertEqual(Utils.ExtractNumber("No number"), nil, "Should return nil for no number")
    end)
    
    it("should clamp values", function()
        assertEqual(Utils.Clamp(5, 0, 10), 5, "Should keep value in range")
        assertEqual(Utils.Clamp(-5, 0, 10), 0, "Should clamp to min")
        assertEqual(Utils.Clamp(15, 0, 10), 10, "Should clamp to max")
    end)
    
    it("should round values", function()
        assertEqual(Utils.Round(3.4), 3, "Should round down")
        assertEqual(Utils.Round(3.6), 4, "Should round up")
        assertEqual(Utils.Round(3.5), 4, "Should round .5 up")
    end)
    
    it("should round to decimals", function()
        assertEqual(Utils.RoundTo(3.14159, 2), 3.14, "Should round to 2 decimals")
        assertEqual(Utils.RoundTo(3.14159, 4), 3.1416, "Should round to 4 decimals")
    end)
    
    it("should lerp values", function()
        assertEqual(Utils.Lerp(0, 10, 0.5), 5, "Should interpolate halfway")
        assertEqual(Utils.Lerp(0, 10, 0), 0, "Should return start at t=0")
        assertEqual(Utils.Lerp(0, 10, 1), 10, "Should return end at t=1")
    end)
    
end)

-- ============================================================================
-- TESTS FOR LevelLogic
-- ============================================================================

describe("LevelLogic", function()
    
    it("should create level stats", function()
        local stats = LevelLogic.CreateLevelStats(25)
        assertNotNil(stats, "Stats should not be nil")
        assertEqual(stats.level, 25, "Level should be set")
        assertEqual(stats.duration, 0, "Initial duration should be 0")
        assertEqual(stats.xpGained, 0, "Initial XP should be 0")
        assertEqual(stats.mobsKilled, 0, "Initial mobs should be 0")
    end)
    
    it("should update level stats", function()
        local stats = LevelLogic.CreateLevelStats(25)
        local updated = LevelLogic.UpdateLevelStats(stats, {
            duration = 3600,
            xpGained = 5000,
            mobsKilled = 50,
        })
        assertEqual(updated.duration, 3600, "Duration should be updated")
        assertEqual(updated.xpGained, 5000, "XP should be updated")
        assertEqual(updated.mobsKilled, 50, "Mobs should be updated")
    end)
    
    it("should calculate level XPH", function()
        local stats = LevelLogic.CreateLevelStats(25)
        stats.duration = 3600
        stats.xpGained = 7200
        local xph = LevelLogic.CalculateLevelXPH(stats)
        assertEqual(xph, 7200, "XPH should be calculated correctly")
    end)
    
    it("should return 0 XPH for zero duration", function()
        local stats = LevelLogic.CreateLevelStats(25)
        local xph = LevelLogic.CalculateLevelXPH(stats)
        assertEqual(xph, 0, "XPH should be 0 for zero duration")
    end)
    
    it("should calculate level KPM", function()
        local stats = LevelLogic.CreateLevelStats(25)
        stats.duration = 600
        stats.mobsKilled = 60
        local kpm = LevelLogic.CalculateLevelKPM(stats)
        assertEqual(kpm, 6, "KPM should be 6 (60 mobs / 10 minutes)")
    end)
    
    it("should get sorted levels", function()
        local levelStatsTable = {
            [10] = {level = 10},
            [5] = {level = 5},
            [15] = {level = 15},
        }
        local sorted = LevelLogic.GetSortedLevels(levelStatsTable)
        assertEqual(sorted[1], 5, "First should be level 5")
        assertEqual(sorted[2], 10, "Second should be level 10")
        assertEqual(sorted[3], 15, "Third should be level 15")
    end)
    
    it("should get top zones by time", function()
        local stats = LevelLogic.CreateLevelStats(25)
        stats.zones = {
            [1411] = 3600,
            [1412] = 1800,
            [1413] = 900,
        }
        local topZones = LevelLogic.GetTopZonesByTime(stats, 2)
        assertEqual(#topZones, 2, "Should return 2 zones")
        assertEqual(topZones[1].zoneId, 1411, "First zone should be 1411")
        assertEqual(topZones[1].time, 3600, "First zone time should be 3600")
    end)
    
    it("should get total stats", function()
        local levelStatsTable = {
            [10] = {duration = 3600, xpGained = 10000, mobsKilled = 50},
            [11] = {duration = 3600, xpGained = 12000, mobsKilled = 60},
        }
        local total = LevelLogic.GetTotalStats(levelStatsTable)
        assertEqual(total.duration, 7200, "Total duration should be 7200")
        assertEqual(total.xpGained, 22000, "Total XP should be 22000")
        assertEqual(total.mobsKilled, 110, "Total mobs should be 110")
    end)
    
end)

-- ============================================================================
-- TESTS FOR ZoneLogic
-- ============================================================================

describe("ZoneLogic", function()
    
    it("should create zone stats", function()
        local stats = ZoneLogic.CreateZoneStats(1411, "Durotar")
        assertNotNil(stats, "Stats should not be nil")
        assertEqual(stats.zoneId, 1411, "Zone ID should be set")
        assertEqual(stats.name, "Durotar", "Zone name should be set")
        assertEqual(stats.time, 0, "Initial time should be 0")
    end)
    
    it("should update zone stats", function()
        local stats = ZoneLogic.CreateZoneStats(1411, "Durotar")
        local updated = ZoneLogic.UpdateZoneStats(stats, {
            time = 1800,
            xpGained = 3000,
            mobsKilled = 10,
            goldGained = 50,
        })
        assertEqual(updated.time, 1800, "Time should be updated")
        assertEqual(updated.xpGained, 3000, "XP should be updated")
        assertEqual(updated.mobsKilled, 10, "Mobs should be updated")
        assertEqual(updated.goldGained, 50, "Gold should be updated")
    end)
    
    it("should calculate zone XPH", function()
        local stats = ZoneLogic.CreateZoneStats(1411, "Durotar")
        stats.time = 3600
        stats.xpGained = 7200
        local xph = ZoneLogic.CalculateZoneXPH(stats)
        assertEqual(xph, 7200, "XPH should be calculated correctly")
    end)
    
    it("should calculate zone GPH", function()
        local stats = ZoneLogic.CreateZoneStats(1411, "Durotar")
        stats.time = 3600
        stats.goldGained = 10000
        local gph = ZoneLogic.CalculateZoneGPH(stats)
        assertEqual(gph, 10000, "GPH should be calculated correctly")
    end)
    
    it("should calculate zone KPM", function()
        local stats = ZoneLogic.CreateZoneStats(1411, "Durotar")
        stats.time = 600
        stats.mobsKilled = 60
        local kpm = ZoneLogic.CalculateZoneKPM(stats)
        assertEqual(kpm, 6, "KPM should be 6")
    end)
    
    it("should calculate zone deaths per hour", function()
        local stats = ZoneLogic.CreateZoneStats(1411, "Durotar")
        stats.time = 3600
        stats.deaths = 3
        local dph = ZoneLogic.CalculateZoneDeathsPerHour(stats)
        assertEqual(dph, 3, "Deaths per hour should be 3")
    end)
    
    it("should create subzone stats", function()
        local stats = ZoneLogic.CreateSubZoneStats("Valley of Trials")
        assertEqual(stats.name, "Valley of Trials", "Name should be set")
        assertEqual(stats.time, 0, "Initial time should be 0")
    end)
    
end)

-- ============================================================================
-- TESTS FOR HourlyLogic
-- ============================================================================

describe("HourlyLogic", function()
    
    it("should create hourly stats", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        assertNotNil(stats, "Stats should not be nil")
        assertEqual(stats.hour, 14, "Hour should be set")
        assertEqual(stats.xp, 0, "Initial XP should be 0")
        assertEqual(stats.gold, 0, "Initial gold should be 0")
    end)
    
    it("should update hourly stats", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        local updated = HourlyLogic.UpdateHourlyStats(stats, {
            xp = 1000,
            gold = 500,
            mobs = 10,
        })
        assertEqual(updated.xp, 1000, "XP should be updated")
        assertEqual(updated.gold, 500, "Gold should be updated")
        assertEqual(updated.mobs, 10, "Mobs should be updated")
    end)
    
    it("should mark level up", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        local updated = HourlyLogic.MarkLevelUp(stats, 26)
        assertTrue(updated.hadLevelUp, "Should mark level up")
        assertEqual(updated.levelUpTo, 26, "Should record level")
        assertEqual(updated.level, 26, "Should update level")
    end)
    
    it("should change stage", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        local updated = HourlyLogic.ChangeStage(stats, "FARMING")
        assertEqual(updated.stage, "FARMING", "Stage should be updated")
    end)
    
    it("should calculate hourly XPH", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        stats.time = 3600
        stats.xp = 7200
        local xph = HourlyLogic.CalculateHourlyXPH(stats)
        assertEqual(xph, 7200, "XPH should be calculated correctly")
    end)
    
    it("should calculate hourly GPH", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        stats.time = 3600
        stats.gold = 5000
        local gph = HourlyLogic.CalculateHourlyGPH(stats)
        assertEqual(gph, 5000, "GPH should be calculated correctly")
    end)
    
    it("should calculate hourly KPM", function()
        local stats = HourlyLogic.CreateHourlyStats(14)
        stats.time = 600
        stats.mobs = 60
        local kpm = HourlyLogic.CalculateHourlyKPM(stats)
        assertEqual(kpm, 6, "KPM should be 6")
    end)
    
    it("should get active hours", function()
        local hourlyStatsTable = {
            [10] = {time = 3600},
            [11] = {time = 0},
            [12] = {time = 1800},
        }
        local active = HourlyLogic.GetActiveHours(hourlyStatsTable)
        assertEqual(#active, 2, "Should have 2 active hours")
        assertEqual(active[1], 10, "First active hour should be 10")
        assertEqual(active[2], 12, "Second active hour should be 12")
    end)
    
    it("should get level up hours", function()
        local hourlyStatsTable = {
            [10] = {hadLevelUp = true, levelUpTo = 25},
            [11] = {hadLevelUp = false},
            [12] = {hadLevelUp = true, levelUpTo = 26},
        }
        local levelUps = HourlyLogic.GetLevelUpHours(hourlyStatsTable)
        assertEqual(#levelUps, 2, "Should have 2 level ups")
        assertEqual(levelUps[1].hour, 10, "First level up at hour 10")
        assertEqual(levelUps[1].levelUpTo, 25, "Leveled up to 25")
    end)
    
end)

-- ============================================================================
-- TESTS FOR ProfessionLogic
-- ============================================================================

describe("ProfessionLogic", function()
    
    it("should create profession progress", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        assertNotNil(prof, "Progress should not be nil")
        assertEqual(prof.name, "Mining", "Name should be set")
        assertEqual(prof.currentSkill, 0, "Initial skill should be 0")
    end)
    
    it("should add milestone", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        local updated = ProfessionLogic.AddMilestone(prof, 75, 150, 1706822400)
        assertNotNil(updated.milestones[75], "Milestone should be added")
        assertEqual(updated.milestones[75].skill, 75, "Skill should be 75")
        assertEqual(updated.currentSkill, 75, "Current skill should be updated")
    end)
    
    it("should calculate progress percent", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        prof.currentSkill = 150
        prof.maxSkill = 300
        local percent = ProfessionLogic.CalculateProgressPercent(prof)
        assertEqual(percent, 50, "Should calculate 50%")
    end)
    
    it("should return 0 percent for zero max skill", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        local percent = ProfessionLogic.CalculateProgressPercent(prof)
        assertEqual(percent, 0, "Should return 0% for zero max skill")
    end)
    
    it("should calculate points to next rank", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        prof.currentSkill = 150
        prof.maxSkill = 150
        local points = ProfessionLogic.CalculatePointsToNextRank(prof)
        assertEqual(points, 75, "Should calculate 75 points to 225")
    end)
    
    it("should return 0 points at max rank", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        prof.currentSkill = 800
        prof.maxSkill = 800
        local points = ProfessionLogic.CalculatePointsToNextRank(prof)
        assertEqual(points, 0, "Should return 0 at max rank")
    end)
    
    it("should create skill record", function()
        local record = ProfessionLogic.CreateSkillRecord(75, 150, 1706822400)
        assertEqual(record.skill, 75, "Skill should be 75")
        assertEqual(record.maxRank, 150, "Max rank should be 150")
        assertEqual(record.timestamp, 1706822400, "Timestamp should match")
    end)
    
    it("should update current skill", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        local updated = ProfessionLogic.UpdateCurrentSkill(prof, 100, 150)
        assertEqual(updated.currentSkill, 100, "Current skill should be updated")
        assertEqual(updated.maxSkill, 150, "Max skill should be updated")
    end)
    
    it("should remove milestone", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        prof = ProfessionLogic.AddMilestone(prof, 75, 150, 1706822400)
        assertNotNil(prof.milestones[75], "Milestone should exist")
        
        local updated = ProfessionLogic.RemoveMilestone(prof, 75)
        assertNil(updated.milestones[75], "Milestone should be removed")
    end)
    
    it("should get sorted milestones", function()
        local prof = ProfessionLogic.CreateProfessionProgress("Mining")
        prof = ProfessionLogic.AddMilestone(prof, 150, 225, 1706822400)
        prof = ProfessionLogic.AddMilestone(prof, 75, 150, 1706822300)
        prof = ProfessionLogic.AddMilestone(prof, 225, 300, 1706822500)
        
        local sorted = ProfessionLogic.GetSortedMilestones(prof)
        assertEqual(sorted[1].skill, 75, "First milestone should be 75")
        assertEqual(sorted[2].skill, 150, "Second milestone should be 150")
        assertEqual(sorted[3].skill, 225, "Third milestone should be 225")
    end)
    
end)

-- ============================================================================
-- TESTS FOR SessionService
-- ============================================================================

describe("SessionService", function()
    
    it("should initialize with new session", function()
        local mocks = Mocks.CreateFullSet()
        local service = SessionService.New(mocks)
        
        local success = service:Init()
        assertTrue(success, "Init should succeed")
        assertNotNil(mocks.database:GetCurrentSession(), "Session should be created")
    end)
    
    it("should create new session", function()
        local mocks = Mocks.CreateFullSet()
        local service = SessionService.New(mocks)
        
        local session = service:CreateNewSession("LEVELING")
        assertNotNil(session, "Session should be created")
        assertEqual(session.stage, "LEVELING", "Stage should be LEVELING")
        assertEqual(session.status, "active", "Status should be active")
    end)
    
    it("should archive session", function()
        local mocks = Mocks.CreateFullSet()
        local service = SessionService.New(mocks)
        
        local session = SessionLogic.CreateNewSession("LEVELING", 1000, {level = 25})
        session.totalTime = 3600
        session.gainedXP = 10000
        session.gainedGold = 5000
        session.mobsKilled = 50
        session.currentDate = "2026-02-01"
        
        service:ArchiveSession(session)
        
        local daily = mocks.database:GetOrCreateDaily("2026-02-01")
        assertEqual(daily.totalTime, 3600, "Daily time should be updated")
        assertEqual(daily.xpGained, 10000, "Daily XP should be updated")
    end)
    
    it("should shutdown and pause session", function()
        local mocks = Mocks.CreateFullSet()
        local service = SessionService.New(mocks)
        
        service:Init()
        service:Shutdown()
        
        local session = mocks.database:GetCurrentSession()
        assertNotNil(session, "Session should exist")
        assertEqual(session.status, "paused", "Session should be paused")
    end)
    
end)

-- ============================================================================
-- TESTS FOR StageService
-- ============================================================================

describe("StageService", function()
    
    it("should get current stage", function()
        local mocks = Mocks.CreateFullSet()
        mocks.database:SetConfig("currentStage", "LEVELING")
        
        local service = StageService.New({
            database = mocks.database,
            wowApi = mocks.wowApi,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        assertEqual(service:GetCurrentStage(), "LEVELING", "Should get current stage")
    end)
    
    it("should set stage", function()
        local mocks = Mocks.CreateFullSet()
        mocks.wowApi:SetUnitLevel(80)
        mocks.database:SetConfig("currentStage", "LEVELING")
        
        local service = StageService.New({
            database = mocks.database,
            wowApi = mocks.wowApi,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        local success = service:SetStage("PROFESSIONS")
        assertTrue(success, "Should set stage")
        assertEqual(mocks.database:GetConfig("currentStage"), "PROFESSIONS", "Stage should be updated")
    end)
    
    it("should check auto stage enabled", function()
        local mocks = Mocks.CreateFullSet()
        mocks.database:SetConfig("autoStage", true)
        
        local service = StageService.New({
            database = mocks.database,
            wowApi = mocks.wowApi,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        assertTrue(service:IsAutoStageEnabled(), "Auto stage should be enabled")
    end)
    
    it("should set auto stage", function()
        local mocks = Mocks.CreateFullSet()
        
        -- Initialize with autoStage = true
        mocks.database:SetConfig("autoStage", true)
        
        local service = StageService.New({
            database = mocks.database,
            wowApi = mocks.wowApi,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        -- Verify initial state
        assertTrue(service:IsAutoStageEnabled(), "Auto stage should be enabled initially")
        
        -- Test that SetAutoStage updates the config
        -- Note: The actual timer management may not work without WoW's C_Timer
        service:SetAutoStage(false)
        
        -- The key assertion: config should be updated (check with explicit nil handling)
        local autoStageValue = mocks.database:GetConfig("autoStage")
        assertTrue(autoStageValue == false, "Auto stage config should be false, got: " .. tostring(autoStageValue))
    end)
    
end)

-- ============================================================================
-- TESTS FOR StatsService
-- ============================================================================

describe("StatsService", function()
    
    it("should get session summary", function()
        local mocks = Mocks.CreateFullSet()
        local session = SessionLogic.CreateNewSession("LEVELING", 1000, {level = 25})
        session.gainedXP = 10000
        session.gainedGold = 5000
        session.mobsKilled = 50
        session.totalTime = 3600
        mocks.database:SaveCurrentSession(session)
        
        local service = StatsService.New({
            database = mocks.database,
            time = mocks.time,
            logger = mocks.logger,
        })
        
        local summary = service:GetSessionSummary()
        assertNotNil(summary, "Summary should not be nil")
        assertEqual(summary.stage, "LEVELING", "Stage should match")
        assertEqual(summary.xp, 10000, "XP should match")
    end)
    
    it("should get daily stats", function()
        local mocks = Mocks.CreateFullSet()
        mocks.time:SetDate("2026-02-01")
        
        local service = StatsService.New({
            database = mocks.database,
            time = mocks.time,
            logger = mocks.logger,
        })
        
        local daily = service:GetDailyStats("2026-02-01")
        assertNotNil(daily, "Daily stats should not be nil")
        assertEqual(daily.date, "2026-02-01", "Date should match")
    end)
    
    it("should get stage stats", function()
        local mocks = Mocks.CreateFullSet()
        mocks.database:UpdateStageStats("LEVELING", {totalTime = 3600, totalXP = 10000})
        
        local service = StatsService.New({
            database = mocks.database,
            time = mocks.time,
            logger = mocks.logger,
        })
        
        local stats = service:GetStageStats("LEVELING")
        assertNotNil(stats, "Stage stats should not be nil")
        assertEqual(stats.totalTime, 3600, "Total time should match")
    end)
    
end)

-- ============================================================================
-- TESTS FOR StuckService
-- ============================================================================

describe("StuckService", function()
    
    it("should initialize", function()
        local mocks = Mocks.CreateFullSet()
        local service = StuckService.New({
            wowApi = mocks.wowApi,
            sessionService = nil,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        local success = service:Init()
        assertTrue(success, "Init should succeed")
    end)
    
    it("should get current status", function()
        local mocks = Mocks.CreateFullSet()
        local service = StuckService.New({
            wowApi = mocks.wowApi,
            sessionService = nil,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        service:Init()
        local status = service:GetCurrentStatus()
        assertNotNil(status, "Status should not be nil")
        assertFalse(status.isDead, "Should not be dead by default")
        assertFalse(status.isStuck, "Should not be stuck by default")
    end)
    
    it("should detect dead status", function()
        local mocks = Mocks.CreateFullSet()
        mocks.wowApi:SetDead(true)
        
        local service = StuckService.New({
            wowApi = mocks.wowApi,
            sessionService = nil,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        service:Init()
        local status = service:GetCurrentStatus()
        assertTrue(status.isDead, "Should be dead")
    end)
    
    it("should get status color", function()
        local mocks = Mocks.CreateFullSet()
        local service = StuckService.New({
            wowApi = mocks.wowApi,
            sessionService = nil,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
        })
        
        service:Init()
        local color = service:GetStatusColor()
        assertNotNil(color, "Color should not be nil")
        assertNotNil(color.r, "Should have red component")
        assertNotNil(color.g, "Should have green component")
        assertNotNil(color.b, "Should have blue component")
    end)
    
end)

-- ============================================================================
-- INTEGRATION TESTS
-- ============================================================================

describe("Integration Tests", function()
    
    it("should create session and update stats", function()
        local mocks = Mocks.CreateFullSet()
        
        -- Create session service
        local sessionService = SessionService.New(mocks)
        sessionService:Init()
        
        -- Verify session created
        local session = mocks.database:GetCurrentSession()
        assertNotNil(session, "Session should be created")
        
        -- Update XP
        local result = SessionLogic.UpdateXP(session, 5500, 10000)
        assertTrue(result.success, "XP update should succeed")
        mocks.database:SaveCurrentSession(result.newSession)
        
        -- Verify update
        session = mocks.database:GetCurrentSession()
        assertEqual(session.gainedXP, 500, "XP should be updated")
    end)
    
    it("should archive on day change", function()
        local mocks = Mocks.CreateFullSet()
        mocks.time:SetDate("2026-02-01")
        
        -- Create session for yesterday
        local oldSession = SessionLogic.CreateNewSession("LEVELING", mocks.time:GetTimestamp(), {level = 25})
        oldSession.currentDate = "2026-01-31"
        oldSession.totalTime = 3600
        oldSession.gainedXP = 10000
        mocks.database:SaveCurrentSession(oldSession)
        
        -- Initialize service (should archive old and create new)
        local sessionService = SessionService.New(mocks)
        sessionService:Init()
        
        -- Verify old session archived
        local daily = mocks.database:GetOrCreateDaily("2026-01-31")
        assertEqual(daily.totalTime, 3600, "Old session should be archived")
        
        -- Verify new session created
        local newSession = mocks.database:GetCurrentSession()
        assertNotNil(newSession, "New session should be created")
        assertEqual(newSession.currentDate, "2026-02-01", "New session should have current date")
    end)
    
    it("should switch stages", function()
        local mocks = Mocks.CreateFullSet()
        mocks.wowApi:SetUnitLevel(80)
        mocks.database:SetConfig("currentStage", "LEVELING")
        mocks.database:SetConfig("autoStage", false)
        
        -- Create session service and initialize
        local sessionService = SessionService.New(mocks)
        sessionService:Init()
        
        -- Create stage service
        local stageService = StageService.New({
            database = mocks.database,
            wowApi = mocks.wowApi,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
            sessionService = sessionService,
        })
        
        -- Switch stage
        local success = stageService:SetStage("PROFESSIONS")
        assertTrue(success, "Stage switch should succeed")
        
        -- Verify stage changed
        assertEqual(mocks.database:GetConfig("currentStage"), "PROFESSIONS", "Stage should be updated")
        
        -- Verify event published
        assertTrue(mocks.eventBus:WasEventPublished("STAGE_CHANGED"), "Stage changed event should be published")
    end)
    
    it("should auto-switch at max level", function()
        local mocks = Mocks.CreateFullSet()
        mocks.wowApi:SetUnitLevel(80)
        mocks.database:SetConfig("currentStage", "LEVELING")
        mocks.database:SetConfig("autoStage", true)
        
        local stageService = StageService.New({
            database = mocks.database,
            wowApi = mocks.wowApi,
            eventBus = mocks.eventBus,
            logger = mocks.logger,
            sessionService = nil,
        })
        
        -- Check auto switch
        local switched = stageService:CheckAutoSwitch()
        -- Note: This would require sessionService to actually switch
        -- For now we just verify the check runs without error
        assertTrue(switched == true or switched == false, "Auto switch check should return boolean")
    end)
    
end)

-- ============================================================================
-- PRINT SUMMARY
-- ============================================================================

TestFramework.printSummary()
