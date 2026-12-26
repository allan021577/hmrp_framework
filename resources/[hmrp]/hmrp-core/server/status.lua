-- Hunger / thirst ticking, death state and respawn.

CreateThread(function()
    if not Config.Status.enabled then return end
    while true do
        Wait(Config.Status.tick * 1000)
        for src, p in pairs(HMRP.Players) do
            local md = p.PlayerData.metadata
            if not md.isDead then
                md.hunger = math.max(0, (md.hunger or 100) - Config.Status.hungerRate)
                md.thirst = math.max(0, (md.thirst or 100) - Config.Status.thirstRate)
                TriggerClientEvent('hmrp:client:statusTick', src, md.hunger, md.thirst,
                    (md.hunger <= 0 or md.thirst <= 0) and Config.Status.starvingDamage or 0)
                p.Functions.UpdateClient()
            end
        end
    end
end)

RegisterNetEvent('hmrp:server:setDead', function(isDead)
    local p = HMRP.Functions.GetPlayer(source)
    if not p then return end
    -- clients may only report death; reviving is done by the server
    if isDead == true then
        p.Functions.SetMetadata('isDead', true)
        TriggerEvent('hmrp:server:playerDied', source)
    end
end)

RegisterNetEvent('hmrp:server:respawn', function()
    local src = source
    local p = HMRP.Functions.GetPlayer(src)
    if not p or not p.PlayerData.metadata.isDead then return end
    local diedAt = p.PlayerData.metadata.diedAt
    if diedAt and os.time() - diedAt < Config.Death.respawnTime - 2 then return end

    if Config.Death.respawnFee > 0 then
        if not p.Functions.RemoveMoney('bank', Config.Death.respawnFee, 'Hospital bill') then
            p.Functions.RemoveMoney('cash', math.min(p.Functions.GetMoney('cash'), Config.Death.respawnFee), 'Hospital bill')
        end
    end
    if Config.Death.clearInventoryOnRespawn then
        TriggerEvent('hmrp:server:clearInventoryOnDeath', src)
    end
    HMRP.Functions.Revive(src, Config.Death.hospital)
end)

AddEventHandler('hmrp:server:playerDied', function(src)
    local p = HMRP.Functions.GetPlayer(src)
    if p then p.PlayerData.metadata.diedAt = os.time() end
end)

--- Revive a player in place, or at `coords` (vector4) if provided.
function HMRP.Functions.Revive(src, coords)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return false end
    p.PlayerData.metadata.diedAt = nil
    p.Functions.SetMetadata('isDead', false)
    p.Functions.SetMetadata('hunger', math.max(p.PlayerData.metadata.hunger, 30), true)
    p.Functions.SetMetadata('thirst', math.max(p.PlayerData.metadata.thirst, 30))
    TriggerClientEvent('hmrp:client:revive', src, coords and { x = coords.x, y = coords.y, z = coords.z, w = coords.w } or nil)
    TriggerEvent('hmrp:server:playerRevived', src)
    return true
end

exports('Revive', HMRP.Functions.Revive)

-- txAdmin "Heal" (one player, or everyone with id -1): its own heal only restores health, which does
-- nothing for a downed player (they are kept at full health in the dead animation), so revive them.
AddEventHandler('txAdmin:events:healedPlayer', function(data)
    local id = type(data) == 'table' and tonumber(data.id)
    if not id then return end
    local function heal(src)
        local p = HMRP.Functions.GetPlayer(src)
        if p and p.PlayerData.metadata.isDead then HMRP.Functions.Revive(src) end
    end
    if id == -1 then
        for src in pairs(HMRP.Players) do heal(src) end
    else
        heal(id)
    end
end)
