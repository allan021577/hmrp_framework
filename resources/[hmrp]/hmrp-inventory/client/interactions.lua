-- Shops, stashes, vehicle trunks and player searching.
local Core = exports['hmrp-core']
local shopPeds = {}
local usingTarget = false

local function hasJob(jobs)
    if not jobs then return true end
    local pd = Core:GetPlayerData()
    local job = pd and pd.job
    if not job then return false end
    local min = jobs[job.name]
    return min ~= nil and job.grade >= min and job.onDuty
end

---------------------------------------------------------------------------
-- Blips & shop keepers
---------------------------------------------------------------------------
CreateThread(function()
    for _, shop in pairs(Config.Shops) do
        if shop.blip then
            for _, loc in ipairs(shop.locations) do
                local blip = AddBlipForCoord(loc.x, loc.y, loc.z)
                SetBlipSprite(blip, shop.blip.sprite)
                SetBlipColour(blip, shop.blip.colour)
                SetBlipScale(blip, 0.7)
                SetBlipAsShortRange(blip, true)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(shop.label)
                EndTextCommandSetBlipName(blip)
            end
        end
    end
end)

local function spawnShopPed(shopId, index, model, loc)
    RequestModel(model)
    local t = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
    if not HasModelLoaded(model) then return end
    local ped = CreatePed(4, model, loc.x, loc.y, loc.z - 1.0, loc.w, false, true)
    SetModelAsNoLongerNeeded(model)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCanRagdoll(ped, false)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_IMPATIENT', 0, true)
    shopPeds[#shopPeds + 1] = { ped = ped, shop = shopId, index = index }
    return ped
end

-- Spawn / despawn peds by distance
CreateThread(function()
    local spawned = {}
    while true do
        local c = GetEntityCoords(PlayerPedId())
        for shopId, shop in pairs(Config.Shops) do
            for i, loc in ipairs(shop.locations) do
                local key = shopId .. i
                local dist = #(c - vector3(loc.x, loc.y, loc.z))
                if dist < 60.0 and not spawned[key] then
                    local ped = spawnShopPed(shopId, i, shop.ped or `mp_m_shopkeep_01`, loc)
                    if ped then
                        spawned[key] = ped
                        if usingTarget then
                            exports['hmrp-target']:AddLocalEntity(ped, {
                                {
                                    name = 'hmrp_shop',
                                    label = 'Open ' .. shop.label,
                                    icon = 'fas fa-basket-shopping',
                                    distance = 2.5,
                                    canInteract = function() return hasJob(shop.job) end,
                                    onSelect = function() OpenInventory('shop', { shop = shopId, location = i }) end,
                                },
                            })
                        end
                    end
                elseif dist > 80.0 and spawned[key] then
                    if usingTarget then exports['hmrp-target']:RemoveLocalEntity(spawned[key]) end
                    DeleteEntity(spawned[key])
                    spawned[key] = nil
                end
            end
        end
        Wait(1500)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, s in ipairs(shopPeds) do
        if DoesEntityExist(s.ped) then DeleteEntity(s.ped) end
    end
end)

---------------------------------------------------------------------------
-- Target registration
---------------------------------------------------------------------------
local function getTrunkPos(veh)
    local bone = GetEntityBoneIndexByName(veh, 'boot')
    if bone ~= -1 then return GetWorldPositionOfEntityBone(veh, bone) end
    local min, max = GetModelDimensions(GetEntityModel(veh))
    return GetOffsetFromEntityInWorldCoords(veh, 0.0, min.y - 0.3, 0.0)
end

CreateThread(function()
    while GetResourceState('hmrp-target') ~= 'started' do Wait(500) end
    usingTarget = true
    local target = exports['hmrp-target']

    for id, stash in pairs(Config.Stashes) do
        if stash.coords then
            target:AddSphereZone({
                name = 'hmrp_stash_' .. id,
                coords = stash.coords,
                radius = stash.radius or 1.5,
                options = {
                    {
                        name = 'hmrp_stash',
                        label = 'Open ' .. stash.label,
                        icon = 'fas fa-box-archive',
                        distance = 2.5,
                        canInteract = function() return hasJob(stash.job) end,
                        onSelect = function() OpenInventory('stash', id) end,
                    },
                },
            })
        end
    end

    target:AddGlobalVehicle({
        {
            name = 'hmrp_trunk',
            label = 'Open Trunk',
            icon = 'fas fa-car-rear',
            distance = 3.0,
            canInteract = function(entity)
                if GetVehicleDoorLockStatus(entity) == 2 then return false end
                return #(GetEntityCoords(PlayerPedId()) - getTrunkPos(entity)) < 2.0
            end,
            onSelect = function(data)
                local veh = data.entity
                SetVehicleDoorOpen(veh, 5, false, false)
                OpenInventory('trunk', NetworkGetNetworkIdFromEntity(veh))
                CreateThread(function()
                    while exports[GetCurrentResourceName()]:IsOpen() do Wait(250) end
                    if DoesEntityExist(veh) then SetVehicleDoorShut(veh, 5, false) end
                end)
            end,
        },
    })

    target:AddGlobalPlayer({
        {
            name = 'hmrp_search',
            label = 'Search',
            icon = 'fas fa-magnifying-glass',
            distance = 2.0,
            canInteract = function(entity)
                local sid = GetPlayerServerId(NetworkGetPlayerIndexFromPed(entity))
                local st = Player(sid).state
                return st.isDead or st.handsUp or hasJob(Config.SearchJobs)
            end,
            onSelect = function(data)
                local sid = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))
                OpenInventory('player', sid)
            end,
        },
    })
end)

---------------------------------------------------------------------------
-- Fallback [E] prompts when hmrp-target isn't running
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        local sleep = 1000
        if not usingTarget and Core:IsLoggedIn() then
            local c = GetEntityCoords(PlayerPedId())
            local draw = Core:GetCoreObject().Functions.DrawText3D
            for shopId, shop in pairs(Config.Shops) do
                for i, loc in ipairs(shop.locations) do
                    local pos = vector3(loc.x, loc.y, loc.z)
                    local d = #(c - pos)
                    if d < 10.0 then sleep = 0 end
                    if d < 2.0 and hasJob(shop.job) then
                        draw(pos + vector3(0, 0, 1.0), '[E] ' .. shop.label)
                        if IsControlJustPressed(0, 38) then OpenInventory('shop', { shop = shopId, location = i }) end
                    end
                end
            end
            for id, stash in pairs(Config.Stashes) do
                if stash.coords then
                    local d = #(c - stash.coords)
                    if d < 10.0 then sleep = 0 end
                    if d < (stash.radius or 1.5) and hasJob(stash.job) then
                        draw(stash.coords, '[E] ' .. stash.label)
                        if IsControlJustPressed(0, 38) then OpenInventory('stash', id) end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- Hands up (lets others search you) -----------------------------------------
local handsUp = false
RegisterCommand('handsup', function()
    if not Core:IsLoggedIn() or Core:IsDead() then return end
    -- X also cancels hmrp-ui progress bars
    if GetResourceState('hmrp-ui') == 'started' and exports['hmrp-ui']:ProgressActive() then return end
    local ped = PlayerPedId()
    handsUp = not handsUp
    LocalPlayer.state:set('handsUp', handsUp, true)
    if handsUp then
        RequestAnimDict('missminuteman_1ig_2')
        local t = GetGameTimer() + 2000
        while not HasAnimDictLoaded('missminuteman_1ig_2') and GetGameTimer() < t do Wait(10) end
        TaskPlayAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 8.0, -8.0, -1, 49, 0, false, false, false)
    else
        ClearPedTasks(ped)
    end
end, false)
RegisterKeyMapping('handsup', 'Hands up', 'keyboard', 'X')
