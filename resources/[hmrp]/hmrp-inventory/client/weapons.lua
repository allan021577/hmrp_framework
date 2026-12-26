local current = nil   -- { name = 'weapon_pistol', hash = n, slot = n }

local function disarm()
    local ped = PlayerPedId()
    if current then
        RemoveWeaponFromPed(ped, current.hash)
    end
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    current = nil
end

--- Tells the server how many rounds one magazine holds for the gun in hand
local lastMagazine
local function reportMagazine()
    if not current then return end
    local size = GetMaxAmmoInClip(PlayerPedId(), current.hash, true)     -- includes extended / drum magazines
    if not size or size <= 0 then size = GetWeaponClipSize(current.hash) end
    if size and size > 0 and size ~= lastMagazine then
        lastMagazine = size
        TriggerServerEvent('hmrp-inventory:server:magazineSize', size)
    end
end

RegisterNetEvent('hmrp-inventory:client:equipWeapon', function(name, ammo, slot)
    lastMagazine = nil
    local ped = PlayerPedId()
    if current then disarm() end
    local hash = joaat(name)
    GiveWeaponToPed(ped, hash, 0, false, true)
    SetPedAmmo(ped, hash, ammo or 0)
    SetCurrentPedWeapon(ped, hash, true)
    current = { name = name, hash = hash, slot = slot }
    reportMagazine()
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
    local lastSent, lastReload, lastMagCheck = 0, 0, 0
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
            -- R with nothing left: load a magazine from the inventory
            if Config.ReloadFromInventory and ammo == 0 and IsControlJustPressed(0, 45) and GetGameTimer() - lastReload > 1500 then
                lastReload = GetGameTimer()
                reportMagazine()
                TriggerServerEvent('hmrp-inventory:server:reload')
            end
            if GetGameTimer() - lastMagCheck > 3000 then lastMagCheck = GetGameTimer() reportMagazine() end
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
