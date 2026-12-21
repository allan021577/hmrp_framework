-- Door lock client: puts doors in the game's door system, shows prompts, third-eye options, keypads and lockpicking.

Doors = {}                -- id -> door (from the server, no passcodes)
local byModel = {}        -- model hash -> { { door, part } }
local access = { admin = false, cids = {} }
local Inv = exports['hmrp-inventory']
local busy = false
local prompt = nil        -- { id, mode, key } of the prompt on screen

---------------------------------------------------------------------------
-- Door system
---------------------------------------------------------------------------
local function partHash(id, i) return GetHashKey(('hmrp_door_%s_%d'):format(id, i)) end

local function applyState(d)
    for i in ipairs(d.doors) do
        local h = partHash(d.id, i)
        if IsDoorRegisteredWithSystem(h) then
            if d.gate then
                DoorSystemSetHoldOpen(h, not d.locked)
                DoorSystemSetAutomaticDistance(h, d.locked and 0.0 or 30.0, false, false)
            end
            DoorSystemSetDoorState(h, d.locked and 1 or 0, false, true)
        end
    end
end

local function register(d)
    for i, p in ipairs(d.doors) do
        local h = partHash(d.id, i)
        if IsDoorRegisteredWithSystem(h) then RemoveDoorFromSystem(h) end
        AddDoorToSystem(h, p.model, p.coords.x, p.coords.y, p.coords.z, false, false, false)
    end
    applyState(d)
end

local function unregister(d)
    for i in ipairs(d.doors) do
        local h = partHash(d.id, i)
        if IsDoorRegisteredWithSystem(h) then RemoveDoorFromSystem(h) end
    end
end

-- Config positions can be a little off; once a player is near, use the real object's position.
local function resolve(d)
    if d.resolved then return end
    local moved = false
    for _, p in ipairs(d.doors) do
        local obj = GetClosestObjectOfType(p.coords.x, p.coords.y, p.coords.z, 1.5, p.model, false, false, false)
        if obj ~= 0 then
            local real = GetEntityCoords(obj)
            if #(real - p.coords) > 0.05 then p.coords = real moved = true end
        else
            return -- not streamed in yet; try again later
        end
    end
    d.resolved = true
    if moved then register(d) end
end

local function rebuildIndex()
    byModel = {}
    for _, d in pairs(Doors) do
        for _, p in ipairs(d.doors) do
            byModel[p.model] = byModel[p.model] or {}
            table.insert(byModel[p.model], { door = d, part = p })
        end
    end
end

local function addDoor(d)
    if Doors[d.id] then unregister(Doors[d.id]) end
    Doors[d.id] = d
    register(d)
    rebuildIndex()
end

local function removeDoor(id)
    local d = Doors[id]
    if not d then return end
    unregister(d)
    Doors[id] = nil
    rebuildIndex()
end

local function loadDoors()
    HMRP.Functions.TriggerCallback('hmrp-doorlock:server:getDoors', function(list, acc)
        for _, d in pairs(Doors) do unregister(d) end
        Doors = {}
        for _, d in ipairs(list or {}) do Doors[d.id] = d register(d) end
        rebuildIndex()
        if acc then access = acc end
    end)
end

CreateThread(function()
    Wait(1000)
    loadDoors()
end)
AddEventHandler('hmrp:client:playerLoaded', loadDoors)

RegisterNetEvent('hmrp-doorlock:client:add', addDoor)
RegisterNetEvent('hmrp-doorlock:client:remove', removeDoor)
RegisterNetEvent('hmrp-doorlock:client:access', function(acc) access = acc or access end)

local function playSound(kind, coords)
    local s = Config.Sounds and Config.Sounds[kind]
    if not s then return end
    if coords then
        PlaySoundFromCoord(-1, s.name, coords.x, coords.y, coords.z, s.set, false, 0, false)
    else
        PlaySoundFrontend(-1, s.name, s.set, true)
    end
end

RegisterNetEvent('hmrp-doorlock:client:state', function(id, locked)
    local d = Doors[id]
    if not d then return end
    d.locked = locked
    applyState(d)
    if #(GetEntityCoords(PlayerPedId()) - d.center) < 20.0 then playSound(locked and 'lock' or 'unlock', d.center) end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, d in pairs(Doors) do unregister(d) end
    if prompt then UI.HideTextUI() end
end)

---------------------------------------------------------------------------
-- Who can open what (the server checks again)
---------------------------------------------------------------------------
function CanOpen(d)
    if access.admin then return true end
    local pd = HMRP.Functions.GetPlayerData() or {}
    local job = pd.job or {}
    if not d.onDuty or job.onDuty then
        if d.jobs and d.jobs[job.name] and (job.grade or 0) >= d.jobs[job.name] then return true end
        if d.jobTypes and d.jobTypes[job.type] and (job.grade or 0) >= d.jobTypes[job.type] then return true end
    end
    if access.cids[d.id] then return true end
    if d.items then
        for _, name in ipairs(d.items) do if Inv:HasItem(name) then return true end end
    end
    return false
end

local function doorFromEntity(entity)
    if not entity or entity == 0 or GetEntityType(entity) ~= 3 then return nil end
    local list = byModel[GetEntityModel(entity)]
    if not list then return nil end
    local pos = GetEntityCoords(entity)
    for _, e in ipairs(list) do
        if #(e.part.coords - pos) < 1.5 then return e.door end
    end
end

local function closestDoor(maxDist)
    local pos = GetEntityCoords(PlayerPedId())
    local best, bestDist = nil, maxDist or 1e9
    for _, d in pairs(Doors) do
        local dist = #(pos - d.center)
        if dist < bestDist then best, bestDist = d, dist end
    end
    return best, bestDist
end

---------------------------------------------------------------------------
-- Using doors
---------------------------------------------------------------------------
local function loadDict(dict)
    RequestAnimDict(dict)
    local t = GetGameTimer() + 2000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
    return HasAnimDictLoaded(dict)
end

local function keyAnim(d)
    local ped = PlayerPedId()
    if not Config.Animation or IsPedInAnyVehicle(ped, false) or not loadDict('anim@heists@keycard@') then return end
    TaskTurnPedToFaceCoord(ped, d.center.x, d.center.y, d.center.z, 500)
    Wait(300)
    TaskPlayAnim(ped, 'anim@heists@keycard@', 'exit', 8.0, 1.0, -1, 48, 0, false, false, false)
    Wait(450)
    RemoveAnimDict('anim@heists@keycard@')
end

--- method 'access' or 'code'. wantLocked: true / false, or nil to toggle.
function UseDoor(d, method, code, wantLocked)
    if busy or not d then return end
    busy = true
    keyAnim(d)
    local ok, res = HMRP.Functions.AwaitCallback('hmrp-doorlock:server:use', d.id, method or 'access', code, wantLocked)
    if not ok then
        if res then
            UI.Notify({ title = d.label, description = res, type = 'error', icon = 'fas fa-lock', duration = 3000 })
            playSound('denied')
        end
    else
        UI.Notify({
            title = d.label, description = res and 'Locked' or 'Unlocked', type = res and 'error' or 'success',
            icon = res and 'fas fa-lock' or 'fas fa-lock-open', duration = 2000, id = 'hmrp_door',
        })
    end
    busy = false
end

function UseKeypad(d)
    if busy or not d then return end
    local v = UI.Input(d.label, {
        { type = 'input', label = 'Passcode', password = true, required = true, icon = 'fas fa-key', max = 16 },
    }, { submit = d.locked and 'Unlock' or 'Lock' })
    if v and v[1] then UseDoor(d, 'code', tostring(v[1])) end
end

function PickLock(d)
    if busy or not d then return end
    busy = true
    local ok, difficulty, keys = HMRP.Functions.AwaitCallback('hmrp-doorlock:server:lockpickStart', d.id)
    if not ok then
        busy = false
        return UI.Notify(difficulty or 'You can\'t pick this lock', 'error')
    end
    local ped = PlayerPedId()
    local dict = 'veh@break_in@0h@p_m_one@'
    TaskTurnPedToFaceCoord(ped, d.center.x, d.center.y, d.center.z, 500)
    Wait(400)
    if loadDict(dict) then TaskPlayAnim(ped, dict, 'low_force_entry_ds', 3.0, 3.0, -1, 49, 0, false, false, false) end
    local success = UI.SkillCheck(difficulty, keys)
    StopAnimTask(ped, dict, 'low_force_entry_ds', 1.0)
    RemoveAnimDict(dict)
    TriggerServerEvent('hmrp-doorlock:server:lockpickFinish', d.id, success == true)
    busy = false
end

---------------------------------------------------------------------------
-- Prompt near doors (text UI) and the key
---------------------------------------------------------------------------
local CMD = 'hmrp_doorlock_use'

local function keyLabel()
    local s = GetControlInstructionalButton(0, GetHashKey(CMD) | 0x80000000, true)
    if type(s) == 'string' and s:sub(1, 2) == 't_' then return s:sub(3) end
    return Config.Key
end

local function hidePrompt()
    if prompt then UI.HideTextUI() prompt = nil end
end

local function showPrompt(d)
    local mode, text, icon, color, key
    local lockedIcon = d.locked and 'fas fa-lock' or 'fas fa-lock-open'
    local lockedColor = d.locked and '#ef4444' or '#22c55e'
    if CanOpen(d) then
        mode, key = 'toggle', keyLabel()
        text = d.locked and ('Unlock · %s'):format(d.label) or ('Lock · %s'):format(d.label)
    elseif d.hasCode then
        mode, key = 'code', keyLabel()
        text = ('Keypad · %s'):format(d.locked and 'Locked' or 'Unlocked')
    elseif Config.ShowLockedToAll and d.locked then
        mode, text = 'info', 'Locked'
    else
        return hidePrompt()
    end
    icon, color = lockedIcon, lockedColor
    local sig = d.id .. mode .. tostring(d.locked) .. tostring(key)
    if prompt and prompt.sig == sig then return end
    prompt = { id = d.id, mode = mode, sig = sig }
    UI.ShowTextUI(text, { key = key, icon = icon, iconColor = color })
end

CreateThread(function()
    while true do
        local wait = 500
        if Config.UseKey and next(Doors) and exports['hmrp-core']:IsLoggedIn() and not exports['hmrp-core']:IsDead() then
            local ped = PlayerPedId()
            local d, dist = closestDoor(40.0)
            if d then
                wait = dist < 10.0 and 150 or 400
                if dist < 25.0 then resolve(d) end
                local inVeh = IsPedInAnyVehicle(ped, false)
                if dist <= d.distance and not d.hidePrompt and (d.gate or not inVeh) and not IsNuiFocused() then
                    showPrompt(d)
                else
                    hidePrompt()
                end
            else
                hidePrompt()
            end
        else
            hidePrompt()
        end
        Wait(wait)
    end
end)

RegisterCommand(CMD, function()
    if not prompt or busy then return end
    local d = Doors[prompt.id]
    if not d then return end
    if prompt.mode == 'toggle' then UseDoor(d, 'access')
    elseif prompt.mode == 'code' then UseKeypad(d) end
end, false)
RegisterKeyMapping(CMD, 'Lock or unlock a door', 'keyboard', Config.Key)
TriggerEvent('chat:removeSuggestion', '/' .. CMD)

---------------------------------------------------------------------------
-- Third eye (hmrp-target)
---------------------------------------------------------------------------
local function targetOptions()
    local function door(entity) local d = doorFromEntity(entity) return d and not d.hidePrompt and d or nil end
    local function run(fn, ...) local args = table.pack(...) CreateThread(function() fn(table.unpack(args, 1, args.n)) end) end
    return {
        {
            name = 'hmrp_door_unlock', label = 'Unlock door', icon = 'fas fa-lock-open', distance = 3.0,
            canInteract = function(entity) local d = door(entity) return d and d.locked and CanOpen(d) end,
            onSelect = function(data) run(UseDoor, doorFromEntity(data.entity), 'access', nil, false) end,
        },
        {
            name = 'hmrp_door_lock', label = 'Lock door', icon = 'fas fa-lock', distance = 3.0,
            canInteract = function(entity) local d = door(entity) return d and not d.locked and CanOpen(d) end,
            onSelect = function(data) run(UseDoor, doorFromEntity(data.entity), 'access', nil, true) end,
        },
        {
            name = 'hmrp_door_keypad', label = 'Use keypad', icon = 'fas fa-keyboard', distance = 3.0,
            canInteract = function(entity) local d = door(entity) return d and d.hasCode end,
            onSelect = function(data) run(UseKeypad, doorFromEntity(data.entity)) end,
        },
        {
            name = 'hmrp_door_pick', label = 'Pick the lock', icon = 'fas fa-unlock-keyhole', distance = 2.0,
            items = Config.Lockpick.item,
            canInteract = function(entity) local d = door(entity) return d and d.lockpick and d.locked end,
            onSelect = function(data) run(PickLock, doorFromEntity(data.entity)) end,
        },
    }
end

local function addTarget()
    if not Config.UseTarget or GetResourceState('hmrp-target') ~= 'started' then return end
    exports['hmrp-target']:AddGlobalObject(targetOptions())
end
CreateThread(addTarget)
AddEventHandler('onClientResourceStart', function(res)
    if res == 'hmrp-target' then SetTimeout(500, addTarget) end
end)

---------------------------------------------------------------------------
-- Police alert for lockpicking
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-doorlock:client:alert', function(label, coords)
    UI.Notify({ title = 'Break-in in progress', description = ('Someone is picking the lock at %s'):format(label),
        type = 'warning', icon = 'fas fa-user-secret', duration = 8000 })
    if GetResourceState('hmrp-phone') == 'started' then
        pcall(function() exports['hmrp-phone']:Notify('Dispatch', ('Break-in: %s'):format(label), 'fas fa-user-secret') end)
    end
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 161)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 1.2)
    SetBlipFlashes(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Break-in')
    EndTextCommandSetBlipName(blip)
    SetTimeout(Config.Lockpick.blipTime * 1000, function() RemoveBlip(blip) end)
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('GetDoor', function(id) return Doors[id] end)
exports('GetClosestDoor', function(maxDist)
    local d, dist = closestDoor(maxDist or 5.0)
    return d, dist
end)
exports('CanOpenDoor', function(id) return Doors[id] and CanOpen(Doors[id]) or false end)
exports('UseDoor', function(id, wantLocked)
    local d = Doors[id]
    if d then CreateThread(function() UseDoor(d, 'access', nil, wantLocked) end) end
end)
