-- Example custom server script. Delete or copy this resource as a starting point.
-- `HMRP` comes from '@hmrp-core/import.lua' (see fxmanifest.lua)
local Inventory = exports['hmrp-inventory']

-- 1) A server callback the client can request
HMRP.Functions.CreateCallback('hmrp-example:server:getInfo', function(source, cb)
    local Player = HMRP.Functions.GetPlayer(source)
    if not Player then return cb(nil) end
    cb({
        name = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname,
        cash = Player.Functions.GetMoney('cash'),
        job = Player.PlayerData.job.label,
    })
end)

-- 2) A usable item (lockpick is defined in hmrp-inventory/shared/items.lua)
Inventory:RegisterUsableItem('lockpick', function(source, itemName, item)
    TriggerClientEvent('hmrp-example:client:lockpick', source, item.slot)
end)

RegisterNetEvent('hmrp-example:server:lockpickResult', function(slot, success)
    local src = source
    if not success and math.random() < 0.3 then
        Inventory:RemoveItem(src, 'lockpick', 1, nil, slot)
        HMRP.Functions.Notify(src, 'Your lockpick broke', 'error')
    end
end)

-- 3) A simple job: get paid for "selling" scrap at the target zone
RegisterNetEvent('hmrp-example:server:sellScrap', function()
    local src = source
    local Player = HMRP.Functions.GetPlayer(src)
    if not Player then return end
    -- always validate on the server!
    local coords = GetEntityCoords(GetPlayerPed(src))
    if #(coords - vector3(-428.6, -1728.3, 19.78)) > 5.0 then return end
    Player.Functions.AddMoney('cash', 25, 'Scrap sale')
    HMRP.Functions.Notify(src, 'You sold some scrap for $25', 'success')
end)

-- 4) Reacting to framework events
AddEventHandler('hmrp:server:playerLoaded', function(Player)
    print(('[hmrp-example] %s logged in as %s'):format(GetPlayerName(Player.PlayerData.source), Player.PlayerData.citizenid))
end)

AddEventHandler('hmrp:server:moneyChanged', function(source, account, amount, action, balance, reason)
    -- e.g. send big transactions to a Discord webhook
end)
