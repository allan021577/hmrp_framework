-- Applying skins to peds.

local COLOR_TYPE = {}
for _, o in ipairs(Skin.Overlays) do COLOR_TYPE[o.id] = o.colorType end

function LoadModel(model)
    local hash = type(model) == 'string' and joaat(model) or model
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > timeout then return nil end
        Wait(10)
    end
    return hash
end

function ApplyHeadBlend(ped, hb)
    SetPedHeadBlendData(ped, hb.shapeFirst, hb.shapeSecond, 0, hb.skinFirst, hb.skinSecond, 0, hb.shapeMix + 0.0, hb.skinMix + 0.0, 0.0, false)
end

function ApplyOverlay(ped, o)
    SetPedHeadOverlay(ped, o.id, o.index, o.opacity + 0.0)
    local ct = COLOR_TYPE[o.id]
    if ct and ct > 0 then SetPedHeadOverlayColor(ped, o.id, ct, o.color, o.secondColor) end
end

function ApplyComponent(ped, c)
    SetPedComponentVariation(ped, c.id, c.drawable, c.texture, 0)
end

function ApplyProp(ped, p)
    if p.drawable < 0 then
        ClearPedProp(ped, p.id)
    else
        SetPedPropIndex(ped, p.id, p.drawable, p.texture, true)
    end
end

function ApplyHair(ped, hair)
    SetPedComponentVariation(ped, 2, hair.style, hair.texture, 0)
    SetPedHairColor(ped, hair.color, hair.highlight)
end

--- Applies everything except the model.
function ApplySkinToPed(ped, skin)
    if not skin or not DoesEntityExist(ped) then return end
    ApplyHeadBlend(ped, skin.headBlend)
    for i, v in ipairs(skin.faceFeatures) do SetPedFaceFeature(ped, i - 1, v + 0.0) end
    ApplyHair(ped, skin.hair)
    SetPedEyeColor(ped, skin.eyeColor)
    for _, o in ipairs(skin.overlays) do ApplyOverlay(ped, o) end
    for _, c in ipairs(skin.components) do ApplyComponent(ped, c) end
    for _, p in ipairs(skin.props) do ApplyProp(ped, p) end
end

--- Applies the skin to the local player, switching model if needed (keeps health/armor).
function ApplySkinToPlayer(skin)
    if not skin then return end
    local ped = PlayerPedId()
    local hash = joaat(skin.model)
    if GetEntityModel(ped) ~= hash then
        local health, armor = GetEntityHealth(ped), GetPedArmour(ped)
        if LoadModel(hash) then
            SetPlayerModel(PlayerId(), hash)
            SetModelAsNoLongerNeeded(hash)
            ped = PlayerPedId()
            SetPedDefaultComponentVariation(ped)
            SetEntityMaxHealth(ped, 200)
            SetEntityHealth(ped, math.max(101, health))
            SetPedArmour(ped, armor)
        end
    end
    ApplySkinToPed(ped, skin)
end

--- A sensible starting skin built from the ped's current (default) clothing.
function DefaultSkin(ped, model)
    local female = model == Skin.Models[2]
    local base = {
        model = model,
        headBlend = female
            and { shapeFirst = 21, shapeSecond = 0, skinFirst = 21, skinSecond = 0, shapeMix = 0.0, skinMix = 0.5 }
            or { shapeFirst = 0, shapeSecond = 21, skinFirst = 0, skinSecond = 21, shapeMix = 0.0, skinMix = 0.5 },
        hair = { style = GetPedDrawableVariation(ped, 2), texture = 0, color = 0, highlight = 0 },
        components = {},
        props = {},
    }
    for _, def in ipairs(Skin.Components) do
        base.components[#base.components + 1] = { id = def.id, drawable = GetPedDrawableVariation(ped, def.id), texture = GetPedTextureVariation(ped, def.id) }
    end
    for _, def in ipairs(Skin.Props) do
        base.props[#base.props + 1] = { id = def.id, drawable = -1, texture = 0 }
    end
    return Skin.Sanitize(base)
end
