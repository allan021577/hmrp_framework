-- HMRP chat (server). Messages are built here: names come from the server, never from the client.

local lastMessage, lastOOC, lastAd, lastPM = {}, {}, {}, {}
local oocEnabled = true

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function isStaff(src)
    return src == 0 or IsPlayerAceAllowed(src, Config.StaffAce)
end

local function oocName(src)
    if src == 0 then return 'Console' end
    return ('%s [%d]'):format(GetPlayerName(src) or 'Unknown', src)
end

--- Character name when a character is loaded, otherwise the player's name
local function icName(src)
    if GetResourceState('hmrp-core') == 'started' then
        local p = exports['hmrp-core']:GetPlayer(src)
        local ci = p and p.PlayerData and p.PlayerData.charinfo
        if ci and ci.firstname then return ('%s %s'):format(ci.firstname, ci.lastname or '') end
    end
    return GetPlayerName(src) or 'Unknown'
end

local function clean(text)
    text = tostring(text or ''):gsub('[%c]', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if #text > Config.MaxLength then text = text:sub(1, Config.MaxLength) end
    return text
end

local function send(target, msg)
    msg.hmrp = true
    TriggerClientEvent('chat:addMessage', target, msg)
end

local function system(src, text, kind)
    if src == 0 then return print(text) end
    send(src, { kind = kind or 'system', text = text })
end

--- Players within range of src, in the same routing bucket (src always included)
local function nearby(src, range)
    local out = { src }
    local ped = GetPlayerPed(src)
    if ped == 0 then return out end
    local c, bucket = GetEntityCoords(ped), GetPlayerRoutingBucket(src)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if id ~= src and GetPlayerRoutingBucket(id) == bucket then
            local p = GetPlayerPed(id)
            if p ~= 0 and #(GetEntityCoords(p) - c) <= range then out[#out + 1] = id end
        end
    end
    return out
end

local function toList(list, msg)
    for _, id in ipairs(list) do send(id, msg) end
end

local function overhead(list, src, text, kind)
    if not Config.Overhead.Enabled then return end
    for _, id in ipairs(list) do TriggerClientEvent('hmrp-chat:client:overhead', id, src, text, kind) end
end

--- Spam guard shared by every chat command and plain messages
local function allowed(src)
    if src == 0 then return true end
    local now = GetGameTimer()
    if lastMessage[src] and now - lastMessage[src] < Config.MessageCooldown then
        system(src, 'You are sending messages too quickly.', 'error')
        return false
    end
    lastMessage[src] = now
    return true
end

local function joined(args) return clean(table.concat(args, ' ')) end

local function proximity(kind, src, text, withOverhead)
    local list = nearby(src, Config.Range[kind])
    toList(list, { kind = kind, name = (kind == 'looc') and oocName(src) or icName(src), id = src, text = text })
    if withOverhead then overhead(list, src, text, kind) end
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
local function command(name, fn, needsText, staffOnly)
    RegisterCommand(name, function(src, args)
        if staffOnly and not isStaff(src) then return system(src, 'You do not have permission to use this command.', 'error') end
        local text = joined(args)
        if needsText and text == '' then return system(src, ('Usage: /%s <%s>'):format(name, needsText), 'error') end
        if src ~= 0 and not allowed(src) then return end
        fn(src, text, args)
    end, false)
end

local function playerOnly(fn)
    return function(src, ...)
        if src == 0 then return print('This command can only be used in game.') end
        fn(src, ...)
    end
end

command('me', playerOnly(function(src, text) proximity('me', src, text, true) end), 'action')
command('do', playerOnly(function(src, text) proximity('do', src, text, true) end), 'description')
command('whisper', playerOnly(function(src, text) proximity('whisper', src, text) end), 'message')
command('shout', playerOnly(function(src, text) proximity('shout', src, text) end), 'message')
command('looc', playerOnly(function(src, text) proximity('looc', src, text) end), 'message')

command('try', playerOnly(function(src, text)
    local ok = math.random() < 0.5
    local list = nearby(src, Config.Range.try)
    toList(list, { kind = 'try', name = icName(src), id = src, text = text, success = ok })
    overhead(list, src, ('tries to %s: %s'):format(text, ok and 'succeeds' or 'fails'), 'try')
end), 'action')

command('roll', playerOnly(function(src, text)
    local n, sides = text:match('^(%d*)[dD](%d+)$')
    n, sides = tonumber(n) or 1, tonumber(sides) or tonumber(text) or 6
    n, sides = math.max(1, math.min(n, 10)), math.max(2, math.min(sides, 1000))
    local rolls, total = {}, 0
    for i = 1, n do rolls[i] = math.random(1, sides); total = total + rolls[i] end
    local result = (n > 1) and ('%s (total %d)'):format(table.concat(rolls, ', '), total) or tostring(rolls[1])
    local list = nearby(src, Config.Range.roll)
    toList(list, { kind = 'roll', name = icName(src), id = src, text = ('%dd%d'):format(n, sides), result = result })
    overhead(list, src, ('rolls %dd%d: %s'):format(n, sides, result), 'roll')
end))

local function ooc(src, text)
    if not oocEnabled and not isStaff(src) then return system(src, 'Global OOC is turned off right now. Use /looc.', 'error') end
    if src ~= 0 and not isStaff(src) then
        local now = os.time()
        if lastOOC[src] and now - lastOOC[src] < Config.OOCCooldown then
            return system(src, ('Wait %d s before using /ooc again.'):format(Config.OOCCooldown - (now - lastOOC[src])), 'error')
        end
        lastOOC[src] = now
    end
    send(-1, { kind = 'ooc', name = oocName(src), id = src, text = text })
end
command('ooc', ooc, 'message')

local function pm(src, target, text)
    if not target or not GetPlayerName(target) then return system(src, 'That player is not online.', 'error') end
    if target == src then return system(src, 'You cannot message yourself.', 'error') end
    send(target, { kind = 'pm', name = oocName(src), id = src, text = text, incoming = true })
    if src ~= 0 then send(src, { kind = 'pm', name = oocName(target), id = target, text = text, incoming = false }) end
    lastPM[target] = src
    if src ~= 0 then lastPM[src] = target end
end

command('pm', function(src, _, args)
    local target = tonumber(args[1])
    local text = clean(table.concat(args, ' ', 2))
    if not target or text == '' then return system(src, 'Usage: /pm <id> <message>', 'error') end
    pm(src, target, text)
end)

command('r', playerOnly(function(src, text)
    if not lastPM[src] then return system(src, 'Nobody to reply to.', 'error') end
    pm(src, lastPM[src], text)
end), 'message')

command('ad', playerOnly(function(src, text)
    local now, cfg = os.time(), Config.Advert
    if lastAd[src] and now - lastAd[src] < cfg.Cooldown then
        return system(src, ('Wait %d s before posting another advert.'):format(cfg.Cooldown - (now - lastAd[src])), 'error')
    end
    if cfg.Cost > 0 then
        if GetResourceState('hmrp-core') ~= 'started' or not exports['hmrp-core']:RemoveMoney(src, cfg.Account, cfg.Cost, 'Advert') then
            return system(src, ('An advert costs $%d (%s). You cannot afford it.'):format(cfg.Cost, cfg.Account), 'error')
        end
    end
    lastAd[src] = now
    send(-1, { kind = 'ad', name = icName(src), id = src, text = text })
end), 'message')

command('report', playerOnly(function(src, text)
    local n = 0
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if isStaff(id) then send(id, { kind = 'report', name = oocName(src), id = src, text = text }); n = n + 1 end
    end
    print(('[hmrp-chat] REPORT from %s: %s'):format(oocName(src), text))
    system(src, n > 0 and ('Report sent to %d staff member%s.'):format(n, n == 1 and '' or 's') or 'Report logged. No staff are online right now.', n > 0 and 'success' or 'system')
end), 'message')

command('staff', function(src, text)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if isStaff(id) then send(id, { kind = 'staff', name = oocName(src), id = src, text = text }) end
    end
    if src == 0 then print('[staff] Console: ' .. text) end
end, 'message', true)

command('announce', function(src, text)
    send(-1, { kind = 'announce', name = Config.ServerName, text = text })
end, 'message', true)

command('clearall', function(src)
    TriggerClientEvent('chat:clear', -1)
    send(-1, { kind = 'system', text = 'Chat was cleared by staff.' })
end, nil, true)

command('toggleooc', function(src)
    oocEnabled = not oocEnabled
    send(-1, { kind = 'system', text = 'Global OOC chat is now ' .. (oocEnabled and 'on.' or 'off.') })
end, nil, true)

---------------------------------------------------------------------------
-- Plain messages and compatibility with the default chat resource
---------------------------------------------------------------------------
RegisterNetEvent('_chat:messageEntered', function(_, _, message)
    local src = source
    message = clean(message)
    if message == '' or not allowed(src) then return end
    -- other resources can still read or cancel plain messages, as with the default chat
    TriggerEvent('chatMessage', src, GetPlayerName(src), message)
    if WasEventCanceled() then return end
    if Config.PlainText == 'looc' then
        proximity('looc', src, message)
    elseif Config.PlainText == 'ooc' then
        ooc(src, message)
    else
        system(src, 'Use a command: /me, /do, /looc, /ooc ... (start typing / to see them)', 'error')
    end
end)

-- A /command nobody registered
AddEventHandler('__cfx_internal:commandFallback', function(cmd)
    local src = source
    CancelEvent()
    system(src, ('Unknown command: /%s'):format(tostring(cmd):match('^%S+') or cmd), 'error')
end)

-- Suggestions for every registered command the player may use (as the default chat does)
local function sendCommands(src)
    local list = {}
    for _, c in ipairs(GetRegisteredCommands()) do
        if IsPlayerAceAllowed(src, ('command.%s'):format(c.name)) then list[#list + 1] = { name = '/' .. c.name, help = '' } end
    end
    TriggerClientEvent('hmrp-chat:client:commands', src, list, isStaff(src))
end

RegisterNetEvent('hmrp-chat:server:init', function() sendCommands(source) end)
AddEventHandler('onServerResourceStart', function()
    SetTimeout(500, function() for _, id in ipairs(GetPlayers()) do sendCommands(tonumber(id)) end end)
end)
AddEventHandler('onServerResourceStop', function()
    SetTimeout(500, function() for _, id in ipairs(GetPlayers()) do sendCommands(tonumber(id)) end end)
end)

AddEventHandler('playerDropped', function()
    local src = source
    lastMessage[src], lastOOC[src], lastAd[src], lastPM[src] = nil, nil, nil, nil
end)

---------------------------------------------------------------------------
-- Exports (addMessage matches the default chat resource)
---------------------------------------------------------------------------
exports('addMessage', function(target, message)
    if type(message) == 'string' then message = { args = { message } } end
    TriggerClientEvent('chat:addMessage', target or -1, message)
end)
--- exports['hmrp-chat']:SendSystem(target, text, kind)  kind: system / success / error
exports('SendSystem', function(target, text, kind) send(target or -1, { kind = kind or 'system', text = text }) end)
--- exports['hmrp-chat']:SendProximity(src, kind, text)  kind: me / do / looc / whisper / shout
exports('SendProximity', function(src, kind, text)
    if not Config.Range[kind] then return false end
    proximity(kind, src, clean(text), kind == 'me' or kind == 'do')
    return true
end)
exports('IsOOCEnabled', function() return oocEnabled end)
