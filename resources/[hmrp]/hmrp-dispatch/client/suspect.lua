-- What a witness would tell dispatch about the suspect: gender, what they look like,
-- what they are armed with, their vehicle, where and which way they went.

local WEAPON_GROUPS = {      -- weapon group hash (unsigned) -> what a witness says
    [416676503] = 'a handgun', [3337201093] = 'a submachine gun', [970310034] = 'a rifle',
    [1159398588] = 'a machine gun', [860033945] = 'a shotgun', [3082541095] = 'a sniper rifle',
    [2725924767] = 'a heavy weapon', [3566412244] = 'a melee weapon', [1548507267] = 'explosives',
}

local CLASSES = {
    [0] = 'compact', [1] = 'sedan', [2] = 'SUV', [3] = 'coupe', [4] = 'muscle car', [5] = 'sports classic',
    [6] = 'sports car', [7] = 'supercar', [8] = 'motorcycle', [9] = 'off-road vehicle', [10] = 'industrial vehicle',
    [11] = 'utility vehicle', [12] = 'van', [13] = 'bicycle', [14] = 'boat', [15] = 'helicopter', [16] = 'plane',
    [17] = 'service vehicle', [18] = 'emergency vehicle', [19] = 'military vehicle', [20] = 'truck', [21] = 'train',
}

local COMPASS = { 'north', 'north-west', 'west', 'south-west', 'south', 'south-east', 'east', 'north-east' }

local MALE, FEMALE = `mp_m_freemode_01`, `mp_f_freemode_01`

function GenderOf(ped)
    local model = GetEntityModel(ped)
    if model == MALE then return 'Male' end
    if model == FEMALE then return 'Female' end
    return IsPedMale(ped) and 'Male' or 'Female'
end

local function describeLook(ped)
    local d = {}
    local freemode = GetEntityModel(ped) == MALE or GetEntityModel(ped) == FEMALE
    if GetPedDrawableVariation(ped, 1) > 0 then d[#d + 1] = 'Face covered (mask)' end
    if GetPedPropIndex(ped, 0) ~= -1 then d[#d + 1] = 'Wearing a hat or helmet' end
    if GetPedPropIndex(ped, 1) ~= -1 then d[#d + 1] = 'Wearing glasses' end
    if freemode then
        local male = GetEntityModel(ped) == MALE
        if male and GetPedDrawableVariation(ped, 2) == 0 and GetPedPropIndex(ped, 0) == -1 then d[#d + 1] = 'Bald' end
        if male and GetPedDrawableVariation(ped, 11) == 15 then d[#d + 1] = 'Shirtless' end
        if GetPedDrawableVariation(ped, 9) > 0 then d[#d + 1] = 'Wearing a vest' end
        if GetPedDrawableVariation(ped, 5) > 0 then d[#d + 1] = 'Carrying a bag' end
    end
    if GetPedArmour(ped) > 0 and not d[1] then d[#d + 1] = 'Possibly wearing body armour' end
    if IsPedInAnyVehicle(ped, false) then d[#d + 1] = 'In a vehicle'
    elseif GetEntitySpeed(ped) > 4.0 then d[#d + 1] = 'Running'
    else d[#d + 1] = 'On foot' end
    return d
end

local function weaponOf(ped)
    if not Config.Suspect.describeWeapon then return nil end
    local w = GetSelectedPedWeapon(ped)
    if w == `WEAPON_UNARMED` or w == 0 then return nil end
    return WEAPON_GROUPS[GetWeapontypeGroup(w) & 0xFFFFFFFF]
end

local function plateText(veh)
    local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if plate == '' then return nil end
    local roll = math.random(100)
    if roll <= Config.Suspect.plateChance then return plate end
    if roll <= Config.Suspect.plateChance + Config.Suspect.partialPlateChance then
        local keep = math.min(#plate, math.random(2, 4))
        local fromStart = math.random() < 0.5
        local partial = fromStart and (plate:sub(1, keep) .. ('*'):rep(#plate - keep)) or (('*'):rep(#plate - keep) .. plate:sub(-keep))
        return partial
    end
    return nil
end

function DescribeVehicle(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return nil end
    local model = GetEntityModel(veh)
    local display = GetDisplayNameFromVehicleModel(model)
    local name = GetLabelText(display)
    if not name or name == 'NULL' then name = display:sub(1, 1) .. display:sub(2):lower() end
    local ok, make = pcall(GetMakeNameFromVehicleModel, model)
    if ok and make and make ~= '' then
        local m = GetLabelText(make)
        if m and m ~= 'NULL' and not name:find(m, 1, true) then name = m .. ' ' .. name end
    end
    local p, s = GetVehicleColours(veh)
    local pc, sc = Config.ColorNames[p] or 'unknown', Config.ColorNames[s] or 'unknown'
    local color = (pc == sc or sc == 'unknown') and pc or (pc .. ' and ' .. sc)
    return { model = name, color = color, plate = plateText(veh), class = CLASSES[GetVehicleClass(veh)] }
end

function StreetAt(c)
    local s1, s2 = GetStreetNameAtCoord(c.x, c.y, c.z)
    local a, b = GetStreetNameFromHashKey(s1), s2 ~= 0 and GetStreetNameFromHashKey(s2) or ''
    if b ~= '' and b ~= a then return a .. ' / ' .. b end
    return a
end

local function heading(entity)
    if GetEntitySpeed(entity) < 3.0 then return nil end
    local h = GetEntityHeading(entity)
    return COMPASS[math.floor(((h + 22.5) % 360) / 45) + 1]
end

--- Everything about the local player a witness could report. vehicle: describe this one
--- (the car being broken into) instead of the one they are in.
function BuildSuspect(vehicle)
    local ped = PlayerPedId()
    local veh = vehicle
    if not veh or veh == 0 then
        veh = GetVehiclePedIsIn(ped, false)
        if veh == 0 then veh = nil end
    end
    local pos = GetEntityCoords(ped)
    return {
        gender = GenderOf(ped),
        description = describeLook(ped),
        weapon = weaponOf(ped),
        vehicle = DescribeVehicle(veh),
        street = StreetAt(pos),
        direction = heading(veh or ped),
    }
end

--- Is a local close enough to see or hear what the player is doing?
function HasWitness(range)
    if not Config.RequireWitness then return true end
    local me = PlayerPedId()
    local pos = GetEntityCoords(me)
    range = range or Config.WitnessRange
    for _, ped in ipairs(GetGamePool('CPed')) do
        if ped ~= me and not IsPedAPlayer(ped) and not IsPedDeadOrDying(ped, true) and GetPedType(ped) ~= 28 then
            local d = #(pos - GetEntityCoords(ped))
            if d <= range and (d <= range * 0.4 or HasEntityClearLosToEntity(ped, me, 17)) then return true end
        end
    end
    return false
end

function InQuietZone(pos)
    for _, z in ipairs(Config.QuietZones) do
        if #(pos - z.coords) <= z.radius then return true end
    end
    return false
end
