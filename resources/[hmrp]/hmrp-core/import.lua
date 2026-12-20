-- HMRP import for your own resources.
-- Add to your fxmanifest.lua:   shared_script '@hmrp-core/import.lua'
-- Then use the global `HMRP` table in client and server files.

HMRP = exports['hmrp-core']:GetCoreObject()

if not IsDuplicityVersion() then
    --- Client: blocking callback that runs in *your* resource's thread.
    --- local result = HMRP.Functions.AwaitCallback('name', args...)
    function HMRP.Functions.AwaitCallback(name, ...)
        local p = promise.new()
        exports['hmrp-core']:TriggerCallback(name, function(...)
            p:resolve(table.pack(...))
        end, ...)
        local res = Citizen.Await(p)
        return table.unpack(res, 1, res.n)
    end

    --- Client: live player data (the copy in HMRP.Functions is a snapshot at call time)
    function HMRP.Functions.GetPlayerData()
        return exports['hmrp-core']:GetPlayerData()
    end
end
