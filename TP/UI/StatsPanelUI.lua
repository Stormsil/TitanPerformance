--[[
    ============================================================================
    UI/StatsPanelUI.lua - UI панели статистики
    ============================================================================
    
    Только отображение - вся логика в StatsService.
    ============================================================================
]]

local Formatters = _G.TitanPerformanceV7_Core_Formatters
local Constants = _G.TitanPerformanceV7_Core_Constants

local StatsPanelUI = {}
StatsPanelUI.__index = StatsPanelUI

-- ============================================================================
-- КОНСТРУКТОР
-- ============================================================================

function StatsPanelUI.New(deps)
    local self = setmetatable({}, StatsPanelUI)
    
    self.statsService = deps.statsService
    self.logger = deps.logger
    
    self.panel = nil
    self.tabs = {}
    self.currentTab = "general"
    self.updateTimer = nil
    
    return self
end

-- ============================================================================
-- ИНИЦИАЛИЗАЦИЯ
-- ============================================================================

function StatsPanelUI:Init()
    if self.logger then
        self.logger:Info("StatsPanelUI initializing")
    end
    
    self:CreatePanel()
    self:CreateTabs()
    self:CreateContent()
    self:StartUpdateTimer()
    
    return true
end

function StatsPanelUI:Shutdown()
    self:StopUpdateTimer()
    self:Hide()
end

-- ============================================================================
-- СОЗДАНИЕ UI
-- ============================================================================

function StatsPanelUI:CreatePanel()
    self.panel = CreateFrame("Frame", "TitanPerfStatsPanel", UIParent, "BasicFrameTemplateWithInset")
    self.panel:SetSize(Constants.UI.STATS_PANEL.WIDTH, Constants.UI.STATS_PANEL.HEIGHT)
    self.panel:SetPoint("CENTER")
    self.panel:SetMovable(true)
    self.panel:EnableMouse(true)
    self.panel:RegisterForDrag("LeftButton")
    self.panel:SetScript("OnDragStart", self.panel.StartMoving)
    self.panel:SetScript("OnDragStop", self.panel.StopMovingOrSizing)
    self.panel:SetFrameStrata("HIGH")
    
    self.panel.TitleBg:SetHeight(30)
    self.panel.title = self.panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    self.panel.title:SetPoint("TOP", self.panel.TitleBg, "TOP", 0, -8)
    self.panel.title:SetText("TitanPerformance V7 - Statistics")
    
    self.panel:Hide()
end

function StatsPanelUI:CreateTabs()
    local tabNames = {
        { id = "general", text = "General" },
        { id = "levels", text = "Levels" },
        { id = "zones", text = "Zones" },
        { id = "hourly", text = "Hourly" },        -- NEW TAB
        { id = "professions", text = "Professions" },  -- NEW TAB
        { id = "mobs", text = "Mobs" },            -- NEW TAB
        { id = "daily", text = "Daily" },
        { id = "events", text = "Events" },
    }
    
    -- Adjust layout for more tabs (two rows)
    local tabWidth = Constants.UI.STATS_PANEL.TAB_WIDTH
    local tabHeight = Constants.UI.STATS_PANEL.TAB_HEIGHT
    local startX = 10
    local startY = -35
    local tabsPerRow = 5
    
    for i, tabInfo in ipairs(tabNames) do
        local tab = CreateFrame("Button", nil, self.panel)
        tab:SetSize(tabWidth, tabHeight)
        
        -- Calculate position (two rows)
        local row = math.floor((i - 1) / tabsPerRow)
        local col = (i - 1) % tabsPerRow
        tab:SetPoint("TOPLEFT", self.panel, "TOPLEFT", startX + col * (tabWidth + 5), startY - row * (tabHeight + 3))
        
        tab:SetNormalFontObject("GameFontNormal")
        tab:SetHighlightFontObject("GameFontHighlight")
        tab:SetText(tabInfo.text)
        
        tab.bg = tab:CreateTexture(nil, "BACKGROUND")
        tab.bg:SetAllPoints(tab)
        tab.bg:SetColorTexture(0.2, 0.2, 0.2, 0.8)
        
        local selfRef = self
        tab:SetScript("OnClick", function()
            selfRef:SwitchTab(tabInfo.id)
        end)
        
        self.tabs[tabInfo.id] = tab
    end
end

function StatsPanelUI:CreateContent()
    self.panel.Content = CreateFrame("Frame", nil, self.panel)
    self.panel.Content:SetSize(Constants.UI.STATS_PANEL.WIDTH - 20, Constants.UI.STATS_PANEL.HEIGHT - 80)
    self.panel.Content:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 10, -70)
    
    self.panel.ScrollFrame = CreateFrame("ScrollFrame", nil, self.panel.Content, "UIPanelScrollFrameTemplate")
    self.panel.ScrollFrame:SetPoint("TOPLEFT", self.panel.Content, "TOPLEFT", 0, 0)
    self.panel.ScrollFrame:SetPoint("BOTTOMRIGHT", self.panel.Content, "BOTTOMRIGHT", -25, 0)
    
    self.panel.ScrollChild = CreateFrame("Frame")
    self.panel.ScrollChild:SetSize(Constants.UI.STATS_PANEL.WIDTH - 50, 300)
    self.panel.ScrollFrame:SetScrollChild(self.panel.ScrollChild)
    
    self.panel.Text = self.panel.ScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self.panel.Text:SetPoint("TOPLEFT", self.panel.ScrollChild, "TOPLEFT", 5, -5)
    self.panel.Text:SetJustifyH("LEFT")
    self.panel.Text:SetSpacing(2)
end

-- ============================================================================
-- УПРАВЛЕНИЕ ВКЛАДКАМИ
-- ============================================================================

function StatsPanelUI:SwitchTab(tabId)
    self.currentTab = tabId
    
    for id, tab in pairs(self.tabs) do
        if id == tabId then
            tab.bg:SetColorTexture(0.3, 0.5, 0.8, 0.8)
        else
            tab.bg:SetColorTexture(0.2, 0.2, 0.2, 0.8)
        end
    end
    
    self:UpdateContent()
end

function StatsPanelUI:UpdateContent()
    if not self.panel or not self.panel:IsShown() then
        return
    end
    
    local text = ""
    
    if self.currentTab == "general" then
        text = self:GetGeneralContent()
    elseif self.currentTab == "levels" then
        text = self:GetLevelsContent()
    elseif self.currentTab == "zones" then
        text = self:GetZonesContent()
    elseif self.currentTab == "hourly" then
        text = self:GetHourlyContent()
    elseif self.currentTab == "professions" then
        text = self:GetProfessionsContent()
    elseif self.currentTab == "mobs" then
        text = self:GetMobsContent()
    elseif self.currentTab == "daily" then
        text = self:GetDailyContent()
    elseif self.currentTab == "events" then
        text = self:GetEventsContent()
    end
    
    self.panel.Text:SetText(text)
end

-- ============================================================================
-- КОНТЕНТ ВКЛАДОК
-- ============================================================================

function StatsPanelUI:GetGeneralContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local summary = self.statsService:GetSessionSummary()
    if not summary then
        return "No session data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Current Session ===" .. Constants.COLORS.RESET,
        "",
        "Stage: " .. Formatters.FormatStageName(summary.stage),
        "Status: " .. Formatters.FormatSessionStatus(summary.status, true),
        "Duration: " .. summary.durationFormatted,
        "",
        Constants.COLORS.YELLOW .. "Progress:" .. Constants.COLORS.RESET,
        "XP: " .. Formatters.FormatNumber(summary.xp) .. " (" .. Formatters.FormatPerHour(summary.xph, "XP") .. ")",
        "Gold: " .. Formatters.FormatGoldCompact(summary.totalGold) .. " (" .. Formatters.FormatPerHour(summary.gph, "g") .. ")",
        "Mobs: " .. Formatters.FormatNumber(summary.mobs) .. " (" .. Formatters.FormatPerHour(summary.mph, "mobs") .. ")",
        "",
        Constants.COLORS.YELLOW .. "Statistics:" .. Constants.COLORS.RESET,
        "Quests: " .. summary.quests,
        "Deaths: " .. Constants.COLORS.RED .. summary.deaths .. Constants.COLORS.RESET,
        "Stuck: " .. (summary.stuck > 0 and Constants.COLORS.RED .. summary.stuck .. Constants.COLORS.RESET or summary.stuck),
        "Zones: " .. summary.zonesVisited,
    }
    
    return table.concat(lines, "\n")
end

function StatsPanelUI:GetLevelsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local levelsStats = self.statsService:GetAllLevelsStats()
    if #levelsStats == 0 then
        return "No level data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Level Progress ===" .. Constants.COLORS.RESET,
        "",
        string.format("%-8s %-10s %-12s %-10s %-8s %-8s %-8s",
            "Level", "Time", "XP", "XPH", "Mobs", "Deaths", "Stuck"),
        string.rep("-", 70),
    }
    
    for _, level in ipairs(levelsStats) do
        table.insert(lines, string.format(
            "%-8d %-10s %-12s %-10s %-8d %-8d %-8d",
            level.level,
            level.durationFormatted,
            Formatters.FormatNumber(level.xpGained),
            Formatters.FormatNumber(level.xph),
            level.mobsKilled,
            level.deaths,
            level.stuckCount
        ))
    end
    
    -- Добавляем общую сводку
    local summary = self.statsService:GetLevelsSummary()
    if summary then
        table.insert(lines, "")
        table.insert(lines, Constants.COLORS.YELLOW .. "=== Summary ===" .. Constants.COLORS.RESET)
        table.insert(lines, string.format("Total Time: %s", Formatters.FormatDuration(summary.totalDuration)))
        table.insert(lines, string.format("Total XP: %s", Formatters.FormatNumber(summary.totalXP)))
        table.insert(lines, string.format("Total Mobs: %d", summary.totalMobs))
        table.insert(lines, string.format("Total Deaths: %d", summary.totalDeaths))
        table.insert(lines, string.format("Avg Time/Level: %s", Formatters.FormatDuration(summary.avgTimePerLevel)))
    end
    
    return table.concat(lines, "\n")
end

function StatsPanelUI:GetZonesContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Zone Statistics ===" .. Constants.COLORS.RESET,
        "",
    }
    
    -- Самая опасная зона
    local dangerous = self.statsService:GetMostDangerousZone()
    if dangerous then
        table.insert(lines, Constants.COLORS.RED .. "Most Dangerous: " .. Constants.COLORS.RESET .. 
            (dangerous.name or ("Zone " .. dangerous.zoneId)) .. 
            " (" .. dangerous.deaths .. " deaths)")
    end
    
    -- Самая прибыльная зона
    local profitable = self.statsService:GetMostProfitableZone()
    if profitable then
        table.insert(lines, Constants.COLORS.GREEN .. "Most Profitable: " .. Constants.COLORS.RESET .. 
            (profitable.name or ("Zone " .. profitable.zoneId)) .. 
            " (" .. Formatters.FormatGold(profitable.goldGained) .. ")")
    end
    
    table.insert(lines, "")
    
    -- Топ зон по времени
    local topZones = self.statsService:GetTopZonesByMetric("time", 10)
    if #topZones > 0 then
        table.insert(lines, Constants.COLORS.YELLOW .. "=== Top Zones by Time ===" .. Constants.COLORS.RESET)
        for i, zone in ipairs(topZones) do
            table.insert(lines, string.format("%d. %s - %s (%d deaths, %d mobs)",
                i,
                zone.data.name or ("Zone " .. zone.zoneId),
                Formatters.FormatDuration(zone.data.time),
                zone.data.deaths or 0,
                zone.data.mobs or 0
            ))
        end
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
-- НОВЫЕ ВКЛАДКИ (ФАЗА 4)
-- ============================================================================

--- Получает контент для вкладки Hourly
function StatsPanelUI:GetHourlyContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local hourlyStats = self.statsService:GetHourlyStats()
    if #hourlyStats == 0 then
        return "No hourly data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Hourly Statistics ===" .. Constants.COLORS.RESET,
        "",
        string.format("%-6s %-8s %-6s %-10s %-10s %-8s %-6s %-6s %-6s %-10s",
            "Hour", "Time", "Level", "XP", "XPH", "Gold", "Mobs", "Dths", "Stuck", "Stage"),
        string.rep("-", 90),
    }
    
    for _, hour in ipairs(hourlyStats) do
        local levelStr = tostring(hour.level)
        if hour.hadLevelUp then
            levelStr = levelStr .. "->" .. (hour.levelUpTo or "?")
        end
        
        table.insert(lines, string.format(
            "%-6s %-8s %-6s %-10s %-10s %-8s %-6s %-6s %-6s %-10s",
            string.format("%02d:00", hour.hour),
            hour.timeFormatted,
            levelStr,
            Formatters.FormatNumber(hour.xp),
            Formatters.FormatNumber(hour.xph),
            Formatters.FormatGold(hour.gold),
            hour.mobs,
            hour.deaths,
            hour.stuck,
            hour.stage
        ))
    end
    
    -- Добавляем топ часы
    table.insert(lines, "")
    table.insert(lines, Constants.COLORS.YELLOW .. "=== Top Hours ===" .. Constants.COLORS.RESET)
    
    local topXPH = self.statsService:GetMostProductiveHour("xp")
    if topXPH then
        table.insert(lines, string.format("Best XP/h: %02d:00 (%s XP/h)", 
            topXPH.hour, Formatters.FormatNumber(topXPH.xph)))
    end
    
    local topGPH = self.statsService:GetMostProductiveHour("gold")
    if topGPH then
        table.insert(lines, string.format("Best Gold/h: %02d:00 (%s g/h)", 
            topGPH.hour, Formatters.FormatNumber(topGPH.gph)))
    end
    
    return table.concat(lines, "\n")
end

--- Получает контент для вкладки Professions
function StatsPanelUI:GetProfessionsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local professions = self.statsService:GetAllProfessions()
    if #professions == 0 then
        return "No profession data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Profession Progress ===" .. Constants.COLORS.RESET,
        "",
    }
    
    for _, prof in ipairs(professions) do
        local progressBar = self:CreateProgressBar(prof.progressPercent, 20)
        local status = prof.isMaxed and "(MAX)" or 
            string.format("(%d/%d)", prof.currentSkill, prof.maxSkill)
        
        table.insert(lines, string.format("%s %s %d%% %s",
            prof.name,
            progressBar,
            prof.progressPercent,
            status
        ))
        
        -- Показываем milestones
        if prof.milestones and #prof.milestones > 0 then
            table.insert(lines, "  Milestones:")
            for i, milestone in ipairs(prof.milestones) do
                if i <= 5 then -- Показываем только последние 5
                    table.insert(lines, string.format("    %d skill at %s",
                        milestone.skill,
                        Formatters.FormatTime(milestone.timestamp, "%Y-%m-%d %H:%M")
                    ))
                end
            end
        end
        
        table.insert(lines, "")
    end
    
    -- Профессии близкие к повышению
    local nearLevelUp = self.statsService:GetProfessionsNearLevelUp(90)
    if #nearLevelUp > 0 then
        table.insert(lines, Constants.COLORS.YELLOW .. "=== Near Level Up ===" .. Constants.COLORS.RESET)
        for _, prof in ipairs(nearLevelUp) do
            table.insert(lines, string.format("%s: %d/%d (%d%%)",
                prof.name,
                prof.currentSkill,
                prof.maxSkill,
                prof.progressPercent
            ))
        end
    end
    
    return table.concat(lines, "\n")
end

--- Вспомогательный метод для создания прогресс-бара
function StatsPanelUI:CreateProgressBar(percent, width)
    width = width or 20
    local filled = math.floor((percent / 100) * width)
    local empty = width - filled
    return "[" .. string.rep("=", filled) .. string.rep("-", empty) .. "]"
end

--- Получает контент для вкладки Mobs
function StatsPanelUI:GetMobsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local session = self.statsService.db:GetCurrentSession()
    if not session or not session.killedMobs or not next(session.killedMobs) then
        return "No mob data available"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Killed Mobs (Current Session) ===" .. Constants.COLORS.RESET,
        "",
    }
    
    -- Сортируем мобов по количеству убийств
    local mobs = {}
    for name, count in pairs(session.killedMobs) do
        table.insert(mobs, { name = name, count = count })
    end
    table.sort(mobs, function(a, b) return a.count > b.count end)
    
    local totalKills = 0
    for _, mob in ipairs(mobs) do
        table.insert(lines, string.format("  %-30s %d", mob.name, mob.count))
        totalKills = totalKills + mob.count
    end
    
    table.insert(lines, "")
    table.insert(lines, string.format("Total: %d mobs killed", totalKills))
    
    -- Добавляем статистику по зонам
    table.insert(lines, "")
    table.insert(lines, Constants.COLORS.YELLOW .. "=== Top Zones by Mobs ===" .. Constants.COLORS.RESET)
    
    local topZones = self.statsService:GetTopZonesByMetric("mobs", 5)
    for i, zone in ipairs(topZones) do
        table.insert(lines, string.format("%d. %s: %d mobs",
            i,
            zone.data.name or ("Zone " .. zone.zoneId),
            zone.data.mobs or 0
        ))
    end
    
    return table.concat(lines, "\n")
end

function StatsPanelUI:GetDailyContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local summary = self.statsService:GetDailySummary(7)
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Last 7 Days ===" .. Constants.COLORS.RESET,
        "",
        "Days: " .. summary.days,
        "Total Time: " .. summary.totalTimeFormatted,
        "",
        "XP: " .. Formatters.FormatNumber(summary.totalXP),
        "Gold: " .. Formatters.FormatGoldCompact(summary.totalGold),
        "Mobs: " .. Formatters.FormatNumber(summary.totalMobs),
        "Quests: " .. summary.totalQuests,
        "Deaths: " .. summary.totalDeaths,
        "",
        "Avg XP/day: " .. Formatters.FormatNumber(summary.avgXpPerDay),
        "Avg Gold/day: " .. Formatters.FormatGoldCompact(summary.avgGoldPerDay),
    }
    
    return table.concat(lines, "\n")
end

function StatsPanelUI:GetEventsContent()
    if not self.statsService then
        return "Stats service not available"
    end
    
    local events = self.statsService:GetRecentEvents(20)
    
    if #events == 0 then
        return "No events recorded"
    end
    
    local lines = {
        Constants.COLORS.YELLOW .. "=== Recent Events ===" .. Constants.COLORS.RESET,
        "",
    }
    
    for _, event in ipairs(events) do
        local timeStr = Formatters.FormatTime(event.timestamp, "%H:%M:%S")
        table.insert(lines, timeStr .. " - " .. (event.type or "unknown"))
    end
    
    return table.concat(lines, "\n")
end

-- ============================================================================
-- УПРАВЛЕНИЕ ОКНОМ
-- ============================================================================

function StatsPanelUI:Show()
    if self.panel then
        self.panel:Show()
        self:UpdateContent()
    end
end

function StatsPanelUI:Hide()
    if self.panel then
        self.panel:Hide()
    end
end

function StatsPanelUI:Toggle()
    if self.panel then
        if self.panel:IsShown() then
            self:Hide()
        else
            self:Show()
        end
    end
end

function StatsPanelUI:IsShown()
    return self.panel and self.panel:IsShown()
end

-- ============================================================================
-- ОБНОВЛЕНИЕ
-- ============================================================================

function StatsPanelUI:StartUpdateTimer()
    self:StopUpdateTimer()
    
    if C_Timer and C_Timer.NewTicker then
        self.updateTimer = C_Timer.NewTicker(Constants.INTERVALS.STATS_PANEL_UPDATE, function()
            self:UpdateContent()
        end)
    end
end

function StatsPanelUI:StopUpdateTimer()
    if self.updateTimer then
        self.updateTimer:Cancel()
        self.updateTimer = nil
    end
end

-- Публикация в глобальное пространство имен для доступа без require
_G.TitanPerformanceV7_UI_StatsPanelUI = StatsPanelUI

return StatsPanelUI
