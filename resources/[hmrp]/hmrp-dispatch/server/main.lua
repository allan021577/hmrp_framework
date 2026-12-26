-- hmrp-dispatch server: builds alerts, picks who receives them, keeps the history.
--
-- For other resources (server side):
--   local id = exports['hmrp-dispatch']:CreateAlert({
--       type = 'storerobbery',          -- a key of Config.Alerts (defaults: code, title, priority, blip, who gets it)
--       source = src,                   -- the suspect / caller: their position, gender and description are used
--       coords = vector3(...),          -- or a fixed place (e.g. the store), with or without a source
--       message = 'Silent alarm tripped at 24/7 Innocence Blvd',
--       suspect = true,                 -- describe the source's character (default true when source is set)
--       witness = false,                -- only report if a local saw it (default false for script alerts)
--       vehicle = netId,                -- describe this vehicle instead of the one the suspect is in
--       caller = src,                   -- told when the first unit responds
--       -- optional overrides: code, title, priority, blip = {...}, jobs = {'sasp'}, jobTypes = {'leo'}, fields = { {label, value} }
--   })
--   exports['hmrp-dispatch']:GetAlerts()       -- recent alerts (for an MDT)
--   AddEventHandler('hmrp-dispatch:server:alertCreated', function(alert) end)

local alerts = {}           -- newest last
local byId = {}
local nextId = 1
local cooldowns = {}        -- [src] = { [type] = os.time() }
local pending = {}          -- [token] = { src, alert, done }
local callers = {}          -- [alert id] = src of whoever called it in (told when a unit responds)

-- What happened to a downed player (sent by their client), as the card shows it
local CAUSES = {
    gunshot = 'Gunshot wound', stabbing = 'Stab wound', assault = 'Beaten / assault', hitbyvehicle = 'Hit by a vehicle',
    crash = 'Vehicle collision', fall = 'Fall', drowning = 'Drowning', burns = 'Burns', explosion = 'Explosion',
    animal = 'Animal attack', unknown = 'Unconscious, cause unknown',
}

local function trim(s, n)
    if s == nil then return nil end
    s = tostring(s):gsub('[%c]', ' ')
    return s:sub(1, n or 200)
end

local function Player(src) return HMRP.Functions.GetPlayer(src) end

local function charName(p)
    return ('%s %s'):format(p.PlayerData.charinfo.firstname, p.PlayerData.charinfo.lastname)
end

local function toSet(list)
    local s = {}
    for _, v in ipairs(list or {}) do s[v] = true end
    return s
end

--- On-duty players who should get this alert
local function recipients(alert)
    local jobs, types = toSet(alert.jobs), toSet(alert.jobTypes)
    local list = {}
    for _, src in ipairs(HMRP.Functions.GetPlayers()) do
        local p = Player(src)
        local job = p and p.PlayerData.job
        if job and job.onDuty and (jobs[job.name] or types[job.type]) then list[#list + 1] = src end
    end
    return list
end

local function isRecipient(src, alert)
    local p = Player(src)
    local job = p and p.PlayerData.job
    if not job or not job.onDuty then return false end
    return toSet(alert.jobs)[job.name] or toSet(alert.jobTypes)[job.type] or false
end

local function onCooldown(src, kind, seconds)
    if not seconds or seconds <= 0 then return false end
    cooldowns[src] = cooldowns[src] or {}
    local last = cooldowns[src][kind]
    if last and os.time() - last < seconds then return true end
    cooldowns[src][kind] = os.time()
    return false
end
AddEventHandler('playerDropped', function() cooldowns[source] = nil end)

local function inQuietZone(c)
    for _, z in ipairs(Config.QuietZones) do
        if #(vector3(c.x, c.y, c.z) - z.coords) <= z.radius then return true end
    end
    return false
end

local function isExempt(src)
    local p = Player(src)
    local job = p and p.PlayerData.job
    return job and job.onDuty and toSet(Config.ExemptJobTypes)[job.type] or false
end

local function postalFor(c)
    if GetResourceState('hmrp-postals') ~= 'started' then return nil end
    local ok, code = pcall(function() return exports['hmrp-postals']:GetNearestPostal(c) end)
    return ok and code or nil
end

--- Sends a finished alert to everyone who should see it
local function deliver(alert)
    alert.postal = alert.postal or postalFor(alert.coords)
    alerts[#alerts + 1] = alert
    byId[alert.id] = alert
    while #alerts > Config.History do
        local old = table.remove(alerts, 1)
        byId[old.id], callers[old.id] = nil, nil
    end
    for _, src in ipairs(recipients(alert)) do
        TriggerClientEvent('hmrp-dispatch:client:alert', src, alert)
    end
    TriggerEvent('hmrp-dispatch:server:alertCreated', alert)
end

--- Cleans what a client says about a suspect (text only, bounded)
local function cleanSuspect(s)
    if type(s) ~= 'table' then return nil end
    local out = {
        gender = trim(s.gender, 20),
        description = {},
        weapon = trim(s.weapon, 40),
        street = trim(s.street, 80),
        direction = trim(s.direction, 20),
    }
    if type(s.description) == 'table' then
        for i = 1, math.min(#s.description, 8) do out.description[i] = trim(s.description[i], 60) end
    end
    if type(s.vehicle) == 'table' then
        out.vehicle = {
            model = trim(s.vehicle.model, 40), color = trim(s.vehicle.color, 40),
            plate = trim(s.vehicle.plate, 12), class = trim(s.vehicle.class, 30),
        }
    end
    return out
end

local function newAlert(opts)
    local kind = opts.type or 'custom'
    local def = Config.Alerts[kind] or Config.Alerts.custom
    local rec = def.recipients or Config.Police
    local blip = {}
    for k, v in pairs(def.blip or {}) do blip[k] = v end
    for k, v in pairs(opts.blip or {}) do blip[k] = v end
    local alert = {
        id = nextId,
        type = kind,
        code = trim(opts.code or def.code, 12),
        title = trim(opts.title or def.title, 60),
        priority = tonumber(opts.priority or def.priority) or 3,
        message = trim(opts.message, 300),
        fields = {},
        blip = blip,
        jobs = opts.jobs or rec.jobs,
        jobTypes = opts.jobTypes or (not opts.jobs and rec.jobTypes) or nil,
        time = os.time(),
        responders = {},
        subject = def.subject or 'Suspect',          -- how the card labels the person described
    }
    nextId = nextId + 1
    if type(opts.fields) == 'table' then
        for i = 1, math.min(#opts.fields, 6) do
            local f = opts.fields[i]
            if type(f) == 'table' then alert.fields[#alert.fields + 1] = { label = trim(f.label or f[1], 30), value = trim(f.value or f[2], 120) } end
        end
    end
    return alert
end

--- Asks the suspect's client to describe them (and check for witnesses), then delivers
local function describeAndDeliver(src, alert, wantSuspect, wantWitness, vehicleNet)
    local token = ('%d:%d:%d'):format(src, alert.id, math.random(1e9))
    pending[token] = { src = src, alert = alert }
    TriggerClientEvent('hmrp-dispatch:client:describe', src, token, {
        suspect = wantSuspect, witness = wantWitness, vehicle = vehicleNet,
        range = alert.type == 'shooting' and Config.Detect.shooting.witnessRange or Config.WitnessRange,
    })
    SetTimeout(2500, function()
        local p = pending[token]
        if not p then return end
        pending[token] = nil
        if not wantWitness then deliver(alert) end      -- no answer: send what we have (witnessed alerts are dropped)
    end)
end

RegisterNetEvent('hmrp-dispatch:server:describe', function(token, info)
    local src = source
    local p = pending[tostring(token)]
    if not p or p.src ~= src then return end
    pending[token] = nil
    info = type(info) == 'table' and info or {}
    if p.alert.needsWitness and info.witnessed ~= true then return end
    p.alert.suspect = cleanSuspect(info.suspect)
    deliver(p.alert)
end)

--- Main entry point for server scripts
function CreateAlert(opts)
    opts = type(opts) == 'table' and opts or {}
    local src = tonumber(opts.source)
    if src and not Player(src) then src = nil end
    local coords = opts.coords
    if src and not coords then coords = GetEntityCoords(GetPlayerPed(src)) end
    if not coords then return nil end
    local alert = newAlert(opts)
    alert.coords = { x = coords.x + 0.0, y = coords.y + 0.0, z = (coords.z or 0.0) + 0.0 }
    alert.postal = opts.postal
    if tonumber(opts.caller) then callers[alert.id] = tonumber(opts.caller) end

    local wantSuspect = src ~= nil and opts.suspect ~= false
    local wantWitness = src ~= nil and opts.witness == true and Config.RequireWitness
    alert.needsWitness = wantWitness
    if wantSuspect or wantWitness then
        describeAndDeliver(src, alert, wantSuspect, wantWitness, opts.vehicle)
    else
        deliver(alert)
    end
    return alert.id
end
exports('CreateAlert', CreateAlert)
exports('GetAlerts', function() return alerts end)
exports('GetAlert', function(id) return byId[tonumber(id)] end)

---------------------------------------------------------------------------
-- Alerts sent from clients (automatic detection, and client crime scripts)
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-dispatch:server:clientAlert', function(kind, data)
    local src = source
    local def = Config.Alerts[kind]
    if not def or not def.client then return end
    if not Player(src) then return end
    data = type(data) == 'table' and data or {}
    local det = Config.Detect[kind]
    local detected = type(det) == 'table' and data.detected == true
    if detected then
        if not det.enabled then return end
        if det.exemptDuty ~= false and isExempt(src) then return end
    end
    if onCooldown(src, kind, def.cooldown) then return end

    local ped = GetPlayerPed(src)
    local pos = GetEntityCoords(ped)
    local coords = pos
    -- a script may point at a place nearby (the store it was robbed from)
    if type(data.coords) == 'table' or type(data.coords) == 'vector3' then
        local c = vector3(tonumber(data.coords.x) or 0, tonumber(data.coords.y) or 0, tonumber(data.coords.z) or 0)
        if #(c - pos) <= 150.0 then coords = c end
    end
    if detected and inQuietZone(coords) then return end

    local alert = newAlert({ type = kind, message = data.message, fields = data.fields })
    alert.coords = { x = coords.x, y = coords.y, z = coords.z }
    if data.suspect ~= false then alert.suspect = cleanSuspect(data.suspectInfo) end
    -- injuries: what happened, and police too when it looks like a crime
    local cause = CAUSES[data.cause] and data.cause or nil
    if cause then
        table.insert(alert.fields, 1, { label = 'Injury', value = CAUSES[cause] })
        if def.policeCauses and def.policeCauses[cause] then
            alert.jobs, alert.jobTypes = Config.Emergency.jobs, Config.Emergency.jobTypes
        end
    end
    deliver(alert)
end)

-- Lockpicking and hotwiring (hmrp-vehiclekeys raises these)
AddEventHandler('hmrp-vehiclekeys:lockpicking', function(src, veh)
    local d = Config.Detect.vehicletheft
    if not d.enabled or isExempt(src) or math.random(100) > d.chance then return end
    if onCooldown(src, 'vehicletheft', Config.Alerts.vehicletheft.cooldown) then return end
    if inQuietZone(GetEntityCoords(GetPlayerPed(src))) then return end
    CreateAlert({ type = 'vehicletheft', source = src, witness = true,
        vehicle = veh and DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil,
        message = 'Caller reports someone breaking into a vehicle' })
end)

AddEventHandler('hmrp-vehiclekeys:hotwiring', function(src, veh)
    local d = Config.Detect.hotwire
    if not d.enabled or isExempt(src) or math.random(100) > d.chance then return end
    if onCooldown(src, 'hotwire', Config.Alerts.hotwire.cooldown) then return end
    CreateAlert({ type = 'hotwire', source = src, witness = true,
        vehicle = veh and DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil,
        message = 'Caller reports someone hotwiring a vehicle' })
end)

-- On-duty police / EMS going down
RegisterNetEvent('hmrp-dispatch:server:down', function()
    local src = source
    if not Config.Detect.officerDown then return end
    local p = Player(src)
    local job = p and p.PlayerData.job
    if not job or not job.onDuty or (job.type ~= 'leo' and job.type ~= 'ems') then return end
    if onCooldown(src, 'down', 60) then return end
    CreateAlert({
        type = job.type == 'leo' and 'officerdown' or 'emsdown', source = src, suspect = false,
        message = ('%s %s is down'):format(job.gradeLabel or job.label, p.PlayerData.charinfo.lastname),
    })
end)

---------------------------------------------------------------------------
-- Responding
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-dispatch:server:respond', function(id)
    local src = source
    local alert = byId[tonumber(id)]
    if not alert or not isRecipient(src, alert) then return end
    local p = Player(src)
    local unit = ('%s %s'):format(p.PlayerData.job.gradeLabel or '', p.PlayerData.charinfo.lastname):gsub('^%s+', '')
    for _, r in ipairs(alert.responders) do if r == unit then return end end
    alert.responders[#alert.responders + 1] = unit
    local caller = callers[alert.id]
    if #alert.responders == 1 and caller and Player(caller) then
        HMRP.Functions.Notify(caller, ('%s (%s) is responding to your call'):format(unit, p.PlayerData.job.label), 'success', 8000)
    end
    for _, s in ipairs(recipients(alert)) do
        TriggerClientEvent('hmrp-dispatch:client:update', s, alert.id, alert.responders)
    end
end)

HMRP.Functions.CreateCallback('hmrp-dispatch:server:history', function(src, cb)
    local list = {}
    for i = #alerts, 1, -1 do
        if isRecipient(src, alerts[i]) then list[#list + 1] = alerts[i] end
    end
    cb(list)
end)

---------------------------------------------------------------------------
-- 911 / 311 / panic
---------------------------------------------------------------------------
local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

local function call(src, args, kind, anonymous)
    local p = Player(src)
    if not p then return end
    local msg = table.concat(args, ' ')
    if msg:gsub('%s', '') == '' then return notify(src, ('Usage: /%s what is happening'):format(kind == 'call311' and Config.Calls.command311 or Config.Calls.command911), 'error') end
    if onCooldown(src, 'call', Config.Calls.cooldown) then return notify(src, 'Wait a moment before calling again', 'error') end
    local fields = {}
    if not anonymous then
        fields[1] = { label = 'Caller', value = charName(p) }
        if p.PlayerData.charinfo.phone then fields[2] = { label = 'Phone', value = tostring(p.PlayerData.charinfo.phone) } end
    else
        fields[1] = { label = 'Caller', value = 'Anonymous' }
    end
    CreateAlert({ type = kind, source = src, suspect = false, message = msg, fields = fields, caller = not anonymous and src or nil })
    notify(src, kind == 'call311' and 'Your call was passed to the non-emergency line' or 'Your 911 call was sent', 'success')
end

RegisterCommand(Config.Calls.command911, function(src, args) if src > 0 then call(src, args, 'call911', false) end end, false)
RegisterCommand(Config.Calls.command911Anon, function(src, args) if src > 0 then call(src, args, 'call911', true) end end, false)
RegisterCommand(Config.Calls.command311, function(src, args) if src > 0 then call(src, args, 'call311', false) end end, false)

RegisterCommand(Config.Calls.panic, function(src)
    local p = src > 0 and Player(src)
    local job = p and p.PlayerData.job
    if not job or not job.onDuty or (job.type ~= 'leo' and job.type ~= 'ems') then return notify(src, 'On-duty police and EMS only', 'error') end
    if onCooldown(src, 'panic', 20) then return end
    CreateAlert({ type = 'panic', source = src, suspect = false,
        message = ('%s %s pressed their panic button'):format(job.gradeLabel or job.label, p.PlayerData.charinfo.lastname) })
    notify(src, 'Panic button pressed', 'error')
end, false)
