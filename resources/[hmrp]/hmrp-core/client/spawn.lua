-- Character selection, spawning, death and respawn.

local selectionCam
local previewPed
local previewToken = 0

local function deletePreviewPed()
    previewToken = previewToken + 1
    if previewPed and DoesEntityExist(previewPed) then DeleteEntity(previewPed) end
    previewPed = nil
end

--- Shows a character in the selection scene. Other resources (hmrp-appearance)
--- listen to 'hmrp:client:previewPed' to dress the ped.
local function previewCharacter(citizenid, gender)
    deletePreviewPed()
    if not citizenid then return end
    local token = previewToken
    local model = HMRP.Functions.LoadModel(Config.Models[tonumber(gender) or 0] or Config.Models[0])
    if not model or token ~= previewToken then return end
    local p = Config.Selection.ped
    local ped = CreatePed(4, model, p.x, p.y, p.z - 1.0, p.w, false, true)
    SetModelAsNoLongerNeeded(model)
    SetPedDefaultComponentVariation(ped)
    SetPedHeadBlendData(ped, 0, 21, 0, 0, 21, 0, 0.5, 0.5, 0.0, false)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    previewPed = ped
    TriggerEvent('hmrp:client:previewPed', ped, citizenid)
end

local function stopSelectionCam()
    if selectionCam then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(selectionCam, false)
        selectionCam = nil
    end
    ClearFocus()
    deletePreviewPed()
end

local function openSelection()
    HMRP.IsLoggedIn = false
    DoScreenFadeOut(0)

    local sel = Config.Selection
    local p = sel.ped
    local ped = PlayerPedId()
    -- hide the real player under the scene while the preview ped is shown
    SetEntityCoords(ped, p.x, p.y, p.z - 8.0, false, false, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityInvincible(ped, true)
    SetFocusPosAndVel(p.x, p.y, p.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(p.x, p.y, p.z)

    local h = math.rad(p.w)
    local camPos = vector3(p.x - math.sin(h) * sel.camDistance, p.y + math.cos(h) * sel.camDistance, p.z + sel.camHeight)
    selectionCam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camPos.x, camPos.y, camPos.z, 0.0, 0.0, 0.0, 40.0, false, 0)
    PointCamAtCoord(selectionCam, p.x, p.y, p.z + 0.1)
    SetCamActive(selectionCam, true)
    RenderScriptCams(true, false, 0, true, true)

    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    DisplayRadar(false)
    Wait(500)
    DoScreenFadeIn(1000)

    local chars, max = HMRP.Functions.AwaitCallback('hmrp:server:getCharacters')
    SendNUIMessage({ action = 'openCharSelect', characters = chars or {}, max = max or Config.MaxCharacters })
    SetNuiFocus(true, true)
end

local function spawnPlayer(spawn, model, pd)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeCharSelect' })

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end
    stopSelectionCam()

    if HMRP.Functions.LoadModel(model) then
        SetPlayerModel(PlayerId(), model)
        SetModelAsNoLongerNeeded(model)
    end

    local ped = PlayerPedId()
    SetPedDefaultComponentVariation(ped)
    RequestCollisionAtCoord(spawn.x, spawn.y, spawn.z)
    NetworkResurrectLocalPlayer(spawn.x, spawn.y, spawn.z, spawn.w or 0.0, true, true)

    ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, spawn.x, spawn.y, spawn.z, false, false, false)
    SetEntityHeading(ped, spawn.w or 0.0)
    ClearPedTasksImmediately(ped)
    RemoveAllPedWeapons(ped, true)
    ClearPlayerWantedLevel(PlayerId())
    SetEntityVisible(ped, true, false)
    SetEntityInvincible(ped, false)
    SetEntityCollision(ped, true, true)
    FreezeEntityPosition(ped, true)

    local timeout = GetGameTimer() + 7000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < timeout do Wait(0) end
    FreezeEntityPosition(ped, false)

    SetEntityMaxHealth(ped, 200)
    SetEntityHealth(ped, math.max(101, tonumber(pd.metadata.health) or 200))
    SetPedArmour(ped, tonumber(pd.metadata.armor) or 0)

    DisplayRadar(true)
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    DoScreenFadeIn(750)

    HMRP.PlayerData = pd
    HMRP.IsLoggedIn = true
    TriggerServerEvent('hmrp:server:onPlayerSpawned')
    TriggerEvent('hmrp:client:playerLoaded', pd)
end

-- Initial join -------------------------------------------------------------
CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(100) end
    -- disable AI police / wanted level
    SetMaxWantedLevel(0)
    for i = 1, 15 do EnableDispatchService(i, false) end
    openSelection()
end)

RegisterNetEvent('hmrp:client:playerUnloaded', function(toCharSelect)
    HMRP.IsLoggedIn = false
    HMRP.PlayerData = {}
    TriggerEvent('hmrp:client:onLogout')
    if toCharSelect then
        CreateThread(openSelection)
    end
end)

-- NUI ------------------------------------------------------------------------
RegisterNUICallback('selectCharacter', function(data, cb)
    cb('ok')
    local ok, pd, spawn, model = HMRP.Functions.AwaitCallback('hmrp:server:selectCharacter', data.citizenid)
    if not ok then
        HMRP.Functions.Notify(pd or 'Could not load character', 'error')
        local chars, max = HMRP.Functions.AwaitCallback('hmrp:server:getCharacters')
        SendNUIMessage({ action = 'openCharSelect', characters = chars or {}, max = max or Config.MaxCharacters })
        return
    end
    spawnPlayer(spawn, model, pd)
end)

RegisterNUICallback('previewCharacter', function(data, cb)
    cb('ok')
    previewCharacter(data.citizenid, data.gender)
end)

RegisterNUICallback('createCharacter', function(data, cb)
    local ok, res = HMRP.Functions.AwaitCallback('hmrp:server:createCharacter', data)
    if ok then
        local chars, max = HMRP.Functions.AwaitCallback('hmrp:server:getCharacters')
        -- the UI plays the new character straight away (hmrp-appearance then opens the creator)
        cb({ ok = true, characters = chars, max = max, citizenid = res })
    else
        cb({ ok = false, error = res })
    end
end)

RegisterNUICallback('deleteCharacter', function(data, cb)
    HMRP.Functions.AwaitCallback('hmrp:server:deleteCharacter', data.citizenid)
    local chars, max = HMRP.Functions.AwaitCallback('hmrp:server:getCharacters')
    cb({ ok = true, characters = chars, max = max })
end)

---------------------------------------------------------------------------
-- Death
---------------------------------------------------------------------------
local isDead = false

local function playDeadAnim()
    local ped = PlayerPedId()
    if HMRP.Functions.LoadAnimDict('dead') and not IsEntityPlayingAnim(ped, 'dead', 'dead_a', 3) then
        TaskPlayAnim(ped, 'dead', 'dead_a', 8.0, -8.0, -1, 1, 0, false, false, false)
    end
end

local function onDeath()
    isDead = true
    TriggerServerEvent('hmrp:server:setDead', true)
    TriggerEvent('hmrp:client:onDeath')

    -- wait for the ragdoll to settle, then resurrect in place in a "downed" state
    Wait(2500)
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    NetworkResurrectLocalPlayer(c.x, c.y, c.z, GetEntityHeading(ped), true, false)
    ped = PlayerPedId()
    SetEntityInvincible(ped, true)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    playDeadAnim()

    local respawnAt = GetGameTimer() + Config.Death.respawnTime * 1000
    SendNUIMessage({ action = 'death', show = true, time = Config.Death.respawnTime, fee = Config.Death.respawnFee })

    CreateThread(function()
        while isDead do
            DisableAllControlActions(0)
            EnableControlAction(0, 1, true)   -- look
            EnableControlAction(0, 2, true)
            EnableControlAction(0, 245, true) -- chat
            EnableControlAction(0, 249, true) -- push to talk
            EnableControlAction(0, 38, true)  -- E
            if not IsEntityPlayingAnim(PlayerPedId(), 'dead', 'dead_a', 3) and not IsPedRagdoll(PlayerPedId()) then
                playDeadAnim()
            end
            if GetGameTimer() >= respawnAt and IsControlJustPressed(0, 38) then
                TriggerServerEvent('hmrp:server:respawn')
                Wait(2000)
            end
            Wait(0)
        end
    end)
end

CreateThread(function()
    while true do
        Wait(250)
        if HMRP.IsLoggedIn and not isDead then
            local ped = PlayerPedId()
            if IsEntityDead(ped) or IsPedFatallyInjured(ped) then
                onDeath()
            end
        end
    end
end)

RegisterNetEvent('hmrp:client:revive', function(coords)
    local wasDead = isDead
    isDead = false
    SendNUIMessage({ action = 'death', show = false })
    local ped = PlayerPedId()
    if wasDead or IsEntityDead(ped) then
        local c = coords or GetEntityCoords(ped)
        if coords then
            DoScreenFadeOut(500)
            while not IsScreenFadedOut() do Wait(0) end
        end
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, coords and coords.w or GetEntityHeading(ped), true, false)
        ped = PlayerPedId()
        if coords then
            SetEntityCoordsNoOffset(ped, c.x, c.y, c.z, false, false, false)
            SetEntityHeading(ped, coords.w or 0.0)
        end
    end
    ClearPedTasksImmediately(ped)
    SetEntityInvincible(ped, false)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    ClearPedBloodDamage(ped)
    if IsScreenFadedOut() then DoScreenFadeIn(750) end
    TriggerEvent('hmrp:client:onRevive')
end)

exports('IsDead', function() return isDead end)
