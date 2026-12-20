-- Voice calls between players. Audio goes through pma-voice call channels.

local Calls = {}        -- [id] = { id, caller, target, callerNum, targetNum, state, started }
local InCall = {}       -- [src] = id
local nextId = 0

local function logCall(callerNum, targetNum, status, duration)
    MySQL.insert('INSERT INTO hmrp_phone_calls (caller, receiver, status, duration) VALUES (?, ?, ?, ?)',
        { callerNum, targetNum, status, duration or 0 })
end

--- Ends a call. status is how it is logged: answered | missed | declined
local function endCall(id, status, reason)
    local call = Calls[id]
    if not call then return end
    Calls[id] = nil
    if InCall[call.caller] == id then InCall[call.caller] = nil end
    if InCall[call.target] == id then InCall[call.target] = nil end
    local duration = call.started and (os.time() - call.started) or 0
    logCall(call.callerNum, call.targetNum, call.started and 'answered' or status, duration)
    TriggerClientEvent('hmrp-phone:client:callEnded', call.caller, id, reason)
    TriggerClientEvent('hmrp-phone:client:callEnded', call.target, id, reason)
end

function IsInCall(src) return InCall[src] ~= nil end
exports('IsInCall', IsInCall)

PhoneCallback('hmrp-phone:server:call', function(src, number)
    local p, cid, myNumber = Character(src)
    if not p then return false, 'Not logged in' end
    if not HasPhone(src) then return false, 'You have no phone' end
    if InCall[src] then return false, 'You are already in a call' end
    if OnCooldown(src, 'call', 2) then return false, 'Wait a moment' end
    number = CleanNumber(number)
    if not number then return false, 'Invalid number' end
    if number == myNumber then return false, 'You cannot call yourself' end
    if not NumberExists(number) then return false, 'This number is not in service' end

    local target = SourceByNumber(number)
    if not target or not HasPhone(target) then
        logCall(myNumber, number, 'missed')
        return false, 'The person you are calling is unavailable'
    end
    if InCall[target] then
        logCall(myNumber, number, 'missed')
        return false, 'The line is busy'
    end

    nextId = nextId + 1
    local id = nextId
    Calls[id] = { id = id, caller = src, target = target, callerNum = myNumber, targetNum = number, state = 'ringing' }
    InCall[src], InCall[target] = id, id

    local shown = HidesNumber(cid) and 'Unknown' or myNumber
    TriggerClientEvent('hmrp-phone:client:incomingCall', target, { id = id, number = shown, hidden = shown == 'Unknown' })

    SetTimeout(Config.Calls.ringTime * 1000, function()
        local call = Calls[id]
        if call and call.state == 'ringing' then endCall(id, 'missed', 'No answer') end
    end)
    return true, { id = id, number = number }
end)

RegisterNetEvent('hmrp-phone:server:answer', function(id)
    local src = source
    local call = Calls[tonumber(id) or 0]
    if not call or call.target ~= src or call.state ~= 'ringing' then return end
    call.state = 'active'
    call.started = os.time()
    local channel = Config.Calls.channelOffset + call.id
    TriggerClientEvent('hmrp-phone:client:callStarted', call.caller, { id = call.id, channel = channel })
    TriggerClientEvent('hmrp-phone:client:callStarted', call.target, { id = call.id, channel = channel })
end)

RegisterNetEvent('hmrp-phone:server:hangup', function(id)
    local src = source
    local call = Calls[tonumber(id) or 0]
    if not call or (call.caller ~= src and call.target ~= src) then return end
    if call.state == 'ringing' then
        if src == call.target then endCall(call.id, 'declined', 'Call declined')
        else endCall(call.id, 'missed', 'Call cancelled') end
    else
        endCall(call.id, 'answered', 'Call ended')
    end
end)

local function dropFromCall(src)
    local id = InCall[src]
    if id then endCall(id, 'missed', 'Call dropped') end
end

AddEventHandler('playerDropped', function() dropFromCall(source) end)
AddEventHandler('hmrp:server:playerUnloaded', function(src) dropFromCall(src) end)
RegisterNetEvent('hmrp-phone:server:dropCall', function() dropFromCall(source) end)

PhoneCallback('hmrp-phone:server:recents', function(src)
    local p, _, number = Character(src)
    if not p then return {} end
    local rows = MySQL.query.await([[
        SELECT id, caller, receiver, status, duration, UNIX_TIMESTAMP(created_at) AS ts FROM hmrp_phone_calls
        WHERE caller = ? OR receiver = ? ORDER BY id DESC LIMIT 40
    ]], { number, number }) or {}
    local list = {}
    for _, r in ipairs(rows) do
        local outgoing = r.caller == number
        list[#list + 1] = {
            number = outgoing and r.receiver or r.caller,
            outgoing = outgoing,
            status = r.status,
            duration = r.duration,
            ts = r.ts,
        }
    end
    return list
end)
