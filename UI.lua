GPH = GPH or {}
GPH.UI = GPH.UI or {}

local UI = GPH.UI
local iconSize = 34
local iconGap = 5
local modeOrder = { "969", "single", "aoe" }
local guideOrder = { "protection", "holy", "retribution" }

local function getDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.ui = GuardianPaladinHelperDB.ui or {}
    if GuardianPaladinHelperDB.ui.compact == nil then
        GuardianPaladinHelperDB.ui.compact = true
    end
    return GuardianPaladinHelperDB.ui
end

local function getTalentDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.talentUi = GuardianPaladinHelperDB.talentUi or {}
    return GuardianPaladinHelperDB.talentUi
end

local function getAlertDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.alertUi = GuardianPaladinHelperDB.alertUi or {}
    return GuardianPaladinHelperDB.alertUi
end

local function getHealerDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.healerUi = GuardianPaladinHelperDB.healerUi or {}
    return GuardianPaladinHelperDB.healerUi
end

local function setTextColorByState(fontString, state)
    if state == "ok" then
        fontString:SetTextColor(0.2, 1.0, 0.35)
    elseif state == "used" then
        fontString:SetTextColor(0.45, 0.75, 1.0)
    else
        fontString:SetTextColor(1.0, 0.82, 0.0)
    end
end

local function savePosition(frame)
    local db = getDb()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    db.point = point
    db.relativePoint = relativePoint
    db.x = x
    db.y = y
end

local function applyPosition(frame)
    local db = getDb()
    frame:ClearAllPoints()
    frame:SetPoint(db.point or "CENTER", UIParent, db.relativePoint or "CENTER", db.x or 0, db.y or 80)
end

local function saveTalentPosition(frame)
    local db = getTalentDb()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    db.point = point
    db.relativePoint = relativePoint
    db.x = x
    db.y = y
end

local function applyTalentPosition(frame)
    local db = getTalentDb()
    frame:ClearAllPoints()
    if db.point then
        frame:SetPoint(db.point, UIParent, db.relativePoint or db.point, db.x or 0, db.y or 0)
    elseif PlayerTalentFrame and PlayerTalentFrame:IsShown() then
        frame:SetPoint("TOPLEFT", PlayerTalentFrame, "TOPRIGHT", -8, -10)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function saveAlertPosition(frame)
    local db = getAlertDb()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    db.point = point
    db.relativePoint = relativePoint
    db.x = x
    db.y = y
end

local function applyAlertPosition(frame)
    local db = getAlertDb()
    frame:ClearAllPoints()
    frame:SetPoint(db.point or "CENTER", UIParent, db.relativePoint or "CENTER", db.x or 0, db.y or -130)
end

local function saveHealerPosition(frame)
    local db = getHealerDb()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    db.point = point
    db.relativePoint = relativePoint
    db.x = x
    db.y = y
end

local function applyHealerPosition(frame)
    local db = getHealerDb()
    frame:ClearAllPoints()
    frame:SetPoint(db.point or "CENTER", UIParent, db.relativePoint or "CENTER", db.x or 0, db.y or -190)
end

local function createFont(parent, size, outline)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont("Fonts\\FRIZQT__.TTF", size or 11, outline or "OUTLINE")
    text:SetTextColor(1.0, 0.82, 0.0)
    return text
end

local function createIcon(parent, index)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(iconSize, iconSize)
    button:SetPoint("TOPLEFT", parent.iconsAnchor, "TOPLEFT", (index - 1) * (iconSize + iconGap), 0)

    button.icon = button:CreateTexture(nil, "BACKGROUND")
    button.icon:SetAllPoints(button)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    button.border = button:CreateTexture(nil, "BORDER")
    button.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.border:SetBlendMode("ADD")
    button.border:SetSize(iconSize + 22, iconSize + 22)
    button.border:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.border:Hide()

    button.learnableBorder = button:CreateTexture(nil, "BORDER")
    button.learnableBorder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.learnableBorder:SetBlendMode("ADD")
    button.learnableBorder:SetSize(iconSize + 14, iconSize + 14)
    button.learnableBorder:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.learnableBorder:SetVertexColor(0.3, 0.65, 1.0)
    button.learnableBorder:Hide()

    button.cooldownText = createFont(button, 12, "OUTLINE")
    button.cooldownText:SetPoint("CENTER", button, "CENTER", 0, 0)

    button.levelText = createFont(button, 9, "OUTLINE")
    button.levelText:SetPoint("BOTTOM", button, "BOTTOM", 0, 2)

    button:SetScript("OnEnter", function(self)
        if not self.spellKey then
            return
        end

        local spell = GPH.Spells.Get(self.spellKey)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if spell and spell.name then
            if spell.id and GameTooltip.SetSpellByID then
                GameTooltip:SetSpellByID(spell.id)
            else
                GameTooltip:SetText(spell.name)
            end
            if not GPH.Spells.IsKnown(self.spellKey) then
                if GPH.Spells.IsTrainableNow(self.spellKey) then
                    GameTooltip:AddLine(GPH.L.unknownSpell, 0.35, 0.7, 1.0)
                else
                    GameTooltip:AddLine(GPH.L.locked .. " - " .. GPH.L.levelShort .. " " .. tostring(GPH.Spells.GetRequiredLevel(self.spellKey) or "?"), 1, 0.25, 0.25)
                end
            end
        else
            GameTooltip:SetText(GPH.L.unknown)
        end
        GameTooltip:Show()
    end)

    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return button
end

local function initializeModeDropDown(self)
    for _, mode in ipairs(modeOrder) do
        local modeDef = GPH.Rotation.Modes[mode]
        local info = UIDropDownMenu_CreateInfo()
        info.text = modeDef.label
        info.value = mode
        info.checked = GPH.Rotation.GetMode() == mode
        info.func = function()
            if GPH.Rotation.SetMode(mode) then
                UIDropDownMenu_SetSelectedValue(self, mode)
                UI.Update()
            end
        end
        UIDropDownMenu_AddButton(info)
    end
end

local function initializeGuideDropDown(self)
    for _, guide in ipairs(guideOrder) do
        local guideDef = GPH.Talents.Guides[guide]
        local info = UIDropDownMenu_CreateInfo()
        info.text = guideDef.label
        info.value = guide
        info.checked = GPH.Talents.GetGuide() == guide
        info.func = function()
            if GPH.Talents.SetGuide(guide) then
                UIDropDownMenu_SetSelectedValue(self, guide)
                UI.UpdateTalentGuide()
                UI.Update()
            end
        end
        UIDropDownMenu_AddButton(info)
    end
end

local function createTalentTree(parent, tab)
    local tree = CreateFrame("Frame", nil, parent)
    tree:SetSize(230, 460)
    tree:SetPoint("TOPLEFT", parent.treeAnchor, "TOPLEFT", (tab - 1) * 240, 0)
    tree:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    tree:SetBackdropColor(0.02, 0.02, 0.02, 0.72)

    tree.title = createFont(tree, 12, "OUTLINE")
    tree.title:SetPoint("TOP", tree, "TOP", 0, -10)

    tree.points = createFont(tree, 12, "OUTLINE")
    tree.points:SetPoint("TOPLEFT", tree, "TOPLEFT", 12, -10)

    tree.cells = {}
    return tree
end

local function createTalentCell(parent)
    local cell = CreateFrame("Button", nil, parent)
    cell:SetSize(34, 34)

    cell.icon = cell:CreateTexture(nil, "BACKGROUND")
    cell.icon:SetAllPoints(cell)
    cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    cell.border = cell:CreateTexture(nil, "BORDER")
    cell.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    cell.border:SetBlendMode("ADD")
    cell.border:SetSize(50, 50)
    cell.border:SetPoint("CENTER", cell, "CENTER", 0, 0)

    cell.rank = createFont(cell, 10, "OUTLINE")
    cell.rank:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 3, -1)

    cell:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.talentName or GPH.L.unknown)
        GameTooltip:AddLine(GPH.L.current .. ": " .. tostring(self.currentRank or 0) .. " / " .. GPH.L.target .. ": " .. tostring(self.targetRank or 0), 1, 1, 1)
        GameTooltip:Show()
    end)

    cell:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return cell
end

function UI.Create()
    if UI.frame then
        return UI.frame
    end

    local frame = CreateFrame("Frame", "GuardianPaladinHelperFrame", UIParent)
    frame:SetSize(360, 118)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0.02, 0.02, 0.02, 0.86)
    applyPosition(frame)

    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition(self)
    end)

    frame.title = createFont(frame, 14, "OUTLINE")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -12)
    frame.title:SetText(GPH.L.title)

    frame.compactButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.compactButton:SetSize(46, 18)
    frame.compactButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -10)
    frame.compactButton:SetScript("OnClick", function()
        UI.SetCompact(not getDb().compact)
    end)

    frame.next = createFont(frame, 12, "OUTLINE")
    frame.next:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -35)

    frame.status = createFont(frame, 11, "OUTLINE")
    frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -55)
    frame.status:SetText(GPH.L.dragHint)

    frame.modeLabel = createFont(frame, 11, "OUTLINE")
    frame.modeLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -76)
    frame.modeLabel:SetText(GPH.L.modes .. ":")

    frame.modeDropDown = CreateFrame("Frame", "GuardianPaladinHelperModeDropDown", frame, "UIDropDownMenuTemplate")
    frame.modeDropDown:SetPoint("TOPLEFT", frame, "TOPLEFT", 58, -68)
    UIDropDownMenu_SetWidth(frame.modeDropDown, 120)
    UIDropDownMenu_Initialize(frame.modeDropDown, initializeModeDropDown)
    UIDropDownMenu_SetSelectedValue(frame.modeDropDown, GPH.Rotation.GetMode())

    frame.talents = createFont(frame, 10, "OUTLINE")
    frame.talents:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 64)
    frame.talents:SetWidth(390)
    frame.talents:SetJustifyH("LEFT")
    frame.talents:SetText(GPH.L.talents .. ": " .. GPH.L.unknown)

    frame.talentButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.talentButton:SetSize(88, 20)
    frame.talentButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -68)
    frame.talentButton:SetText(GPH.L.talents)
    frame.talentButton:SetScript("OnClick", function()
        UI.ToggleTalentGuide()
    end)

    frame.iconsAnchor = CreateFrame("Frame", nil, frame)
    frame.iconsAnchor:SetSize(390, iconSize)
    frame.iconsAnchor:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 16)

    frame.icons = {}
    for index = 1, 9 do
        frame.icons[index] = createIcon(frame, index)
    end

    frame:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = (self.elapsed or 0) + elapsed
        if self.elapsed >= 0.15 then
            self.elapsed = 0
            UI.Update()
        end
    end)

    UI.frame = frame
    UI.SetCompact(getDb().compact)
    return frame
end

function UI.SetCompact(compact)
    local frame = UI.frame
    getDb().compact = compact

    if not frame then
        return
    end

    if compact then
        frame:SetSize(360, 112)
        frame.title:SetText("GPH")
        frame.title:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
        frame.compactButton:SetText(GPH.L.expand)
        frame.modeLabel:Hide()
        frame.modeDropDown:Hide()
        frame.talents:Hide()
        frame.talentButton:SetSize(28, 18)
        frame.talentButton:ClearAllPoints()
        frame.talentButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -62, -10)
        frame.talentButton:SetText("T")
        frame.talentButton:Show()
        frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -54)
        frame.iconsAnchor:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 12)
    else
        frame:SetSize(430, 164)
        frame.title:SetText(GPH.L.title)
        frame.title:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
        frame.compactButton:SetText(GPH.L.compact)
        frame.modeLabel:Show()
        frame.modeDropDown:Show()
        frame.talents:Hide()
        frame.talentButton:SetSize(88, 20)
        frame.talentButton:ClearAllPoints()
        frame.talentButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -68)
        frame.talentButton:SetText(GPH.L.talents)
        frame.talentButton:Show()
        frame.status:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -55)
        frame.iconsAnchor:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 16)
    end

    UI.Update()
end

function UI.CreateHealerWatch()
    if UI.healerFrame then
        return UI.healerFrame
    end

    local frame = CreateFrame("Frame", "GuardianPaladinHelperHealerFrame", UIParent)
    frame:SetSize(300, 58)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0.02, 0.02, 0.02, 0.82)
    frame:SetBackdropBorderColor(0.2, 0.65, 1.0)
    applyHealerPosition(frame)

    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveHealerPosition(self)
    end)

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(34, 34)
    frame.icon:SetPoint("LEFT", frame, "LEFT", 12, 0)
    frame.icon:SetTexture("Interface\\Icons\\Spell_Holy_SealOfProtection")

    frame.title = createFont(frame, 11, "OUTLINE")
    frame.title:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT", 8, -2)
    frame.title:SetText(GPH.L.healer)

    frame.status = createFont(frame, 12, "OUTLINE")
    frame.status:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT", 8, -22)
    frame.status:SetWidth(230)
    frame.status:SetJustifyH("LEFT")

    UI.healerFrame = frame
    UI.UpdateHealerWatch()
    return frame
end

function UI.UpdateHealerWatch()
    local frame = UI.healerFrame
    if not frame or not GPH.Healer then
        return
    end

    local state = GPH.Healer.State
    local spell = state.recommendation and GPH.Spells.Get(state.recommendation) or nil

    if spell and spell.icon then
        frame.icon:SetTexture(spell.icon)
    else
        frame.icon:SetTexture("Interface\\Icons\\Spell_Holy_SealOfProtection")
    end

    if not state.name then
        frame:SetBackdropBorderColor(0.55, 0.55, 0.55)
        frame.status:SetText(GPH.L.healerMissing .. " (" .. GPH.L.healerAuto .. ")")
        frame.status:SetTextColor(0.75, 0.75, 0.75)
        frame:Show()
        return
    end

    if state.danger then
        frame:SetBackdropBorderColor(1.0, 0.2, 0.1)
        if spell and spell.name then
            frame.status:SetText(state.name .. " - " .. GPH.L.useSpell .. ": " .. spell.name)
        else
            frame.status:SetText(state.name .. " - " .. GPH.L.healerDanger)
        end
        frame.status:SetTextColor(1.0, 0.25, 0.15)
        frame:Show()
    else
        frame:SetBackdropBorderColor(0.2, 0.65, 1.0)
        frame.status:SetText(state.name .. " - " .. GPH.L.healerSafe)
        frame.status:SetTextColor(0.35, 0.85, 1.0)
        frame:Show()
    end
end

function UI.CreateAlertFrame()
    if UI.alertFrame then
        return UI.alertFrame
    end

    local frame = CreateFrame("Frame", "GuardianPaladinHelperAlertFrame", UIParent)
    frame:SetSize(460, 110)
    frame:SetFrameStrata("HIGH")
    frame:SetFrameLevel(950)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(false)
    frame:RegisterForDrag("LeftButton")
    applyAlertPosition(frame)

    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveAlertPosition(self)
    end)

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(34, 34)
    frame.icon:SetPoint("CENTER", frame, "CENTER", -150, 0)

    frame.text = createFont(frame, 25, "THICKOUTLINE")
    frame.text:SetPoint("CENTER", frame, "CENTER", 20, 0)
    frame.text:SetWidth(410)
    frame.text:SetJustifyH("CENTER")

    frame:SetScript("OnUpdate", function(self)
        if not self.started or not GetTime then
            return
        end

        local elapsed = GetTime() - self.started
        local duration = self.duration or 1.65
        local progress = elapsed / duration
        if progress >= 1 then
            self:Hide()
            return
        end

        local y = progress * 56
        local alpha = 1
        if progress > 0.65 then
            alpha = (1 - progress) / 0.35
        end

        self.text:ClearAllPoints()
        self.text:SetPoint("CENTER", self, "CENTER", 20, y)
        self.icon:ClearAllPoints()
        self.icon:SetPoint("RIGHT", self.text, "LEFT", -10, 0)
        self.text:SetAlpha(alpha)
        self.icon:SetAlpha(alpha)

        if progress < 0.18 then
            local scale = 1.18 - progress
            self.text:SetScale(scale)
            self.icon:SetScale(scale)
        else
            self.text:SetScale(1)
            self.icon:SetScale(1)
        end
    end)

    frame:Hide()
    UI.alertFrame = frame
    return frame
end

function UI.ShowAlert(alertType, message, icon)
    local frame = UI.CreateAlertFrame()
    frame.text:SetText(message or "")
    frame.icon:SetTexture(icon or "Interface\\Icons\\Ability_Creature_Poison_02")

    if alertType == "cleanse" then
        frame.text:SetTextColor(0.25, 1.0, 0.35)
    elseif alertType == "move" then
        frame.text:SetTextColor(1.0, 0.25, 0.15)
    else
        frame.text:SetTextColor(1.0, 0.82, 0.0)
    end

    frame.started = GetTime and GetTime() or 0
    frame.duration = 1.65
    frame.text:SetAlpha(1)
    frame.icon:SetAlpha(1)
    frame.text:SetScale(1)
    frame.icon:SetScale(1)
    frame:Show()
end

function UI.CreateTalentGuide()
    if UI.talentFrame then
        return UI.talentFrame
    end

    local frame = CreateFrame("Frame", "GuardianPaladinHelperTalentFrame", UIParent)
    frame:SetSize(760, 560)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0.02, 0.02, 0.02, 0.9)
    applyTalentPosition(frame)

    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveTalentPosition(self)
    end)

    frame.title = createFont(frame, 14, "OUTLINE")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -14)
    frame.title:SetText(GPH.L.talents)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.close:SetSize(70, 20)
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -18, -12)
    frame.close:SetText(GPH.L.close)
    frame.close:SetScript("OnClick", function()
        frame:Hide()
    end)

    frame.guideLabel = createFont(frame, 11, "OUTLINE")
    frame.guideLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -44)
    frame.guideLabel:SetText(GPH.L.guide .. ":")

    frame.guideDropDown = CreateFrame("Frame", "GuardianPaladinHelperGuideDropDown", frame, "UIDropDownMenuTemplate")
    frame.guideDropDown:SetPoint("TOPLEFT", frame, "TOPLEFT", 62, -36)
    UIDropDownMenu_SetWidth(frame.guideDropDown, 135)
    UIDropDownMenu_Initialize(frame.guideDropDown, initializeGuideDropDown)
    UIDropDownMenu_SetSelectedValue(frame.guideDropDown, GPH.Talents.GetGuide())

    frame.header = createFont(frame, 10, "OUTLINE")
    frame.header:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -76)
    frame.header:SetText(GPH.L.current .. " / " .. GPH.L.target)

    frame.treeAnchor = CreateFrame("Frame", nil, frame)
    frame.treeAnchor:SetSize(720, 460)
    frame.treeAnchor:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -86)

    frame.trees = {}
    for tab = 1, 3 do
        frame.trees[tab] = createTalentTree(frame, tab)
    end

    UI.talentFrame = frame
    UI.UpdateTalentGuide()
    return frame
end

function UI.ShowTalentGuide()
    local frame = UI.CreateTalentGuide()
    frame:Show()
    UI.UpdateTalentGuide()
end

function UI.ToggleTalentGuide()
    local frame = UI.CreateTalentGuide()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
        UI.UpdateTalentGuide()
    end
end

function UI.UpdateTalentGuide()
    local frame = UI.talentFrame
    if not frame then
        return
    end

    frame.title:SetText(GPH.L.talents .. " - " .. GPH.Talents.GetGuideDef().label)
    UIDropDownMenu_SetSelectedValue(frame.guideDropDown, GPH.Talents.GetGuide())

    if not GetTalentTabInfo or not GetNumTalents or not GetTalentInfo then
        return
    end

    for tab = 1, 3 do
        local tree = frame.trees[tab]
        local tabName, _, pointsSpent = GetTalentTabInfo(tab)
        tree.title:SetText(tabName or "")
        tree.points:SetText(tostring(pointsSpent or 0))

        for _, cell in pairs(tree.cells) do
            cell:Hide()
        end

        for index = 1, GetNumTalents(tab) do
            local name, icon, tier, column, currentRank, maxRank = GetTalentInfo(tab, index)
            if name then
                local targetRank = GPH.Talents.GetTargetRank(tab, tier, column, index)
                local cell = tree.cells[index]

                if not cell then
                    cell = createTalentCell(tree)
                    tree.cells[index] = cell
                end

                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT", tree, "TOPLEFT", 18 + ((column or 1) - 1) * 48, -44 - ((tier or 1) - 1) * 38)
                cell.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                cell.talentName = name
                cell.currentRank = currentRank or 0
                cell.targetRank = targetRank or 0
                cell.rank:SetText(tostring(currentRank or 0) .. "/" .. tostring(targetRank or maxRank or 0))

                if targetRank == 0 and (currentRank or 0) == 0 then
                    cell.icon:SetDesaturated(true)
                    cell.icon:SetVertexColor(0.45, 0.45, 0.45)
                    cell.border:Hide()
                elseif (currentRank or 0) < targetRank then
                    cell.icon:SetDesaturated(false)
                    cell.icon:SetVertexColor(1, 1, 1)
                    cell.border:Show()
                    cell.border:SetVertexColor(1.0, 0.2, 0.2)
                elseif (currentRank or 0) > targetRank or ((currentRank or 0) > 0 and targetRank == 0) then
                    cell.icon:SetDesaturated(false)
                    cell.icon:SetVertexColor(1, 1, 1)
                    cell.border:Show()
                    cell.border:SetVertexColor(1.0, 0.55, 0.1)
                else
                    cell.icon:SetDesaturated(false)
                    cell.icon:SetVertexColor(1, 1, 1)
                    cell.border:Show()
                    cell.border:SetVertexColor(1.0, 0.82, 0.0)
                end

                cell:Show()
            end
        end
    end
end

function UI.Show()
    local frame = UI.Create()
    frame:Show()
    getDb().visible = true
    UI.Update()
end

function UI.Hide()
    if UI.frame then
        UI.frame:Hide()
    end
    getDb().visible = false
end

function UI.Toggle()
    local frame = UI.Create()
    if frame:IsShown() then
        UI.Hide()
    else
        UI.Show()
    end
end

function UI.ResetPosition()
    local db = getDb()
    db.point = "CENTER"
    db.relativePoint = "CENTER"
    db.x = 0
    db.y = 80
    if UI.frame then
        applyPosition(UI.frame)
    end
end

function UI.Update()
    local frame = UI.frame
    if not frame or not frame:IsShown() then
        return
    end

    local nextKey = GPH.Rotation.GetNext()
    local nextSpell = nextKey and GPH.Spells.Get(nextKey) or nil
    local mode = GPH.Rotation.GetActiveMode()
    local state = GPH.Rotation.State.lastResult

    frame.talents:SetText(GPH.L.talents .. ": " .. GPH.Talents.GetSummary())
    UI.UpdateTalentGuide()

    if nextSpell and nextSpell.name then
        frame.next:SetText(GPH.L.nextSpell .. ": " .. nextSpell.name)
    else
        frame.next:SetText(GPH.L.nextSpell .. ": " .. GPH.L.noSpell)
    end

    if state == "ok" then
        frame.status:SetText(GPH.L.ok .. "  |  OK: " .. (GPH.Rotation.State.okCount or 0))
    elseif state == "used" then
        frame.status:SetText(GPH.L.used .. ": " .. (GPH.Rotation.State.lastSpell or ""))
    else
        frame.status:SetText(mode.description or GPH.L.dragHint)
    end
    setTextColorByState(frame.status, state)
    UIDropDownMenu_SetSelectedValue(frame.modeDropDown, GPH.Rotation.GetMode())

    local sequence = GPH.Rotation.GetSequence()
    for index, button in ipairs(frame.icons) do
        local key = sequence[index]
        button.spellKey = key

        if key then
            local known = GPH.Spells.IsKnown(key)
            button:Show()
            button.icon:SetTexture(GPH.Spells.GetIcon(key))
            button.icon:SetDesaturated(not known)
            button.border:Hide()
            button.learnableBorder:Hide()
            button.levelText:SetText("")

            local cooldown = GPH.Spells.GetCooldown(key)
            if cooldown and cooldown.remaining and cooldown.remaining > 1.0 then
                button.cooldownText:SetText(math.ceil(cooldown.remaining))
                button.icon:SetVertexColor(0.45, 0.45, 0.45)
            elseif not known then
                button.cooldownText:SetText("")
                if GPH.Spells.IsTrainableNow(key) then
                    button.levelText:SetText("!")
                    button.icon:SetVertexColor(0.62, 0.72, 0.95)
                    button.learnableBorder:Show()
                else
                    button.levelText:SetText(GPH.L.levelShort .. " " .. tostring(GPH.Spells.GetRequiredLevel(key) or "?"))
                    button.icon:SetVertexColor(0.38, 0.38, 0.38)
                end
            else
                button.cooldownText:SetText("")
                button.icon:SetVertexColor(1, 1, 1)
            end

            if key == nextKey then
                button.border:Show()
                button.border:SetVertexColor(1.0, 0.82, 0.0)
            end

        else
            button:Hide()
        end
    end
end
