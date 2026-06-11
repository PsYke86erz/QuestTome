-- QuestTome - detail.lua
-- Rechte Buchseite: Questdetails wie ein Tagebucheintrag.

QuestTome = QuestTome or {}
local addon = QuestTome
local API = addon.API
local L = addon.L

local scroll, content
local fsPool, fsUsed = {}, 0
local itemPool, itemUsed = {}, 0
local actionButtons = {}

-------------------------------------------------------------------------------
-- Pools
-------------------------------------------------------------------------------

local function GetFS()
    fsUsed = fsUsed + 1
    local fs = fsPool[fsUsed]
    if not fs then
        fs = content:CreateFontString(nil, "OVERLAY")
        fs:SetJustifyH("LEFT")
        fs:SetJustifyV("TOP")
        fs:SetWordWrap(true)
        fsPool[fsUsed] = fs
    end
    fs:Show()
    return fs
end

local function ItemTooltip(self)
    -- Selektion kann zwischenzeitlich gewechselt haben -> neu setzen,
    -- sonst zeigt der Tooltip Belohnungen der falschen Quest.
    local q = addon.selectedQuestID and addon:GetQuestByID(addon.selectedQuestID)
    if q then API.SelectQuestLogEntry(q.logIndex) end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetQuestLogItem(self.rewardType, self.rewardIndex)
    GameTooltip:Show()
end

local function ItemClick(self)
    local link = API.GetItemLink(self.rewardType, self.rewardIndex)
    if link and HandleModifiedItemClick then
        HandleModifiedItemClick(link)
    end
end

local function GetItemButton()
    itemUsed = itemUsed + 1
    local btn = itemPool[itemUsed]
    if not btn then
        btn = CreateFrame("Button", nil, content)
        btn:SetHeight(22)

        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetSize(18, 18)
        btn.icon:SetPoint("LEFT", btn, "LEFT", 2, 0)
        btn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        -- dezenter Tintenrahmen ums Icon
        btn.border = btn:CreateTexture(nil, "BACKGROUND")
        btn.border:SetPoint("TOPLEFT", btn.icon, "TOPLEFT", -1, 1)
        btn.border:SetPoint("BOTTOMRIGHT", btn.icon, "BOTTOMRIGHT", 1, -1)
        btn.border:SetColorTexture(0.25, 0.15, 0.07, 0.6)

        btn.text = btn:CreateFontString(nil, "OVERLAY")
        addon.SetFont(btn.text, "body", 12)
        btn.text:SetPoint("LEFT", btn.icon, "RIGHT", 5, 0)
        btn.text:SetPoint("RIGHT", btn, "RIGHT", 0, 0)
        btn.text:SetJustifyH("LEFT")
        btn.text:SetWordWrap(false)

        btn:SetScript("OnEnter", ItemTooltip)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        btn:SetScript("OnClick", ItemClick)
        itemPool[itemUsed] = btn
    end
    btn:Show()
    return btn
end

local function ResetPools()
    for i = 1, #fsPool do fsPool[i]:Hide() end
    for i = 1, #itemPool do itemPool[i]:Hide() end
    if content.qtTitleOrn then content.qtTitleOrn:Hide() end
    fsUsed, itemUsed = 0, 0
end

-------------------------------------------------------------------------------
-- Layout-Helfer
-------------------------------------------------------------------------------

local cursorY = 0

local function AddText(text, font, size, color, indent, spacingAfter)
    -- font: "header" | "body"
    local fs = GetFS()
    addon.SetFont(fs, font, size)
    fs:SetTextColor(color[1], color[2], color[3])
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", indent or 0, -cursorY)
    fs:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    fs:SetText(text)
    cursorY = cursorY + fs:GetStringHeight() + (spacingAfter or 4)
    return fs
end

local function AddGap(px)
    cursorY = cursorY + px
end

local function AddItemRow(rewardType, i, name, texture, numItems, isUsable)
    local btn = GetItemButton()
    btn.rewardType = rewardType
    btn.rewardIndex = i
    btn:ClearAllPoints()
    btn:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -cursorY)
    btn:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    btn.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")

    local label = name or "?"
    if numItems and numItems > 1 then
        label = label .. " |cff8a7a5cx" .. numItems .. "|r"
    end
    if isUsable == false then
        btn.text:SetTextColor(0.55, 0.08, 0.08)
    else
        btn.text:SetTextColor(unpack(addon.COLORS.ink))
    end
    btn.text:SetText(label)
    cursorY = cursorY + 24
end

local function MoneyString(copper)
    copper = copper or 0
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local out = {}
    if g > 0 then table.insert(out, g .. "|cffd4a017g|r") end
    if s > 0 then table.insert(out, s .. "|cff9da0a3s|r") end
    if c > 0 or #out == 0 then table.insert(out, c .. "|cffae6938c|r") end
    return table.concat(out, " ")
end

-------------------------------------------------------------------------------
-- Aufbau
-------------------------------------------------------------------------------

local function MakeActionButton(parent, label)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetHeight(20)

    btn.text = btn:CreateFontString(nil, "OVERLAY")
    addon.SetFont(btn.text, "header", 13)
    btn.text:SetAllPoints()
    btn.text:SetText(label)
    btn.text:SetTextColor(0.35, 0.20, 0.08)

    -- unterstrichene Tintennotiz
    btn.line = btn:CreateTexture(nil, "ARTWORK")
    btn.line:SetColorTexture(0.35, 0.20, 0.08, 0.5)
    btn.line:SetHeight(1)
    btn.line:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 1)
    btn.line:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 1)

    btn:SetScript("OnEnter", function(self)
        if self:IsEnabled() then self.text:SetTextColor(0.65, 0.40, 0.10) end
    end)
    btn:SetScript("OnLeave", function(self)
        self.text:SetTextColor(0.35, 0.20, 0.08)
    end)

    btn.SetEnabledLook = function(self, enabled)
        if enabled then
            self:Enable()
            self.text:SetTextColor(0.35, 0.20, 0.08)
            self.line:SetColorTexture(0.35, 0.20, 0.08, 0.5)
        else
            self:Disable()
            self.text:SetTextColor(0.55, 0.50, 0.42)
            self.line:SetColorTexture(0.55, 0.50, 0.42, 0.3)
        end
    end
    return btn
end

function addon:CreateDetail(parent)
    -- Scrollbarer Inhalt (Mausrad, keine sichtbare Leiste – bleibt Buch-Look)
    scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 30)

    addon.detailScroll = scroll
    content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(1) -- wird in Refresh gesetzt
    content:SetHeight(1)
    scroll:SetScrollChild(content)

    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
        local new = self:GetVerticalScroll() - delta * 40
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, new)))
    end)

    -- Scroll-Indikator: schmaler Tintenstrich am rechten Rand
    local thumb = parent:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(0.30, 0.18, 0.08, 0.35)
    thumb:SetWidth(2)
    thumb:Hide()
    scroll.thumb = thumb

    scroll:SetScript("OnVerticalScroll", function(self, offset)
        local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
        if maxScroll <= 0 then thumb:Hide() return end
        thumb:Show()
        local trackH = self:GetHeight()
        local thumbH = math.max(20, trackH * (trackH / content:GetHeight()))
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 6,
            -(offset / maxScroll) * (trackH - thumbH))
    end)

    -- Aktionszeile unten
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    bar:SetHeight(24)

    local track = MakeActionButton(bar, L["TRACK"])
    track:SetPoint("LEFT", bar, "LEFT", 0, 0)
    track:SetWidth(110)
    track:SetScript("OnClick", function()
        if addon.selectedQuestID then addon:ToggleTracking(addon.selectedQuestID) end
    end)

    local share = MakeActionButton(bar, L["SHARE"])
    share:SetPoint("CENTER", bar, "CENTER", 0, 0)
    share:SetWidth(80)
    share:SetScript("OnClick", function()
        if addon.selectedQuestID then addon:ShareQuest(addon.selectedQuestID) end
    end)

    local abandon = MakeActionButton(bar, L["ABANDON"])
    abandon:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    abandon:SetWidth(100)
    abandon.text:SetTextColor(0.55, 0.10, 0.08)
    abandon:SetScript("OnEnter", function(self)
        if self:IsEnabled() then self.text:SetTextColor(0.85, 0.15, 0.10) end
    end)
    abandon:SetScript("OnLeave", function(self)
        self.text:SetTextColor(0.55, 0.10, 0.08)
    end)
    abandon:SetScript("OnClick", function()
        if addon.selectedQuestID then addon:AbandonQuest(addon.selectedQuestID) end
    end)

    actionButtons.track, actionButtons.share, actionButtons.abandon = track, share, abandon
    addon.detailBar = bar
end

-------------------------------------------------------------------------------
-- Refresh
-------------------------------------------------------------------------------

function addon:RefreshDetail()
    if not (addon.book and addon.book:IsShown()) then return end

    ResetPools()
    cursorY = 0
    content:SetWidth(scroll:GetWidth())
    scroll:SetVerticalScroll(0)
    scroll.thumb:Hide()

    local C = addon.COLORS
    local q = addon.selectedQuestID and addon:GetQuestByID(addon.selectedQuestID)

    if not q then
        local msg = (addon.numQuests or 0) == 0 and L["EMPTY_LOG"] or L["NO_QUEST"]
        AddGap(40)
        local fs = AddText(msg, "header", 16, C.inkLight, 0, 0)
        fs:SetJustifyH("CENTER")
        actionButtons.track:SetEnabledLook(false)
        actionButtons.share:SetEnabledLook(false)
        actionButtons.abandon:SetEnabledLook(false)
        content:SetHeight(cursorY + 1)
        return
    end

    API.SelectQuestLogEntry(q.logIndex)
    local description, objectivesText = API.GetQuestLogQuestText()

    -- Titel
    local titleStr = q.title
    if q.frequency == 2 then titleStr = titleStr .. " " .. L["DAILY"] end
    AddText(titleStr, "header", 18, C.header, 0, 2)

    -- kleine Flourish-Linie unter dem Titel
    do
        local orn = content.qtTitleOrn
        if not orn then
            orn = content:CreateTexture(nil, "ARTWORK")
            orn:SetTexture("Interface\\AddOns\\QuestTome\\media\\Ornaments.tga")
            orn:SetTexCoord(0, 1, 0, 0.25)
            orn:SetVertexColor(1, 1, 1, 0.7)
            content.qtTitleOrn = orn
        end
        orn:ClearAllPoints()
        orn:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -cursorY)
        orn:SetSize(content:GetWidth() * 0.7, content:GetWidth() * 0.7 / 8)
        orn:Show()
        cursorY = cursorY + content:GetWidth() * 0.7 / 8 + 4
    end

    -- Meta-Zeile: Stufe, Tag, Status
    local color = API.GetDifficultyColor(q.level)
    local meta = string.format("|cff%02x%02x%02x%s %d|r",
        math.floor(color.r * 255 + 0.5),
        math.floor(color.g * 255 + 0.5),
        math.floor(color.b * 255 + 0.5),
        LEVEL or "Stufe", q.level)
    if q.tag and q.tag ~= "" then
        meta = meta .. "  |cff8a7a5c(" .. q.tag .. ")|r"
    end
    -- Typ-Guard: je nach Client-Build kann hier auch ein String ankommen.
    if type(q.suggestedGroup) == "number" and q.suggestedGroup > 1 then
        meta = meta .. "  |cff8a7a5c" .. string.format(L["GROUP_SUGGESTED"], q.suggestedGroup) .. "|r"
    end
    if q.isComplete == 1 then
        meta = meta .. "  |cff1a661a" .. L["COMPLETE"] .. "|r"
    elseif q.isComplete == -1 then
        meta = meta .. "  |cff8c1414" .. L["FAILED"] .. "|r"
    end
    AddText(meta, "body", 12, C.inkLight, 0, 2)

    if QuestTomeDB.showIDs and q.questID and q.questID > 0 then
        AddText(string.format(L["QUEST_ID"], q.questID),
            "body", 11, C.id, 0, 6)
    else
        AddGap(4)
    end

    -- Ziele
    local numObjectives = API.GetNumLeaderboards(q.logIndex)
    local requiredMoney = API.GetRequiredMoney(q.logIndex)

    if numObjectives > 0 or requiredMoney > 0
        or (objectivesText and objectivesText ~= "") then
        AddText(L["OBJECTIVES"], "header", 14, C.header, 0, 3)

        if numObjectives > 0 then
            for i = 1, numObjectives do
                local text, _, finished = API.GetLeaderboard(i, q.logIndex)
                if text then
                    local col = finished and C.done or C.ink
                    local prefix = finished
                        and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t "
                        or "- "
                    AddText(prefix .. text, "body", 13, col, 8, 3)
                end
            end
        elseif objectivesText and objectivesText ~= "" then
            local col = q.isComplete == 1 and C.done or C.ink
            AddText(objectivesText, "body", 13, col, 8, 3)
        end

        if requiredMoney > 0 then
            local has = (GetMoney and GetMoney() or 0) >= requiredMoney
            AddText((has and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " or "- ")
                .. (L["MONEY"] .. " ") .. MoneyString(requiredMoney),
                "body", 12, has and C.done or C.ink, 8, 3)
        end
        AddGap(8)
    end

    -- Beschreibung
    if description and description ~= "" then
        AddText(L["DESCRIPTION"], "header", 14, C.header, 0, 3)
        AddText(description, "body", 13.5, C.ink, 0, 4)
        AddGap(8)
    end

    -- Belohnungen
    local numRewards = API.GetNumRewards()
    local numChoices = API.GetNumChoices()
    local money = API.GetRewardMoney()
    local xp = API.GetRewardXP()

    if numRewards > 0 or numChoices > 0 or money > 0 or xp > 0 then
        AddText(L["REWARDS"], "header", 14, C.header, 0, 4)

        if numChoices > 0 then
            AddText(L["CHOOSE_REWARD"], "body", 12, C.inkLight, 0, 3)
            for i = 1, numChoices do
                local name, texture, numItems, _, isUsable = API.GetChoiceInfo(i)
                AddItemRow("choice", i, name, texture, numItems, isUsable)
            end
            AddGap(4)
        end

        for i = 1, numRewards do
            local name, texture, numItems, _, isUsable = API.GetRewardInfo(i)
            AddItemRow("reward", i, name, texture, numItems, isUsable)
        end

        if money > 0 then
            AddText(L["MONEY"] .. " " .. MoneyString(money),
                "body", 12, C.ink, 4, 3)
        end
        if xp > 0 then
            AddText(string.format(L["EXPERIENCE"],
                BreakUpLargeNumbers and BreakUpLargeNumbers(xp) or tostring(xp)),
                "body", 12, C.ink, 4, 3)
        end
    end

    AddGap(10)
    content:SetHeight(cursorY + 1)

    -- Buttons
    actionButtons.track:SetEnabledLook(true)
    actionButtons.track.text:SetText(
        API.IsQuestWatched(q.logIndex) and L["UNTRACK"] or L["TRACK"])
    actionButtons.share:SetEnabledLook(API.InParty() and API.IsPushable())
    actionButtons.abandon:SetEnabledLook(true)
end
