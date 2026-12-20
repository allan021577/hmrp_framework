-- Vehicle properties: colours, mods, extras, damage. Saved when a vehicle is
-- stored and put back when it comes out.

local function round(n) return math.floor((n or 0) * 10 + 0.5) / 10 end

function GetVehicleProperties(veh)
    if not DoesEntityExist(veh) then return nil end
    local c1, c2 = GetVehicleColours(veh)
    local pearl, wheelColor = GetVehicleExtraColours(veh)
    local hasCustom1 = GetIsVehiclePrimaryColourCustom(veh)
    local hasCustom2 = GetIsVehicleSecondaryColourCustom(veh)
    local props = {
        model = GetEntityModel(veh),
        plate = GetVehicleNumberPlateText(veh),
        plateIndex = GetVehicleNumberPlateTextIndex(veh),
        color1 = c1, color2 = c2, pearlescent = pearl, wheelColor = wheelColor,
        dashboardColor = GetVehicleDashboardColour(veh),
        interiorColor = GetVehicleInteriorColour(veh),
        wheels = GetVehicleWheelType(veh),
        windowTint = GetVehicleWindowTint(veh),
        xenonColor = GetVehicleXenonLightsColour(veh),
        neonEnabled = { IsVehicleNeonLightEnabled(veh, 0), IsVehicleNeonLightEnabled(veh, 1), IsVehicleNeonLightEnabled(veh, 2), IsVehicleNeonLightEnabled(veh, 3) },
        neonColor = table.pack(GetVehicleNeonLightsColour(veh)),
        tyreSmokeColor = table.pack(GetVehicleTyreSmokeColor(veh)),
        livery = GetVehicleLivery(veh),
        roofLivery = GetVehicleRoofLivery(veh),
        dirtLevel = round(GetVehicleDirtLevel(veh)),
        bodyHealth = round(GetVehicleBodyHealth(veh)),
        engineHealth = round(GetVehicleEngineHealth(veh)),
        tankHealth = round(GetVehiclePetrolTankHealth(veh)),
        fuel = round(Entity(veh).state.fuel or GetVehicleFuelLevel(veh)),
        bulletproofTyres = not GetVehicleTyresCanBurst(veh),
        driftTyres = GetDriftTyresEnabled(veh),
        mods = {}, toggles = {}, extras = {},
    }
    props.neonColor.n = nil
    props.tyreSmokeColor.n = nil
    if hasCustom1 then props.customColor1 = table.pack(GetVehicleCustomPrimaryColour(veh)) props.customColor1.n = nil end
    if hasCustom2 then props.customColor2 = table.pack(GetVehicleCustomSecondaryColour(veh)) props.customColor2.n = nil end

    for i = 0, 49 do
        local m = GetVehicleMod(veh, i)
        if m ~= -1 then props.mods[tostring(i)] = m end
    end
    props.customTires = GetVehicleModVariation(veh, 23)
    for _, i in ipairs({ 17, 18, 19, 20, 21, 22 }) do
        if IsToggleModOn(veh, i) then props.toggles[tostring(i)] = true end
    end
    for i = 0, 20 do
        if DoesExtraExist(veh, i) then props.extras[tostring(i)] = IsVehicleExtraTurnedOn(veh, i) end
    end
    return props
end

function SetVehicleProperties(veh, props)
    if not DoesEntityExist(veh) or type(props) ~= 'table' then return end
    SetVehicleModKit(veh, 0)
    if props.plate then SetVehicleNumberPlateText(veh, props.plate) end
    if props.plateIndex then SetVehicleNumberPlateTextIndex(veh, props.plateIndex) end

    local c1, c2 = GetVehicleColours(veh)
    if props.color1 or props.color2 then SetVehicleColours(veh, props.color1 or c1, props.color2 or c2) end
    if props.customColor1 then SetVehicleCustomPrimaryColour(veh, props.customColor1[1], props.customColor1[2], props.customColor1[3]) end
    if props.customColor2 then SetVehicleCustomSecondaryColour(veh, props.customColor2[1], props.customColor2[2], props.customColor2[3]) end
    if props.pearlescent or props.wheelColor then
        local p, w = GetVehicleExtraColours(veh)
        SetVehicleExtraColours(veh, props.pearlescent or p, props.wheelColor or w)
    end
    if props.dashboardColor then SetVehicleDashboardColour(veh, props.dashboardColor) end
    if props.interiorColor then SetVehicleInteriorColour(veh, props.interiorColor) end
    if props.wheels then SetVehicleWheelType(veh, props.wheels) end
    if props.windowTint then SetVehicleWindowTint(veh, props.windowTint) end

    if props.mods then
        for k, v in pairs(props.mods) do
            local i = tonumber(k)
            if i then SetVehicleMod(veh, i, v, (i == 23 or i == 24) and props.customTires or false) end
        end
    end
    if props.toggles then
        for k, v in pairs(props.toggles) do ToggleVehicleMod(veh, tonumber(k), v and true or false) end
    end
    if props.xenonColor and props.xenonColor ~= 255 then SetVehicleXenonLightsColour(veh, props.xenonColor) end
    if props.neonEnabled then
        for i = 1, 4 do SetVehicleNeonLightEnabled(veh, i - 1, props.neonEnabled[i] and true or false) end
    end
    if props.neonColor and props.neonColor[1] then SetVehicleNeonLightsColour(veh, props.neonColor[1], props.neonColor[2], props.neonColor[3]) end
    if props.tyreSmokeColor and props.tyreSmokeColor[1] then SetVehicleTyreSmokeColor(veh, props.tyreSmokeColor[1], props.tyreSmokeColor[2], props.tyreSmokeColor[3]) end
    if props.extras then
        for k, on in pairs(props.extras) do
            local i = tonumber(k)
            if i and DoesExtraExist(veh, i) then SetVehicleExtra(veh, i, not on) end
        end
    end
    if props.livery and props.livery >= 0 then SetVehicleLivery(veh, props.livery) end
    if props.roofLivery and props.roofLivery >= 0 then SetVehicleRoofLivery(veh, props.roofLivery) end
    if props.bulletproofTyres ~= nil then SetVehicleTyresCanBurst(veh, not props.bulletproofTyres) end
    if props.driftTyres ~= nil then SetDriftTyresEnabled(veh, props.driftTyres and true or false) end
    if props.dirtLevel then SetVehicleDirtLevel(veh, props.dirtLevel + 0.0) end

    if props.engineHealth then SetVehicleEngineHealth(veh, props.engineHealth + 0.0) end
    if props.tankHealth then SetVehiclePetrolTankHealth(veh, props.tankHealth + 0.0) end
    if props.bodyHealth then SetVehicleBodyHealth(veh, props.bodyHealth + 0.0) end
    if props.fuel then SetVehicleFuelLevel(veh, props.fuel + 0.0) end
end

exports('GetVehicleProperties', GetVehicleProperties)
exports('SetVehicleProperties', SetVehicleProperties)

-- The server puts saved properties on a spawned vehicle in the 'hmrpProps'
-- state bag. The client that owns the entity applies them and clears the bag.
AddStateBagChangeHandler('hmrpProps', nil, function(bagName, _, props)
    if type(props) ~= 'table' then return end
    CreateThread(function()
        local timeout = GetGameTimer() + 15000
        while GetGameTimer() < timeout do
            local veh = GetEntityFromStateBagName(bagName)
            if veh ~= 0 and DoesEntityExist(veh) then
                if NetworkGetEntityOwner(veh) == PlayerId() then
                    if type(Entity(veh).state.hmrpProps) ~= 'table' then return end   -- someone else did it
                    SetVehicleProperties(veh, props)
                    Entity(veh).state:set('hmrpProps', nil, true)
                    return
                end
            end
            Wait(250)
        end
    end)
end)
