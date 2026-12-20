-- Channel access, pma-voice hooks and the radio item.

local Voice = exports['pma-voice']

--- Rounds to one decimal and checks the range. Returns the channel number or nil.
function NormalizeChannel(ch)
    ch = tonumber(ch)
    if not ch then return nil end
    ch = tonumber(('%.1f'):format(ch))
    if ch < 1 or ch > Config.MaxChannel then return nil end
    return ch
end

local function restrictionFor(ch)
    for _, r in ipairs(Config.Restricted) do
        if ch >= r.from and ch <= r.to + 0.95 then return r end
    end
end

local function hasRadio(src)
    if not Config.RequireItem then return true end
    return exports['hmrp-inventory']:HasItem(src, Config.Item) == true
end

--- true, or false + reason
local function canJoin(src, ch)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return false, 'Not logged in' end
    local r = restrictionFor(ch)
    if not r then return true end
    local job = p.PlayerData.job
    local minGrade = job and r.jobs[job.name]
    if minGrade == nil or job.grade < minGrade then return false, ('Channel %s is restricted (%s)'):format(ch, r.label) end
    if r.requireDuty and not job.onDuty then return false, 'You must be on duty to use this channel' end
    return true
end

local function currentChannel(src)
    return tonumber(Player(src).state.radioChannel) or 0
end

local function leave(src, reason)
    if currentChannel(src) == 0 then return end
    Voice:setPlayerRadio(src, 0)
    TriggerClientEvent('hmrp-radio:client:left', src, reason)
end

---------------------------------------------------------------------------
-- pma-voice hooks
---------------------------------------------------------------------------
-- Every restricted channel value gets a check, so joining through pma-voice's
-- own event (bypassing this resource) is refused as well.
CreateThread(function()
    for _, r in ipairs(Config.Restricted) do
        for tenth = r.from * 10, r.to * 10 + 9 do
            local ch = tonumber(('%.1f'):format(tenth / 10))
            if ch <= Config.MaxChannel then
                Voice:addChannelCheck(ch, function(source)
                    return canJoin(source, ch) == true
                end)
            end
        end
    end
    -- show character names instead of FiveM names (when voice_syncPlayerNames is on)
    Voice:overrideRadioNameGetter(0, function(source)
        local p = HMRP.Functions.GetPlayer(source)
        if not p then return GetPlayerName(source) end
        return ('%s %s'):format(p.PlayerData.charinfo.firstname, p.PlayerData.charinfo.lastname)
    end)
end)

---------------------------------------------------------------------------
-- Callbacks
---------------------------------------------------------------------------
HMRP.Functions.CreateCallback('hmrp-radio:server:join', function(src, cb, ch)
    ch = NormalizeChannel(ch)
    if not ch then return cb(false, ('Channels are 1 to %d'):format(Config.MaxChannel)) end
    if not hasRadio(src) then return cb(false, "You don't have a radio") end
    local ok, err = canJoin(src, ch)
    if not ok then return cb(false, err) end
    Voice:setPlayerRadio(src, ch)
    local r = restrictionFor(ch)
    cb(true, ch, r and r.label or nil)
end)

HMRP.Functions.CreateCallback('hmrp-radio:server:leave', function(src, cb)
    Voice:setPlayerRadio(src, 0)
    cb(true)
end)

HMRP.Functions.CreateCallback('hmrp-radio:server:count', function(src, cb)
    local ch = currentChannel(src)
    if ch == 0 then return cb(0) end
    local n = 0
    for _ in pairs(Voice:getPlayersInRadioChannel(ch) or {}) do n = n + 1 end
    cb(n)
end)

---------------------------------------------------------------------------
-- Keep channels honest: lost the radio, changed job or went off duty
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        Wait(Config.CheckInterval * 1000)
        for _, src in ipairs(HMRP.Functions.GetPlayers()) do
            local ch = currentChannel(src)
            if ch > 0 then
                if not hasRadio(src) then
                    leave(src, 'You no longer have a radio')
                else
                    local ok, err = canJoin(src, ch)
                    if not ok then leave(src, err) end
                end
            end
        end
    end
end)

AddEventHandler('hmrp:server:playerUnloaded', function(src)
    if currentChannel(src) > 0 then Voice:setPlayerRadio(src, 0) end
end)

---------------------------------------------------------------------------
-- The radio item opens the radio
---------------------------------------------------------------------------
local function registerItem()
    if GetResourceState('hmrp-inventory') ~= 'started' then return end
    exports['hmrp-inventory']:RegisterUsableItem(Config.Item, function(src)
        TriggerClientEvent('hmrp-radio:client:open', src)
    end)
end
CreateThread(registerItem)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerItem) end
end)

-- exports['hmrp-radio']:SetChannel(src, 101.5) / SetChannel(src, 0) to remove
exports('SetChannel', function(src, ch)
    if tonumber(ch) == 0 then return leave(src, nil) end
    ch = NormalizeChannel(ch)
    if not ch then return false end
    Voice:setPlayerRadio(src, ch)
    TriggerClientEvent('hmrp-radio:client:joined', src, ch)
    return true
end)
exports('GetChannel', currentChannel)
