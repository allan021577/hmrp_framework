-- Registry of target options and the public export API.

Targets = {
    globals = { ped = {}, vehicle = {}, object = {}, player = {} },
    models = {},          -- [modelHash] = { options }
    localEntities = {},   -- [entityHandle] = { options }
    netEntities = {},     -- [netId] = { options }
    zones = {},           -- [id] = zone
}

local zoneId = 0

local function invoker()
    return GetInvokingResource() or GetCurrentResourceName()
end

--- Accepts a single option or a list of options and normalises them.
local function prepare(options, res)
    if type(options) ~= 'table' then return {} end
    if options.label then options = { options } end
    local list = {}
    for i, o in ipairs(options) do
        o.resource = res
        o.name = o.name or (res .. '_' .. (o.label or i))
        o.distance = o.distance or Config.DefaultDistance
        list[#list + 1] = o
    end
    return list
end

local function addTo(list, options)
    for _, o in ipairs(options) do
        for i = #list, 1, -1 do
            if list[i].name == o.name then table.remove(list, i) end
        end
        list[#list + 1] = o
    end
end

local function nameSet(names)
    if names == nil then return nil end
    if type(names) ~= 'table' then names = { names } end
    local set = {}
    for _, n in ipairs(names) do set[n] = true end
    return set
end

local function removeFrom(list, names)
    local set = nameSet(names)
    for i = #list, 1, -1 do
        if not set or set[list[i].name] then table.remove(list, i) end
    end
end

local function toList(v)
    if type(v) ~= 'table' then return { v } end
    return v
end

local function modelHash(m)
    if type(m) == 'string' then return joaat(m) end
    return m
end

---------------------------------------------------------------------------
-- Globals
---------------------------------------------------------------------------
for _, kind in ipairs({ 'Ped', 'Vehicle', 'Object', 'Player' }) do
    local key = kind:lower()
    exports('AddGlobal' .. kind, function(options)
        addTo(Targets.globals[key], prepare(options, invoker()))
    end)
    exports('RemoveGlobal' .. kind, function(names)
        removeFrom(Targets.globals[key], names)
    end)
end

---------------------------------------------------------------------------
-- Models
---------------------------------------------------------------------------
exports('AddModel', function(models, options)
    local opts = prepare(options, invoker())
    for _, m in ipairs(toList(models)) do
        local h = modelHash(m)
        Targets.models[h] = Targets.models[h] or {}
        addTo(Targets.models[h], opts)
    end
end)

exports('RemoveModel', function(models, names)
    for _, m in ipairs(toList(models)) do
        local list = Targets.models[modelHash(m)]
        if list then removeFrom(list, names) end
    end
end)

---------------------------------------------------------------------------
-- Entities
---------------------------------------------------------------------------
--- Networked entities by network id (survives the entity changing owner)
exports('AddEntity', function(netIds, options)
    local opts = prepare(options, invoker())
    for _, id in ipairs(toList(netIds)) do
        Targets.netEntities[id] = Targets.netEntities[id] or {}
        addTo(Targets.netEntities[id], opts)
    end
end)

exports('RemoveEntity', function(netIds, names)
    for _, id in ipairs(toList(netIds)) do
        local list = Targets.netEntities[id]
        if list then
            removeFrom(list, names)
            if #list == 0 then Targets.netEntities[id] = nil end
        end
    end
end)

--- Local (non-networked) entities by handle, e.g. client-side peds/props
exports('AddLocalEntity', function(entities, options)
    local opts = prepare(options, invoker())
    for _, e in ipairs(toList(entities)) do
        Targets.localEntities[e] = Targets.localEntities[e] or {}
        addTo(Targets.localEntities[e], opts)
    end
end)

exports('RemoveLocalEntity', function(entities, names)
    for _, e in ipairs(toList(entities)) do
        local list = Targets.localEntities[e]
        if list then
            removeFrom(list, names)
            if #list == 0 then Targets.localEntities[e] = nil end
        end
    end
end)

---------------------------------------------------------------------------
-- Zones
---------------------------------------------------------------------------
--- data = { name, coords = vec3, radius = 1.5, options = {...}, debug = bool }
exports('AddSphereZone', function(data)
    zoneId = zoneId + 1
    local res = invoker()
    Targets.zones[zoneId] = {
        id = zoneId,
        name = data.name or ('zone_' .. zoneId),
        type = 'sphere',
        coords = vector3(data.coords.x, data.coords.y, data.coords.z),
        radius = data.radius or 1.5,
        debug = data.debug,
        options = prepare(data.options, res),
        resource = res,
    }
    return zoneId
end)

--- data = { name, coords = vec3, size = vec3(x, y, z), rotation = degrees, options = {...}, debug = bool }
exports('AddBoxZone', function(data)
    zoneId = zoneId + 1
    local res = invoker()
    local size = data.size or vector3(2.0, 2.0, 2.0)
    Targets.zones[zoneId] = {
        id = zoneId,
        name = data.name or ('zone_' .. zoneId),
        type = 'box',
        coords = vector3(data.coords.x, data.coords.y, data.coords.z),
        size = vector3(size.x, size.y, size.z),
        rotation = data.rotation or 0.0,
        debug = data.debug,
        options = prepare(data.options, res),
        resource = res,
    }
    return zoneId
end)

exports('RemoveZone', function(idOrName)
    for id, z in pairs(Targets.zones) do
        if id == idOrName or z.name == idOrName then Targets.zones[id] = nil end
    end
end)

function PointInZone(z, p)
    if z.type == 'sphere' then
        return #(p - z.coords) <= z.radius
    end
    local d = p - z.coords
    local r = math.rad(-z.rotation)
    local lx = d.x * math.cos(r) - d.y * math.sin(r)
    local ly = d.x * math.sin(r) + d.y * math.cos(r)
    return math.abs(lx) <= z.size.x / 2 and math.abs(ly) <= z.size.y / 2 and math.abs(d.z) <= z.size.z / 2
end

---------------------------------------------------------------------------
-- Cleanup when a resource that registered options stops
---------------------------------------------------------------------------
local function purge(list, res)
    for i = #list, 1, -1 do
        if list[i].resource == res then table.remove(list, i) end
    end
end

AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() then return end
    for _, list in pairs(Targets.globals) do purge(list, res) end
    for _, map in ipairs({ Targets.models, Targets.localEntities, Targets.netEntities }) do
        for k, list in pairs(map) do
            purge(list, res)
            if #list == 0 then map[k] = nil end
        end
    end
    for id, z in pairs(Targets.zones) do
        if z.resource == res then Targets.zones[id] = nil end
    end
end)
