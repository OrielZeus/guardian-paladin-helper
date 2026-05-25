GPH = GPH or {}

local addonName = "GuardianPaladinHelper"
local frame = CreateFrame("Frame")

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end

    local ok, result = pcall(fn, ...)
    if ok then
        return result
    end

    DEFAULT_CHAT_FRAME:AddMessage("|cffff5555[GPH error]|r " .. tostring(result))
    return nil
end

local function safeRegister(event)
    local ok, err = pcall(frame.RegisterEvent, frame, event)
    if not ok then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff5555[GPH event]|r " .. tostring(event) .. ": " .. tostring(err))
    end
end

local function printGph(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[GPH]|r " .. tostring(message))
end

local function ensureDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.ui = GuardianPaladinHelperDB.ui or {}
    GuardianPaladinHelperDB.rotation = GuardianPaladinHelperDB.rotation or {}
    GuardianPaladinHelperDB.healer = GuardianPaladinHelperDB.healer or {}
    GuardianPaladinHelperDB.alerts = GuardianPaladinHelperDB.alerts or {}

    if GuardianPaladinHelperDB.ui.visible == nil then
        GuardianPaladinHelperDB.ui.visible = true
    end
    if GuardianPaladinHelperDB.healer.mode == nil then
        GuardianPaladinHelperDB.healer.mode = "auto"
    end
    if GuardianPaladinHelperDB.alerts.enabled == nil then
        GuardianPaladinHelperDB.alerts.enabled = true
    end
end

local function isProtectionPaladinContext()
    local _, class = UnitClass("player")
    return class == "PALADIN"
end

local function showHelp()
    printGph(GPH.L.help1)
    printGph(GPH.L.help2)
    printGph(GPH.L.help3)
    printGph(GPH.L.help4)
    printGph(GPH.L.help5)
    printGph(GPH.L.help6)
    printGph(GPH.L.help7)
    printGph(GPH.L.help8)
    printGph(GPH.L.help9)
    printGph(GPH.L.help10)
end

local function printTalents()
    GPH.UI.ShowTalentGuide()
end

local getHealerUnit

local function printStatus()
    ensureDb()

    local mode = GPH.Rotation and GPH.Rotation.GetMode and GPH.Rotation.GetMode() or "?"
    local uiState = GuardianPaladinHelperDB.ui.visible and GPH.L.visible or GPH.L.hidden
    local compactState = GuardianPaladinHelperDB.ui.compact and GPH.L.enabled or GPH.L.disabled
    local healerMode = GuardianPaladinHelperDB.healer.mode or "auto"
    local healerUnit = getHealerUnit()
    local healerName = healerUnit and UnitName(healerUnit) or GPH.L.healerMissing
    local alertState = GuardianPaladinHelperDB.alerts.enabled and GPH.L.enabled or GPH.L.disabled

    printGph(GPH.L.status .. ": mode=" .. tostring(mode)
        .. " ui=" .. tostring(uiState)
        .. " mini=" .. tostring(compactState)
        .. " healer=" .. tostring(healerMode) .. "/" .. tostring(healerName)
        .. " alerts=" .. tostring(alertState))
end

local healerState = {
    unit = nil,
    name = nil,
    danger = false,
    recommendation = nil,
}
local playerGuid = nil
local lastMoveAlert = 0

local healerClasses = {
    PRIEST = true,
    DRUID = true,
    SHAMAN = true,
    PALADIN = true,
}

local function isValidFriendlyUnit(unit)
    return unit and UnitExists(unit) and UnitIsFriend("player", unit)
end

local function isHealerCandidate(unit)
    if not isValidFriendlyUnit(unit) or UnitIsUnit(unit, "player") then
        return false
    end

    local _, class = UnitClass(unit)
    if not healerClasses[class or ""] then
        return false
    end

    if UnitPowerType and UnitPowerType(unit) ~= 0 then
        return false
    end

    return true
end

local function findAutoHealer()
    local index = 1
    while index <= 4 do
        local unit = "party" .. index
        if isHealerCandidate(unit) then
            return unit
        end
        index = index + 1
    end
    return nil
end

function getHealerUnit()
    local db = GuardianPaladinHelperDB and GuardianPaladinHelperDB.healer or {}
    if db.mode == "manual" and isValidFriendlyUnit(db.unit) then
        return db.unit
    end
    return findAutoHealer()
end

local function chooseHealerSpell()
    local order = { "handReckoning", "righteousDefense", "handProtection", "handSacrifice" }
    local index = 1
    while index <= table.getn(order) do
        local key = order[index]
        if GPH.Spells and GPH.Spells.IsKnown and GPH.Spells.IsKnown(key) then
            local cooldown = GPH.Spells.GetCooldown(key)
            if cooldown and cooldown.ready then
                return key
            end
        end
        index = index + 1
    end
    return nil
end

local function mobTargetsHealer(mobUnit, healerUnit)
    if not UnitExists(mobUnit) then
        return false
    end
    if UnitCanAttack and not UnitCanAttack("player", mobUnit) then
        return false
    end

    local targetUnit = mobUnit .. "target"
    if UnitExists(targetUnit) and UnitIsUnit(targetUnit, healerUnit) then
        return true
    end

    if UnitThreatSituation then
        local status = UnitThreatSituation(healerUnit, mobUnit)
        if status and status >= 2 then
            return true
        end
    end

    return false
end

local function refreshHealerWatch()
    local healerUnit = getHealerUnit()
    local attackers = 0
    local watched = { "target", "focus", "mouseover", "party1target", "party2target", "party3target", "party4target" }

    healerState.unit = healerUnit
    healerState.name = healerUnit and UnitName(healerUnit) or nil

    if healerUnit then
        local index = 1
        while index <= table.getn(watched) do
            if mobTargetsHealer(watched[index], healerUnit) then
                attackers = attackers + 1
            end
            index = index + 1
        end
    end

    healerState.danger = attackers > 0
    healerState.recommendation = healerState.danger and chooseHealerSpell() or nil

    if GPH.UI and GPH.UI.UpdateHealerWatch then
        GPH.Healer = GPH.Healer or {}
        GPH.Healer.State = healerState
        GPH.UI.UpdateHealerWatch()
    end

    if healerState.danger and GuardianPaladinHelperDB.alerts.enabled and GPH.UI and GPH.UI.ShowAlert then
        local spell = healerState.recommendation and GPH.Spells.Get(healerState.recommendation) or nil
        local text = GPH.L.healerDanger .. ": " .. tostring(healerState.name or "?")
        if spell and spell.name then
            text = text .. " - " .. GPH.L.useSpell .. ": " .. spell.name
        end
        GPH.UI.ShowAlert("move", text, spell and spell.icon or "Interface\\Icons\\Spell_Holy_SealOfProtection")
    end
end

local function setHealer(value)
    ensureDb()
    if not value or value == "" or value == "auto" then
        GuardianPaladinHelperDB.healer.mode = "auto"
        GuardianPaladinHelperDB.healer.unit = nil
        refreshHealerWatch()
        return true
    end

    if value == "player" or string.match(value, "^party[1-4]$") then
        GuardianPaladinHelperDB.healer.mode = "manual"
        GuardianPaladinHelperDB.healer.unit = value
        refreshHealerWatch()
        return true
    end

    return false
end

local function focusHealer()
    local healerUnit = getHealerUnit()
    if healerUnit and SetFocus then
        local ok = pcall(SetFocus, healerUnit)
        if ok then
            printGph(GPH.L.healer .. ": " .. tostring(UnitName(healerUnit) or healerUnit))
        else
            printGph(GPH.L.focusFailed)
        end
    else
        printGph(GPH.L.healerMissing)
    end
end

local function scanPlayerAuras()
    if not GuardianPaladinHelperDB.alerts.enabled or not UnitDebuff or not GPH.UI or not GPH.UI.ShowAlert then
        return
    end

    local cleanseTypes = { Poison = true, Disease = true, Magic = true }
    local index = 1
    while index <= 40 do
        local name, rank, icon, count, debuffType = UnitDebuff("player", index)
        if not name then
            break
        end
        if debuffType and cleanseTypes[debuffType] then
            GPH.UI.ShowAlert("cleanse", GPH.L.alertCleanse .. ": " .. name, icon)
            return
        end
        index = index + 1
    end
end

local function scanCombatLog(...)
    if not GuardianPaladinHelperDB.alerts.enabled or not GPH.UI or not GPH.UI.ShowAlert then
        return
    end

    if not playerGuid and UnitGUID then
        playerGuid = UnitGUID("player")
    end

    local timestamp, eventType, hideCaster, sourceGuid, sourceName, sourceFlags, sourceRaidFlags, destGuid, destName, destFlags, destRaidFlags, spellId, spellName
    if CombatLogGetCurrentEventInfo then
        timestamp, eventType, hideCaster, sourceGuid, sourceName, sourceFlags, sourceRaidFlags, destGuid, destName, destFlags, destRaidFlags, spellId, spellName = CombatLogGetCurrentEventInfo()
    else
        timestamp, eventType, hideCaster, sourceGuid, sourceName, sourceFlags, sourceRaidFlags, destGuid, destName, destFlags, destRaidFlags, spellId, spellName = ...
    end

    if destGuid ~= playerGuid then
        return
    end

    if eventType ~= "SPELL_PERIODIC_DAMAGE" and eventType ~= "ENVIRONMENTAL_DAMAGE" then
        return
    end

    local now = GetTime and GetTime() or 0
    if now - lastMoveAlert < 1.8 then
        return
    end

    lastMoveAlert = now
    GPH.UI.ShowAlert("move", GPH.L.alertMove .. ": " .. tostring(spellName or sourceName or GPH.L.unknown), "Interface\\Icons\\Ability_Creature_Poison_02")
end

local function testAlerts(value)
    if value ~= "alertas" and value ~= "alerts" and value ~= "alert" then
        showHelp()
        return
    end

    if GPH.UI and GPH.UI.ShowAlert then
        GPH.UI.ShowAlert("move", GPH.L.alertMove .. "!", "Interface\\Icons\\Ability_Creature_Poison_02")
    end
end

local function handleSlash(input)
    input = string.lower(input or "")
    local command, value = string.match(input, "^(%S*)%s*(.-)$")

    if command == "" then
        GPH.UI.Toggle()
        return
    end

    if command == "show" then
        GPH.UI.Show()
    elseif command == "hide" then
        GPH.UI.Hide()
    elseif command == "reset" then
        GPH.UI.ResetPosition()
        GPH.UI.Show()
        printGph(GPH.L.resetDone)
    elseif command == "mode" then
        if GPH.Rotation.SetMode(value) then
            printGph(GPH.L.modeChanged .. " " .. value .. ".")
            GPH.UI.Update()
        else
            printGph(GPH.L.badMode)
            showHelp()
        end
    elseif command == "help" then
        showHelp()
    elseif command == "status" then
        printStatus()
    elseif command == "test" then
        testAlerts(value)
    elseif command == "talents" then
        printTalents()
    elseif command == "compact" then
        GPH.UI.SetCompact(true)
    elseif command == "expand" then
        GPH.UI.SetCompact(false)
    elseif command == "healer" then
        if not setHealer(value) then
            showHelp()
        end
    elseif command == "focushealer" then
        focusHealer()
    elseif command == "alerts" then
        ensureDb()
        if value == "off" then
            GuardianPaladinHelperDB.alerts.enabled = false
            printGph(GPH.L.alertsOff)
        else
            GuardianPaladinHelperDB.alerts.enabled = true
            printGph(GPH.L.alertsOn)
        end
    else
        showHelp()
    end
end

local function initialize()
    ensureDb()
    safeCall(GPH.Spells and GPH.Spells.ResolveAll)
    safeCall(GPH.Talents and GPH.Talents.Load)
    safeCall(GPH.Rotation and GPH.Rotation.Load)

    SLASH_GUARDIANPALADINHELPER1 = "/gph"
    SLASH_GUARDIANPALADINHELPER2 = "/guardianpaladinhelper"
    SlashCmdList.GUARDIANPALADINHELPER = handleSlash

    if not isProtectionPaladinContext() then
        printGph(GPH.L.notPaladin)
        return
    end

    safeCall(GPH.UI and GPH.UI.Create)
    safeCall(GPH.UI and GPH.UI.CreateAlertFrame)
    safeCall(GPH.UI and GPH.UI.CreateHealerWatch)
    safeCall(refreshHealerWatch)
    if GuardianPaladinHelperDB.ui.visible then
        safeCall(GPH.UI and GPH.UI.Show)
    end

    printGph(GPH.L.loaded)
end

local function hookTalentFrame()
    if GPH.talentHooked or not PlayerTalentFrame then
        return
    end

    GPH.talentHooked = true
    PlayerTalentFrame:HookScript("OnShow", function()
        if GPH.UI and GPH.UI.ShowTalentGuide then
            GPH.UI.ShowTalentGuide()
        end
    end)
end

safeRegister("ADDON_LOADED")
safeRegister("PLAYER_LOGIN")
safeRegister("PLAYER_ENTERING_WORLD")
safeRegister("SPELL_UPDATE_COOLDOWN")
safeRegister("UNIT_SPELLCAST_SUCCEEDED")
safeRegister("LEARNED_SPELL_IN_TAB")
safeRegister("CHARACTER_POINTS_CHANGED")
safeRegister("PLAYER_TALENT_UPDATE")
safeRegister("UNIT_AURA")
safeRegister("PLAYER_TARGET_CHANGED")
safeRegister("UNIT_TARGET")
safeRegister("PARTY_MEMBERS_CHANGED")
safeRegister("UNIT_HEALTH")
safeRegister("COMBAT_LOG_EVENT_UNFILTERED")

frame:SetScript("OnEvent", function(_, event, ...)
    local arg1, arg2 = ...
    if event == "ADDON_LOADED" then
        if arg1 == addonName then
            ensureDb()
        elseif arg1 == "Blizzard_TalentUI" then
            hookTalentFrame()
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        initialize()
        return
    end

    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if arg1 == "player" then
            safeCall(GPH.Rotation and GPH.Rotation.OnPlayerSpell, arg2)
            safeCall(GPH.UI and GPH.UI.Update)
        end
        return
    end

    if event == "UNIT_AURA" then
        if arg1 == "player" then
            safeCall(scanPlayerAuras)
        end
        return
    end

    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        safeCall(scanCombatLog, ...)
        return
    end

    if event == "PLAYER_TARGET_CHANGED" or event == "UNIT_TARGET" or event == "PARTY_MEMBERS_CHANGED" or event == "UNIT_HEALTH" then
        safeCall(refreshHealerWatch)
        return
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "SPELL_UPDATE_COOLDOWN" then
        hookTalentFrame()
        if event == "PLAYER_ENTERING_WORLD" and GPH.Spells and GPH.Spells.ResolveAll then
            safeCall(GPH.Spells.ResolveAll)
        end
        if GPH.UI and GPH.UI.Update then
            safeCall(GPH.UI.Update)
        end
        safeCall(refreshHealerWatch)
        safeCall(scanPlayerAuras)
    end

    if event == "LEARNED_SPELL_IN_TAB" then
        safeCall(GPH.Spells and GPH.Spells.ResolveAll)
        safeCall(GPH.UI and GPH.UI.Update)
    elseif event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
        safeCall(GPH.Talents and GPH.Talents.Refresh)
        safeCall(GPH.UI and GPH.UI.Update)
    end
end)
