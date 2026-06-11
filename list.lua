-- QuestTome - list.lua
-- Linke Buchseite: handgeschriebene Questliste, Zonen als Kapitel.

QuestTome = QuestTome or {}
local addon = QuestTome
local API = addon.API
local L = addon.L

addon.LIST_ROWS = 14
local ROWS = addon.LIST_ROWS
local ROW_HEIGHT = 23

local rows = {}

local function OnRowClick(self)
    local entry = self.entry
    if not entry then return end
    if entry.isHeader then
        addon:ToggleHeader(entry.title)
    else
        if IsShiftKeyDown() and ChatEdit_TryInsertChatLink then
            local q = addon:GetQuestByID(entry.questID)
            if q then
                API.SelectQuestLogEntry(q.logIndex)
                local link = GetQuestLink and GetQuestLink(q.logIndex)
                if link then ChatEdit_TryInsertChatLink(link) return end
            end
        end
        addon:SelectQuest(entry.questID)
    end
end

local function OnRowEnter(self)
    self.hl:Show()
    local entry = self.entry
    if entry and not entry.isHeader and self.text:IsTruncated() then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(entry.title, 1, 0.82, 0)
        GameTooltip:Show()
    end
end

local function OnRowLeave(self)
    if not (self.entry and not self.entry.isHeader
            and self.entry.questID == addon.selectedQuestID) then
        self.hl:Hide()
    end
    GameTooltip:Hide()
end

function addon:CreateList(parent)
    local container = CreateFrame("Frame", nil, parent)
    container:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -66)
    container:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 28)
    addon.listContainer = container

    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, container)
        row:SetHeight(ROW_HEIGHT)
        row:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
        row:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -(i - 1) * ROW_HEIGHT)

        local hl = row:CreateTexture(nil, "BACKGROUND")
        hl:SetAllPoints()
        hl:SetColorTexture(0.55, 0.35, 0.10, 0.18)
        hl:Hide()
        row.hl = hl

        local glyph = row:CreateFontString(nil, "OVERLAY")
        addon.SetFont(glyph, "header", 14)
        glyph:SetPoint("LEFT", row, "LEFT", 0, 0)
        glyph:SetTextColor(unpack(addon.COLORS.header))
        row.glyph = glyph

        local watch = row:CreateTexture(nil, "OVERLAY")
        watch:SetSize(14, 14)
        watch:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        watch:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        watch:SetVertexColor(0.45, 0.22, 0.08)
        watch:Hide()
        row.watch = watch

        local text = row:CreateFontString(nil, "OVERLAY")
        text:SetPoint("LEFT", row, "LEFT", 14, 0)
        text:SetPoint("RIGHT", watch, "LEFT", -2, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        row.text = text

        row:SetScript("OnClick", OnRowClick)
        row:SetScript("OnEnter", OnRowEnter)
        row:SetScript("OnLeave", OnRowLeave)
        row:RegisterForClicks("LeftButtonUp")

        rows[i] = row
    end
end

local function Hex(c)
    return string.format("%02x%02x%02x",
        math.floor(c.r * 255 + 0.5),
        math.floor(c.g * 255 + 0.5),
        math.floor(c.b * 255 + 0.5))
end

function addon:RefreshList()
    if not (addon.book and addon.book:IsShown()) then return end

    local entries = addon:GetVisibleEntries()
    local totalPages = math.max(1, math.ceil(#entries / ROWS))
    if addon.listPage > totalPages then addon.listPage = totalPages end
    if addon.listPage < 1 then addon.listPage = 1 end

    local offset = (addon.listPage - 1) * ROWS
    local C = addon.COLORS

    for i = 1, ROWS do
        local row = rows[i]
        local entry = entries[offset + i]
        row.entry = entry

        if not entry then
            row:Hide()
        else
            row:Show()
            row.watch:Hide()
            row.hl:Hide()

            if entry.isHeader then
                row.glyph:SetText(entry.collapsed and "+" or "-")
                row.glyph:Show()
                addon.SetFont(row.text, "header", 15)
                row.text:SetTextColor(unpack(C.header))
                row.text:SetText(entry.title
                    .. " |cff8a7a5c(" .. entry.count .. ")|r")
            else
                row.glyph:Hide()
                addon.SetFont(row.text, "body", 13)

                -- Elite: tagID 1 (GetQuestTagInfo) oder Tag-String-Fallback
                local elite = (entry.tagID == 1 or entry.tag == (ELITE or "Elite"))
                              and "+" or ""
                local color = API.GetDifficultyColor(entry.level)
                local levelStr = string.format("|cff%s[%d%s]|r ",
                    Hex(color), entry.level, elite)

                local idStr = ""
                if QuestTomeDB.showIDs and entry.questID and entry.questID > 0 then
                    idStr = string.format(" |cff8a7a5c#%d|r", entry.questID)
                end

                local suffix = ""
                if entry.isComplete == 1 then
                    suffix = " |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
                elseif entry.isComplete == -1 then
                    suffix = " |TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t"
                end

                row.text:SetTextColor(unpack(C.ink))
                row.text:SetText(levelStr .. entry.title .. idStr .. suffix)

                if API.IsQuestWatched(entry.logIndex) then
                    row.watch:Show()
                end
                if entry.questID == addon.selectedQuestID then
                    row.hl:Show()
                end
            end
        end
    end

    local lp = addon.book.leftPage
    lp.count:SetText(string.format("%d / %d %s", addon.numQuests or 0, 20, L["QUESTS"]))
    lp.pageText:SetText(string.format(L["PAGE"], addon.listPage, totalPages))

    if addon.listPage <= 1 then lp.prev:Disable() else lp.prev:Enable() end
    if addon.listPage >= totalPages then lp.next:Disable() else lp.next:Enable() end
end
