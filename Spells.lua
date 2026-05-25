GPH = GPH or {}
GPH.Spells = GPH.Spells or {}

local Spells = GPH.Spells
Spells.KnownNames = Spells.KnownNames or {}
Spells.KnownIds = Spells.KnownIds or {}

-- EN: IDs are preferred because spell names change with the game locale.
-- ES: Preferimos IDs porque los nombres cambian segun el idioma del cliente.
Spells.Defs = {
    holyShield = {
        ids = { 48952, 48951, 27179, 20928, 20927, 20925 },
        names = { "Holy Shield", "Escudo Sagrado" },
        level = 40,
    },
    hammerRighteous = {
        ids = { 53595 },
        names = { "Hammer of the Righteous", "Martillo del honrado" },
        level = 60,
    },
    shieldRighteous = {
        ids = { 61411, 53600 },
        names = { "Shield of Righteousness", "Escudo de rectitud" },
        level = 75,
    },
    judgementWisdom = {
        ids = { 53408, 20271 },
        names = { "Judgement of Wisdom", "Judgement of Light", "Sentencia de sabiduria", "Sentencia de luz", "Sentencia" },
        level = 4,
    },
    consecration = {
        ids = { 48819, 48818, 27173, 20924, 20116, 26573 },
        names = { "Consecration", "Consagracion" },
        level = 20,
    },
    avengersShield = {
        ids = { 48827, 48826, 32699, 31935 },
        names = { "Avenger's Shield", "Escudo de vengador" },
        level = 50,
    },
    divinePlea = {
        ids = { 54428 },
        names = { "Divine Plea", "Suplica divina" },
        level = 71,
    },
    avengingWrath = {
        ids = { 31884 },
        names = { "Avenging Wrath", "Colera vengativa" },
        level = 70,
    },
    sealVengeance = {
        ids = { 31801, 53736 },
        names = { "Seal of Vengeance", "Seal of Corruption", "Sello de venganza", "Sello de corrupcion" },
        level = 64,
    },
    righteousDefense = {
        ids = { 31789 },
        names = { "Righteous Defense", "Defensa recta" },
        level = 14,
    },
    handReckoning = {
        ids = { 62124 },
        names = { "Hand of Reckoning", "Mano de expiacion" },
        level = 16,
    },
    handProtection = {
        ids = { 10278, 5599, 1022 },
        names = { "Hand of Protection", "Mano de proteccion", "Bendicion de proteccion" },
        level = 10,
    },
    handSacrifice = {
        ids = { 6940 },
        names = { "Hand of Sacrifice", "Mano de sacrificio" },
        level = 46,
    },
}

local function resolveById(id)
    if not id or not GetSpellInfo then
        return nil
    end

    local name, rank, icon = GetSpellInfo(id)
    if name then
        return {
            id = id,
            name = name,
            rank = rank,
            icon = icon,
        }
    end

    return nil
end

local function resolveByName(name)
    if not name or not GetSpellInfo then
        return nil
    end

    local spellName, rank, icon = GetSpellInfo(name)
    if spellName then
        return {
            id = nil,
            name = spellName,
            rank = rank,
            icon = icon,
        }
    end

    return nil
end

function Spells.Resolve(def)
    if not def then
        return nil
    end

    local firstMatch = nil

    for _, id in ipairs(def.ids or {}) do
        local spell = resolveById(id)
        if spell then
            if Spells.KnownNames and Spells.KnownNames[spell.name] then
                return spell
            end
            firstMatch = firstMatch or spell
        end
    end

    for _, name in ipairs(def.names or {}) do
        local spell = resolveByName(name)
        if spell then
            if Spells.KnownNames and Spells.KnownNames[spell.name] then
                return spell
            end
            firstMatch = firstMatch or spell
        end
    end

    return firstMatch
end

function Spells.ResolveAll()
    Spells.RefreshKnown()
    Spells.Resolved = {}
    for key, def in pairs(Spells.Defs) do
        Spells.Resolved[key] = Spells.Resolve(def)
    end
end

function Spells.RefreshKnown()
    Spells.KnownNames = {}
    Spells.KnownIds = {}

    if not GetSpellBookItemName then
        return
    end

    local index = 1
    while true do
        local name = GetSpellBookItemName(index, BOOKTYPE_SPELL)
        if not name then
            break
        end

        Spells.KnownNames[name] = true

        if GetSpellLink then
            local link = GetSpellLink(index, BOOKTYPE_SPELL)
            local id = link and string.match(link, "spell:(%d+)")
            if id then
                Spells.KnownIds[tonumber(id)] = true
            end
        end

        index = index + 1
    end
end

function Spells.Get(key)
    if not Spells.Resolved then
        Spells.ResolveAll()
    end

    return Spells.Resolved[key]
end

function Spells.Matches(spellName, key)
    local spell = Spells.Get(key)
    return spell and spell.name == spellName
end

function Spells.IsKnown(key)
    local spell = Spells.Get(key)
    if not spell or not spell.name then
        return false
    end

    local def = Spells.Defs[key]
    if def and def.ids then
        for _, id in ipairs(def.ids) do
            if Spells.KnownIds and Spells.KnownIds[id] then
                return true
            end

            if IsSpellKnown and IsSpellKnown(id) then
                return true
            end
        end
    end

    if spell.id then
        if Spells.KnownIds and Spells.KnownIds[spell.id] then
            return true
        end

        if IsSpellKnown and IsSpellKnown(spell.id) then
            return true
        end
    end

    if Spells.KnownNames and Spells.KnownNames[spell.name] then
        return true
    end

    if IsUsableSpell then
        local usable, noMana = IsUsableSpell(spell.name)
        if usable or noMana then
            return true
        end
    end

    return false
end

function Spells.IsTrainableNow(key)
    if Spells.IsKnown(key) then
        return true
    end

    local requiredLevel = Spells.GetRequiredLevel(key)
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    return requiredLevel and playerLevel >= requiredLevel
end

function Spells.GetCooldown(key)
    local spell = Spells.Get(key)
    if not spell or not spell.name or not GetSpellCooldown or not Spells.IsKnown(key) then
        return nil
    end

    local start, duration, enabled = GetSpellCooldown(spell.name)
    local now = GetTime and GetTime() or 0
    local remaining = 0

    if start and duration and start > 0 and duration > 0 then
        remaining = math.max(0, start + duration - now)
    end

    return {
        start = start or 0,
        duration = duration or 0,
        enabled = enabled,
        remaining = remaining,
        ready = remaining <= 0 and enabled ~= 0,
    }
end

function Spells.GetIcon(key)
    local spell = Spells.Get(key)
    if spell and spell.icon then
        return spell.icon
    end

    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function Spells.GetRequiredLevel(key)
    local def = Spells.Defs[key]
    return def and def.level or nil
end
