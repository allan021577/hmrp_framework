local Core = exports['hmrp-core']

PlayerInventory = nil     -- last synced payload of our own inventory
local secondary = nil     -- payload of the open secondary inventory
local isOpen = false
local nuiReady = false

local function notify(msg, t) Core:Notify(msg, t or 'error') end

local function isLoggedIn() return Core:IsLoggedIn() end

local function sendItems()
    SendNUIMessage({ action = 'init', items = Items, hotbar = Config.HotbarSlots })
end

RegisterNUICallback('ready', function(_, cb)
    nuiReady = true
    sendItems()
    cb('ok')
end)

CreateThread(function()
    Wait(1000)
    sendItems()
end)

---------------------------------------------------------------------------
-- Open / close
---------------------------------------------------------------------------
function OpenInventory(invType, data)
    if not isLoggedIn() or isOpen then return end
    if Core:IsDead() or IsPauseMenuActive() then return end
    TriggerServerEvent('hmrp-inventory:server:open', invType, data)
end

local function closeInventory(fromNui)
    if not isOpen then return end
    isOpen = false
    secondary = nil
    SetNuiFocus(false, false)
    if not fromNui then SendNUIMessage({ action = 'close' }) end
    TriggerServerEvent('hmrp-inventory:server:close')
end

RegisterNetEvent('hmrp-inventory:client:open', function(playerInv, second)
    PlayerInventory = playerInv
    secondary = second
    isOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', player = playerInv, secondary = second })
end)

RegisterNetEvent('hmrp-inventory:client:close', function() closeInventory(false) end)

RegisterNetEvent('hmrp-inventory:client:setSecondary', function(second)
    secondary = second
    if isOpen then SendNUIMessage({ action = 'setSecondary', secondary = second }) end
end)

RegisterNetEvent('hmrp-inventory:client:closeSecondary', function()
    secondary = nil
    if isOpen then SendNUIMessage({ action = 'setSecondary', secondary = nil }) end
end)

RegisterNetEvent('hmrp-inventory:client:sync', function(payload)
    if payload.type == 'player' and payload.id == ('player:%d'):format(GetPlayerServerId(PlayerId())) then
        PlayerInventory = payload
        TriggerEvent('hmrp-inventory:client:updated', payload)
        SendNUIMessage({ action = 'player', player = payload })
    elseif secondary and payload.id == secondary.id then
        secondary = payload
        SendNUIMessage({ action = 'setSecondary', secondary = payload })
    end
end)

RegisterNUICallback('close', function(_, cb)
    closeInventory(true)
    cb('ok')
end)

RegisterNUICallback('move', function(data, cb)
    TriggerServerEvent('hmrp-inventory:server:move', data)
    cb('ok')
end)

RegisterNUICallback('use', function(data, cb)
    TriggerServerEvent('hmrp-inventory:server:use', data.slot)
    cb('ok')
end)

RegisterNUICallback('give', function(data, cb)
    local target = Core:GetCoreObject().Functions.GetClosestPlayer(Config.GiveDistance)
    if not target then
        notify('Nobody nearby')
    else
        TriggerServerEvent('hmrp-inventory:server:give', data.slot, data.count, target)
    end
    cb('ok')
end)

AddEventHandler('hmrp:client:onLogout', function()
    closeInventory(false)
    PlayerInventory = nil
    SendNUIMessage({ action = 'reset' })
end)

AddEventHandler('hmrp:client:onDeath', function() closeInventory(false) end)

RegisterNetEvent('hmrp-inventory:client:beingSearched', function(state)
    if state then notify('Someone is searching you', 'warning') end
end)

---------------------------------------------------------------------------
-- Keybinds
---------------------------------------------------------------------------
RegisterCommand('inventory', function()
    if isOpen then return closeInventory(false) end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        OpenInventory('glovebox')
    else
        OpenInventory('drop')
    end
end, false)
RegisterKeyMapping('inventory', 'Open inventory', 'keyboard', Config.OpenKey)

for i = 1, Config.HotbarSlots do
    RegisterCommand('hotbar' .. i, function()
        if isOpen or not isLoggedIn() or Core:IsDead() or IsPauseMenuActive() then return end
        TriggerServerEvent('hmrp-inventory:server:use', i)
        SendNUIMessage({ action = 'hotbar', slot = i })
    end, false)
    RegisterKeyMapping('hotbar' .. i, ('Use hotbar slot %d'):format(i), 'keyboard', tostring(i))
end

RegisterCommand('showhotbar', function()
    if isLoggedIn() then SendNUIMessage({ action = 'hotbar' }) end
end, false)
RegisterKeyMapping('showhotbar', 'Show hotbar', 'keyboard', 'Z')

-- Block the GTA weapon wheel / number key weapon selection
CreateThread(function()
    while true do
        if isLoggedIn() then
            DisableControlAction(0, 37, true)   -- weapon wheel (TAB)
            for _, c in ipairs({ 157, 158, 160, 164, 165, 159, 161, 162, 163 }) do
                DisableControlAction(0, c, true)
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

---------------------------------------------------------------------------
-- Client cache API (for target checks / other client scripts)
---------------------------------------------------------------------------
local function countItem(name)
    if not PlayerInventory then return 0 end
    local total = 0
    for _, it in ipairs(PlayerInventory.items) do
        if it.name == name then total = total + it.count end
    end
    return total
end

exports('GetItemCount', countItem)
exports('HasItem', function(name, count)
    if type(name) == 'table' then
        for k, v in pairs(name) do
            local n, c = type(k) == 'number' and v or k, type(k) == 'number' and 1 or v
            if countItem(n) < c then return false end
        end
        return true
    end
    return countItem(name) >= (count or 1)
end)
exports('GetPlayerItems', function() return PlayerInventory and PlayerInventory.items or {} end)
exports('GetItems', function() return Items end)
exports('OpenInventory', OpenInventory)
exports('CloseInventory', function() closeInventory(false) end)
exports('IsOpen', function() return isOpen end)

---------------------------------------------------------------------------
-- Drops
---------------------------------------------------------------------------
local drops = {}       -- [id] = { coords = vec3, obj = handle }

local function deleteDropObj(d)
    if d.obj and DoesEntityExist(d.obj) then DeleteEntity(d.obj) end
    d.obj = nil
end

RegisterNetEvent('hmrp-inventory:client:drops', function(list)
    local seen = {}
    for _, d in ipairs(list) do
        seen[d.id] = true
        if not drops[d.id] then drops[d.id] = { coords = vector3(d.coords.x, d.coords.y, d.coords.z) } end
    end
    for id, d in pairs(drops) do
        if not seen[id] then
            deleteDropObj(d)
            drops[id] = nil
        end
    end
end)

CreateThread(function()
    while true do
        local c = GetEntityCoords(PlayerPedId())
        for _, d in pairs(drops) do
            local dist = #(c - d.coords)
            if dist < 50.0 and not d.obj then
                RequestModel(Config.DropModel)
                local t = GetGameTimer() + 3000
                while not HasModelLoaded(Config.DropModel) and GetGameTimer() < t do Wait(10) end
                d.obj = CreateObject(Config.DropModel, d.coords.x, d.coords.y, d.coords.z, false, false, false)
                PlaceObjectOnGroundProperly(d.obj)
                FreezeEntityPosition(d.obj, true)
                SetEntityCollision(d.obj, false, false)
            elseif dist >= 60.0 and d.obj then
                deleteDropObj(d)
            end
        end
        Wait(1000)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, d in pairs(drops) do deleteDropObj(d) end
    if isOpen then SetNuiFocus(false, false) end
end)

---------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------
local anims = {
    eat = { dict = 'mp_player_inteat@burger', clip = 'mp_player_int_eat_burger', flag = 49 },
    drink = { dict = 'mp_player_intdrink', clip = 'loop_bottle', flag = 49 },
    bandage = { dict = 'missheistdockssetup1clipboard@idle_a', clip = 'idle_a', flag = 49 },
}

RegisterNetEvent('hmrp-inventory:client:consume', function(name, animName, time)
    local a = anims[animName]
    local ped = PlayerPedId()
    if a then
        RequestAnimDict(a.dict)
        local t = GetGameTimer() + 2000
        while not HasAnimDictLoaded(a.dict) and GetGameTimer() < t do Wait(10) end
        TaskPlayAnim(ped, a.dict, a.clip, 8.0, -8.0, time, a.flag, 0, false, false, false)
    end
    Wait(time)
    StopAnimTask(ped, a and a.dict or '', a and a.clip or '', 1.0)
end)

RegisterNetEvent('hmrp-inventory:client:heal', function(amount)
    local ped = PlayerPedId()
    SetEntityHealth(ped, math.min(GetEntityMaxHealth(ped), GetEntityHealth(ped) + amount))
end)

RegisterNetEvent('hmrp-inventory:client:giveAnim', function()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return end
    RequestAnimDict('mp_common')
    local t = GetGameTimer() + 2000
    while not HasAnimDictLoaded('mp_common') and GetGameTimer() < t do Wait(10) end
    TaskPlayAnim(ped, 'mp_common', 'givetake1_a', 8.0, -8.0, 2000, 49, 0, false, false, false)
end)

RegisterNetEvent('hmrp-inventory:client:useRepairKit', function(slot)
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return notify('Get out of the vehicle first') end
    local c = GetEntityCoords(ped)
    local veh = GetClosestVehicle(c.x, c.y, c.z, 4.0, 0, 71)
    if veh == 0 then return notify('No vehicle nearby') end
    TaskStartScenarioInPlace(ped, 'PROP_HUMAN_BUM_BIN', 0, true)
    Wait(8000)
    ClearPedTasks(ped)
    TriggerServerEvent('hmrp-inventory:server:repairKitUsed', slot, NetworkGetNetworkIdFromEntity(veh))
end)

RegisterNetEvent('hmrp-inventory:client:repairVehicle', function(netId)
    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh == 0 or not DoesEntityExist(veh) then return end
    SetVehicleEngineHealth(veh, 1000.0)
    SetVehicleFixed(veh)
    SetVehicleDeformationFixed(veh)
    notify('Vehicle repaired', 'success')
end)
