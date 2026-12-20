HMRP.Commands = {}

--- Register a chat command.
--- perm: nil for everyone, or a permission name checked with HasPermission (e.g. 'admin')
--- params: { { name = 'id', help = 'Player ID' }, ... } (used for chat suggestions)
function HMRP.Functions.AddCommand(name, help, params, perm, handler)
    HMRP.Commands[name] = { help = help, params = params or {}, perm = perm }
    RegisterCommand(name, function(src, args, raw)
        if perm and not HMRP.Functions.HasPermission(src, perm) then
            return HMRP.Functions.Notify(src, 'You do not have permission to use this command.', 'error')
        end
        local ok, err = pcall(handler, src, args, raw)
        if not ok then print(('^1[hmrp] command /%s errored: %s^7'):format(name, err)) end
    end, false)
end
exports('AddCommand', function(...) return HMRP.Functions.AddCommand(...) end)

local function reply(src, msg, t)
    if src == 0 then print(msg) else HMRP.Functions.Notify(src, msg, t) end
end

local function targetPlayer(src, arg)
    local id = tonumber(arg)
    if not id and src ~= 0 then id = src end
    local p = id and HMRP.Functions.GetPlayer(id)
    if not p then reply(src, 'Player not found or not logged in.', 'error') end
    return p, id
end

-- Send suggestions the player is allowed to use once they load
AddEventHandler('hmrp:server:playerLoaded', function(player)
    local src = player.PlayerData.source
    local list = {}
    for name, c in pairs(HMRP.Commands) do
        if not c.perm or HMRP.Functions.HasPermission(src, c.perm) then
            list[#list + 1] = { name = '/' .. name, help = c.help, params = c.params }
        end
    end
    TriggerClientEvent('chat:addSuggestions', src, list)
end)

---------------------------------------------------------------------------
-- Money
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('givemoney', 'Give money to a player', {
    { name = 'id', help = 'Player ID' }, { name = 'account', help = 'cash / bank' }, { name = 'amount', help = 'Amount' },
}, 'admin', function(src, args)
    local p = targetPlayer(src, args[1]); if not p then return end
    if p.Functions.AddMoney(args[2], args[3], 'Admin give') then
        reply(src, 'Money added.', 'success')
    else
        reply(src, 'Invalid account or amount.', 'error')
    end
end)

HMRP.Functions.AddCommand('removemoney', 'Remove money from a player', {
    { name = 'id', help = 'Player ID' }, { name = 'account', help = 'cash / bank' }, { name = 'amount', help = 'Amount' },
}, 'admin', function(src, args)
    local p = targetPlayer(src, args[1]); if not p then return end
    if p.Functions.RemoveMoney(args[2], args[3], 'Admin remove') then
        reply(src, 'Money removed.', 'success')
    else
        reply(src, 'Invalid account, amount, or insufficient funds.', 'error')
    end
end)

HMRP.Functions.AddCommand('setmoney', 'Set a player\'s balance', {
    { name = 'id', help = 'Player ID' }, { name = 'account', help = 'cash / bank' }, { name = 'amount', help = 'Amount' },
}, 'admin', function(src, args)
    local p = targetPlayer(src, args[1]); if not p then return end
    if p.Functions.SetMoney(args[2], args[3], 'Admin set') then
        reply(src, 'Balance set.', 'success')
    else
        reply(src, 'Invalid account or amount.', 'error')
    end
end)

HMRP.Functions.AddCommand('pay', 'Give cash to a nearby player', {
    { name = 'id', help = 'Player ID' }, { name = 'amount', help = 'Amount' },
}, nil, function(src, args)
    local ok, err = HMRP.Functions.GiveCash(src, tonumber(args[1]), args[2])
    reply(src, ok and 'Cash given.' or err, ok and 'success' or 'error')
end)

HMRP.Functions.AddCommand('balance', 'Show your balances', {}, nil, function(src)
    local p = HMRP.Functions.GetPlayer(src); if not p then return end
    reply(src, ('Cash: $%s | Bank: $%s'):format(HMRP.Shared.CommaValue(p.Functions.GetMoney('cash')), HMRP.Shared.CommaValue(p.Functions.GetMoney('bank'))))
end)

---------------------------------------------------------------------------
-- Jobs
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('setjob', 'Set a player\'s job', {
    { name = 'id', help = 'Player ID' }, { name = 'job', help = 'Job name' }, { name = 'grade', help = 'Grade (number)' },
}, 'admin', function(src, args)
    local p = targetPlayer(src, args[1]); if not p then return end
    if p.Functions.SetJob(args[2], tonumber(args[3]) or 0) then
        reply(src, 'Job set.', 'success')
        HMRP.Functions.Notify(p.PlayerData.source, ('Your job is now %s - %s'):format(p.PlayerData.job.label, p.PlayerData.job.gradeLabel), 'info')
    else
        reply(src, 'Invalid job or grade.', 'error')
    end
end)

HMRP.Functions.AddCommand('job', 'Show your job', {}, nil, function(src)
    local p = HMRP.Functions.GetPlayer(src); if not p then return end
    local j = p.PlayerData.job
    reply(src, ('%s - %s (%s)'):format(j.label, j.gradeLabel, j.onDuty and 'on duty' or 'off duty'))
end)

HMRP.Functions.AddCommand('duty', 'Toggle duty', {}, nil, function(src)
    local p = HMRP.Functions.GetPlayer(src); if not p then return end
    p.Functions.SetDuty(not p.PlayerData.job.onDuty)
    reply(src, p.PlayerData.job.onDuty and 'You are now on duty.' or 'You are now off duty.', 'info')
end)

---------------------------------------------------------------------------
-- Character / admin utilities
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('logout', 'Return to character selection', {}, nil, function(src)
    if HMRP.Functions.GetPlayer(src) then HMRP.Functions.UnloadPlayer(src, true) end
end)

HMRP.Functions.AddCommand('cid', 'Show your citizen ID', {}, nil, function(src)
    local p = HMRP.Functions.GetPlayer(src); if not p then return end
    reply(src, 'Citizen ID: ' .. p.PlayerData.citizenid)
end)

HMRP.Functions.AddCommand('revive', 'Revive a player', { { name = 'id', help = 'Player ID (optional)' } }, 'admin', function(src, args)
    local p, id = targetPlayer(src, args[1]); if not p then return end
    HMRP.Functions.Revive(id)
    reply(src, 'Player revived.', 'success')
end)

HMRP.Functions.AddCommand('setstatus', 'Set hunger/thirst', {
    { name = 'id', help = 'Player ID' }, { name = 'status', help = 'hunger / thirst / stress' }, { name = 'value', help = '0-100' },
}, 'admin', function(src, args)
    local p = targetPlayer(src, args[1]); if not p then return end
    if args[2] ~= 'hunger' and args[2] ~= 'thirst' and args[2] ~= 'stress' then return reply(src, 'Invalid status', 'error') end
    p.Functions.SetMetadata(args[2], tonumber(args[3]) or 100)
    reply(src, 'Status set.', 'success')
end)

HMRP.Functions.AddCommand('car', 'Spawn a vehicle', { { name = 'model', help = 'Vehicle model' } }, 'admin', function(src, args)
    if src == 0 then return end
    TriggerClientEvent('hmrp:client:spawnVehicle', src, args[1] or 'adder')
end)

HMRP.Functions.AddCommand('dv', 'Delete the vehicle you are in or facing', {}, 'admin', function(src)
    if src == 0 then return end
    TriggerClientEvent('hmrp:client:deleteVehicle', src)
end)

HMRP.Functions.AddCommand('tp', 'Teleport to coords or a player', {
    { name = 'x / id', help = 'X coord or player ID' }, { name = 'y', help = 'Y' }, { name = 'z', help = 'Z' },
}, 'admin', function(src, args)
    if src == 0 then return end
    local x, y, z = tonumber(args[1]), tonumber(args[2]), tonumber(args[3])
    local ped = GetPlayerPed(src)
    if x and y and z then
        SetEntityCoords(ped, x, y, z, false, false, false, false)
    elseif x then
        local target = GetPlayerPed(x)
        if target and target ~= 0 then
            local c = GetEntityCoords(target)
            SetEntityCoords(ped, c.x, c.y, c.z, false, false, false, false)
        end
    end
end)

HMRP.Functions.AddCommand('tpm', 'Teleport to your waypoint', {}, 'admin', function(src)
    if src == 0 then return end
    TriggerClientEvent('hmrp:client:teleportToMarker', src)
end)

HMRP.Functions.AddCommand('coords', 'Copy your coordinates', {}, 'admin', function(src)
    if src == 0 then return end
    TriggerClientEvent('hmrp:client:copyCoords', src)
end)
