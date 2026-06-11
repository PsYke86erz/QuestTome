-- QuestTome - compat.lua
-- Schlanke API-Schicht: Classic Era 1.15.x und TBC 2.5.x.
-- Alles defensiv gekapselt, damit ein API-Drift nicht das ganze Addon zerlegt.

QuestTome = QuestTome or {}
local addon = QuestTome
local API = {}
addon.API = API

-- Projekterkennung
API.isTBC = (WOW_PROJECT_ID and WOW_PROJECT_BURNING_CRUSADE_CLASSIC
             and WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC) or false

-------------------------------------------------------------------------------
-- Quest Log Grundfunktionen (Era & TBC nutzen die alte Signatur)
-------------------------------------------------------------------------------

function API.GetNumQuestLogEntries()
    if GetNumQuestLogEntries then return GetNumQuestLogEntries() end
    return 0, 0
end

-- Rückgabe (Classic): title, level, questTag, isHeader, isCollapsed,
--                     isComplete, frequency, questID
function API.GetQuestLogTitle(index)
    if GetQuestLogTitle then return GetQuestLogTitle(index) end
end

function API.SelectQuestLogEntry(index)
    if SelectQuestLogEntry then SelectQuestLogEntry(index) end
end

function API.GetQuestLogSelection()
    if GetQuestLogSelection then return GetQuestLogSelection() end
    return 0
end

function API.GetQuestLogQuestText()
    if GetQuestLogQuestText then return GetQuestLogQuestText() end
    return "", ""
end

function API.ExpandAllHeaders()
    if ExpandQuestHeader then ExpandQuestHeader(0) end
end

-- Quest-Tag (Elite/Dungeon/Raid/PvP). Position 3 von GetQuestLogTitle ist in
-- 1.15/2.5 suggestedGroup (Zahl!), der Tag kommt aus GetQuestTagInfo.
function API.GetQuestTagInfo(questID)
    if GetQuestTagInfo then
        return GetQuestTagInfo(questID)            -- tagID, tagName
    end
    if C_QuestLog and C_QuestLog.GetQuestTagInfo then
        local info = C_QuestLog.GetQuestTagInfo(questID)
        if info then return info.tagID, info.tagName end
    end
end

-------------------------------------------------------------------------------
-- Ziele / Fortschritt
-------------------------------------------------------------------------------

function API.GetNumLeaderboards(index)
    if GetNumQuestLeaderBoards then return GetNumQuestLeaderBoards(index) or 0 end
    return 0
end

function API.GetLeaderboard(i, index)
    if GetQuestLogLeaderBoard then return GetQuestLogLeaderBoard(i, index) end
end

function API.GetRequiredMoney(index)
    if GetQuestLogRequiredMoney then return GetQuestLogRequiredMoney(index) or 0 end
    return 0
end

-------------------------------------------------------------------------------
-- Belohnungen (beziehen sich auf die aktuell selektierte Quest)
-------------------------------------------------------------------------------

function API.GetRewardMoney()
    if GetQuestLogRewardMoney then return GetQuestLogRewardMoney() or 0 end
    return 0
end

function API.GetRewardXP()
    if GetQuestLogRewardXP then return GetQuestLogRewardXP() or 0 end
    return 0
end

function API.GetNumRewards()
    if GetNumQuestLogRewards then return GetNumQuestLogRewards() or 0 end
    return 0
end

function API.GetNumChoices()
    if GetNumQuestLogChoices then return GetNumQuestLogChoices() or 0 end
    return 0
end

function API.GetRewardInfo(i)
    if GetQuestLogRewardInfo then return GetQuestLogRewardInfo(i) end
end

function API.GetChoiceInfo(i)
    if GetQuestLogChoiceInfo then return GetQuestLogChoiceInfo(i) end
end

function API.GetItemLink(rewardType, i)
    if GetQuestLogItemLink then return GetQuestLogItemLink(rewardType, i) end
end

-------------------------------------------------------------------------------
-- Tracking
-------------------------------------------------------------------------------

API.MAX_WATCHES = MAX_WATCHABLE_QUESTS or 5

function API.IsQuestWatched(index)
    if IsQuestWatched then return IsQuestWatched(index) end
    return false
end

function API.GetNumQuestWatches()
    if GetNumQuestWatches then return GetNumQuestWatches() or 0 end
    return 0
end

function API.AddQuestWatch(index)
    if AddQuestWatch then AddQuestWatch(index) end
end

function API.RemoveQuestWatch(index)
    if RemoveQuestWatch then RemoveQuestWatch(index) end
end

-------------------------------------------------------------------------------
-- Teilen / Abbrechen
-------------------------------------------------------------------------------

function API.IsPushable()
    if GetQuestLogPushable then return GetQuestLogPushable() end
    return false
end

function API.InParty()
    if GetNumGroupMembers then return GetNumGroupMembers() > 0 end
    if GetNumPartyMembers then return GetNumPartyMembers() > 0 end
    return false
end

function API.PushQuest()
    if QuestLogPushQuest then QuestLogPushQuest() end
end

function API.SetAbandonQuest()
    if SetAbandonQuest then SetAbandonQuest() end
end

function API.GetAbandonQuestName()
    if GetAbandonQuestName then return GetAbandonQuestName() end
    return ""
end

function API.GetAbandonQuestItems()
    if GetAbandonQuestItems then return GetAbandonQuestItems() end
end

-------------------------------------------------------------------------------
-- Schwierigkeitsfarbe (mit Fallback nach klassischer Formel)
-------------------------------------------------------------------------------

function API.GetDifficultyColor(level)
    if GetQuestDifficultyColor then
        return GetQuestDifficultyColor(level)
    end
    local playerLevel = UnitLevel("player") or 1
    local diff = level - playerLevel
    if diff >= 5 then
        return { r = 1.00, g = 0.10, b = 0.10 }
    elseif diff >= 3 then
        return { r = 1.00, g = 0.50, b = 0.25 }
    elseif diff >= -2 then
        return { r = 1.00, g = 0.82, b = 0.00 }
    elseif level > (playerLevel - (playerLevel >= 60 and 9 or math.floor(playerLevel / 5) + 5)) then
        return { r = 0.25, g = 0.75, b = 0.25 }
    else
        return { r = 0.50, g = 0.50, b = 0.50 }
    end
end

-------------------------------------------------------------------------------
-- Sounds
-------------------------------------------------------------------------------

function API.PlayOpen()
    local s = SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_OPEN or 844
    pcall(PlaySound, s)
end

function API.PlayClose()
    local s = SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_CLOSE or 845
    pcall(PlaySound, s)
end

function API.PlayPageTurn()
    local s = (SOUNDKIT and SOUNDKIT.IG_ABILITY_PAGE_TURN) or 1097
    pcall(PlaySound, s)
end
