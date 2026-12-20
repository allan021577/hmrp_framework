-- The appearance editor: builds the UI schema, applies live changes, camera.

LastSkin = nil          -- the saved skin of the current character
local state = nil       -- skin being edited
local mode = nil        -- 'creation' | 'admin' | 'clothing' | 'barber' | 'wardrobe'
local cam = nil
local baseHeading = 0.0
EditorOpen = false

local TABS_BY_MODE = {
    creation = { 'heritage', 'face', 'barber', 'clothing', 'props' },
    admin = { 'heritage', 'face', 'barber', 'clothing', 'props', 'outfits' },
    clothing = { 'clothing', 'props', 'outfits' },
    barber = { 'barber' },
    wardrobe = { 'outfits' },
}

local TAB_LABELS = {
    heritage = 'Heritage', face = 'Face', barber = 'Hair & makeup', clothing = 'Clothing', props = 'Accessories', outfits = 'Outfits',
}

local TAB_CAMERA = { heritage = 'head', face = 'head', barber = 'head', clothing = 'body', props = 'body', outfits = 'body' }

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function deepCopy(t)
    if type(t) ~= 'table' then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = deepCopy(v) end
    return o
end

local function findById(list, id)
    for _, e in ipairs(list) do if e.id == id then return e end end
end

local function index(key, label, min, max, value)
    return { key = key, label = label, type = 'index', min = min, max = math.max(min, max), value = value }
end

local function slider(key, label, min, max, step, value)
    return { key = key, label = label, type = 'slider', min = min, max = max, step = step, value = value }
end

local function overlayControls(ped, o, def)
    local count = GetPedHeadOverlayNum(def.id)
    local controls = {
        index(('ov.%d.index'):format(def.id), def.label, -1, count - 1, o.index == 255 and -1 or o.index),
        slider(('ov.%d.opacity'):format(def.id), 'Opacity', 0.0, 1.0, 0.05, o.opacity),
    }
    if def.colorType > 0 then
        local colors = def.colorType == 1 and GetNumHairColors() or GetNumMakeupColors()
        controls[#controls + 1] = index(('ov.%d.color'):format(def.id), 'Colour', 0, colors - 1, o.color)
    end
    return controls
end

---------------------------------------------------------------------------
-- Schema for the UI
---------------------------------------------------------------------------
local function buildTab(tab, ped)
    local sections = {}
    if tab == 'heritage' then
        local hb = state.headBlend
        sections[#sections + 1] = { label = 'Parents', controls = {
            index('hb.shapeFirst', 'Parent 1 face', 0, 45, hb.shapeFirst),
            index('hb.shapeSecond', 'Parent 2 face', 0, 45, hb.shapeSecond),
            slider('hb.shapeMix', 'Face resemblance', 0.0, 1.0, 0.05, hb.shapeMix),
            index('hb.skinFirst', 'Parent 1 skin', 0, 45, hb.skinFirst),
            index('hb.skinSecond', 'Parent 2 skin', 0, 45, hb.skinSecond),
            slider('hb.skinMix', 'Skin tone mix', 0.0, 1.0, 0.05, hb.skinMix),
        } }
        local skin = {}
        for _, def in ipairs(Skin.Overlays) do
            if def.group == 'skin' then
                for _, c in ipairs(overlayControls(ped, findById(state.overlays, def.id), def)) do skin[#skin + 1] = c end
            end
        end
        sections[#sections + 1] = { label = 'Skin details', controls = skin }

    elseif tab == 'face' then
        local controls = {}
        for i, label in ipairs(Skin.FaceFeatures) do
            controls[#controls + 1] = slider('ff.' .. i, label, -1.0, 1.0, 0.05, state.faceFeatures[i])
        end
        sections[#sections + 1] = { label = 'Face shape', controls = controls }

    elseif tab == 'barber' then
        local h = state.hair
        sections[#sections + 1] = { label = 'Hair', controls = {
            index('hair.style', 'Style', 0, GetNumberOfPedDrawableVariations(ped, 2) - 1, h.style),
            index('hair.texture', 'Variation', 0, GetNumberOfPedTextureVariations(ped, 2, h.style) - 1, h.texture),
            index('hair.color', 'Colour', 0, GetNumHairColors() - 1, h.color),
            index('hair.highlight', 'Highlight', 0, GetNumHairColors() - 1, h.highlight),
            index('eyeColor', 'Eye colour', 0, 31, state.eyeColor),
        } }
        for _, def in ipairs(Skin.Overlays) do
            if def.group == 'barber' then
                sections[#sections + 1] = { label = def.label, controls = overlayControls(ped, findById(state.overlays, def.id), def) }
            end
        end

    elseif tab == 'clothing' then
        for _, def in ipairs(Skin.Components) do
            local c = findById(state.components, def.id)
            sections[#sections + 1] = { label = def.label, controls = {
                index(('c.%d.drawable'):format(def.id), 'Style', 0, GetNumberOfPedDrawableVariations(ped, def.id) - 1, c.drawable),
                index(('c.%d.texture'):format(def.id), 'Colour', 0, GetNumberOfPedTextureVariations(ped, def.id, c.drawable) - 1, c.texture),
            } }
        end

    elseif tab == 'props' then
        for _, def in ipairs(Skin.Props) do
            local p = findById(state.props, def.id)
            local textures = p.drawable >= 0 and GetNumberOfPedPropTextureVariations(ped, def.id, p.drawable) or 1
            sections[#sections + 1] = { label = def.label, controls = {
                index(('p.%d.drawable'):format(def.id), 'Style (-1 = none)', -1, GetNumberOfPedPropDrawableVariations(ped, def.id) - 1, p.drawable),
                index(('p.%d.texture'):format(def.id), 'Colour', 0, textures - 1, p.texture),
            } }
        end
    end
    return { id = tab, label = TAB_LABELS[tab], sections = sections, camera = TAB_CAMERA[tab] }
end

local function buildTabs()
    local ped = PlayerPedId()
    local tabs = {}
    for _, t in ipairs(TABS_BY_MODE[mode]) do tabs[#tabs + 1] = buildTab(t, ped) end
    return tabs
end

---------------------------------------------------------------------------
-- Changes
---------------------------------------------------------------------------
local function setValue(key, value)
    local ped = PlayerPedId()
    value = tonumber(value) or 0
    local a, b, c = key:match('^(%w+)%.?(%w*)%.?(%w*)$')

    if a == 'hb' then
        state.headBlend[b] = value
        ApplyHeadBlend(ped, state.headBlend)
    elseif a == 'ff' then
        state.faceFeatures[tonumber(b)] = value
        SetPedFaceFeature(ped, tonumber(b) - 1, value + 0.0)
    elseif a == 'hair' then
        state.hair[b] = math.floor(value)
        if b == 'style' then state.hair.texture = 0 end
        ApplyHair(ped, state.hair)
    elseif a == 'eyeColor' then
        state.eyeColor = math.floor(value)
        SetPedEyeColor(ped, state.eyeColor)
    elseif a == 'ov' then
        local o = findById(state.overlays, tonumber(b))
        if not o then return end
        if c == 'index' then o.index = value < 0 and 255 or math.floor(value)
        elseif c == 'opacity' then o.opacity = value
        elseif c == 'color' then o.color = math.floor(value) end
        ApplyOverlay(ped, o)
    elseif a == 'c' then
        local comp = findById(state.components, tonumber(b))
        if not comp then return end
        comp[c] = math.floor(value)
        if c == 'drawable' then comp.texture = 0 end
        ApplyComponent(ped, comp)
    elseif a == 'p' then
        local prop = findById(state.props, tonumber(b))
        if not prop then return end
        prop[c] = math.floor(value)
        if c == 'drawable' then prop.texture = 0 end
        ApplyProp(ped, prop)
    end
end

---------------------------------------------------------------------------
-- Camera
---------------------------------------------------------------------------
local CAMERAS = {
    head = { dist = 0.8, z = 0.65, fov = 35.0 },
    body = { dist = 2.4, z = 0.1, fov = 45.0 },
    legs = { dist = 1.6, z = -0.55, fov = 40.0 },
}

local function setCamera(focus)
    local p = CAMERAS[focus] or CAMERAS.body
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local h = math.rad(baseHeading)
    local fwd = vector3(-math.sin(h), math.cos(h), 0.0)
    local camPos = pos + fwd * p.dist + vector3(0.0, 0.0, p.z)
    if not cam then
        cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        RenderScriptCams(true, true, 500, true, true)
    end
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, pos.x, pos.y, pos.z + p.z)
    SetCamFov(cam, p.fov)
end

local function destroyCamera()
    if cam then
        RenderScriptCams(false, true, 500, true, true)
        DestroyCam(cam, false)
        cam = nil
    end
end

---------------------------------------------------------------------------
-- Open / close
---------------------------------------------------------------------------
function OpenEditor(editorMode)
    if EditorOpen or not TABS_BY_MODE[editorMode] then return end
    local ped = PlayerPedId()
    if editorMode ~= 'creation' and editorMode ~= 'admin' and not LastSkin then return end

    mode = editorMode
    local model = GetEntityModel(ped) == joaat(Skin.Models[2]) and Skin.Models[2] or Skin.Models[1]
    state = deepCopy(LastSkin) or DefaultSkin(ped, model)
    if editorMode == 'creation' then ApplySkinToPed(ped, state) end

    EditorOpen = true
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, true)
    baseHeading = GetEntityHeading(ped)
    local tabs = buildTabs()
    setCamera(tabs[1].camera)
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        mode = mode,
        tabs = tabs,
        price = Config.Prices[mode] or 0,
        canCancel = mode ~= 'creation',
    })
    TriggerEvent('hmrp-appearance:client:editorOpened', mode)
end

local function closeEditor()
    EditorOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    destroyCamera()
    local ped = PlayerPedId()
    SetEntityHeading(ped, baseHeading)
    FreezeEntityPosition(ped, false)
    TriggerServerEvent('hmrp-appearance:server:editorClosed')
    TriggerEvent('hmrp-appearance:client:editorClosed', mode)
    state, mode = nil, nil
end

function ForceCloseEditor()
    if not EditorOpen then return end
    if LastSkin then ApplySkinToPlayer(LastSkin) end
    closeEditor()
end

---------------------------------------------------------------------------
-- NUI callbacks
---------------------------------------------------------------------------
RegisterNUICallback('change', function(data, cb)
    if not EditorOpen then return cb({}) end
    setValue(tostring(data.key), data.value)
    cb({ tabs = buildTabs() })
end)

RegisterNUICallback('camera', function(data, cb)
    if EditorOpen then setCamera(data.focus) end
    cb('ok')
end)

RegisterNUICallback('rotate', function(data, cb)
    if EditorOpen then
        local ped = PlayerPedId()
        SetEntityHeading(ped, GetEntityHeading(ped) + (tonumber(data.amount) or 0.0))
    end
    cb('ok')
end)

RegisterNUICallback('save', function(_, cb)
    if not EditorOpen or mode == 'wardrobe' then return cb({ ok = false }) end
    local ok, msg, skin = HMRP.Functions.AwaitCallback('hmrp-appearance:server:save', state, mode)
    if ok then
        LastSkin = skin
        ApplySkinToPlayer(skin)
        HMRP.Functions.Notify(msg, 'success')
        closeEditor()
    end
    cb({ ok = ok, message = msg })
end)

RegisterNUICallback('cancel', function(_, cb)
    cb('ok')
    if not EditorOpen or mode == 'creation' then return end
    ForceCloseEditor()
end)

-- Outfits ---------------------------------------------------------------------
RegisterNUICallback('outfits', function(_, cb)
    cb(HMRP.Functions.AwaitCallback('hmrp-appearance:server:getOutfits') or {})
end)

RegisterNUICallback('saveOutfit', function(data, cb)
    local ok, msg = HMRP.Functions.AwaitCallback('hmrp-appearance:server:saveOutfit', data.name)
    cb({ ok = ok, message = msg, outfits = HMRP.Functions.AwaitCallback('hmrp-appearance:server:getOutfits') or {} })
end)

RegisterNUICallback('deleteOutfit', function(data, cb)
    HMRP.Functions.AwaitCallback('hmrp-appearance:server:deleteOutfit', data.id)
    cb({ ok = true, outfits = HMRP.Functions.AwaitCallback('hmrp-appearance:server:getOutfits') or {} })
end)

RegisterNUICallback('wearOutfit', function(data, cb)
    local ok, msg, skin = HMRP.Functions.AwaitCallback('hmrp-appearance:server:wearOutfit', data.id)
    if ok and skin then
        LastSkin = skin
        state = deepCopy(skin)
        ApplySkinToPlayer(skin)
    end
    cb({ ok = ok, message = msg, tabs = EditorOpen and buildTabs() or nil })
end)
