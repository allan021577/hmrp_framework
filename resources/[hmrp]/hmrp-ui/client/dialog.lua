-- Alert and input dialogs. One at a time; a new one cancels the previous.

local pending = nil     -- { kind, cb }

local function finish(value)
    local p = pending
    pending = nil
    Send('dialogClose')
    Focus('dialog', false)
    if p then SafeCall(p.cb, value) end
end

local function open(kind, data, cb)
    if pending then finish(nil) end
    pending = { kind = kind, cb = cb }
    Send(kind, data)
    Focus('dialog', true, true)
end

local function Alert(data, cb)
    data = type(data) == 'table' and data or { content = tostring(data) }
    open('alert', {
        header = data.header or '', content = data.content or '', centered = data.centered, size = data.size,
        cancel = data.cancel ~= false, labels = data.labels or {}, icon = data.icon, type = data.type,
    }, function(v) cb(v or 'cancel') end)
end

local function Input(heading, rows, options, cb)
    if type(rows) ~= 'table' then rows = {} end
    local clean = {}
    for i, r in ipairs(rows) do
        if type(r) == 'string' then r = { type = 'input', label = r } end
        local opts = nil
        if type(r.options) == 'table' then
            opts = {}
            for j, o in ipairs(r.options) do
                opts[j] = type(o) == 'table' and { value = o.value, label = tostring(o.label or o.value) } or { value = o, label = tostring(o) }
            end
        end
        clean[i] = {
            type = r.type or 'input', label = r.label, description = r.description, placeholder = r.placeholder,
            default = r.default, required = r.required, min = r.min, max = r.max, step = r.step, icon = r.icon,
            disabled = r.disabled, password = r.password, options = opts, checked = r.checked,
        }
    end
    open('input', { heading = heading or '', rows = clean, options = options or {} }, cb)
end

RegisterNUICallback('dialogResult', function(d, cb)
    cb('ok')
    if not pending then return end
    if pending.kind == 'alert' then return finish(d.value == 'confirm' and 'confirm' or 'cancel') end
    if d.value == nil then return finish(nil) end
    -- input: the page sends { ["1"] = value, ... } and leaves empty rows out, so rows keep their place
    local out = {}
    for k, v in pairs(d.value) do
        local idx = tonumber(k)
        if idx then out[idx] = v end
    end
    finish(out)
end)

exports('Alert', Alert)
exports('Input', Input)
exports('CloseDialog', function() if pending then finish(nil) end end)
