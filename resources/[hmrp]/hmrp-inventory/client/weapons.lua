local current = nil   -- { name = 'weapon_pistol', hash = n, slot = n }

local function disarm()
    local ped = PlayerPedId()
    if current then
        RemoveWeaponFromPed(ped, current.hash)
    end
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    current = nil
end

RegisterNetEvent('hmrp-inventory:client:equipWeapon', function(name, ammo, slot)
    local ped = PlayerPedId()
    if current then disarm() end
    local hash = joaat(name)
    GiveWeaponToPed(ped, hash, 0, false, true)
    SetPedAmmo(ped, hash, ammo or 0)
    SetCurrentPedWeapon(ped, hash, true)
    current = { name = name, hash = hash, slot = slot }
end)

RegisterNetEvent('hmrp-inventory:client:disarm', disarm)

RegisterNetEvent('hmrp-inventory:client:equippedSlot', function(slot)
    if current then current.slot = slot end
end)

RegisterNetEvent('hmrp-inventory:client:addAmmo', function(amount)
    if not current then return end
    local ped = PlayerPedId()
    AddAmmoToPed(ped, current.hash, amount)
    MakePedReload(ped)
end)

AddEventHandler('hmrp:client:onLogout', disarm)
AddEventHandler('hmrp:client:onDeath', disarm)

-- Report ammo usage to the server & stop weapons appearing from elsewhere
CreateThread(function()
    local lastAmmo
    local lastSent = 0
    while true do
        local sleep = 500
        if current then
            sleep = 0
            local ped = PlayerPedId()
            if GetSelectedPedWeapon(ped) ~= current.hash and not IsPedInAnyVehicle(ped, false) then
                -- player switched weapons by other means: put it back
                SetCurrentPedWeapon(ped, current.hash, true)
            end
            local ammo = GetAmmoInPedWeapon(ped, current.hash)
            if ammo ~= lastAmmo and GetGameTimer() - lastSent > 1000 then
                lastAmmo = ammo
                lastSent = GetGameTimer()
                TriggerServerEvent('hmrp-inventory:server:updateAmmo', ammo)
            end
        else
            lastAmmo = nil
        end
        Wait(sleep)
    end
end)

exports('GetCurrentWeapon', function() return current end)
