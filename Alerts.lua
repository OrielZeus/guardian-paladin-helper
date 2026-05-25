GPH = GPH or {}
GPH.Alerts = GPH.Alerts or {}

local Alerts = GPH.Alerts

Alerts.State = {
    lastMessage = nil,
    lastType = nil,
    lastTime = 0,
}

local cleanseTypes = {
    Poison = true,
    Disease = true,
    Magic = true,
}

local function nowTime()
    if GetTime then
        return GetTime()
    end
    return 0
end

local function showAlert(alertType, message, icon)
    Alerts.State.lastMessage = message
    Alerts.State.lastType = alertType
    Alerts.State.lastTime = nowTime()

    if GPH.UI and GPH.UI.ShowAlert then
        GPH.UI.ShowAlert(alertType, message, icon)
    end
end

function Alerts.ScanPlayerAuras()
    if not UnitDebuff then
        return false
    end

    local index = 1
    while index <= 40 do
        local name, rank, icon, count, debuffType = UnitDebuff("player", index)
        if not name then
            break
        end

        if debuffType and cleanseTypes[debuffType] then
            showAlert("cleanse", GPH.L.alertCleanse .. ": " .. name, icon)
            return true
        end

        index = index + 1
    end

    return false
end

function Alerts.OnCombatLogEvent()
    if not UnitGUID then
        return
    end

    local playerGuid = UnitGUID("player")
    local eventType = arg2
    local destGuid = arg8

    if destGuid ~= playerGuid then
        return
    end

    if eventType == "SPELL_PERIODIC_DAMAGE" or eventType == "RANGE_DAMAGE" or eventType == "ENVIRONMENTAL_DAMAGE" then
        if nowTime() - (Alerts.State.lastTime or 0) < 1.2 and Alerts.State.lastType == "move" then
            return
        end

        local spellName = arg13
        if eventType == "ENVIRONMENTAL_DAMAGE" then
            spellName = arg12 or "damage"
        end

        showAlert("move", GPH.L.alertMove .. ": " .. tostring(spellName or "damage"), nil)
    end
end

function Alerts.OnEvent(event, unit)
    if event == "UNIT_AURA" then
        if unit == "player" then
            Alerts.ScanPlayerAuras()
        end
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        Alerts.OnCombatLogEvent()
    elseif event == "PLAYER_ENTERING_WORLD" then
        Alerts.ScanPlayerAuras()
    end
end
