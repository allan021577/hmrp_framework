-- hmrp-core closes the loading screen when character select opens. If core
-- isn't running (or something goes wrong), close it anyway after spawning.
CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    local deadline = GetGameTimer() + 60000
    while GetGameTimer() < deadline do
        if GetResourceState('hmrp-core') ~= 'started' and GetGameTimer() > deadline - 45000 then break end
        Wait(1000)
    end
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
end)
