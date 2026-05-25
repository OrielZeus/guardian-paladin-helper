GPH = GPH or {}
GPH.Rotation = GPH.Rotation or {}

local Rotation = GPH.Rotation

-- EN: First version focuses on visual priority, not protected button casting.
-- ES: La primera version prioriza guia visual, sin lanzar hechizos protegidos.
Rotation.Modes = {
    ["969"] = {
        label = "969",
        description = "Holy Shield > Judgement > Shield > Hammer > Consecration",
        sequence = {
            "holyShield",
            "judgementWisdom",
            "shieldRighteous",
            "hammerRighteous",
            "consecration",
        },
    },
    single = {
        label = "Single",
        description = "Seal > Divine Plea > Shield cycle",
        sequence = {
            "sealVengeance",
            "divinePlea",
            "holyShield",
            "judgementWisdom",
            "shieldRighteous",
            "hammerRighteous",
            "consecration",
        },
    },
    aoe = {
        label = "AoE",
        description = "Shield pull > Consecration > Hammer cycle",
        sequence = {
            "sealVengeance",
            "divinePlea",
            "avengersShield",
            "consecration",
            "holyShield",
            "hammerRighteous",
            "shieldRighteous",
            "judgementWisdom",
        },
    },
}

Rotation.State = {
    mode = "969",
    lastResult = nil,
    lastSpell = nil,
    lastTime = 0,
    missCount = 0,
    okCount = 0,
    cursor = 1,
}

local function getDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.rotation = GuardianPaladinHelperDB.rotation or {}
    return GuardianPaladinHelperDB.rotation
end

function Rotation.Load()
    local db = getDb()
    if db.mode and Rotation.Modes[db.mode] then
        Rotation.State.mode = db.mode
    end
end

function Rotation.SetMode(mode)
    if not Rotation.Modes[mode] then
        return false
    end

    Rotation.State.mode = mode
    Rotation.State.cursor = 1
    getDb().mode = mode
    Rotation.State.lastResult = nil
    Rotation.State.lastSpell = nil
    return true
end

function Rotation.GetMode()
    return Rotation.State.mode or "969"
end

function Rotation.GetActiveMode()
    return Rotation.Modes[Rotation.GetMode()] or Rotation.Modes["969"]
end

function Rotation.GetSequence()
    return Rotation.GetActiveMode().sequence
end

local function normalizeCursor(sequence)
    if not Rotation.State.cursor or Rotation.State.cursor < 1 or Rotation.State.cursor > table.getn(sequence) then
        Rotation.State.cursor = 1
    end
end

function Rotation.GetKnownSequence()
    local result = {}

    for _, key in ipairs(Rotation.GetSequence()) do
        if GPH.Spells.IsKnown(key) then
            table.insert(result, key)
        end
    end

    return result
end

function Rotation.GetNext()
    local sequence = Rotation.GetSequence()
    local fallback = nil
    normalizeCursor(sequence)

    for offset = 0, table.getn(sequence) - 1 do
        local index = ((Rotation.State.cursor - 1 + offset) % table.getn(sequence)) + 1
        local key = sequence[index]
        if key and GPH.Spells.IsKnown(key) then
            local cooldown = GPH.Spells.GetCooldown(key)
            if cooldown and cooldown.ready then
                return key, cooldown
            end

            if not fallback then
                fallback = key
            end
        end
    end

    return fallback, fallback and GPH.Spells.GetCooldown(fallback) or nil
end

function Rotation.IsSpellInCurrentMode(spellName)
    local sequence = Rotation.GetSequence()

    for _, key in ipairs(sequence) do
        if GPH.Spells.Matches(spellName, key) then
            return key
        end
    end

    return nil
end

function Rotation.OnPlayerSpell(spellName)
    if not spellName then
        return
    end

    local usedKey = Rotation.IsSpellInCurrentMode(spellName)
    if not usedKey then
        return
    end

    local expectedKey = Rotation.GetNext()
    local sequence = Rotation.GetSequence()
    Rotation.State.lastSpell = spellName
    Rotation.State.lastTime = GetTime and GetTime() or 0

    for index, key in ipairs(sequence) do
        if key == usedKey then
            Rotation.State.cursor = index + 1
            if Rotation.State.cursor > table.getn(sequence) then
                Rotation.State.cursor = 1
            end
            break
        end
    end

    if expectedKey and usedKey == expectedKey then
        Rotation.State.lastResult = "ok"
        Rotation.State.okCount = (Rotation.State.okCount or 0) + 1
    else
        Rotation.State.lastResult = "used"
    end
end
