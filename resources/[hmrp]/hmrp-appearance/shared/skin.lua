-- Skin format shared by client and server.
--
-- skin = {
--   model = 'mp_m_freemode_01' | 'mp_f_freemode_01',
--   headBlend = { shapeFirst, shapeSecond, skinFirst, skinSecond, shapeMix, skinMix },
--   faceFeatures = { 20 floats -1.0..1.0 }            -- index i = feature i-1
--   hair = { style, texture, color, highlight },
--   eyeColor = n,
--   overlays = { { id, index (255 = none), opacity, color, secondColor }, ... }   -- ids 0-12
--   components = { { id, drawable, texture }, ... }   -- ids 1,3,4,5,6,7,8,9,10,11
--   props = { { id, drawable (-1 = none), texture }, ... }  -- ids 0,1,2,6,7
-- }

Skin = {}

Skin.Models = { 'mp_m_freemode_01', 'mp_f_freemode_01' }

Skin.FaceFeatures = {
    'Nose width', 'Nose peak height', 'Nose peak length', 'Nose bone height', 'Nose peak lowering',
    'Nose bone twist', 'Eyebrow height', 'Eyebrow depth', 'Cheekbone height', 'Cheekbone width',
    'Cheek width', 'Eye opening', 'Lip thickness', 'Jaw width', 'Jaw length',
    'Chin height', 'Chin length', 'Chin width', 'Chin hole', 'Neck thickness',
}

-- colorType: 0 = no colour, 1 = hair colours, 2 = makeup colours
Skin.Overlays = {
    { id = 0, label = 'Blemishes', colorType = 0, group = 'skin' },
    { id = 1, label = 'Facial hair', colorType = 1, group = 'barber' },
    { id = 2, label = 'Eyebrows', colorType = 1, group = 'barber' },
    { id = 3, label = 'Ageing', colorType = 0, group = 'skin' },
    { id = 4, label = 'Makeup', colorType = 2, group = 'barber' },
    { id = 5, label = 'Blush', colorType = 2, group = 'barber' },
    { id = 6, label = 'Complexion', colorType = 0, group = 'skin' },
    { id = 7, label = 'Sun damage', colorType = 0, group = 'skin' },
    { id = 8, label = 'Lipstick', colorType = 2, group = 'barber' },
    { id = 9, label = 'Moles & freckles', colorType = 0, group = 'skin' },
    { id = 10, label = 'Chest hair', colorType = 1, group = 'barber' },
    { id = 11, label = 'Body blemishes', colorType = 0, group = 'skin' },
    { id = 12, label = 'More body blemishes', colorType = 0, group = 'skin' },
}

Skin.Components = {
    { id = 1, label = 'Mask' },
    { id = 11, label = 'Top / jacket' },
    { id = 8, label = 'Undershirt' },
    { id = 3, label = 'Arms / gloves' },
    { id = 4, label = 'Pants' },
    { id = 6, label = 'Shoes' },
    { id = 7, label = 'Chains / ties' },
    { id = 5, label = 'Bags' },
    { id = 9, label = 'Body armor' },
    { id = 10, label = 'Decals' },
}

Skin.Props = {
    { id = 0, label = 'Hat' },
    { id = 1, label = 'Glasses' },
    { id = 2, label = 'Earrings' },
    { id = 6, label = 'Watch' },
    { id = 7, label = 'Bracelet' },
}

local function num(v, min, max, default, integer)
    v = tonumber(v)
    if not v or v ~= v then return default end
    if integer then v = math.floor(v) end
    if v < min then v = min elseif v > max then v = max end
    return v
end

local function byId(list, id)
    if type(list) ~= 'table' then return nil end
    for _, e in pairs(list) do
        if type(e) == 'table' and tonumber(e.id) == id then return e end
    end
end

--- Builds a clean skin from untrusted input. Missing parts come from `fallback`.
function Skin.Sanitize(input, fallback)
    input = type(input) == 'table' and input or {}
    fallback = fallback or {}
    local out = {}

    local model = input.model or fallback.model
    out.model = (model == Skin.Models[2]) and Skin.Models[2] or Skin.Models[1]

    local hb = type(input.headBlend) == 'table' and input.headBlend or fallback.headBlend or {}
    out.headBlend = {
        shapeFirst = num(hb.shapeFirst, 0, 45, 0, true),
        shapeSecond = num(hb.shapeSecond, 0, 45, 21, true),
        skinFirst = num(hb.skinFirst, 0, 45, 0, true),
        skinSecond = num(hb.skinSecond, 0, 45, 21, true),
        shapeMix = num(hb.shapeMix, 0.0, 1.0, 0.5),
        skinMix = num(hb.skinMix, 0.0, 1.0, 0.5),
    }

    local ff = type(input.faceFeatures) == 'table' and input.faceFeatures or fallback.faceFeatures or {}
    out.faceFeatures = {}
    for i = 1, 20 do out.faceFeatures[i] = num(ff[i], -1.0, 1.0, 0.0) end

    local hair = type(input.hair) == 'table' and input.hair or fallback.hair or {}
    out.hair = {
        style = num(hair.style, 0, 999, 0, true),
        texture = num(hair.texture, 0, 63, 0, true),
        color = num(hair.color, 0, 63, 0, true),
        highlight = num(hair.highlight, 0, 63, 0, true),
    }

    out.eyeColor = num(input.eyeColor or fallback.eyeColor, 0, 31, 0, true)

    out.overlays = {}
    for _, def in ipairs(Skin.Overlays) do
        local o = byId(input.overlays, def.id) or byId(fallback.overlays, def.id) or {}
        out.overlays[#out.overlays + 1] = {
            id = def.id,
            index = num(o.index, 0, 255, def.id == 2 and 0 or 255, true),
            opacity = num(o.opacity, 0.0, 1.0, 1.0),
            color = num(o.color, 0, 63, 0, true),
            secondColor = num(o.secondColor, 0, 63, 0, true),
        }
    end

    out.components = {}
    for _, def in ipairs(Skin.Components) do
        local c = byId(input.components, def.id) or byId(fallback.components, def.id) or {}
        out.components[#out.components + 1] = {
            id = def.id,
            drawable = num(c.drawable, 0, 999, 0, true),
            texture = num(c.texture, 0, 63, 0, true),
        }
    end

    out.props = {}
    for _, def in ipairs(Skin.Props) do
        local p = byId(input.props, def.id) or byId(fallback.props, def.id) or {}
        out.props[#out.props + 1] = {
            id = def.id,
            drawable = num(p.drawable, -1, 999, -1, true),
            texture = num(p.texture, 0, 63, 0, true),
        }
    end
    return out
end

--- Takes only the parts a store may change: 'clothing' (components/props), 'barber' (hair, makeup, eyes)
function Skin.Merge(current, incoming, mode)
    if mode == 'clothing' then
        return Skin.Sanitize({ model = current.model, components = incoming.components, props = incoming.props }, current)
    elseif mode == 'barber' then
        local merged = Skin.Sanitize({ model = current.model, hair = incoming.hair, eyeColor = incoming.eyeColor }, current)
        for i, def in ipairs(Skin.Overlays) do
            if def.group == 'barber' then
                local o = byId(incoming.overlays, def.id)
                if o then merged.overlays[i] = Skin.Sanitize({ overlays = { o } }).overlays[i] end
            end
        end
        return merged
    end
    return Skin.Sanitize(incoming, current)
end
