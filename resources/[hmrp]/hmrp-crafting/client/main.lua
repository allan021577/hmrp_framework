-- Crafting client: bench props, blips, prompts, the crafting window and the crafting loop.

Benches = {}              -- id -> bench from the server
local props, blips, zones = {}, {}, {}
local prompt, busy, openId = nil, false, nil

---------------------------------------------------------------------------
-- Props, blips and third-eye zones
---------------------------------------------------------------------------
local function loadModel(model)
    model = type(model) == 'string' and GetHashKey(model) or model
    if not IsModelInCdimage(model) then return nil end
    RequestModel(model)
    local t = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
    return HasModelLoaded(model) and model or nil
end

local function spawnProp(b)
    local def = Config.Benches[b.type]
    if not b.prop or not def or not def.prop or props[b.id] then return end
    local model = loadModel(def.prop)
    if not model then return end
    local obj = CreateObject(model, b.coords.x, b.coords.y, b.coords.z, false, false, false)
    SetEntityHeading(obj, b.heading or 0.0)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetEntityInvincible(obj, true)
    SetModelAsNoLongerNeeded(model)
    props[b.id] = obj
end

local function deleteProp(id)
    if props[id] and DoesEntityExist(props[id]) then DeleteEntity(props[id]) end
    props[id] = nil
end

local function addZone(b)
    if not Config.UseTarget or GetResourceState('hmrp-target') ~= 'started' then return end
    local def = Config.Benches[b.type]
    local name = 'hmrp_craft_' .. b.id
    zones[b.id] = exports['hmrp-target']:AddSphereZone({
        name = name, coords = b.coords + vector3(0, 0, 0.6), radius = 1.4,
        options = {
            {
                name = 'hmrp_craft_use', label = 'Use ' .. def.label, icon = def.icon, distance = Config.UseDistance + 0.5,
                job = def.job,
                onSelect = function() CreateThread(function() OpenBench(b.id) end) end,
            },
            {
                name = 'hmrp_craft_pickup', label = 'Pick up bench', icon = 'fas fa-hand', distance = Config.UseDistance + 0.5,
                canInteract = function()
                    local pd = HMRP.Functions.GetPlayerData() or {}
                    return b.portable and b.owner == pd.citizenid
                end,
                onSelect = function() CreateThread(function() PickupBench(b.id) end) end,
            },
        },
    }) or name
end

local function removeZone(id)
    if zones[id] and GetResourceState('hmrp-target') == 'started' then exports['hmrp-target']:RemoveZone(zones[id]) end
    zones[id] = nil
end

local function addBlip(b)
    if not b.blip then return end
    local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
    SetBlipSprite(blip, b.blip.sprite or 566)
    SetBlipColour(blip, b.blip.colour or 0)
    SetBlipScale(blip, b.blip.scale or 0.7)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(b.blip.label or Config.Benches[b.type].label)
    EndTextCommandSetBlipName(blip)
    blips[b.id] = blip
end

local function addBench(b)
    if Benches[b.id] then RemoveBench(b.id) end
    Benches[b.id] = b
    addBlip(b)
    addZone(b)
end

function RemoveBench(id)
    deleteProp(id)
    removeZone(id)
    if blips[id] then RemoveBlip(blips[id]) blips[id] = nil end
    Benches[id] = nil
end

local function setBenches(list)
    for id in pairs(Benches) do RemoveBench(id) end
    for _, b in ipairs(list or {}) do addBench(b) end
end

RegisterNetEvent('hmrp-crafting:client:benches', setBenches)
RegisterNetEvent('hmrp-crafting:client:addBench', addBench)
RegisterNetEvent('hmrp-crafting:client:removeBench', function(id)
    RemoveBench(id)
    if openId == id then CloseBench() end
end)

CreateThread(function()
    Wait(1000)
    HMRP.Functions.TriggerCallback('hmrp-crafting:server:benches', setBenches)
end)

AddEventHandler('onClientResourceStart', function(res)
    if res == 'hmrp-target' then SetTimeout(500, function() for _, b in pairs(Benches) do addZone(b) end end) end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for id in pairs(props) do deleteProp(id) end
    if prompt then UI.HideTextUI() end
end)

---------------------------------------------------------------------------
-- Opening, crafting, picking up
---------------------------------------------------------------------------
local function jobAllowed(jobs)
    if not jobs then return true end
    local job = (HMRP.Functions.GetPlayerData() or {}).job or {}
    return jobs[job.name] ~= nil and (job.grade or 0) >= jobs[job.name]
end

local function show(view)
    openId = view.bench.id
    SendNUIMessage({ action = 'open', data = view })
    SetNuiFocus(true, true)
end

function CloseBench()
    if not openId then return end
    openId = nil
    SendNUIMessage({ action = 'close' })
    SetNuiFocus(false, false)
end

function OpenBench(id)
    if busy then return end
    local ok, view = HMRP.Functions.AwaitCallback('hmrp-crafting:server:open', id)
    if not ok then return UI.Notify(view or 'You can\'t use this bench', 'error') end
    show(view)
end

function PickupBench(id)
    if busy then return end
    local ok, err = HMRP.Functions.AwaitCallback('hmrp-crafting:server:pickup', id)
    if ok then UI.Notify({ description = 'Bench picked up', type = 'success', icon = 'fas fa-table' })
    else UI.Notify(err or 'You can\'t pick that up', 'error') end
end

local function craft(benchId, recipe, qty)
    local b = Benches[benchId]
    if not b or busy then return end
    busy = true
    local def = Config.Benches[b.type]
    local ped = PlayerPedId()
    TaskTurnPedToFaceCoord(ped, b.coords.x, b.coords.y, b.coords.z, 600)
    Wait(500)
    local made, view = 0, nil
    for i = 1, qty do
        local ok, time = HMRP.Functions.AwaitCallback('hmrp-crafting:server:start', benchId, recipe.id)
        if not ok then UI.Notify(time or 'You can\'t craft that', 'error') break end
        local done = UI.Progress({
            label = qty > 1 and ('Crafting %s (%d/%d)'):format(recipe.label, i, qty) or ('Crafting %s'):format(recipe.label),
            duration = time, canCancel = true, icon = recipe.icon or def.icon,
            anim = def.anim, disable = { move = true, car = true, combat = true },
        })
        if not done then TriggerServerEvent('hmrp-crafting:server:cancel') break end
        local fin, v = HMRP.Functions.AwaitCallback('hmrp-crafting:server:finish')
        if not fin then UI.Notify(v or 'Crafting failed', 'error') break end
        made, view = made + 1, v
    end
    ClearPedTasks(ped)
    if made > 0 then
        UI.Notify({ title = 'Crafted', description = ('%dx %s'):format(made, recipe.label), type = 'success', icon = recipe.icon or 'fas fa-hammer' })
    end
    busy = false
    if Config.ReopenAfterCraft and Benches[benchId] then
        if view then show(view) else OpenBench(benchId) end
    end
end

RegisterNUICallback('close', function(_, cb) CloseBench() cb('ok') end)

RegisterNUICallback('craft', function(data, cb)
    cb('ok')
    local id = openId
    if not id or type(data) ~= 'table' then return end
    local qty = math.max(1, math.min(Config.MaxQuantity, math.floor(tonumber(data.qty) or 1)))
    CloseBench()
    CreateThread(function() craft(id, { id = tostring(data.id), label = tostring(data.label or 'item'), icon = data.icon }, qty) end)
end)

RegisterNUICallback('pickup', function(_, cb)
    cb('ok')
    local id = openId
    CloseBench()
    if id then CreateThread(function() PickupBench(id) end) end
end)

---------------------------------------------------------------------------
-- Proximity: spawn props nearby and show the prompt
---------------------------------------------------------------------------
local CMD = 'hmrp_crafting_use'

local function keyLabel()
    local s = GetControlInstructionalButton(0, GetHashKey(CMD) | 0x80000000, true)
    if type(s) == 'string' and s:sub(1, 2) == 't_' then return s:sub(3) end
    return Config.Key
end

local function hidePrompt() if prompt then UI.HideTextUI() prompt = nil end end

CreateThread(function()
    while true do
        local wait = 750
        local pos = GetEntityCoords(PlayerPedId())
        local nearest, nd = nil, 1e9
        for id, b in pairs(Benches) do
            local d = #(pos - b.coords)
            if d < 80.0 then spawnProp(b) elseif props[id] then deleteProp(id) end
            if d < nd then nearest, nd = b, d end
        end
        if Config.UseKey and nearest and nd <= Config.UseDistance and not busy and not openId
            and not IsPedInAnyVehicle(PlayerPedId(), false) and jobAllowed(Config.Benches[nearest.type].job)
            and exports['hmrp-core']:IsLoggedIn() then
            wait = 200
            if not prompt or prompt ~= nearest.id then
                prompt = nearest.id
                local def = Config.Benches[nearest.type]
                UI.ShowTextUI('Use ' .. def.label, { key = keyLabel(), icon = def.icon })
            end
        else
            if nd < 10.0 then wait = 250 end
            hidePrompt()
        end
        Wait(wait)
    end
end)

RegisterCommand(CMD, function()
    if prompt and Benches[prompt] and not busy and not openId then OpenBench(prompt) end
end, false)
RegisterKeyMapping(CMD, 'Use a crafting bench', 'keyboard', Config.Key)
TriggerEvent('chat:removeSuggestion', '/' .. CMD)

exports('OpenBench', function(id) CreateThread(function() OpenBench(id) end) end)
exports('IsCrafting', function() return busy end)
