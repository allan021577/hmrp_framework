-- HMRP chat (client)

local open, ready = false, false
local queue = {}              -- messages that arrive before the page is ready
local suggestions = {}        -- name -> { name, help, params, auto }
local templates = {}
local isStaff = false

local function nui(data)
    if ready then SendNUIMessage(data) else queue[#queue + 1] = data end
end

---------------------------------------------------------------------------
-- Messages (the default chat's events, so other scripts keep working)
---------------------------------------------------------------------------
AddEventHandler('chat:addMessage', function(msg)
    if type(msg) == 'string' then msg = { args = { msg } } end
    if type(msg) ~= 'table' then return end
    nui({ action = 'message', message = msg })
end)
RegisterNetEvent('chat:addMessage')

-- Old style: TriggerEvent('chatMessage', author, color, text)
AddEventHandler('chatMessage', function(author, color, text)
    local args = { text }
    if author and author ~= '' then args = { author, text } end
    nui({ action = 'message', message = { color = color, args = args, multiline = true } })
end)
RegisterNetEvent('chatMessage')

AddEventHandler('chat:addTemplate', function(id, html)
    templates[id] = html
    nui({ action = 'template', id = id, html = html })
end)
RegisterNetEvent('chat:addTemplate')

AddEventHandler('chat:clear', function() nui({ action = 'clear' }) end)
RegisterNetEvent('chat:clear')

---------------------------------------------------------------------------
-- Suggestions
---------------------------------------------------------------------------
local pushPending = false
local function pushSuggestions()
    if pushPending then return end
    pushPending = true
    SetTimeout(100, function()
        pushPending = false
        local list = {}
        for _, s in pairs(suggestions) do list[#list + 1] = s end
        nui({ action = 'suggestions', list = list })
    end)
end

local function addSuggestion(name, help, params, auto)
    if type(name) ~= 'string' then return end
    if name:sub(1, 1) ~= '/' then name = '/' .. name end
    local cur = suggestions[name]
    -- a real description always wins over the bare entry made from the command list
    if auto and cur and not cur.auto then return end
    suggestions[name] = { name = name, help = help or '', params = params or {}, auto = auto or nil }
    pushSuggestions()
end

AddEventHandler('chat:addSuggestion', function(name, help, params) addSuggestion(name, help, params) end)
RegisterNetEvent('chat:addSuggestion')

AddEventHandler('chat:addSuggestions', function(list)
    for _, s in ipairs(list or {}) do addSuggestion(s.name, s.help, s.params) end
end)
RegisterNetEvent('chat:addSuggestions')

AddEventHandler('chat:removeSuggestion', function(name)
    if type(name) ~= 'string' then return end
    if name:sub(1, 1) ~= '/' then name = '/' .. name end
    suggestions[name] = nil
    pushSuggestions()
end)
RegisterNetEvent('chat:removeSuggestion')

local function addOwn(list)
    for _, s in ipairs(list) do
        local params = {}
        for i, p in ipairs(s[3] or {}) do params[i] = { name = p[1], help = p[2] } end
        addSuggestion(s[1], s[2], params)
    end
end

-- Registered commands, from the server (filtered by permission) and from this client
RegisterNetEvent('hmrp-chat:client:commands', function(list, staff)
    isStaff = staff
    local present = {}
    for _, c in ipairs(list) do present['/' .. c.name:gsub('^/', '')] = true end
    for _, c in ipairs(GetRegisteredCommands()) do present['/' .. c.name] = true end
    -- drop bare entries for commands that no longer exist (their resource stopped)
    for name, s in pairs(suggestions) do
        if s.auto and not present[name] then suggestions[name] = nil end
    end
    for name in pairs(present) do addSuggestion(name, '', {}, true) end
    addOwn(Config.Suggestions)
    if isStaff then addOwn(Config.StaffSuggestions) end
    pushSuggestions()
end)

---------------------------------------------------------------------------
-- Opening and sending
---------------------------------------------------------------------------
local function setOpen(state)
    open = state
    SetNuiFocus(state, state)
    nui({ action = state and 'open' or 'close' })
end

RegisterNUICallback('ready', function(_, cb)
    ready = true
    SendNUIMessage({ action = 'config', mode = GetResourceKvpString('hmrp_chat_mode') or Config.DefaultMode, fadeAfter = Config.FadeAfter, maxLength = Config.MaxLength, serverName = Config.ServerName })
    for _, m in ipairs(queue) do SendNUIMessage(m) end
    queue = {}
    pushSuggestions()
    cb('ok')
end)

RegisterNUICallback('send', function(data, cb)
    cb('ok')
    setOpen(false)
    local text = tostring(data.text or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if text == '' then return end
    if text:sub(1, 1) == '/' then
        ExecuteCommand(text:sub(2))
    else
        TriggerServerEvent('_chat:messageEntered', GetPlayerName(PlayerId()), { 255, 255, 255 }, text)
    end
end)

RegisterNUICallback('close', function(_, cb)
    cb('ok')
    setOpen(false)
end)

CreateThread(function()
    SetTextChatEnabled(false)       -- turn off GTA's own text chat
    TriggerServerEvent('hmrp-chat:server:init')
    local paused = false
    while true do
        Wait(0)
        if not open then
            -- T (the game's "Chat" control, so players can rebind it in GTA settings)
            DisableControlAction(0, 245, true)
            if IsDisabledControlJustReleased(0, 245) and not IsNuiFocused() and not IsPauseMenuActive() then
                setOpen(true)
            end
        end
        local p = IsPauseMenuActive()
        if p ~= paused then
            paused = p
            nui({ action = 'hidden', state = p })
        end
    end
end)

AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() and open then SetNuiFocus(false, false) end
end)

---------------------------------------------------------------------------
-- Player settings
---------------------------------------------------------------------------
RegisterCommand('clear', function() nui({ action = 'clear' }) end, false)

RegisterCommand('chatmode', function(_, args)
    local mode = (args[1] or ''):lower()
    if mode ~= 'auto' and mode ~= 'always' and mode ~= 'off' then
        local cur = GetResourceKvpString('hmrp_chat_mode') or Config.DefaultMode
        mode = (cur == 'auto' and 'always') or (cur == 'always' and 'off') or 'auto'
    end
    SetResourceKvp('hmrp_chat_mode', mode)
    nui({ action = 'mode', mode = mode })
    nui({ action = 'message', message = { hmrp = true, kind = 'system', text = 'Chat window: ' .. mode .. ({ auto = ' (shows on new messages, then fades)', always = ' (always shown)', off = ' (only while typing)' })[mode] } })
end, false)

---------------------------------------------------------------------------
-- Text above heads for /me, /do, /try, /roll
---------------------------------------------------------------------------
local overheads = {}   -- server id -> list of { text, kind, expires }
local COLORS = { me = { 196, 181, 253 }, ['do'] = { 94, 234, 212 }, try = { 253, 230, 138 }, roll = { 253, 230, 138 } }

RegisterNetEvent('hmrp-chat:client:overhead', function(src, text, kind)
    text = tostring(text):gsub('~', ''):sub(1, 120)
    if kind == 'me' then text = '* ' .. text .. ' *' elseif kind == 'do' then text = '* ' .. text .. ' *' end
    local list = overheads[src] or {}
    table.insert(list, 1, { text = text, kind = kind, expires = GetGameTimer() + Config.Overhead.Duration })
    while #list > 3 do table.remove(list) end
    overheads[src] = list
end)

local function draw3d(pos, text, color, line)
    SetDrawOrigin(pos.x, pos.y, pos.z, 0)
    SetTextScale(0.0, 0.33)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(color[1], color[2], color[3], 235)
    SetTextOutline()
    SetTextCentre(true)
    SetTextWrap(0.0, 0.34)
    BeginTextCommandDisplayText('STRING')
    for i = 1, #text, 90 do AddTextComponentSubstringPlayerName(text:sub(i, i + 89)) end
    EndTextCommandDisplayText(0.0, -0.032 * line)
    ClearDrawOrigin()
end

CreateThread(function()
    while true do
        if next(overheads) == nil then
            Wait(250)
        else
            Wait(0)
            local now, me = GetGameTimer(), PlayerPedId()
            local myPos = GetEntityCoords(me)
            for src, list in pairs(overheads) do
                for i = #list, 1, -1 do if list[i].expires <= now then table.remove(list, i) end end
                if #list == 0 then
                    overheads[src] = nil
                else
                    local player = GetPlayerFromServerId(src)
                    local ped = player ~= -1 and GetPlayerPed(player) or 0
                    if ped ~= 0 and DoesEntityExist(ped) then
                        local pos = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0) + vector3(0.0, 0.0, 0.42)
                        if #(pos - myPos) <= Config.Overhead.DrawDistance and (ped == me or HasEntityClearLosToEntity(me, ped, 17)) then
                            for i, o in ipairs(list) do draw3d(pos, o.text, COLORS[o.kind] or { 255, 255, 255 }, i - 1) end
                        end
                    end
                end
            end
        end
    end
end)
