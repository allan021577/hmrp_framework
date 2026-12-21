-- Vehicle keys client: key fob, engine needs keys, hotwiring, lockpicking.

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

local function normalizePlate(plate)
    if not plate then return nil end
    plate = tostring(plate):gsub('^%s+', ''):gsub('%s+$', ''):upper()
    return plate ~= '' and plate or nil
end

local function plateOf(veh) return normalizePlate(GetVehicleNumberPlateText(veh)) end

--- Do I hold keys for this plate or vehicle? (item in my pockets or temporary keys)
function HasKeys(target)
    local plate = type(target) == 'number' and plateOf(target) or normalizePlate(target)
    if not plate then return false end
    local temp = LocalPlayer.state.tempKeys
    if type(temp) == 'table' and temp[plate] then return true end
    if GetResourceState('hmrp-inventory') ~= 'started' then return false end
    for _, it in pairs(exports['hmrp-inventory']:GetPlayerItems() or {}) do
        if it.name == Config.Item and type(it.metadata) == 'table' and normalizePlate(it.metadata.plate) == plate then
            return true
        end
    end
    return false
end
exports('HasKeys', HasKeys)

local function needsKeys(veh)
    if GetVehicleClass(veh) == 13 then return false end     -- bicycles
    if Entity(veh).state.hotwired then return false end
    return true
end

local function loadDict(dict)
    RequestAnimDict(dict)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
end

---------------------------------------------------------------------------
-- Key fob
---------------------------------------------------------------------------
local function closestKeyedVehicle()
    local ped = PlayerPedId()
    local inside = GetVehiclePedIsIn(ped, false)
    if inside ~= 0 then return HasKeys(inside) and inside or nil, inside ~= 0 end
    local pos = GetEntityCoords(ped)
    local best, bestDist
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local d = #(pos - GetEntityCoords(veh))
        if d <= Config.LockDistance and (not bestDist or d < bestDist) and HasKeys(veh) then best, bestDist = veh, d end
    end
    return best, false
end

local lockBusy = false
RegisterCommand('togglelocks', function()
    if lockBusy or exports['hmrp-core']:IsDead() then return end
    local veh, inside = closestKeyedVehicle()
    if not veh then
        if inside then notify('You do not have the keys to this vehicle', 'error') end
        return
    end
    if not NetworkGetEntityIsNetworked(veh) then return end
    lockBusy = true
    CreateThread(function()
        local ok, res = HMRP.Functions.AwaitCallback('hmrp-vehiclekeys:server:toggleLock', NetworkGetNetworkIdFromEntity(veh))
        if not ok and res then notify(res, 'error') end
        Wait(500)
        lockBusy = false
    end)
end, false)
RegisterKeyMapping('togglelocks', 'Lock / unlock vehicle', 'keyboard', Config.LockKey)

RegisterNetEvent('hmrp-vehiclekeys:client:lockFeedback', function(netId, locked)
    notify(locked and 'Vehicle locked' or 'Vehicle unlocked', locked and 'success' or 'info')
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then
        loadDict('anim@mp_player_intmenu@key_fob@')
        TaskPlayAnim(ped, 'anim@mp_player_intmenu@key_fob@', 'fob_click', 8.0, -8.0, -1, 48, 0, false, false, false)
        local prop = CreateObject(`p_car_keys_01`, 0, 0, 0, true, true, true)
        AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 57005), 0.09, 0.03, -0.02, -76.0, 13.0, 28.0, false, true, true, true, 0, true)
        SetTimeout(900, function() if DoesEntityExist(prop) then DeleteEntity(prop) end end)
    end
    if not NetworkDoesNetworkIdExist(netId) then return end
    local veh = NetToVeh(netId)
    if veh == 0 then return end
    PlaySoundFromEntity(-1, locked and 'Remote_Control_Close' or 'Remote_Control_Open', veh, 'PI_Menu_Sounds', true, 0)
    CreateThread(function()
        for _ = 1, locked and 2 or 1 do
            SetVehicleLights(veh, 2) Wait(150)
            SetVehicleLights(veh, 0) Wait(150)
        end
    end)
end)

---------------------------------------------------------------------------
-- Engine needs keys, hotwiring, carjacking
---------------------------------------------------------------------------
local hotwiring = false

-- Prompts and timers: hmrp-ui when it's running, the game's help box otherwise
local function hasUi() return GetResourceState('hmrp-ui') == 'started' end
local shownHelp = nil
local function help(text, key)
    if hasUi() then
        if shownHelp ~= text then shownHelp = text exports['hmrp-ui']:ShowTextUI(text, { key = key, icon = 'fas fa-key' }) end
        return
    end
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(key and ('%s (press %s)'):format(text, key) or text)
    EndTextCommandDisplayHelp(0, false, false, -1)
end
local function helpOff()
    if not shownHelp then return end
    shownHelp = nil
    if hasUi() then exports['hmrp-ui']:HideTextUI() end
end
local function timerBar(label, time, circle)
    if not hasUi() then return false end
    exports['hmrp-ui']:StartProgress({ label = label, duration = time, type = circle and 'circle' or 'bar', icon = 'fas fa-key' }, function() end)
    return true
end
local function timerStop() if hasUi() then exports['hmrp-ui']:CancelProgress() end end

local function hotwire(veh)
    if hotwiring then return end
    hotwiring = true
    CreateThread(function()
        local ped = PlayerPedId()
        loadDict('veh@std@ds@base')
        TaskPlayAnim(ped, 'veh@std@ds@base', 'hotwire', 8.0, -8.0, -1, 17, 0, false, false, false)
        local ends = GetGameTimer() + Config.Hotwire.time
        local cancelled = false
        helpOff()
        local bar = timerBar('Hotwiring', Config.Hotwire.time)
        while GetGameTimer() < ends do
            Wait(0)
            if not bar then help(('Hotwiring… %ds'):format(math.ceil((ends - GetGameTimer()) / 1000))) end
            if GetVehiclePedIsIn(ped, false) ~= veh or exports['hmrp-core']:IsDead() then cancelled = true break end
        end
        if cancelled and bar then timerStop() end
        StopAnimTask(ped, 'veh@std@ds@base', 'hotwire', 1.0)
        if not cancelled then TriggerServerEvent('hmrp-vehiclekeys:server:hotwire', NetworkGetNetworkIdFromEntity(veh)) end
        Wait(Config.Hotwire.cooldown * 1000)
        hotwiring = false
    end)
end

CreateThread(function()
    local keyCheck = { veh = 0, has = false, at = 0 }
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if Config.EngineNeedsKeys and veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and needsKeys(veh) then
            -- checking the inventory is cheap but not free: refresh once a second
            if keyCheck.veh ~= veh or GetGameTimer() - keyCheck.at > 1000 then
                keyCheck = { veh = veh, has = HasKeys(veh), at = GetGameTimer() }
            end
            if not keyCheck.has then
                sleep = 0
                SetVehicleEngineOn(veh, false, true, true)
                if not hotwiring then
                    if Config.Hotwire.enabled then help('Hotwire the vehicle (no keys)', Config.Hotwire.key)
                    else help('You have no keys for this vehicle') end
                end
            elseif not hotwiring then helpOff() end
        elseif not hotwiring then
            helpOff()
        end
        Wait(sleep)
    end
end)

if Config.Hotwire.enabled then
    RegisterCommand('hotwire', function()
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped or not needsKeys(veh) or HasKeys(veh) then return end
        hotwire(veh)
    end, false)
    RegisterKeyMapping('hotwire', 'Hotwire vehicle', 'keyboard', Config.Hotwire.key)
end

-- Taking a car from an NPC driver gives temporary keys
CreateThread(function()
    while true do
        local sleep = 500
        if Config.CarjackKeys then
            local ped = PlayerPedId()
            local target = GetVehiclePedIsTryingToEnter(ped)
            if target ~= 0 then
                sleep = 100
                local driver = GetPedInVehicleSeat(target, -1)
                if driver ~= 0 and not IsPedAPlayer(driver) and not IsPedDeadOrDying(driver, true) then
                    local t = GetGameTimer() + 10000
                    while GetGameTimer() < t and GetVehiclePedIsTryingToEnter(ped) == target do Wait(100) end
                    if GetPedInVehicleSeat(target, -1) == ped and NetworkGetEntityIsNetworked(target) then
                        TriggerServerEvent('hmrp-vehiclekeys:server:carjacked', NetworkGetNetworkIdFromEntity(target))
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Lockpick
---------------------------------------------------------------------------
local picking = false
RegisterNetEvent('hmrp-vehiclekeys:client:lockpick', function()
    if picking then return end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return notify('Get out of the vehicle first', 'error') end
    local pos = GetEntityCoords(ped)
    local veh, best
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local d = #(pos - GetEntityCoords(v))
        if d <= Config.Lockpick.distance and (not best or d < best) then veh, best = v, d end
    end
    if not veh or not NetworkGetEntityIsNetworked(veh) then return notify('No vehicle close enough', 'error') end
    if GetVehicleDoorLockStatus(veh) < 2 and not Entity(veh).state.locked then return notify('It is not locked', 'info') end

    picking = true
    CreateThread(function()
        local netId = NetworkGetNetworkIdFromEntity(veh)
        TriggerServerEvent('hmrp-vehiclekeys:server:lockpickStart', netId)
        loadDict('veh@break_in@0h@p_m_one@')
        TaskTurnPedToFaceEntity(ped, veh, 800)
        Wait(800)
        local ends = GetGameTimer() + Config.Lockpick.time
        local cancelled = false
        local bar = timerBar('Picking the lock', Config.Lockpick.time, true)
        while GetGameTimer() < ends do
            if not IsEntityPlayingAnim(ped, 'veh@break_in@0h@p_m_one@', 'low_force_entry_ds', 3) then
                TaskPlayAnim(ped, 'veh@break_in@0h@p_m_one@', 'low_force_entry_ds', 8.0, -8.0, -1, 1, 0, false, false, false)
            end
            if not bar then help(('Picking the lock… %ds'):format(math.ceil((ends - GetGameTimer()) / 1000))) end
            if #(GetEntityCoords(ped) - GetEntityCoords(veh)) > Config.Lockpick.distance + 1.0 or exports['hmrp-core']:IsDead() then
                cancelled = true
                break
            end
            Wait(0)
        end
        StopAnimTask(ped, 'veh@break_in@0h@p_m_one@', 'low_force_entry_ds', 1.0)
        if bar and cancelled then timerStop() end
        helpOff()
        if cancelled then notify('Lockpicking stopped', 'error')
        else TriggerServerEvent('hmrp-vehiclekeys:server:lockpickFinish', netId) end
        picking = false
    end)
end)

-- Keep the local lock state in step with the server's (some clients miss the native sync)
AddStateBagChangeHandler('locked', nil, function(bagName, _, value)
    local ent = GetEntityFromStateBagName(bagName)
    if ent ~= 0 and DoesEntityExist(ent) and GetEntityType(ent) == 2 then
        SetVehicleDoorsLocked(ent, value and 2 or 1)
    end
end)
