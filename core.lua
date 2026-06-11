-- QuestTome - core.lua
-- Events, Datenmodell, SavedVariables, Slash-Befehle, Questlog-Ersatz.

QuestTome = QuestTome or {}
local addon = QuestTome
local API = addon.API
local L = addon.L

addon.quests = {}          -- flache Anzeige-Liste: Header + Quests
addon.selectedQuestID = nil
addon.listPage = 1

local DEFAULTS = {
    replace = true,
    showIDs = true,
    scale   = 1.0,
    point   = nil,         -- { point, x, y }
}

-------------------------------------------------------------------------------
-- Datenmodell: Questlog scannen
-------------------------------------------------------------------------------

local scanning = false

function addon:ScanQuestLog()
    if scanning then return end
    scanning = true

    -- Blizzard-Header nur aufklappen, wenn nötig: ExpandQuestHeader feuert
    -- selbst QUEST_LOG_UPDATE und würde sonst eine Event-Schleife auslösen.
    local numEntries, numQuests = API.GetNumQuestLogEntries()
    local anyCollapsed = false
    for i = 1, numEntries do
        local _, _, _, isHeader, isCollapsed = API.GetQuestLogTitle(i)
        if isHeader and isCollapsed then anyCollapsed = true break end
    end
    if anyCollapsed then
        addon.suppressNextUpdate = true
        API.ExpandAllHeaders()
        numEntries, numQuests = API.GetNumQuestLogEntries()
    end

    wipe(addon.quests)
    addon.numQuests = numQuests or 0

    local currentHeader = nil
    for i = 1, numEntries do
        -- Position 3 ist je nach Client-Build der Tag-STRING (1.15.x live,
        -- Vanilla-Stil) oder suggestedGroup als ZAHL (1.13-Stil). Wir prüfen
        -- den Typ zur Laufzeit statt einer Signatur zu vertrauen.
        local title, level, p3, isHeader, _, isComplete,
              frequency, questID, _, _, _, _, _, _, _, isHidden
            = API.GetQuestLogTitle(i)
        if title and isHidden ~= true then
            if isHeader then
                currentHeader = {
                    isHeader  = true,
                    title     = title,
                    collapsed = QuestTomeCharDB.collapsed[title] or false,
                    count     = 0,
                }
                table.insert(addon.quests, currentHeader)
            else
                if currentHeader then
                    currentHeader.count = currentHeader.count + 1
                end
                local tagID, tagName
                if questID and questID > 0 then
                    tagID, tagName = API.GetQuestTagInfo(questID)
                end
                if not tagName and type(p3) == "string" and p3 ~= "" then
                    tagName = p3   -- Fallback: Tag direkt aus dem Questlog
                end
                local suggestedGroup
                if type(p3) == "number" and p3 > 1 then
                    suggestedGroup = p3
                end
                table.insert(addon.quests, {
                    isHeader       = false,
                    title          = title,
                    level          = level or 0,
                    tagID          = tagID,
                    tag            = tagName,
                    suggestedGroup = suggestedGroup,
                    isComplete     = isComplete,
                    frequency      = frequency,
                    questID        = questID,
                    logIndex       = i,
                    header         = currentHeader and currentHeader.title or nil,
                })
            end
        end
    end

    -- Auswahl validieren
    if addon.selectedQuestID then
        local found = false
        for _, q in ipairs(addon.quests) do
            if not q.isHeader and q.questID == addon.selectedQuestID then
                found = true
                break
            end
        end
        if not found then addon.selectedQuestID = nil end
    end
    if not addon.selectedQuestID then
        for _, q in ipairs(addon.quests) do
            if not q.isHeader then
                addon.selectedQuestID = q.questID
                break
            end
        end
    end

    scanning = false
end

function addon:GetQuestByID(questID)
    for _, q in ipairs(addon.quests) do
        if not q.isHeader and q.questID == questID then return q end
    end
end

-- Sichtbare Liste (Collapse berücksichtigt)
function addon:GetVisibleEntries()
    local out = {}
    local skip = false
    for _, q in ipairs(addon.quests) do
        if q.isHeader then
            skip = q.collapsed
            table.insert(out, q)
        elseif not skip then
            table.insert(out, q)
        end
    end
    return out
end

-------------------------------------------------------------------------------
-- Aktionen
-------------------------------------------------------------------------------

function addon:SelectQuest(questID)
    local changed = (addon.selectedQuestID ~= questID)
    addon.selectedQuestID = questID
    local q = addon:GetQuestByID(questID)
    if q then API.SelectQuestLogEntry(q.logIndex) end
    if changed and addon.detailScroll then addon.Fade(addon.detailScroll) end
    addon:RefreshDetail()
    addon:RefreshList()
end

function addon:ToggleHeader(title)
    QuestTomeCharDB.collapsed[title] = not QuestTomeCharDB.collapsed[title] or nil
    addon:ScanQuestLog()
    addon:RefreshList()
end

function addon:ToggleTracking(questID)
    local q = addon:GetQuestByID(questID)
    if not q then return end
    if API.IsQuestWatched(q.logIndex) then
        API.RemoveQuestWatch(q.logIndex)
    else
        if API.GetNumQuestWatches() >= API.MAX_WATCHES then
            UIErrorsFrame:AddMessage(string.format(L["MAX_WATCH"], API.MAX_WATCHES), 1.0, 0.1, 0.1)
            return
        end
        API.AddQuestWatch(q.logIndex)
    end
    addon:RefreshDetail()
    addon:RefreshList()
end

function addon:ShareQuest(questID)
    local q = addon:GetQuestByID(questID)
    if not q then return end
    API.SelectQuestLogEntry(q.logIndex)
    API.PushQuest()
end

function addon:AbandonQuest(questID)
    local q = addon:GetQuestByID(questID)
    if not q then return end
    API.SelectQuestLogEntry(q.logIndex)
    API.SetAbandonQuest()
    local items = API.GetAbandonQuestItems()
    if items then
        StaticPopup_Hide("ABANDON_QUEST")
        StaticPopup_Show("ABANDON_QUEST_WITH_ITEMS", API.GetAbandonQuestName(), items)
    else
        StaticPopup_Hide("ABANDON_QUEST_WITH_ITEMS")
        StaticPopup_Show("ABANDON_QUEST", API.GetAbandonQuestName())
    end
end

-------------------------------------------------------------------------------
-- Öffnen / Schließen
-------------------------------------------------------------------------------

function addon:Toggle()
    if addon.book and addon.book:IsShown() then
        addon:Close()
    else
        addon:Open()
    end
end

function addon:Open(questID)
    if not addon.book then return end
    if questID then addon.selectedQuestID = questID end
    addon:ScanQuestLog()
    addon.book:Show()
    addon:RefreshAll()
    API.PlayOpen()
end

function addon:Close()
    if addon.book and addon.book:IsShown() then
        addon.book:Hide()   -- Sound kommt aus dem OnHide-Handler (auch bei ESC)
    end
end

function addon:RefreshAll()
    if not (addon.book and addon.book:IsShown()) then return end
    addon:RefreshList()
    addon:RefreshDetail()
end

-------------------------------------------------------------------------------
-- Standard-Questlog ersetzen
-------------------------------------------------------------------------------

local replacing = false
local function HookDefaultLog()
    if not QuestLogFrame then return end
    QuestLogFrame:HookScript("OnShow", function()
        if not QuestTomeDB.replace or replacing then return end
        replacing = true
        HideUIPanel(QuestLogFrame)
        if addon.book and addon.book:IsShown() then
            -- L-Taste bei offenem Buch: togglen, also schließen.
            addon:Close()
        else
            -- Falls extern (z.B. Tracker-Klick) eine Quest vorselektiert wurde:
            local sel = API.GetQuestLogSelection()
            if sel and sel > 0 then
                local _, _, _, isHeader, _, _, _, qid = API.GetQuestLogTitle(sel)
                if qid and not isHeader then addon.selectedQuestID = qid end
            end
            addon:Open()
        end
        replacing = false
    end)
end

-------------------------------------------------------------------------------
-- Events
-------------------------------------------------------------------------------

-- QUEST_LOG_UPDATE feuert in der Spielwelt sehr häufig (jeder Questfortschritt,
-- Zonenwechsel etc.). Wir sammeln Updates und scannen gebündelt nach 0.1s.
local throttle = CreateFrame("Frame")
throttle:Hide()
throttle:SetScript("OnUpdate", function(self, elapsed)
    self.t = (self.t or 0) + (elapsed or 0)
    if self.t >= 0.1 then
        self.t = 0
        self:Hide()
        if addon.book and addon.book:IsShown() then
            addon:ScanQuestLog()
            addon:RefreshAll()
        end
    end
end)
addon.refreshThrottle = throttle

local function QueueRefresh()
    throttle.t = 0
    throttle:Show()
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("QUEST_LOG_UPDATE")
f:RegisterEvent("UNIT_QUEST_LOG_CHANGED")

f:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "QuestTome" then
        QuestTomeDB = QuestTomeDB or {}
        for k, v in pairs(DEFAULTS) do
            if QuestTomeDB[k] == nil then QuestTomeDB[k] = v end
        end
        QuestTomeCharDB = QuestTomeCharDB or {}
        QuestTomeCharDB.collapsed = QuestTomeCharDB.collapsed or {}

        addon:CreateBook()
        HookDefaultLog()
        f:UnregisterEvent("ADDON_LOADED")

    elseif event == "PLAYER_ENTERING_WORLD" then
        addon:ScanQuestLog()

    elseif event == "QUEST_LOG_UPDATE"
        or (event == "UNIT_QUEST_LOG_CHANGED" and arg1 == "player") then
        -- Von unserem eigenen ExpandQuestHeader ausgelöstes Update ignorieren,
        -- sonst entsteht eine Scan->Expand->Event->Scan-Schleife.
        if addon.suppressNextUpdate then
            addon.suppressNextUpdate = nil
            return
        end
        if addon.book and addon.book:IsShown() then
            QueueRefresh()
        end
    end
end)

-------------------------------------------------------------------------------
-- Slash-Befehle
-------------------------------------------------------------------------------

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd4a017QuestTome:|r " .. msg)
end

SLASH_QUESTTOME1 = "/qt"
SLASH_QUESTTOME2 = "/questtome"
SlashCmdList["QUESTTOME"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")

    if cmd == "" then
        addon:Toggle()
    elseif cmd == "replace" then
        QuestTomeDB.replace = not QuestTomeDB.replace
        Print(QuestTomeDB.replace and L["REPLACE_ON"] or L["REPLACE_OFF"])
    elseif cmd == "ids" then
        QuestTomeDB.showIDs = not QuestTomeDB.showIDs
        Print(QuestTomeDB.showIDs and L["IDS_ON"] or L["IDS_OFF"])
        addon:RefreshAll()
    elseif cmd == "scale" then
        local s = tonumber(arg)
        if s and s >= 0.5 and s <= 2.0 then
            QuestTomeDB.scale = s
            if addon.book then addon.book:SetScale(s) end
        end
    elseif cmd == "reset" then
        QuestTomeDB.scale = 1.0
        QuestTomeDB.point = nil
        if addon.book then
            addon.book:SetScale(1.0)
            addon.book:ClearAllPoints()
            addon.book:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
        end
        Print(L["RESET_DONE"])
    else
        Print(L["HELP1"])
        for i = 2, 6 do DEFAULT_CHAT_FRAME:AddMessage(L["HELP" .. i]) end
    end
end
