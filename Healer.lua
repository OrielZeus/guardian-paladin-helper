GPH = GPH or {}
GPH.Healer = GPH.Healer or {}

local Healer = GPH.Healer

Healer.State = {
    mode = "auto",
    unit = nil,
    name = nil,
    danger = false,
    attackers = 0,
    recommendation = nil,
}

local healerClasses = {
    PRIEST = true,
    DRUID = true,
    SHAMAN = true,
    PALADIN = true,
}

local watchedMobs = {
    "target",
    "focus",
    "mouseover",
    "party1target",
    "party2target",
    "party3target",
    "party4target",
}

local function getDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.healer = GuardianPaladinHelperDB.healer or {}
    return GuardianPaladinHelperDB.healer
end

local function isValidUnit(unit)
    return unit and UnitExists(unit) and UnitIsFriend("player", unit)
end

local function isHealerCandidate(unit)
    if not isValidUnit(unit) then
        return false
    end

    if UnitIsUnit(unit, "player") then
        return false
    end

    local name, class = UnitClass(unit)
    if not healerClasses[class or ""] then
        return false
    end

    if UnitPowerType then
        local powerType = UnitPowerType(unit)
        if powerType ~= 0 then
            return false
        end
    end

    return true
end

local function getUnitName(unit)
    if unit and UnitName(unit) then
        return UnitName(unit)
    end
    return nil
end

function Healer.Load()
    local db = getDb()
    Healer.State.mode = db.mode or "auto"
    Healer.State.unit = db.unit
end

function Healer.Set(unit)
    local db = getDb()

    if not unit or unit == "" or unit == "auto" then
        Healer.State.mode = "auto"
        Healer.State.unit = nil
        db.mode = "auto"
        db.unit = nil
        Healer.Refresh()
        return true
    end

    if unit == "player" or string.match(unit, "^party[1-4]$") then
        Healer.State.mode = "manual"
        Healer.State.unit = unit
        db.mode = "manual"
        db.unit = unit
        Healer.Refresh()
        return true
    end

    return false
end

function Healer.FindAuto()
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

function Healer.GetUnit()
    if Healer.State.mode == "manual" and isValidUnit(Healer.State.unit) then
        return Healer.State.unit
    end

    return Healer.FindAuto()
end

local function mobTargetsUnit(mobUnit, friendlyUnit)
    if not UnitExists(mobUnit) then
        return false
    end

    if UnitCanAttack and not UnitCanAttack("player", mobUnit) then
        return false
    end

    local targetUnit = mobUnit .. "target"
    if UnitExists(targetUnit) and UnitIsUnit(targetUnit, friendlyUnit) then
        return true
    end

    if UnitThreatSituation then
        local status = UnitThreatSituation(friendlyUnit, mobUnit)
        if status and status >= 2 then
            return true
        end
    end

    return false
end

local function chooseRecommendation()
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

function Healer.Refresh()
    local unit = Healer.GetUnit()
    local attackers = 0

    Healer.State.unit = unit
    Healer.State.name = getUnitName(unit)

    if unit then
        local index = 1
        while index <= table.getn(watchedMobs) do
            local mobUnit = watchedMobs[index]
            if mobTargetsUnit(mobUnit, unit) then
                attackers = attackers + 1
            end
            index = index + 1
        end
    end

    Healer.State.attackers = attackers
    Healer.State.danger = attackers > 0
    if Healer.State.danger then
        Healer.State.recommendation = chooseRecommendation()
    else
        Healer.State.recommendation = nil
    end

    if GPH.UI and GPH.UI.UpdateHealerWatch then
        GPH.UI.UpdateHealerWatch()
    end

    if Healer.State.danger and GPH.UI and GPH.UI.ShowAlert then
        local spell = nil
        if Healer.State.recommendation and GPH.Spells and GPH.Spells.Get then
            spell = GPH.Spells.Get(Healer.State.recommendation)
        end

        local text = GPH.L.healerDanger .. ": " .. tostring(Healer.State.name or "?")
        if spell and spell.name then
            text = text .. " - " .. GPH.L.useSpell .. ": " .. spell.name
        end

        GPH.UI.ShowAlert("move", text, spell and spell.icon or "Interface\\Icons\\Spell_Holy_SealOfProtection")
    end
end

function Healer.OnEvent()
    Healer.Refresh()
end
