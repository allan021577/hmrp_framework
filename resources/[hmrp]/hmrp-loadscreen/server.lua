-- Hands the player's name and the player count to the loading screen
-- (read there as window.nuiHandoverData).
AddEventHandler('playerConnecting', function(name, _, deferrals)
    local src = source
    deferrals.defer()
    Wait(0)
    deferrals.handover({
        name = name,
        players = #GetPlayers(),
        maxPlayers = GetConvarInt('sv_maxclients', 48),
    })
    deferrals.done()
end)
