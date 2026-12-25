-- Server exports, for dispatch, 911 calls, MDTs:
--   exports['hmrp-postals']:GetPostal(src)            -> code, distance of a player's nearest postal
--   exports['hmrp-postals']:GetNearestPostal(coords)  -> code, distance for any coords
--   exports['hmrp-postals']:GetPostalCoords(code)     -> vector3 of a postal, or nil

exports('GetNearestPostal', function(coords)
    if not coords then return nil end
    return NearestPostal(coords.x, coords.y)
end)

exports('GetPostal', function(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local c = GetEntityCoords(ped)
    return NearestPostal(c.x, c.y)
end)

exports('GetPostalCoords', function(code)
    local p = PostalByCode(code)
    return p and vector3(p.x, p.y, 0.0) or nil
end)
