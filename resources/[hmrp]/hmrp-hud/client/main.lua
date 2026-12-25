-- Player HUD: status, money, job, voice/radio, compass, street & postal. Vehicle data comes from vehicle.lua.

Settings = {}
HudVisible = false
local settingsOpen = false

---------------------------------------------------------------------------
-- Settings (saved per PC)
---------------------------------------------------------------------------
local function loadSettings()
    local raw = GetResourceKvpString('hmrp_hud_settings')
    local saved = raw and json.decode(raw) or {}
    for k, v in pairs(Config.Defaults) do
        if type(saved[k]) == type(v) then Settings[k] = saved[k] else Settings[k] = v end
    end
    if Settings.units ~= 'mph' and Settings.units ~= 'kmh' then Settings.units = 'mph' end
    Settings.scale = math.max(80, math.min(120, math.floor(Settings.scale)))
end
loadSettings()

local function saveSettings()
    SetResourceKvp('hmrp_hud_settings', json.encode(Settings))
end

---------------------------------------------------------------------------
-- Minimap position (so the status sits beside it at any resolution)
---------------------------------------------------------------------------
local function minimapRect()
    SetScriptGfxAlign(string.byte('L'), string.byte('B'))
    local x1, y1 = GetScriptGfxPosition(-0.0045, 0.002 - 0.188888)
    local x2, y2 = GetScriptGfxPosition(-0.0045 + 0.150, 0.002)
    ResetScriptGfxAlign()
    return { left = x1 * 100, top = y1 * 100, right = x2 * 100, bottom = (1.0 - y2) * 100 }
end

---------------------------------------------------------------------------
-- Compass & street
---------------------------------------------------------------------------
local DIRS = { 'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW' }

local function locationInfo(ped)
    local c = GetEntityCoords(ped)
    local s1, s2 = GetStreetNameAtCoord(c.x, c.y, c.z)
    local street = GetStreetNameFromHashKey(s1)
    local cross = s2 ~= 0 and GetStreetNameFromHashKey(s2) or ''
    local zone = GetLabelText(GetNameOfZone(c.x, c.y, c.z))
    if zone == 'NULL' then zone = '' end
    local heading = (360.0 - GetGameplayCamRot(2).z) % 360.0
    local postal
    if GetResourceState('hmrp-postals') == 'started' then postal = exports['hmrp-postals']:GetPostal() end
    return {
        postal = postal,
        heading = heading,
        dir = DIRS[math.floor((heading + 22.5) / 45.0) % 8 + 1],
        street = street,
        cross = cross,
        zone = zone,
    }
end

---------------------------------------------------------------------------
-- Voice & radio (pma-voice)
---------------------------------------------------------------------------
local radioTalking = false
AddEventHandler('pma-voice:radioActive', function(on) radioTalking = on == true end)

local function voiceInfo()
    local prox = LocalPlayer.state.proximity
    local radio = tonumber(LocalPlayer.state.radioChannel) or 0
    return {
        talking = NetworkIsPlayerTalking(PlayerId()),
        mode = prox and prox.index or 2,
        modeName = prox and prox.mode or 'Normal',
        radio = radio > 0 and ('%.1f'):format(radio) or nil,
        radioTalking = radioTalking,
    }
end

---------------------------------------------------------------------------
-- Main loop
---------------------------------------------------------------------------
local function playerInfo(ped)
    local pd = exports['hmrp-core']:GetPlayerData()
    if not pd or not pd.accounts then return nil end
    local md = pd.metadata or {}
    return {
        cash = pd.accounts.cash,
        bank = pd.accounts.bank,
        job = pd.job and (pd.job.label .. ' · ' .. pd.job.gradeLabel) or '',
        onDuty = pd.job and pd.job.onDuty,
        id = GetPlayerServerId(PlayerId()),
        health = math.max(0, math.min(100, GetEntityHealth(ped) - 100)),
        armor = GetPedArmour(ped),
        hunger = md.hunger or 100,
        thirst = md.thirst or 100,
        stress = md.stress or 0,
        oxygen = IsPedSwimmingUnderWater(ped) and math.floor(GetPlayerUnderwaterTimeRemaining(PlayerId()) * 10) or nil,
    }
end

CreateThread(function()
    local lastRadar
    while true do
        local loggedIn = exports['hmrp-core']:IsLoggedIn()
        if HudVisible and loggedIn and not IsPauseMenuActive() then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local inVeh = veh ~= 0
            local radar = inVeh or Settings.minimapOnFoot
            if radar ~= lastRadar then DisplayRadar(radar) lastRadar = radar end
            SendNUIMessage({
                action = 'tick',
                data = {
                    player = playerInfo(ped),
                    voice = voiceInfo(),
                    location = Settings.compass and locationInfo(ped) or nil,
                    vehicle = inVeh and VehicleInfo(ped, veh) or nil,
                    radar = radar,
                    map = minimapRect(),
                },
            })
            Wait(inVeh and 100 or 250)
        else
            SendNUIMessage({ action = 'hide' })
            if loggedIn and lastRadar ~= true and not HudVisible then DisplayRadar(true) lastRadar = true end
            Wait(500)
        end
    end
end)

-- Hide GTA's own money, area, street and vehicle name
CreateThread(function()
    while true do
        if HudVisible then
            for _, c in ipairs({ 3, 4, 6, 7, 8, 9, 13 }) do HideHudComponentThisFrame(c) end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

RegisterNetEvent('hmrp:client:moneyChanged', function(account, amount, action)
    if action == 'set' then return end
    SendNUIMessage({ action = 'money', data = { account = account, amount = amount, add = action == 'add' } })
end)

---------------------------------------------------------------------------
-- Show / hide
---------------------------------------------------------------------------
local function applySettings()
    SendNUIMessage({ action = 'settings', data = Settings })
end

AddEventHandler('hmrp:client:playerLoaded', function()
    HudVisible = true
    applySettings()
end)
AddEventHandler('hmrp:client:onLogout', function()
    HudVisible = false
    DisplayRadar(true)
end)

-- hmrp-core's /togglehud forwards here when this resource runs
AddEventHandler('hmrp-hud:client:toggle', function()
    HudVisible = not HudVisible
    if not HudVisible then DisplayRadar(false) end
end)

CreateThread(function()
    Wait(500)
    applySettings()
    if exports['hmrp-core']:IsLoggedIn() then HudVisible = true end
end)

---------------------------------------------------------------------------
-- /hud settings panel
---------------------------------------------------------------------------
RegisterCommand('hud', function()
    if settingsOpen then return end
    settingsOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'openSettings', data = Settings })
end, false)
TriggerEvent('chat:addSuggestion', '/hud', 'HUD settings')

RegisterNUICallback('saveSettings', function(d, cb)
    if type(d) == 'table' then
        if d.units == 'mph' or d.units == 'kmh' then Settings.units = d.units end
        Settings.minimapOnFoot = d.minimapOnFoot == true
        Settings.compass = d.compass == true
        Settings.scale = math.max(80, math.min(120, math.floor(tonumber(d.scale) or 100)))
        saveSettings()
        applySettings()
    end
    cb(Settings)
end)

RegisterNUICallback('closeSettings', function(_, cb)
    settingsOpen = false
    SetNuiFocus(false, false)
    cb('ok')
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if settingsOpen then SetNuiFocus(false, false) end
    DisplayRadar(true)
end)

exports('IsVisible', function() return HudVisible end)
exports('SetVisible', function(v) HudVisible = v == true end)
