-- Diagnostics tablet, part repairs, office (orders, business), repair kits.

local tabletVeh = nil

function OpenDiagnostics(veh)
    if UiView then return end
    if not NetworkGetEntityIsNetworked(veh) then return Notify('This vehicle cannot be worked on', 'error') end
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:diagnose', NetworkGetNetworkIdFromEntity(veh))
        if not data then return Notify(err or 'Unavailable', 'error') end
        tabletVeh = veh
        data.model = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
        if data.model == 'NULL' then data.model = GetDisplayNameFromVehicleModel(GetEntityModel(veh)) end
        data.items = {}
        local defs = exports['hmrp-inventory']:GetItems() or {}
        for _, key in ipairs(PartOrder) do
            local item = Parts[key].item
            data.items[item] = defs[item] and defs[item].label or item
        end
        OpenUi('tablet', { diag = data, tab = 'diag' })
    end)
end

AddEventHandler('hmrp-mechanic:client:uiClosed', function(view)
    if view == 'tablet' then tabletVeh = nil end
end)

RegisterNUICallback('repair', function(d, cb)
    cb('ok')
    local veh = tabletVeh
    local part = tostring(d.part or '')
    if not veh or not DoesEntityExist(veh) or not Parts[part] then return end
    CloseUi()
    CreateThread(function()
        local netId = NetworkGetNetworkIdFromEntity(veh)
        local ok, res, anim = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:repairStart', netId, part)
        if not ok then return Notify(res or 'Cannot repair that', 'error') end
        if GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 then return Notify('Get out of the vehicle first', 'error') end
        local def = Parts[part]
        if not Progress(('Repairing %s'):format(def.label:lower()), res, anim or def.anim, veh) then return end
        local done, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:repairFinish', netId)
        Notify(msg or (done and 'Repaired' or 'Failed'), done and 'success' or 'error')
        if done then Wait(300) OpenDiagnostics(veh) end
    end)
end)

RegisterNUICallback('order', function(d, cb)
    CreateThread(function()
        local ok, msg, balance = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:order', d.items or {})
        Notify(msg or (ok and 'Ordered' or 'Failed'), ok and 'success' or 'error')
        cb({ ok = ok, error = not ok and msg or nil, balance = balance })
    end)
end)

RegisterNUICallback('boss', function(d, cb)
    CreateThread(function()
        local ok, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:boss', d.action, d.target, d.grade)
        Notify(msg or (ok and 'Done' or 'Failed'), ok and 'success' or 'error')
        local office = ok and HMRP.Functions.AwaitCallback('hmrp-mechanic:server:office') or nil
        cb({ ok = ok, office = office })
    end)
end)

---------------------------------------------------------------------------
-- Kits (repair kit, advanced kit, cleaning kit)
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-mechanic:client:useKit', function(kind, time)
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return Notify('Get out of the vehicle first', 'error') end
    local veh = ClosestVehicle(4.0)
    if not veh or not NetworkGetEntityIsNetworked(veh) then return Notify('No vehicle nearby', 'error') end
    CreateThread(function()
        local labels = { repair = 'Patching up', advanced = 'Repairing', clean = 'Cleaning' }
        local anim = kind == 'clean' and 'clean' or 'hood'
        if Progress(labels[kind] or 'Working', time, anim, veh) then
            TriggerServerEvent('hmrp-mechanic:server:kitDone', NetworkGetNetworkIdFromEntity(veh))
        end
    end)
end)
