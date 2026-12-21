-- Context menus (a list panel with sub-menus).
-- RegisterContext({ id, title, menu = 'parentId', canClose = true, onExit = fn, onBack = fn, options = {
--   { title, description, icon, iconColor, arrow, disabled, readOnly, progress = 0-100, colorScheme, image,
--     metadata = { 'line' } or { { label, value } }, menu = 'subId', onSelect = fn(args), event, serverEvent, args }
-- } })

local contexts = {}
local openId = nil

local function sanitize(opts)
    local out = {}
    if type(opts) ~= 'table' then return out end
    local list = opts[1] and opts or {}
    if not opts[1] then
        -- keyed options: { ['Title'] = { ... } }
        for title, o in pairs(opts) do o.title = o.title or title list[#list + 1] = o end
    end
    for i, o in ipairs(list) do
        local meta = {}
        if type(o.metadata) == 'table' then
            for k, v in pairs(o.metadata) do
                if type(v) == 'table' then meta[#meta + 1] = { label = tostring(v.label or ''), value = v.value ~= nil and tostring(v.value) or nil, progress = v.progress }
                elseif type(k) == 'number' then meta[#meta + 1] = { label = tostring(v) }
                else meta[#meta + 1] = { label = tostring(k), value = tostring(v) } end
            end
        end
        out[i] = {
            title = o.title and tostring(o.title) or '', description = o.description and tostring(o.description) or nil,
            icon = o.icon, iconColor = o.iconColor, arrow = o.arrow or (o.menu ~= nil), disabled = o.disabled == true,
            readOnly = o.readOnly == true or (not o.onSelect and not o.menu and not o.event and not o.serverEvent and not o.command),
            progress = tonumber(o.progress), colorScheme = o.colorScheme, image = o.image, metadata = #meta > 0 and meta or nil,
        }
    end
    return out, list
end

local function ShowContext(id)
    local ctx = contexts[id]
    if not ctx then return print(('^3[hmrp-ui] no context menu "%s"^7'):format(tostring(id))) end
    openId = id
    local options = sanitize(ctx.options)
    Send('context', { title = ctx.title or '', back = ctx.menu ~= nil, canClose = ctx.canClose ~= false, options = options })
    Focus('context', true, true)
end

local function HideContext(runExit)
    if not openId then return end
    local ctx = contexts[openId]
    openId = nil
    Send('contextClose')
    Focus('context', false)
    if runExit and ctx and ctx.onExit then SafeCall(ctx.onExit) end
end

RegisterNUICallback('contextSelect', function(d, cb)
    cb('ok')
    local ctx = openId and contexts[openId]
    if not ctx then return end
    local _, list = sanitize(ctx.options)
    local o = list[tonumber(d.index) or 0]
    if not o or o.disabled then return end
    if o.menu then return ShowContext(o.menu) end
    if not o.onSelect and not o.event and not o.serverEvent and not o.command then return end
    if not o.keepOpen then HideContext(false) end
    if o.onSelect then CreateThread(function() SafeCall(o.onSelect, o.args) end) end
    if o.event then TriggerEvent(o.event, o.args) end
    if o.serverEvent then TriggerServerEvent(o.serverEvent, o.args) end
    if o.command then ExecuteCommand(o.command) end
end)

RegisterNUICallback('contextBack', function(_, cb)
    cb('ok')
    local ctx = openId and contexts[openId]
    if not ctx then return end
    if ctx.onBack then SafeCall(ctx.onBack) end
    if ctx.menu then ShowContext(ctx.menu) else HideContext(true) end
end)

RegisterNUICallback('contextClose', function(_, cb)
    cb('ok')
    local ctx = openId and contexts[openId]
    if ctx and ctx.canClose == false then return end
    HideContext(true)
end)

exports('RegisterContext', function(menu)
    if type(menu) ~= 'table' then return end
    if menu[1] then for _, m in ipairs(menu) do contexts[m.id] = m end return end
    contexts[menu.id] = menu
end)
exports('ShowContext', ShowContext)
exports('HideContext', function(runExit) HideContext(runExit) end)
exports('GetOpenContext', function() return openId end)
