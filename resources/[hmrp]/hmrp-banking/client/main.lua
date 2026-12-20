local isOpen = false
local usingTarget = false

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'error') end

local function closeUi()
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    ClearPedTasks(PlayerPedId())
    TriggerServerEvent('hmrp-banking:server:atmLogout')
end

local function open(payload)
    isOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage(payload)
end

local function canUse()
    return exports['hmrp-core']:IsLoggedIn() and not exports['hmrp-core']:IsDead() and not isOpen
end

---------------------------------------------------------------------------
-- Bank branch
---------------------------------------------------------------------------
local function openBank()
    if not canUse() then return end
    local data, err = HMRP.Functions.AwaitCallback('hmrp-banking:server:getBank')
    if not data then return notify(err or 'Bank unavailable') end
    open({ action = 'openBank', data = data })
end

local function openInvoices()
    if not canUse() then return end
    local data = HMRP.Functions.AwaitCallback('hmrp-banking:server:getInvoices')
    if data then open({ action = 'openBank', data = data }) end
end

RegisterNetEvent('hmrp-banking:client:openInvoices', function() CreateThread(openInvoices) end)

---------------------------------------------------------------------------
-- ATM
---------------------------------------------------------------------------
local function myCards()
    local cards = {}
    for _, item in ipairs(exports['hmrp-inventory']:GetPlayerItems()) do
        if item.name == Config.Card.item and item.metadata and item.metadata.number then
            cards[#cards + 1] = { number = item.metadata.number, holder = item.metadata.holder or 'Unknown' }
        end
    end
    return cards
end

local function openAtm()
    if not canUse() then return end
    local cards = myCards()
    if #cards == 0 then return notify('You need a bank card. Get one at any bank.') end
    TaskStartScenarioInPlace(PlayerPedId(), 'PROP_HUMAN_ATM', 0, true)
    open({ action = 'openAtm', cards = cards })
end

---------------------------------------------------------------------------
-- NUI
---------------------------------------------------------------------------
RegisterNUICallback('close', function(_, cb)
    cb('ok')
    closeUi()
end)

RegisterNUICallback('action', function(data, cb)
    local ok, msg, fresh = HMRP.Functions.AwaitCallback('hmrp-banking:server:action', data.action, data.data or {})
    cb({ ok = ok, message = msg, data = fresh })
end)

RegisterNUICallback('history', function(data, cb)
    cb(HMRP.Functions.AwaitCallback('hmrp-banking:server:history', data.account, 'bank') or {})
end)

RegisterNUICallback('atmLogin', function(data, cb)
    local ok, msg, fresh = HMRP.Functions.AwaitCallback('hmrp-banking:server:atmLogin', data.number, data.pin)
    cb({ ok = ok, message = msg, data = fresh })
end)

RegisterNUICallback('atmAction', function(data, cb)
    local ok, msg, fresh = HMRP.Functions.AwaitCallback('hmrp-banking:server:atmAction', data.action, data.amount)
    cb({ ok = ok, message = msg, data = fresh })
end)

AddEventHandler('hmrp:client:onLogout', closeUi)
AddEventHandler('hmrp:client:onDeath', closeUi)

---------------------------------------------------------------------------
-- Blips
---------------------------------------------------------------------------
CreateThread(function()
    for _, b in ipairs(Config.Banks) do
        local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blip, Config.BankBlip.sprite)
        SetBlipColour(blip, Config.BankBlip.colour)
        SetBlipScale(blip, Config.BankBlip.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(b.label)
        EndTextCommandSetBlipName(blip)
    end
end)

---------------------------------------------------------------------------
-- Interaction: hmrp-target, with [E] prompts as a fallback
---------------------------------------------------------------------------
CreateThread(function()
    while GetResourceState('hmrp-target') ~= 'started' do Wait(500) end
    usingTarget = true
    local target = exports['hmrp-target']

    target:AddModel(Config.ATMModels, {
        {
            name = 'hmrp_banking_atm',
            label = 'Use ATM',
            icon = 'fas fa-credit-card',
            distance = 1.5,
            onSelect = function() CreateThread(openAtm) end,
        },
    })

    for i, b in ipairs(Config.Banks) do
        target:AddSphereZone({
            name = 'hmrp_banking_bank_' .. i,
            coords = b.coords,
            radius = 2.0,
            options = {
                {
                    name = 'hmrp_banking_bank',
                    label = 'Open ' .. b.label,
                    icon = 'fas fa-building-columns',
                    distance = Config.BankDistance,
                    onSelect = function() CreateThread(openBank) end,
                },
            },
        })
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if not usingTarget and not isOpen and exports['hmrp-core']:IsLoggedIn() then
            local ped = PlayerPedId()
            local c = GetEntityCoords(ped)
            for _, b in ipairs(Config.Banks) do
                local d = #(c - b.coords)
                if d < 10.0 then sleep = 0 end
                if d < Config.BankDistance then
                    HMRP.Functions.DrawText3D(b.coords, '[E] ' .. b.label)
                    if IsControlJustPressed(0, 38) then CreateThread(openBank) end
                end
            end
            for _, model in ipairs(Config.ATMModels) do
                local atm = GetClosestObjectOfType(c.x, c.y, c.z, 1.5, model, false, false, false)
                if atm ~= 0 then
                    sleep = 0
                    HMRP.Functions.DrawText3D(GetEntityCoords(atm) + vector3(0, 0, 1.0), '[E] ATM')
                    if IsControlJustPressed(0, 38) then CreateThread(openAtm) end
                    break
                end
            end
        end
        Wait(sleep)
    end
end)

exports('OpenBank', function() CreateThread(openBank) end)
exports('OpenATM', function() CreateThread(openAtm) end)
exports('OpenInvoices', function() CreateThread(openInvoices) end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and isOpen then SetNuiFocus(false, false) end
end)
