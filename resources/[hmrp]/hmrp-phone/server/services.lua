-- Services app: requests to every on-duty player with a job (police, EMS, mechanic...).

local Alerts = {}       -- [job] = { alert, ... } newest first
local nextId = 0

local function serviceFor(job)
    for _, s in ipairs(Config.Services) do
        if s.job == job then return s end
    end
end

local function responders(job)
    local list = {}
    for _, s in ipairs(HMRP.Functions.GetPlayersByJob(job, true)) do
        if HasPhone(s) then list[#list + 1] = s end
    end
    return list
end

--- Adds an alert and sends it to every on-duty member. data: { number, name, message, coords = vector3|nil, title }
function SendServiceAlert(job, data)
    nextId = nextId + 1
    local c = data.coords
    local alert = {
        id = nextId,
        job = job,
        title = data.title,
        number = data.number,
        name = data.name,
        message = data.message,
        coords = c and { x = c.x + 0.0, y = c.y + 0.0, z = c.z + 0.0 } or nil,
        ts = os.time(),
        responder = nil,
    }
    Alerts[job] = Alerts[job] or {}
    table.insert(Alerts[job], 1, alert)
    while #Alerts[job] > Config.ServiceKeep do table.remove(Alerts[job]) end
    for _, s in ipairs(responders(job)) do
        TriggerClientEvent('hmrp-phone:client:serviceAlert', s, alert)
    end
    return alert
end

--- exports['hmrp-phone']:SendServiceAlert('sasp', { title = 'Store robbery', message = '...', coords = vector3(...) })
exports('SendServiceAlert', function(job, data)
    if type(job) ~= 'string' or type(data) ~= 'table' then return false end
    return SendServiceAlert(job, {
        title = data.title and tostring(data.title):sub(1, 60),
        number = data.number,
        name = data.name,
        message = CleanText(data.message, 300),
        coords = data.coords,
    }) ~= nil
end)

PhoneCallback('hmrp-phone:server:services', function(src)
    local list = {}
    for _, s in ipairs(Config.Services) do
        list[#list + 1] = { job = s.job, label = s.label, icon = s.icon, color = s.color, reasons = s.reasons, available = #responders(s.job) }
    end
    local p = HMRP.Functions.GetPlayer(src)
    local job = p and p.PlayerData.job
    local alerts = {}
    if job and job.onDuty and serviceFor(job.name) then alerts = Alerts[job.name] or {} end
    return { services = list, alerts = alerts, myJob = (job and job.onDuty and serviceFor(job.name)) and job.name or nil }
end)

PhoneCallback('hmrp-phone:server:serviceRequest', function(src, job, message, shareLocation)
    local p, _, number, name = Character(src)
    if not p then return false, 'Not logged in' end
    if not HasPhone(src) then return false, 'You have no phone' end
    local service = serviceFor(job)
    if not service then return false, 'Unknown service' end
    message = CleanText(message, 300)
    if #message < 3 then return false, 'Describe what you need' end
    local wait, left = OnCooldown(src, 'service', Config.ServiceCooldown)
    if wait then return false, ('Wait %ds before sending another request'):format(left) end
    if #responders(job) == 0 then return false, ('No %s available right now'):format(service.label) end

    -- State Police and EMS calls go through dispatch
    local dispatchType = Config.DispatchServices and Config.DispatchServices[job]
    if dispatchType and GetResourceState('hmrp-dispatch') == 'started' then
        local pos = GetEntityCoords(GetPlayerPed(src))
        local opts = {
            type = dispatchType, source = src, caller = src, suspect = false, message = message,
            fields = { { label = 'Caller', value = name }, { label = 'Phone', value = number } },
        }
        if not shareLocation then
            local r, a = math.random() * Config.ApproxLocation, math.random() * math.pi * 2
            opts.coords = vector3(pos.x + math.cos(a) * r, pos.y + math.sin(a) * r, pos.z)
            opts.blip = { radius = Config.ApproxLocation * 1.4 }
            opts.fields[3] = { label = 'Location', value = 'Approximate: the caller did not share it' }
        end
        exports['hmrp-dispatch']:CreateAlert(opts)
        return true, ('Your call was sent to %s'):format(service.label)
    end

    SendServiceAlert(job, {
        number = number,
        name = name,
        message = message,
        coords = shareLocation and GetEntityCoords(GetPlayerPed(src)) or nil,
    })
    return true, ('Your request was sent to %s'):format(service.label)
end)

PhoneCallback('hmrp-phone:server:serviceRespond', function(src, id)
    local p, _, _, name = Character(src)
    local job = p and p.PlayerData.job
    if not job or not job.onDuty or not serviceFor(job.name) then return false, 'You are not on duty' end
    local alert
    for _, a in ipairs(Alerts[job.name] or {}) do
        if a.id == tonumber(id) then alert = a break end
    end
    if not alert then return false, 'Request not found' end
    alert.responder = name
    for _, s in ipairs(responders(job.name)) do
        TriggerClientEvent('hmrp-phone:client:serviceUpdate', s, alert)
    end
    if alert.number then
        local csrc = SourceByNumber(alert.number)
        if csrc then
            Notify(csrc, ('%s (%s) is responding to your request'):format(name, serviceFor(job.name).label), 'success', 8000)
        end
    end
    return true, alert
end)
