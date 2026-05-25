GPH = GPH or {}
GPH.Talents = GPH.Talents or {}

local Talents = GPH.Talents

Talents.State = {
    guide = "protection",
    protectionPoints = 0,
    holyPoints = 0,
    retributionPoints = 0,
}

-- EN: Guide tables use visual tier/column positions, matching the reference image.
-- ES: Las guias usan fila/columna visual, igual que la imagen de referencia.
Talents.Guides = {
    protection = {
        label = "0/51/20",
        tabs = {
            [1] = {},
            [2] = {},
            [3] = {},
        },
        positions = {
            [2] = {
                ["1:3"] = 5,
                ["2:3"] = 5,
                ["3:1"] = 1,
                ["3:2"] = 3,
                ["3:3"] = 5,
                ["4:1"] = 2,
                ["4:3"] = 3,
                ["5:2"] = 1,
                ["6:1"] = 2,
                ["6:3"] = 3,
                ["7:1"] = 1,
                ["7:2"] = 1,
                ["7:3"] = 3,
                ["8:1"] = 3,
                ["8:3"] = 3,
                ["9:1"] = 3,
                ["9:2"] = 1,
                ["9:3"] = 2,
                ["10:1"] = 3,
                ["11:2"] = 1,
            },
            [3] = {
                ["1:2"] = 5,
                ["2:1"] = 2,
                ["2:2"] = 3,
                ["2:3"] = 2,
                ["3:1"] = 2,
                ["3:3"] = 1,
                ["3:4"] = 2,
                ["4:4"] = 3,
            },
        },
    },
    holy = {
        label = "Holy",
        tabs = {
            [1] = {
                [2] = 5,
                [4] = 5,
                [7] = 5,
                [8] = 2,
                [10] = 1,
                [13] = 1,
                [16] = 5,
                [17] = 3,
                [18] = 1,
            },
            [2] = {
                [1] = 5,
                [2] = 5,
            },
            [3] = {},
        },
    },
    retribution = {
        label = "Retribution",
        tabs = {
            [1] = {},
            [2] = {
                [2] = 5,
            },
            [3] = {
                [1] = 5,
                [2] = 2,
                [3] = 3,
                [5] = 5,
                [7] = 2,
                [8] = 1,
                [9] = 3,
                [10] = 2,
                [12] = 3,
                [13] = 1,
                [15] = 3,
                [17] = 3,
                [18] = 1,
                [20] = 3,
                [22] = 5,
                [24] = 1,
            },
        },
    },
}

function Talents.GetTargetRank(tab, tier, column, index)
    local guide = Talents.GetGuideDef()
    local positionKey = tostring(tier or 0) .. ":" .. tostring(column or 0)

    if guide.positions and guide.positions[tab] and guide.positions[tab][positionKey] then
        return guide.positions[tab][positionKey]
    end

    if guide.tabs and guide.tabs[tab] and guide.tabs[tab][index] then
        return guide.tabs[tab][index]
    end

    return 0
end

local function getDb()
    GuardianPaladinHelperDB = GuardianPaladinHelperDB or {}
    GuardianPaladinHelperDB.talents = GuardianPaladinHelperDB.talents or {}
    return GuardianPaladinHelperDB.talents
end

function Talents.Load()
    local db = getDb()
    if db.guide and Talents.Guides[db.guide] then
        Talents.State.guide = db.guide
    end
end

function Talents.SetGuide(guide)
    if not Talents.Guides[guide] then
        return false
    end

    Talents.State.guide = guide
    getDb().guide = guide
    return true
end

function Talents.GetGuide()
    return Talents.State.guide or "protection"
end

function Talents.GetGuideDef()
    return Talents.Guides[Talents.GetGuide()] or Talents.Guides.protection
end

function Talents.Refresh()
    if not GetTalentTabInfo then
        return
    end

    local _, _, holyPoints = GetTalentTabInfo(1)
    local _, _, protectionPoints = GetTalentTabInfo(2)
    local _, _, retributionPoints = GetTalentTabInfo(3)

    Talents.State.holyPoints = holyPoints or 0
    Talents.State.protectionPoints = protectionPoints or 0
    Talents.State.retributionPoints = retributionPoints or 0
end

function Talents.GetSummary()
    Talents.Refresh()

    local guide = Talents.GetGuideDef()
    return string.format(
        "%s: %s  |  H:%d P:%d R:%d",
        GPH.L.guide,
        guide.label,
        Talents.State.holyPoints or 0,
        Talents.State.protectionPoints or 0,
        Talents.State.retributionPoints or 0
    )
end

function Talents.GetRows()
    local rows = {}
    local guide = Talents.GetGuideDef()

    if not GetNumTalents or not GetTalentInfo then
        return rows
    end

    for tab = 1, 3 do
        for index = 1, GetNumTalents(tab) do
            local name, icon, tier, column, currentRank, maxRank = GetTalentInfo(tab, index)
            local targetRank = 0

            targetRank = Talents.GetTargetRank(tab, tier, column, index)

            currentRank = currentRank or 0
            maxRank = maxRank or 0

            if name and (targetRank > 0 or currentRank > 0) then
                local status = "matched"
                if currentRank < targetRank then
                    status = "missing"
                elseif currentRank > targetRank or (currentRank > 0 and targetRank == 0) then
                    status = "extra"
                end

                table.insert(rows, {
                    tab = tab,
                    index = index,
                    name = name,
                    icon = icon,
                    tier = tier or 0,
                    column = column or 0,
                    currentRank = currentRank,
                    targetRank = targetRank,
                    maxRank = maxRank,
                    status = status,
                })
            end
        end
    end

    return rows
end

function Talents.GetProtectionLines()
    local lines = {}
    for _, row in ipairs(Talents.GetRows()) do
        table.insert(lines, string.format("T%d - %s: %d/%d", row.tier or 0, row.name, row.currentRank or 0, row.targetRank or 0))
    end
    return lines
end
