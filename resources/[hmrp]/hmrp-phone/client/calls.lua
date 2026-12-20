-- Calls: ringing, voice channels and the call animation.

local currentCall = nil     -- { id, active, channel }

function InCall() return currentCall ~= nil end

local function voiceReady()
    return GetResourceState(Config.Calls.voiceResource) == 'started'
end

local function joinVoice(channel)
    if not voiceReady() then
        print(('^3[hmrp-phone] %s is not running: calls have no audio^7'):format(Config.Calls.voiceResource))
        return
    end
    exports[Config.Calls.voiceResource]:addPlayerToCall(channel)
end

local function leaveVoice()
    if voiceReady() then exports[Config.Calls.voiceResource]:removePlayerFromCall() end
end

function EndCallLocal()
    if not currentCall then return end
    if currentCall.active then leaveVoice() end
    currentCall = nil
    PhoneAnim(PhoneOpen and 'text' or nil)
end

RegisterNUICallback('startCall', function(d, cb)
    if currentCall then return cb({ ok = false, msg = 'You are already in a call' }) end
    CreateThread(function()
        local ok, res = HMRP.Functions.AwaitCallback('hmrp-phone:server:call', d and d.number)
        if ok then
            currentCall = { id = res.id, active = false }
            PhoneAnim('call')
            cb({ ok = true, call = res })
        else
            cb({ ok = false, msg = res })
        end
    end)
end)

RegisterNUICallback('answer', function(d, cb)
    if currentCall and currentCall.id == tonumber(d and d.id) then
        TriggerServerEvent('hmrp-phone:server:answer', currentCall.id)
    end
    cb('ok')
end)

RegisterNUICallback('hangup', function(_, cb)
    if currentCall then TriggerServerEvent('hmrp-phone:server:hangup', currentCall.id) end
    cb('ok')
end)

RegisterNetEvent('hmrp-phone:client:incomingCall', function(call)
    currentCall = { id = call.id, active = false, incoming = true }
    PhoneNui('incomingCall', call)
    if not PhoneOpen then
        HMRP.Functions.Notify(('Incoming call from %s. Press %s to answer'):format(call.number, Config.OpenKey), 'info', 6000)
    end
end)

RegisterNetEvent('hmrp-phone:client:callStarted', function(data)
    if not currentCall or currentCall.id ~= data.id then return end
    currentCall.active = true
    currentCall.channel = data.channel
    joinVoice(data.channel)
    PhoneAnim('call')
    PhoneNui('callStarted', { id = data.id })
end)

RegisterNetEvent('hmrp-phone:client:callEnded', function(id, reason)
    if not currentCall or currentCall.id ~= id then return end
    EndCallLocal()
    PhoneNui('callEnded', { id = id, reason = reason })
end)

exports('IsInCall', InCall)
