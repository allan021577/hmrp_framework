-- Customisation menu: live preview on the vehicle, orbit camera, cart.

local C = nil   -- open session: { veh, netId, data, orig = {key = value}, cart = {}, props, cam, angle, pitch, dist }

local function garageProps(veh)
    if GetResourceState('hmrp-garage') ~= 'started' then return nil end
    return exports['hmrp-garage']:GetVehicleProperties(veh)
end

local function rgb(t) return { tonumber(t[1]) or 255, tonumber(t[2]) or 255, tonumber(t[3]) or 255 } end

local function modLabel(veh, t, i)
    local lbl = GetModTextLabel(veh, t, i)
    local txt = lbl and GetLabelText(lbl)
    if not txt or txt == 'NULL' or txt == '' then return ('Option %d'):format(i + 1) end
    return txt
end

---------------------------------------------------------------------------
-- Reading and applying one change
---------------------------------------------------------------------------
local function paintOf(veh, primary)
    local p, s = GetVehicleColours(veh)
    local id = primary and p or s
    local custom = primary and GetIsVehiclePrimaryColourCustom(veh) or (not primary and GetIsVehicleSecondaryColourCustom(veh))
    if custom then
        local r, g, b
        if primary then r, g, b = GetVehicleCustomPrimaryColour(veh) else r, g, b = GetVehicleCustomSecondaryColour(veh) end
        return { kind = 'custom', rgb = { r, g, b } }
    end
    if primary then
        local pearl = GetVehicleExtraColours(veh)
        local flipId = 100000 + id * 1000 + pearl
        if FlipPaint[flipId] then return { kind = 'flip', id = flipId } end
    end
    return { kind = PaintGroup[id] or 'metallic', id = id }
end

local function current(veh, key)
    local t = tonumber(key:match('^mod:(%d+)$'))
    if t then return GetVehicleMod(veh, t) end
    local n = tonumber(key:match('^extra:(%d+)$'))
    if n then return IsVehicleExtraTurnedOn(veh, n) end
    if key == 'turbo' then return IsToggleModOn(veh, 18) end
    if key == 'paint:primary' then return paintOf(veh, true) end
    if key == 'paint:secondary' then return paintOf(veh, false) end
    local pearl, wheel = GetVehicleExtraColours(veh)
    if key == 'pearl' then return pearl end
    if key == 'wheelColor' then return wheel end
    if key == 'interior' then return GetVehicleInteriorColour(veh) end
    if key == 'dashboard' then return GetVehicleDashboardColour(veh) end
    if key == 'wheelType' then return GetVehicleWheelType(veh) end
    if key == 'customTires' then return GetVehicleModVariation(veh, 23) end
    if key == 'tyreSmoke' then return { GetVehicleTyreSmokeColor(veh) } end
    if key == 'bulletproof' then return not GetVehicleTyresCanBurst(veh) end
    if key == 'drift' then return GetDriftTyresEnabled(veh) end
    if key == 'xenon' then return IsToggleModOn(veh, 22) end
    if key == 'xenonColor' then return GetVehicleXenonLightsColour(veh) end
    if key == 'neon' then return { IsVehicleNeonLightEnabled(veh, 0), IsVehicleNeonLightEnabled(veh, 1), IsVehicleNeonLightEnabled(veh, 2), IsVehicleNeonLightEnabled(veh, 3) } end
    if key == 'neonColor' then return { GetVehicleNeonLightsColour(veh) } end
    if key == 'tint' then return GetVehicleWindowTint(veh) end
    if key == 'plate' then return GetVehicleNumberPlateTextIndex(veh) end
    if key == 'livery' then return GetVehicleLivery(veh) end
end

local function setPaint(veh, primary, v)
    local p, s = GetVehicleColours(veh)
    if v.kind == 'custom' then
        local c = rgb(v.rgb or {})
        if primary then SetVehicleCustomPrimaryColour(veh, c[1], c[2], c[3]) else SetVehicleCustomSecondaryColour(veh, c[1], c[2], c[3]) end
        return
    end
    if primary then ClearVehicleCustomPrimaryColour(veh) else ClearVehicleCustomSecondaryColour(veh) end
    local id = tonumber(v.id) or 0
    local flip = FlipPaint[id]
    if flip then
        -- base colour on the primary, contrasting pearlescent coat over the whole car
        local _, wheel = GetVehicleExtraColours(veh)
        if primary then SetVehicleColours(veh, flip.base, s) else SetVehicleColours(veh, p, flip.base) end
        SetVehicleExtraColours(veh, flip.pearl, wheel)
        return
    end
    if primary then SetVehicleColours(veh, id, s) else SetVehicleColours(veh, p, id) end
end

local function apply(veh, key, v)
    SetVehicleModKit(veh, 0)
    local t = tonumber(key:match('^mod:(%d+)$'))
    if t then SetVehicleMod(veh, t, tonumber(v) or -1, GetVehicleModVariation(veh, 23)) return end
    local n = tonumber(key:match('^extra:(%d+)$'))
    if n then SetVehicleExtra(veh, n, not v) return end
    local pearl, wheel = GetVehicleExtraColours(veh)
    if key == 'turbo' then ToggleVehicleMod(veh, 18, v and true or false)
    elseif key == 'paint:primary' then setPaint(veh, true, v)
    elseif key == 'paint:secondary' then setPaint(veh, false, v)
    elseif key == 'pearl' then SetVehicleExtraColours(veh, tonumber(v) or 0, wheel)
    elseif key == 'wheelColor' then SetVehicleExtraColours(veh, pearl, tonumber(v) or 0)
    elseif key == 'interior' then SetVehicleInteriorColour(veh, tonumber(v) or 0)
    elseif key == 'dashboard' then SetVehicleDashboardColour(veh, tonumber(v) or 0)
    elseif key == 'wheelType' then
        SetVehicleWheelType(veh, tonumber(v) or 0)
        SetVehicleMod(veh, 23, -1, false)
    elseif key == 'customTires' then SetVehicleMod(veh, 23, GetVehicleMod(veh, 23), v and true or false)
    elseif key == 'tyreSmoke' then
        local c = rgb(v)
        ToggleVehicleMod(veh, 20, true)
        SetVehicleTyreSmokeColor(veh, c[1], c[2], c[3])
    elseif key == 'bulletproof' then SetVehicleTyresCanBurst(veh, not v)
    elseif key == 'drift' then SetDriftTyresEnabled(veh, v and true or false)
    elseif key == 'xenon' then ToggleVehicleMod(veh, 22, v and true or false)
    elseif key == 'xenonColor' then
        ToggleVehicleMod(veh, 22, true)
        SetVehicleXenonLightsColour(veh, tonumber(v) or 255)
    elseif key == 'neon' then
        for i = 1, 4 do SetVehicleNeonLightEnabled(veh, i - 1, v[i] and true or false) end
    elseif key == 'neonColor' then local c = rgb(v) SetVehicleNeonLightsColour(veh, c[1], c[2], c[3])
    elseif key == 'tint' then SetVehicleWindowTint(veh, tonumber(v) or 0)
    elseif key == 'plate' then SetVehicleNumberPlateTextIndex(veh, tonumber(v) or 0)
    elseif key == 'livery' then SetVehicleLivery(veh, tonumber(v) or 0)
    end
end

local function same(a, b)
    if type(a) ~= type(b) then
        if type(a) == 'number' and type(b) == 'string' then return a == tonumber(b) end
        return false
    end
    if type(a) ~= 'table' then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

---------------------------------------------------------------------------
-- Menu contents built from what this vehicle supports
---------------------------------------------------------------------------
local function priced(key, value) return PriceOf(key, value, GetVehicleClass(C.veh)) end

local function listOf(pairs_, key)
    local out = {}
    for _, p in ipairs(pairs_) do out[#out + 1] = { value = p[1], label = p[2], color = p[3], price = priced(key, p[1]) } end
    return out
end

local function modOptions(veh, t, key)
    local opts = { { value = -1, label = 'Stock', price = priced(key, -1) } }
    for i = 0, GetNumVehicleMods(veh, t) - 1 do
        opts[#opts + 1] = { value = i, label = modLabel(veh, t, i), price = priced(key, i) }
    end
    return opts
end

local function onOff(key, offLabel, onLabel)
    return { { value = false, label = offLabel or 'Off', price = priced(key, false) }, { value = true, label = onLabel or 'On', price = priced(key, true) } }
end

local function rimOptions(veh)
    return modOptions(veh, 23, 'mod:23')
end

local function buildMenu(veh)
    local cats = {}
    local function add(cat, item)
        item.current = current(veh, item.key)
        cat.items[#cat.items + 1] = item
    end

    -- Performance
    local perf = { id = 'performance', label = 'Performance', camera = 'front', items = {}, locked = not C.data.performance }
    for _, m in ipairs(PerformanceMods) do
        local count = GetNumVehicleMods(veh, m.type)
        if count > 0 then
            local key = 'mod:' .. m.type
            local opts = { { value = -1, label = 'Stock', price = 0 } }
            for i = 0, count - 1 do opts[#opts + 1] = { value = i, label = ('Level %d'):format(i + 1), price = priced(key, i) } end
            add(perf, { key = key, label = m.label, type = 'list', options = opts })
        end
    end
    add(perf, { key = 'turbo', label = 'Turbo', type = 'list', options = onOff('turbo', 'None', 'Turbo Tuning') })
    cats[#cats + 1] = perf

    -- Paint
    local paintGroups, secondaryGroups = {}, {}
    local groupLabels = { metallic = 'Metallic', matte = 'Matte', metals = 'Metals', flip = 'Pearl Flip', chameleon = 'Chameleon' }
    for _, g in ipairs({ 'metallic', 'matte', 'metals', 'flip', 'chameleon' }) do
        if g ~= 'chameleon' or ChameleonPackInstalled then
            local list = {}
            for _, p in ipairs(Paints[g]) do list[#list + 1] = { id = p[1], label = p[2], hex = p[3], hex2 = p[4] } end
            local group = { id = g, label = groupLabels[g], colors = list, price = priced('paint:primary', { kind = g }) }
            paintGroups[#paintGroups + 1] = group
            if g ~= 'flip' then secondaryGroups[#secondaryGroups + 1] = group end
        end
    end
    local customPrice = priced('paint:primary', { kind = 'custom' })
    local metallic = {}
    for _, p in ipairs(Paints.metallic) do metallic[#metallic + 1] = { id = p[1], label = p[2], hex = p[3] } end
    local paint = { id = 'paint', label = 'Paint', camera = 'side', items = {} }
    add(paint, { key = 'paint:primary', label = 'Primary colour', type = 'paint', groups = paintGroups, customPrice = customPrice })
    add(paint, { key = 'paint:secondary', label = 'Secondary colour', type = 'paint', groups = secondaryGroups, customPrice = customPrice })
    add(paint, { key = 'pearl', label = 'Pearlescent', type = 'swatch', colors = metallic, price = priced('pearl', 0) })
    add(paint, { key = 'wheelColor', label = 'Wheel colour', type = 'swatch', colors = metallic, price = priced('wheelColor', 0), camera = 'wheel' })
    add(paint, { key = 'interior', label = 'Interior trim', type = 'swatch', colors = metallic, price = priced('interior', 0), camera = 'inside' })
    add(paint, { key = 'dashboard', label = 'Dashboard', type = 'swatch', colors = metallic, price = priced('dashboard', 0), camera = 'inside' })
    cats[#cats + 1] = paint

    -- Body
    local body = { id = 'body', label = 'Body', camera = 'side', items = {} }
    for _, m in ipairs(BodyMods) do
        if GetNumVehicleMods(veh, m[1]) > 0 then
            local key = 'mod:' .. m[1]
            add(body, { key = key, label = m[2], type = 'list', options = modOptions(veh, m[1], key) })
        end
    end
    if #body.items > 0 then cats[#cats + 1] = body end

    -- Wheels
    local wheels = { id = 'wheels', label = 'Wheels', camera = 'wheel', items = {} }
    local isBike = GetVehicleClass(veh) == 8
    local types = {}
    for _, w in ipairs(WheelTypes) do
        if (w[1] == 6) == isBike then types[#types + 1] = { value = w[1], label = w[2], price = 0 } end
    end
    add(wheels, { key = 'wheelType', label = 'Wheel type', type = 'list', options = types, refresh = 'mod:23' })
    add(wheels, { key = 'mod:23', label = 'Rims', type = 'list', options = rimOptions(veh) })
    add(wheels, { key = 'customTires', label = 'Tyres', type = 'list', options = onOff('customTires', 'Stock', 'Custom') })
    add(wheels, { key = 'tyreSmoke', label = 'Tyre smoke', type = 'rgb', price = priced('tyreSmoke', 0) })
    add(wheels, { key = 'bulletproof', label = 'Bulletproof tyres', type = 'list', options = onOff('bulletproof') })
    add(wheels, { key = 'drift', label = 'Drift tyres', type = 'list', options = onOff('drift') })
    cats[#cats + 1] = wheels

    -- Lights
    local lights = { id = 'lights', label = 'Lights', camera = 'front', items = {} }
    add(lights, { key = 'xenon', label = 'Xenon headlights', type = 'list', options = onOff('xenon', 'Stock', 'Xenon') })
    add(lights, { key = 'xenonColor', label = 'Xenon colour', type = 'list', options = listOf(XenonColors, 'xenonColor') })
    add(lights, { key = 'neon', label = 'Neon kit', type = 'neon', price = Prices.neonSide })
    add(lights, { key = 'neonColor', label = 'Neon colour', type = 'rgb', price = priced('neonColor', 0) })
    cats[#cats + 1] = lights

    -- Extras
    local extras = { id = 'extras', label = 'Extras', camera = 'rear', items = {} }
    add(extras, { key = 'tint', label = 'Window tint', type = 'list', options = listOf(WindowTints, 'tint') })
    add(extras, { key = 'plate', label = 'Plate style', type = 'list', options = listOf(PlateStyles, 'plate') })
    if GetNumVehicleMods(veh, 14) > 0 then add(extras, { key = 'mod:14', label = 'Horn', type = 'list', options = modOptions(veh, 14, 'mod:14') }) end
    local liveries = GetVehicleLiveryCount(veh)
    if liveries and liveries > 0 then
        local opts = {}
        for i = 0, liveries - 1 do
            local name = GetLabelText(GetLiveryName(veh, i) or '')
            opts[#opts + 1] = { value = i, label = (name ~= 'NULL' and name ~= '') and name or ('Livery %d'):format(i + 1), price = priced('livery', i) }
        end
        add(extras, { key = 'livery', label = 'Livery', type = 'list', options = opts })
    end
    for i = 0, 14 do
        if DoesExtraExist(veh, i) then
            add(extras, { key = 'extra:' .. i, label = ('Extra %d'):format(i), type = 'list', options = onOff('extra:' .. i, 'Off', 'On') })
        end
    end
    cats[#cats + 1] = extras
    return cats
end

---------------------------------------------------------------------------
-- Camera
---------------------------------------------------------------------------
local PRESETS = {
    side = { angle = 90.0, pitch = 12.0, dist = 6.0 },
    front = { angle = 0.0, pitch = 14.0, dist = 5.5, door = 4 },
    rear = { angle = 180.0, pitch = 14.0, dist = 5.5 },
    wheel = { angle = 60.0, pitch = 2.0, dist = 3.6 },
    inside = { inside = true },
}

local function updateCamera()
    if not C or not C.cam then return end
    local veh = C.veh
    if C.inside then
        local pos = GetOffsetFromEntityInWorldCoords(veh, 0.0, 0.25, 0.65)
        SetCamCoord(C.cam, pos.x, pos.y, pos.z)
        local look = GetOffsetFromEntityInWorldCoords(veh, 0.0, 1.5, 0.45)
        PointCamAtCoord(C.cam, look.x, look.y, look.z)
        return
    end
    local h = math.rad(GetEntityHeading(veh) + C.angle)
    local p = math.rad(C.pitch)
    local c = GetEntityCoords(veh)
    local pos = vector3(c.x - math.sin(h) * math.cos(p) * C.dist, c.y + math.cos(h) * math.cos(p) * C.dist, c.z + 0.4 + math.sin(p) * C.dist)
    SetCamCoord(C.cam, pos.x, pos.y, pos.z)
    PointCamAtCoord(C.cam, c.x, c.y, c.z + 0.3)
end

local function preset(name)
    if not C then return end
    local pr = PRESETS[name] or PRESETS.side
    if C.door then SetVehicleDoorShut(C.veh, C.door, false) C.door = nil end
    C.inside = pr.inside or false
    if not pr.inside then C.angle, C.pitch, C.dist = pr.angle, pr.pitch, pr.dist end
    if pr.door then SetVehicleDoorOpen(C.veh, pr.door, false, false) C.door = pr.door end
    updateCamera()
end

---------------------------------------------------------------------------
-- Open / close
---------------------------------------------------------------------------
local function summary()
    local lines, total = {}, 0
    local class = GetVehicleClass(C.veh)
    for key, v in pairs(C.cart) do
        local price = PriceOf(key, v, class)
        lines[#lines + 1] = { key = key, label = C.labels[key] or key, price = price }
        total = total + price
    end
    table.sort(lines, function(a, b) return a.label < b.label end)
    return { lines = lines, total = total, pay = math.floor(total * (C.data.markup or 1.0)) }
end

local function close(revert)
    if not C then return end
    local s = C
    C = nil
    if revert and s.props and DoesEntityExist(s.veh) then exports['hmrp-garage']:SetVehicleProperties(s.veh, s.props) end
    if s.door and DoesEntityExist(s.veh) then SetVehicleDoorShut(s.veh, s.door, false) end
    if DoesEntityExist(s.veh) then SetVehicleLights(s.veh, 0) FreezeEntityPosition(s.veh, false) end
    RenderScriptCams(false, true, 400, true, true)
    if s.cam then DestroyCam(s.cam, false) end
    CloseUi()
end

function OpenCustoms(veh)
    if UiView or C then return end
    if not NetworkGetEntityIsNetworked(veh) then return Notify('This vehicle cannot be customised', 'error') end
    if GetResourceState('hmrp-garage') ~= 'started' then return Notify('Customisation needs hmrp-garage running', 'error') end
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:customsOpen', NetworkGetNetworkIdFromEntity(veh))
        if not data then return Notify(err or 'Unavailable', 'error') end
        if not RequestControl(veh, 3000) then return Notify('Someone else is controlling this vehicle', 'error') end
        SetVehicleModKit(veh, 0)
        FreezeEntityPosition(veh, true)
        C = {
            veh = veh, netId = NetworkGetNetworkIdFromEntity(veh), data = data,
            props = garageProps(veh), orig = {}, cart = {}, labels = {},
            angle = 90.0, pitch = 12.0, dist = 6.0,
        }
        local c = GetEntityCoords(veh)
        C.cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', c.x, c.y, c.z + 2.0, 0.0, 0.0, 0.0, 55.0, false, 0)
        SetCamActive(C.cam, true)
        RenderScriptCams(true, true, 500, true, true)
        preset('side')
        local name = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
        OpenUi('customs', {
            mode = data.mode, shop = data.shop, markup = data.markup, cash = data.cash, bank = data.bank,
            customers = data.customers, balance = data.balance, partsCost = data.partsCost,
            vehicle = name ~= 'NULL' and name or GetDisplayNameFromVehicleModel(GetEntityModel(veh)),
            plate = GetVehicleNumberPlateText(veh),
            categories = buildMenu(veh),
        })
    end)
end

AddEventHandler('hmrp-mechanic:client:uiClosed', function(view)
    if view == 'customs' and C then close(true) end
end)

-- keep the camera following (and the player out of the shot)
CreateThread(function()
    while true do
        if C and C.cam then
            updateCamera()
            if C.lights then SetVehicleLights(C.veh, 2) end
            Wait(0)
        else
            Wait(300)
        end
    end
end)

RegisterNUICallback('customsCamera', function(d, cb)
    if C then
        if d.preset then preset(d.preset) C.lights = d.preset == 'front' or d.lights end
        if d.dx then C.angle = (C.angle - d.dx * 0.4) % 360 end
        if d.dy then C.pitch = math.max(-5.0, math.min(60.0, C.pitch + d.dy * 0.2)) end
        if d.zoom then C.dist = math.max(2.5, math.min(10.0, C.dist + d.zoom * 0.004)) end
        if d.lights ~= nil then C.lights = d.lights end
    end
    cb('ok')
end)

RegisterNUICallback('customsPreview', function(d, cb)
    if not C or type(d.key) ~= 'string' then return cb({}) end
    local key, value = d.key, d.value
    if C.orig[key] == nil then C.orig[key] = current(C.veh, key) end
    apply(C.veh, key, value)
    if same(C.orig[key], value) then C.cart[key] = nil else C.cart[key] = value end
    C.labels[key] = d.label or key
    -- changing wheel type resets the rims: send the new list
    local extra = nil
    if key == 'wheelType' then
        C.orig['mod:23'] = C.orig['mod:23'] or current(C.veh, 'mod:23')
        C.cart['mod:23'] = nil
        extra = { key = 'mod:23', options = rimOptions(C.veh), current = -1 }
    end
    cb({ summary = summary(), refresh = extra })
end)

RegisterNUICallback('customsFinish', function(d, cb)
    CreateThread(function()
        if not C then return cb({ ok = false }) end
        local props = garageProps(C.veh)
        local ok, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:customsFinish', C.netId, C.cart, props, d.payment or {}, GetVehicleClass(C.veh))
        if ok then
            C.props = props        -- keep the new look on close
            Notify(msg or 'Done', 'success')
            cb({ ok = true })
            close(false)
        else
            cb({ ok = false, error = msg or 'Failed' })
        end
    end)
end)

RegisterNUICallback('customsCancel', function(_, cb) close(true) cb('ok') end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and C then close(true) end
end)
