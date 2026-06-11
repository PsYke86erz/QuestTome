-- QuestTome - book.lua
-- Das Buch selbst: Rahmen, Textur, Seitenflächen, Siegel, Ornamente, Animation.

QuestTome = QuestTome or {}
local addon = QuestTome
local API = addon.API
local L = addon.L

-------------------------------------------------------------------------------
-- Assets
-------------------------------------------------------------------------------

-- Buchtextur: 2048x1024-Canvas, Buch belegt x 123..1925.
local TEX        = "Interface\\AddOns\\QuestTome\\media\\Book.tga"
local TEX_L, TEX_R, TEX_T, TEX_B = 0.06006, 0.93994, 0.0, 1.0
local BOOK_ASPECT = 1.7598

-- Ornament-Atlas (512x256): Flourish-Linie oben, Wachssiegel darunter.
local ORN = "Interface\\AddOns\\QuestTome\\media\\Ornaments.tga"
local FLOURISH = { 0.0, 1.0,   0.0,   0.25 }   -- 512x64
local SEAL     = { 0.0, 0.25,  0.25,  0.75 }   -- 128x128

-- Schriften: Morpheus (WoW-Questfont) für Überschriften,
-- IM Fell English (mitgeliefert, OFL) für den Fließtext.
addon.FONT_HEADER = "Fonts\\MORPHEUS.TTF"
addon.FONT_BODY   = "Interface\\AddOns\\QuestTome\\media\\QuestTome-Book.ttf"
local FONT_FALLBACK = "Fonts\\FRIZQT__.TTF"

-- SetFont gibt false zurück, wenn die Datei fehlt -> sauberer Fallback.
function addon.SetFont(fs, kind, size, flags)
    local path = (kind == "header") and addon.FONT_HEADER or addon.FONT_BODY
    if not fs:SetFont(path, size, flags or "") then
        fs:SetFont(FONT_FALLBACK, size, flags or "")
    end
end

local BOOK_W = 980
local BOOK_H = math.floor(BOOK_W / BOOK_ASPECT + 0.5)   -- 557

-- Inhaltsflächen: exakt vermessene innere Pergament-Rechtecke
-- (größtes inneres Rechteck nach 14px-Erosion, siehe Build-Pipeline).
local LEFT_PAGE  = { x1 = 0.152, x2 = 0.490, y1 = 0.107, y2 = 0.852 }
local RIGHT_PAGE = { x1 = 0.511, x2 = 0.852, y1 = 0.091, y2 = 0.835 }

-- Tintenfarben
addon.COLORS = {
    ink      = { 0.20, 0.12, 0.05 },
    inkLight = { 0.35, 0.24, 0.12 },
    header   = { 0.42, 0.16, 0.08 },
    done     = { 0.10, 0.35, 0.10 },
    failed   = { 0.55, 0.08, 0.08 },
    id       = { 0.45, 0.38, 0.28 },
}

-------------------------------------------------------------------------------
-- Helfer
-------------------------------------------------------------------------------

local function AnchorRegion(parent, def)
    local fr = CreateFrame("Frame", nil, parent)
    fr:SetPoint("TOPLEFT", parent, "TOPLEFT",
        parent:GetWidth() * def.x1, -parent:GetHeight() * def.y1)
    fr:SetPoint("BOTTOMRIGHT", parent, "TOPLEFT",
        parent:GetWidth() * def.x2, -parent:GetHeight() * def.y2)
    return fr
end

-- Sanfter Einblend-Effekt fuer Seiteninhalte (Blättern, Questwechsel).
function addon.Fade(frame)
    if not frame then return end
    if not frame.qtFade and frame.CreateAnimationGroup then
        local ag = frame:CreateAnimationGroup()
        local a = ag:CreateAnimation("Alpha")
        if a and a.SetFromAlpha then
            a:SetFromAlpha(0.25)
            a:SetToAlpha(1)
            a:SetDuration(0.18)
            if a.SetSmoothing then a:SetSmoothing("OUT") end
            frame.qtFade = ag
        end
    end
    if frame.qtFade then
        frame.qtFade:Stop()
        frame.qtFade:Play()
    end
end

local function Flourish(parent, width)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(ORN)
    t:SetTexCoord(unpack(FLOURISH))
    t:SetSize(width, width / 8)
    t:SetVertexColor(1, 1, 1, 0.85)
    return t
end

-------------------------------------------------------------------------------
-- Aufbau
-------------------------------------------------------------------------------

function addon:CreateBook()
    local book = CreateFrame("Frame", "QuestTomeFrame", UIParent)
    addon.book = book
    book:SetSize(BOOK_W, BOOK_H)
    book:SetScale(QuestTomeDB.scale or 1.0)
    book:SetFrameStrata("HIGH")
    book:SetToplevel(true)
    book:Hide()

    if QuestTomeDB.point then
        local p = QuestTomeDB.point
        book:SetPoint(p[1], UIParent, p[1], p[2], p[3])
    else
        book:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end

    local bg = book:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(TEX)
    bg:SetTexCoord(TEX_L, TEX_R, TEX_T, TEX_B)

    book:SetMovable(true)
    book:EnableMouse(true)
    book:RegisterForDrag("LeftButton")
    book:SetScript("OnDragStart", book.StartMoving)
    book:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint()
        QuestTomeDB.point = { point, x, y }
    end)
    book:SetClampedToScreen(true)

    table.insert(UISpecialFrames, "QuestTomeFrame")
    book:SetScript("OnHide", function() API.PlayClose() end)

    -- Aufschlag-Animation (Fade + leichtes Aufgehen, defensiv gebaut)
    if book.CreateAnimationGroup then
        local ag = book:CreateAnimationGroup()
        local a = ag:CreateAnimation("Alpha")
        if a and a.SetFromAlpha then
            a:SetFromAlpha(0)
            a:SetToAlpha(1)
            a:SetDuration(0.22)
            if a.SetSmoothing then a:SetSmoothing("OUT") end
            local s = ag:CreateAnimation("Scale")
            if s and s.SetScaleFrom then
                s:SetScaleFrom(0.92, 0.92)
                s:SetScaleTo(1, 1)
                s:SetDuration(0.22)
                if s.SetOrigin then s:SetOrigin("CENTER", 0, 0) end
                if s.SetSmoothing then s:SetSmoothing("OUT") end
            end
            book.qtOpenAnim = ag
        end
    end
    book:SetScript("OnShow", function(self)
        if self.qtOpenAnim then self.qtOpenAnim:Stop() self.qtOpenAnim:Play() end
    end)

    -- Schließen: Wachssiegel oben rechts
    local close = CreateFrame("Button", nil, book)
    close:SetSize(46, 46)
    close:SetPoint("TOPRIGHT", book, "TOPRIGHT", 4, 10)
    local sealTex = close:CreateTexture(nil, "ARTWORK")
    sealTex:SetAllPoints()
    sealTex:SetTexture(ORN)
    sealTex:SetTexCoord(unpack(SEAL))
    if sealTex.SetRotation then sealTex:SetRotation(-0.14) end
    local sealHL = close:CreateTexture(nil, "HIGHLIGHT")
    sealHL:SetAllPoints()
    sealHL:SetTexture(ORN)
    sealHL:SetTexCoord(unpack(SEAL))
    if sealHL.SetRotation then sealHL:SetRotation(-0.14) end
    sealHL:SetVertexColor(1, 0.75, 0.6, 0.45)
    if sealHL.SetBlendMode then sealHL:SetBlendMode("ADD") end
    close:SetScript("OnClick", function() addon:Close() end)
    close:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(CLOSE or "Schließen", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function() GameTooltip:Hide() end)

    book.leftPage  = AnchorRegion(book, LEFT_PAGE)
    book.rightPage = AnchorRegion(book, RIGHT_PAGE)

    ----------------------------------------------------------------------
    -- Linke Seite: Kopf
    ----------------------------------------------------------------------
    local lp = book.leftPage

    local title = lp:CreateFontString(nil, "OVERLAY")
    addon.SetFont(title, "header", 23)
    title:SetPoint("TOP", lp, "TOP", 0, 0)
    title:SetTextColor(unpack(addon.COLORS.header))
    title:SetText(L["TITLE"])
    lp.title = title

    -- "Tagebuch von <Charaktername>"
    local owner = lp:CreateFontString(nil, "OVERLAY")
    addon.SetFont(owner, "body", 12)
    owner:SetPoint("TOP", title, "BOTTOM", 0, -1)
    owner:SetTextColor(unpack(addon.COLORS.inkLight))
    owner:SetText(string.format(L["DIARY_OF"], UnitName("player") or ""))
    lp.owner = owner

    local count = lp:CreateFontString(nil, "OVERLAY")
    addon.SetFont(count, "body", 11)
    count:SetPoint("TOP", owner, "BOTTOM", 0, -1)
    count:SetTextColor(unpack(addon.COLORS.id))
    lp.count = count

    local orn = Flourish(lp, lp:GetWidth() * 0.95)
    orn:SetPoint("TOP", count, "BOTTOM", 0, -1)

    -- Blättern
    local prev = CreateFrame("Button", nil, lp)
    prev:SetSize(26, 26)
    prev:SetPoint("BOTTOMLEFT", lp, "BOTTOMLEFT", 0, -4)
    prev:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
    prev:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
    prev:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled")
    prev:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    prev:SetScript("OnClick", function() addon:TurnPage(-1) end)
    lp.prev = prev

    local next_ = CreateFrame("Button", nil, lp)
    next_:SetSize(26, 26)
    next_:SetPoint("BOTTOMRIGHT", lp, "BOTTOMRIGHT", 0, -4)
    next_:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    next_:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
    next_:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled")
    next_:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    next_:SetScript("OnClick", function() addon:TurnPage(1) end)
    lp.next = next_

    local pageText = lp:CreateFontString(nil, "OVERLAY")
    addon.SetFont(pageText, "body", 11)
    pageText:SetPoint("BOTTOM", lp, "BOTTOM", 0, 2)
    pageText:SetTextColor(unpack(addon.COLORS.id))
    lp.pageText = pageText

    lp:EnableMouseWheel(true)
    lp:SetScript("OnMouseWheel", function(_, delta)
        addon:TurnPage(delta > 0 and -1 or 1)
    end)

    addon:CreateList(book.leftPage)
    addon:CreateDetail(book.rightPage)
end

-- Zentrale Blätter-Logik: klemmt, spielt Sound, faded.
function addon:TurnPage(dir)
    local entries = addon:GetVisibleEntries()
    local totalPages = math.max(1, math.ceil(#entries / addon.LIST_ROWS))
    local newPage = math.max(1, math.min(totalPages, addon.listPage + dir))
    if newPage == addon.listPage then return end
    addon.listPage = newPage
    API.PlayPageTurn()
    addon.Fade(addon.listContainer)
    addon:RefreshList()
end
