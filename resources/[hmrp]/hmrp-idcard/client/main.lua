-- ID card and licenses: shows cards on screen, City Hall licensing desk.

local hall = Config.CityHall
local showing = nil         -- { token, headshot }
local deskPed = nil

---------------------------------------------------------------------------
-- Showing a card
---------------------------------------------------------------------------
local function releaseHeadshot()
    if showing and showing.headshot then
        UnregisterPedheadshot(showing.headshot)
        showing.headshot = nil
    end
end

local function hideCard()
    if not showing then return end
    releaseHeadshot()
    showing = nil
    SendNUIMessage({ action = 'hide' })
end

--- A transparent photo of a player's ped, as an image URL the page can load (nil if not possible)
local function photoOf(serverId)
    if not serverId then return nil end
    local ped
    if serverId == GetPlayerServerId(PlayerId()) then
        ped = PlayerPedId()
    else
        local player = GetPlayerFromServerId(serverId)
        ped = player ~= -1 and GetPlayerPed(player) or 0
    end
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    local handle = RegisterPedheadshotTransparent(ped)
    if not handle or handle == 0 then handle = RegisterPedheadshot(ped) end
    local timeout = GetGameTimer() + 3000
    while not (IsPedheadshotReady(handle) and IsPedheadshotValid(handle)) do
        if GetGameTimer() > timeout then
            UnregisterPedheadshot(handle)
            return nil
        end
        Wait(0)
    end
    local txd = GetPedheadshotTxdString(handle)
    -- Headshot slots are reused (pedmugshot_01 ...), so the same URL can hold a different face each
    -- time: a unique query stops the page from showing a cached photo of someone else.
    return ('https://nui-img/%s/%s?t=%d'):format(txd, txd, GetGameTimer()), handle
end

RegisterNetEvent('hmrp-idcard:client:show', function(card, photoId)
    CreateThread(function()
        hideCard()
        local token = {}
        showing = { token = token }
        SendNUIMessage({ action = 'show', card = card })
        local url, handle = photoOf(photoId)
        if showing and showing.token == token then
            showing.headshot = handle
            if url then SendNUIMessage({ action = 'photo', url = url }) end
        elseif handle then
            UnregisterPedheadshot(handle)
        end
        local ends = GetGameTimer() + Config.ShowTime * 1000
        while showing and showing.token == token and GetGameTimer() < ends do
            DisableControlAction(0, 177, true)          -- Backspace / right click: close
            if IsDisabledControlJustPressed(0, 177) then break end
            Wait(0)
        end
        if showing and showing.token == token then hideCard() end
    end)
end)

-- Hold the card up while it is shown
RegisterNetEvent('hmrp-idcard:client:showAnim', function()
    CreateThread(function()
        local ped = PlayerPedId()
        if IsPedInAnyVehicle(ped, false) then return end
        local dict, anim = 'paper_1_rcm_alt1-9', 'player_one_dual-9'
        RequestAnimDict(dict)
        local model = `prop_franklin_dl`
        RequestModel(model)
        local t = GetGameTimer() + 2000
        while (not HasAnimDictLoaded(dict) or not HasModelLoaded(model)) and GetGameTimer() < t do Wait(10) end
        if not HasAnimDictLoaded(dict) then return end
        local prop = nil
        if HasModelLoaded(model) then
            prop = CreateObject(model, 0.0, 0.0, 0.0, true, true, false)
            AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 57005), 0.1, 0.02, -0.03, -90.0, 0.0, 0.0, true, true, false, true, 1, true)
            SetModelAsNoLongerNeeded(model)
        end
        TaskPlayAnim(ped, dict, anim, 8.0, -8.0, 3000, 49, 0, false, false, false)
        Wait(3000)
        StopAnimTask(ped, dict, anim, 1.0)
        if prop and DoesEntityExist(prop) then DeleteEntity(prop) end
        RemoveAnimDict(dict)
    end)
end)

---------------------------------------------------------------------------
-- City Hall
---------------------------------------------------------------------------
local ICON = {
    id = 'fas fa-id-card', car = 'fas fa-car', gun = 'fas fa-gun', medical = 'fas fa-staff-snake',
    shield = 'fas fa-shield-halved', plane = 'fas fa-plane', boat = 'fas fa-ship', deer = 'fas fa-crosshairs', fish = 'fas fa-fish',
}
local STATUS = { valid = 'Valid', expired = 'Expired', revoked = 'Revoked', none = 'Not held' }
local STATUS_COLOR = { valid = '#22c55e', expired = '#f59e0b', revoked = '#ef4444', none = '#9ca3af' }
local ACTION = { buy = 'Apply', renew = 'Renew', reprint = 'Reprint lost card' }

local function money(n) return '$' .. HMRP.Shared.CommaValue(n) end

local openDesk -- forward

local function confirmBuy(row)
    local a = UI.Alert({
        header = ('%s: %s'):format(ACTION[row.action], row.label),
        content = ('This costs **%s**, paid in cash, or from your bank if you are short.'):format(money(row.price)),
        cancel = true, labels = { confirm = 'Pay ' .. money(row.price), cancel = 'Back' },
    })
    if a ~= 'confirm' then return openDesk() end
    local ok, msg = HMRP.Functions.AwaitCallback('hmrp-idcard:server:cityHallBuy', row.type)
    UI.Notify(msg or (ok and 'Done' or 'Failed'), ok and 'success' or 'error')
    if ok then openDesk() end
end

openDesk = function()
    local data, err = HMRP.Functions.AwaitCallback('hmrp-idcard:server:cityHall')
    if not data then return UI.Notify(err or 'City Hall is closed', 'error') end
    local options = {}
    for _, row in ipairs(data.licenses) do
        local bits = { STATUS[row.status] or row.status }
        if row.expires and row.status ~= 'none' then bits[#bits + 1] = (row.status == 'expired' and 'expired ' or 'expires ') .. row.expires end
        if row.status == 'valid' and not row.has then bits[#bits + 1] = 'card lost' end
        if row.action then bits[#bits + 1] = ('%s %s'):format(ACTION[row.action], money(row.price))
        elseif row.note then bits[#bits + 1] = row.note end
        options[#options + 1] = {
            title = row.label,
            description = table.concat(bits, ' · '),
            icon = ICON[row.icon] or 'fas fa-id-card',
            iconColor = STATUS_COLOR[row.status],
            arrow = row.action ~= nil,
            readOnly = row.action == nil,
            onSelect = row.action and function() CreateThread(function() confirmBuy(row) end) end or nil,
        }
    end
    UI.RegisterContext({ id = 'hmrp_idcard_desk', title = data.label, options = options })
    UI.ShowContext('hmrp_idcard_desk')
end

local function useDesk() CreateThread(openDesk) end

CreateThread(function()
    local c = hall.ped.coords
    local b = hall.blip
    local blip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(blip, b.sprite)
    SetBlipColour(blip, b.colour)
    SetBlipScale(blip, b.scale)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(hall.label)
    EndTextCommandSetBlipName(blip)
end)

local function spawnDesk()
    if deskPed and DoesEntityExist(deskPed) then return end
    local model = hall.ped.model
    if not HMRP.Functions.LoadModel(model) then return end
    local c = hall.ped.coords
    deskPed = CreatePed(4, model, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(model)
    FreezeEntityPosition(deskPed, true)
    SetEntityInvincible(deskPed, true)
    SetBlockingOfNonTemporaryEvents(deskPed, true)
    TaskStartScenarioInPlace(deskPed, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    if GetResourceState('hmrp-target') == 'started' then
        exports['hmrp-target']:AddLocalEntity(deskPed, {
            { name = 'idcard:desk', icon = 'fas fa-id-card', label = 'Licenses and ID', distance = 2.5, onSelect = useDesk },
        })
    end
end

local function removeDesk()
    if deskPed and DoesEntityExist(deskPed) then
        if GetResourceState('hmrp-target') == 'started' then
            pcall(function() exports['hmrp-target']:RemoveLocalEntity(deskPed) end)
        end
        DeleteEntity(deskPed)
    end
    deskPed = nil
end

-- Spawn the clerk nearby; E fallback without hmrp-target
CreateThread(function()
    local c = hall.ped.coords
    local pc = vector3(c.x, c.y, c.z)
    while true do
        local sleep = 1000
        local d = #(GetEntityCoords(PlayerPedId()) - pc)
        if d < 50.0 then spawnDesk() elseif d > 60.0 and deskPed then removeDesk() end
        if d < 2.5 and GetResourceState('hmrp-target') ~= 'started' and not IsPedInAnyVehicle(PlayerPedId(), false) then
            sleep = 0
            HMRP.Functions.DrawText3D(pc + vector3(0, 0, 1.0), '[E] Licenses and ID')
            if IsControlJustReleased(0, 38) then useDesk() end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    hideCard()
    removeDesk()
end)
