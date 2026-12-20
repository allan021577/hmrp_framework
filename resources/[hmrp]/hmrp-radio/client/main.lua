-- Handheld radio: UI, power, channels, volume, presets.
-- Channels are always set server-side (pma-voice then syncs this client).

local Voice = exports['pma-voice']

local isOpen = false
local power = false
local channel = 0           -- current channel (0 = none)
local lastChannel = nil     -- remembered while powered off
local restrictedLabel = nil
local prop = nil

local function kvpNumber(key, default)
    local v = GetResourceKvpString(key)
    return tonumber(v) or default
end

local volume = kvpNumber('hmrp_radio_volume', Config.DefaultVolume)
local clicks = GetResourceKvpString('hmrp_radio_clicks') ~= 'false'
local presets = json.decode(GetResourceKvpString('hmrp_radio_presets') or '[]') or {}

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

local function hasRadio()
    if not Config.RequireItem then return true end
    return exports['hmrp-inventory']:HasItem(Config.Item)
end

local function fmt(ch) return ('%.1f'):format(ch) end

local function state()
    return {
        power = power,
        channel = channel > 0 and fmt(channel) or nil,
        last = lastChannel and fmt(lastChannel) or nil,
        restricted = restrictedLabel,
        volume = volume,
        clicks = clicks,
        presets = presets,
        presetCount = Config.Presets,
        max = Config.MaxChannel,
    }
end

local function refresh()
    SendNUIMessage({ action = 'state', data = state() })
end

---------------------------------------------------------------------------
-- Prop & animation while the radio UI is open
---------------------------------------------------------------------------
local function holdRadio(on)
    local ped = PlayerPedId()
    if not on then
        StopAnimTask(ped, 'cellphone@', 'cellphone_text_read_base', 2.0)
        if prop and DoesEntityExist(prop) then DeleteEntity(prop) end
        prop = nil
        return
    end
    if IsPedInAnyVehicle(ped, false) then return end
    local model = `prop_cs_hand_radio`
    RequestModel(model)
    RequestAnimDict('cellphone@')
    local t = GetGameTimer() + 3000
    while (not HasModelLoaded(model) or not HasAnimDictLoaded('cellphone@')) and GetGameTimer() < t do Wait(10) end
    if not HasModelLoaded(model) then return end
    prop = CreateObject(model, GetEntityCoords(ped), true, true, false)
    AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(model)
    TaskPlayAnim(ped, 'cellphone@', 'cellphone_text_read_base', 3.0, 3.0, -1, 49, 0, false, false, false)
end

---------------------------------------------------------------------------
-- Channel control
---------------------------------------------------------------------------
local function setJoined(ch, label)
    channel = ch
    lastChannel = ch
    restrictedLabel = label
    refresh()
end

local function leaveChannel(silent)
    if channel == 0 then return end
    HMRP.Functions.AwaitCallback('hmrp-radio:server:leave')
    if not silent then notify(('Left channel %s'):format(fmt(channel))) end
    channel = 0
    restrictedLabel = nil
    refresh()
end

local function joinChannel(ch)
    if not power then return false, 'The radio is off' end
    if not hasRadio() then return false, "You don't have a radio" end
    local ok, res, label = HMRP.Functions.AwaitCallback('hmrp-radio:server:join', ch)
    if not ok then return false, res end
    setJoined(res, label)
    notify(('Joined channel %s%s'):format(fmt(res), label and (' (' .. label .. ')') or ''), 'success')
    return true
end

local function setPower(on)
    if on == power then return end
    power = on
    Voice:setVoiceProperty('radioEnabled', on)
    if on then
        PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        if lastChannel then joinChannel(lastChannel) end
    else
        local keep = lastChannel
        leaveChannel(true)
        lastChannel = keep
    end
    refresh()
end

local function setVolume(v)
    volume = math.max(0, math.min(100, math.floor(v)))
    SetResourceKvp('hmrp_radio_volume', tostring(volume))
    Voice:setRadioVolume(volume)
    refresh()
end

local function step(dir)
    local base = channel > 0 and channel or (lastChannel or 0)
    local ch = math.floor(base) + dir
    if ch < 1 then ch = Config.MaxChannel elseif ch > Config.MaxChannel then ch = 1 end
    local ok, err = joinChannel(ch)
    if not ok then notify(err, 'error') end
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local function closeRadio()
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    holdRadio(false)
end

local function openRadio()
    if isOpen or not exports['hmrp-core']:IsLoggedIn() or exports['hmrp-core']:IsDead() then return end
    if exports['hmrp-inventory']:IsOpen() then return end
    if not hasRadio() then return notify("You don't have a radio", 'error') end
    isOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', data = state() })
    holdRadio(true)
    CreateThread(function()
        while isOpen do
            if channel > 0 then
                local n = HMRP.Functions.AwaitCallback('hmrp-radio:server:count')
                SendNUIMessage({ action = 'count', data = n })
            end
            Wait(3000)
        end
    end)
end

RegisterNetEvent('hmrp-radio:client:open', function() CreateThread(openRadio) end)

RegisterNUICallback('close', function(_, cb) closeRadio() cb('ok') end)

RegisterNUICallback('power', function(_, cb)
    CreateThread(function() setPower(not power) cb(state()) end)
end)

RegisterNUICallback('join', function(d, cb)
    CreateThread(function()
        local ok, err = joinChannel(d and d.channel)
        cb({ ok = ok, msg = err, state = state() })
    end)
end)

RegisterNUICallback('leave', function(_, cb)
    CreateThread(function() leaveChannel() cb(state()) end)
end)

RegisterNUICallback('step', function(d, cb)
    CreateThread(function() step((d and d.dir) == -1 and -1 or 1) cb(state()) end)
end)

RegisterNUICallback('volume', function(d, cb)
    setVolume(tonumber(d and d.value) or volume)
    cb(state())
end)

RegisterNUICallback('clicks', function(_, cb)
    clicks = not clicks
    SetResourceKvp('hmrp_radio_clicks', tostring(clicks))
    Voice:setVoiceProperty('micClicks', clicks)
    cb(state())
end)

RegisterNUICallback('savePreset', function(d, cb)
    local i = math.floor(tonumber(d and d.index) or 0)
    if i >= 1 and i <= Config.Presets and channel > 0 then
        presets[i] = fmt(channel)
        SetResourceKvp('hmrp_radio_presets', json.encode(presets))
        notify(('Saved channel %s to P%d'):format(fmt(channel), i), 'success')
    end
    cb(state())
end)

---------------------------------------------------------------------------
-- Commands & keys
---------------------------------------------------------------------------
RegisterCommand('radio', function(_, args)
    local ch = tonumber(args[1])
    if ch then
        CreateThread(function()
            if not power then setPower(true) end
            local ok, err = joinChannel(ch)
            if not ok then notify(err, 'error') end
        end)
    elseif args[1] == 'off' then
        CreateThread(function() setPower(false) end)
    else
        CreateThread(openRadio)
    end
end, false)
TriggerEvent('chat:addSuggestion', '/radio', 'Open the radio, join a channel, or turn it off', { { name = 'channel', help = 'Channel (e.g. 101.5) or "off"' } })
RegisterKeyMapping('radio', 'Open radio', 'keyboard', Config.Keys.open)

RegisterCommand('radioup', function() if power then CreateThread(function() step(1) end) end end, false)
RegisterCommand('radiodown', function() if power then CreateThread(function() step(-1) end) end end, false)
RegisterKeyMapping('radioup', 'Radio channel up', 'keyboard', Config.Keys.channelUp)
RegisterKeyMapping('radiodown', 'Radio channel down', 'keyboard', Config.Keys.channelDown)

---------------------------------------------------------------------------
-- Server-side changes, death, logout, losing the item
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-radio:client:left', function(reason)
    channel = 0
    restrictedLabel = nil
    if reason then notify(reason, 'error') end
    refresh()
end)

RegisterNetEvent('hmrp-radio:client:joined', function(ch)
    power = true
    Voice:setVoiceProperty('radioEnabled', true)
    setJoined(ch, nil)
end)

-- pma-voice blocks radio talk while LocalPlayer.state.isDead is set
AddEventHandler('hmrp:client:onDeath', function()
    LocalPlayer.state:set('isDead', true, false)
    closeRadio()
end)
AddEventHandler('hmrp:client:onRevive', function() LocalPlayer.state:set('isDead', false, false) end)

local function reset()
    closeRadio()
    power = false
    channel = 0
    lastChannel = nil
    restrictedLabel = nil
    Voice:setVoiceProperty('radioEnabled', false)
    LocalPlayer.state:set('isDead', false, false)
end
AddEventHandler('hmrp:client:onLogout', reset)
AddEventHandler('hmrp:client:playerUnloaded', reset)

AddEventHandler('hmrp:client:playerLoaded', function()
    Voice:setVoiceProperty('radioEnabled', false)
    Voice:setVoiceProperty('micClicks', clicks)
    Voice:setRadioVolume(volume)
end)

-- radio off until switched on (also after a resource restart)
CreateThread(function()
    Wait(1000)
    Voice:setVoiceProperty('radioEnabled', false)
    Voice:setVoiceProperty('micClicks', clicks)
    Voice:setRadioVolume(volume)
end)

-- the item was dropped or given away: power off (the server also removes you)
CreateThread(function()
    while true do
        Wait(2000)
        if power and exports['hmrp-core']:IsLoggedIn() and not hasRadio() then
            setPower(false)
            lastChannel = nil
            closeRadio()
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if isOpen then SetNuiFocus(false, false) end
    if prop and DoesEntityExist(prop) then DeleteEntity(prop) end
end)

exports('IsOn', function() return power end)
exports('GetChannel', function() return channel end)
exports('Open', function() CreateThread(openRadio) end)
