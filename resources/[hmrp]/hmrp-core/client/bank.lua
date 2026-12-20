local bankOpen = false

local function openBank(atBank)
    if bankOpen or not HMRP.IsLoggedIn then return end
    local data = HMRP.Functions.AwaitCallback('hmrp:server:bank:getData')
    if not data then return end
    bankOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'openBank', data = data, atm = not atBank })
end

RegisterNUICallback('bankAction', function(data, cb)
    local ok, msg, newData = HMRP.Functions.AwaitCallback('hmrp:server:bank:action', data.action, data.amount, data.target)
    cb({ ok = ok, message = msg, data = newData })
end)

RegisterNUICallback('closeBank', function(_, cb)
    bankOpen = false
    SetNuiFocus(false, false)
    cb('ok')
end)

-- Blips ----------------------------------------------------------------------
CreateThread(function()
    for _, b in ipairs(Config.Banks) do
        local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blip, 108)
        SetBlipColour(blip, 2)
        SetBlipScale(blip, 0.75)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(b.label)
        EndTextCommandSetBlipName(blip)
    end
end)

-- Interaction: hmrp-target if present, otherwise [E] prompts -------------------
local usingTarget = false

HMRP.Functions.WhenTargetReady(function(target)
    usingTarget = true
    target:AddModel(Config.ATMModels, {
        {
            name = 'hmrp_atm',
            label = 'Use ATM',
            icon = 'fas fa-credit-card',
            distance = 1.5,
            onSelect = function() CreateThread(function() openBank(false) end) end,
        },
    })
    for i, b in ipairs(Config.Banks) do
        target:AddSphereZone({
            name = 'hmrp_bank_' .. i,
            coords = b.coords,
            radius = 2.0,
            options = {
                {
                    name = 'hmrp_bank',
                    label = 'Open ' .. b.label,
                    icon = 'fas fa-building-columns',
                    distance = Config.BankInteractDistance,
                    onSelect = function() CreateThread(function() openBank(true) end) end,
                },
            },
        })
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if not usingTarget and HMRP.IsLoggedIn and not bankOpen then
            local c = GetEntityCoords(PlayerPedId())
            for _, b in ipairs(Config.Banks) do
                local dist = #(c - b.coords)
                if dist < 10.0 then sleep = 0 end
                if dist < Config.BankInteractDistance then
                    HMRP.Functions.DrawText3D(b.coords, '[E] ' .. b.label)
                    if IsControlJustPressed(0, 38) then CreateThread(function() openBank(true) end) end
                end
            end
        end
        Wait(sleep)
    end
end)

exports('OpenBank', function(atBank) CreateThread(function() openBank(atBank) end) end)
