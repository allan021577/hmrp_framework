-- Nitrous: hold the key while driving. The bottle level is Entity(veh).state.nitro
-- (shown on hmrp-hud), the flames are Entity(veh).state.nitroOn for everyone.

local boosting = false     -- a boost is running
local held = false         -- the key is down

local function nitroOf(veh)
    local n = Entity(veh).state.nitro
    return type(n) == 'number' and n or nil
end

local function stopBoost(veh, level)
    boosting = false
    PowerFactors.nitro = nil
    if Config.Nitrous.screenEffect then AnimpostfxStop('RaceTurbo') end
    if veh and DoesEntityExist(veh) then
        SetVehicleBoostActive(veh, false)
        Entity(veh).state:set('nitroOn', false, true)
        if level then Entity(veh).state:set('nitro', level, true) end
    end
end

local function boost(veh)
    local level = nitroOf(veh)
    if not level or level <= 0 then return Notify('The nitrous bottle is empty', 'error') end
    if GetEntitySpeed(veh) < Config.Nitrous.minSpeed then return end
    boosting = true
    PowerFactors.nitro = Config.Nitrous.power
    SetVehicleBoostActive(veh, true)
    if Config.Nitrous.screenEffect then AnimpostfxPlay('RaceTurbo', 0, false) end
    Entity(veh).state:set('nitroOn', true, true)
    local last, lastSync = GetGameTimer(), GetGameTimer()
    while held do
        Wait(0)
        local ped = PlayerPedId()
        if GetVehiclePedIsIn(ped, false) ~= veh or GetPedInVehicleSeat(veh, -1) ~= ped or not IsControlPressed(0, 71) then break end
        local now = GetGameTimer()
        local dt = (now - last) / 1000
        last = now
        level = level - Config.Nitrous.drain * dt
        local eng = GetVehicleEngineHealth(veh)
        if eng > 100.0 then SetVehicleEngineHealth(veh, eng - Config.Nitrous.wear * 10 * dt) end
        if level <= 0 then level = 0 break end
        if now - lastSync > 500 then
            lastSync = now
            Entity(veh).state:set('nitro', level, true)   -- the HUD reads this
        end
    end
    stopBoost(veh, level)
end

RegisterCommand('+hmrp_nitrous', function()
    held = true
    if boosting then return end
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped or not nitroOf(veh) then return end
    CreateThread(function() boost(veh) end)
end, false)
RegisterCommand('-hmrp_nitrous', function() held = false end, false)
RegisterKeyMapping('+hmrp_nitrous', 'Nitrous (hold)', 'keyboard', Config.Nitrous.key)

---------------------------------------------------------------------------
-- Flames from the exhausts of every vehicle with nitroOn
---------------------------------------------------------------------------
local EXHAUSTS = { 'exhaust', 'exhaust_2', 'exhaust_3', 'exhaust_4', 'exhaust_5', 'exhaust_6', 'exhaust_7', 'exhaust_8' }

CreateThread(function()
    if not Config.Nitrous.flames then return end
    RequestNamedPtfxAsset('core')
    while not HasNamedPtfxAssetLoaded('core') do Wait(10) end
    while true do
        local sleep = 400
        local pos = GetEntityCoords(PlayerPedId())
        for _, veh in ipairs(GetGamePool('CVehicle')) do
            if Entity(veh).state.nitroOn and #(GetEntityCoords(veh) - pos) < 150.0 then
                sleep = 60
                for _, bone in ipairs(EXHAUSTS) do
                    local idx = GetEntityBoneIndexByName(veh, bone)
                    if idx ~= -1 then
                        UseParticleFxAssetNextCall('core')
                        StartParticleFxNonLoopedOnEntityBone('veh_backfire', veh, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, idx, 1.3, false, false, false)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Refill with a bottle (anyone)
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-mechanic:client:useBottle', function()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return Notify('Get out of the vehicle first', 'error') end
    local veh = ClosestVehicle(4.0)
    if not veh or not NetworkGetEntityIsNetworked(veh) then return Notify('No vehicle nearby', 'error') end
    CreateThread(function()
        local netId = NetworkGetNetworkIdFromEntity(veh)
        local ok, res = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:refillStart', netId)
        if not ok then return Notify(res or 'Failed', 'error') end
        if not Progress('Swapping the nitrous bottle', res, 'hood', veh) then return end
        local done, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:refillFinish', netId)
        Notify(msg or 'Failed', done and 'success' or 'error')
    end)
end)

AddEventHandler('hmrp:client:onLogout', function() held = false end)
