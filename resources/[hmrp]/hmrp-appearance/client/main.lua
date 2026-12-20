-- Loading skins, character-selection previews, stores and exports.

local function loadOwnSkin()
    local skin = HMRP.Functions.AwaitCallback('hmrp-appearance:server:getMine')
    if skin then
        LastSkin = skin
        ApplySkinToPlayer(skin)
    else
        -- first time playing this character: open the creator
        LastSkin = nil
        Wait(500)
        OpenEditor('creation')
    end
end

AddEventHandler('hmrp:client:playerLoaded', function()
    CreateThread(loadOwnSkin)
end)

AddEventHandler('hmrp:client:onLogout', function()
    ForceCloseEditor()
    LastSkin = nil
end)

AddEventHandler('hmrp:client:onDeath', ForceCloseEditor)

-- Resource restarted while playing
CreateThread(function()
    Wait(1000)
    if exports['hmrp-core']:IsLoggedIn() then loadOwnSkin() end
end)

-- Dress the preview ped in hmrp-core's character selection
AddEventHandler('hmrp:client:previewPed', function(ped, citizenid)
    CreateThread(function()
        local skin = HMRP.Functions.AwaitCallback('hmrp-appearance:server:getPreview', citizenid)
        if skin and DoesEntityExist(ped) and GetEntityModel(ped) == joaat(skin.model) then
            ApplySkinToPed(ped, skin)
        end
    end)
end)

RegisterNetEvent('hmrp-appearance:client:openEditor', function(editorMode)
    CreateThread(function()
        if editorMode == 'admin' and not LastSkin then
            LastSkin = HMRP.Functions.AwaitCallback('hmrp-appearance:server:getMine')
        end
        OpenEditor(editorMode)
    end)
end)

---------------------------------------------------------------------------
-- Stores
---------------------------------------------------------------------------
local function openStore(storeMode)
    if EditorOpen or not exports['hmrp-core']:IsLoggedIn() or exports['hmrp-core']:IsDead() then return end
    if IsPedInAnyVehicle(PlayerPedId(), false) then return end
    OpenEditor(storeMode)
end

local STORES = {
    { list = Config.ClothingStores, mode = 'clothing', blip = Config.Blips.clothing, icon = 'fas fa-shirt', label = 'Browse clothes' },
    { list = Config.BarberShops, mode = 'barber', blip = Config.Blips.barber, icon = 'fas fa-scissors', label = 'Get a haircut' },
}

CreateThread(function()
    for _, store in ipairs(STORES) do
        for _, pos in ipairs(store.list) do
            local blip = AddBlipForCoord(pos.x, pos.y, pos.z)
            SetBlipSprite(blip, store.blip.sprite)
            SetBlipColour(blip, store.blip.colour)
            SetBlipScale(blip, 0.65)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(store.blip.label)
            EndTextCommandSetBlipName(blip)
        end
    end
end)

local usingTarget = false
CreateThread(function()
    while GetResourceState('hmrp-target') ~= 'started' do Wait(500) end
    usingTarget = true
    for _, store in ipairs(STORES) do
        for i, pos in ipairs(store.list) do
            exports['hmrp-target']:AddSphereZone({
                name = ('hmrp_appearance_%s_%d'):format(store.mode, i),
                coords = pos,
                radius = Config.StoreRadius,
                options = {
                    {
                        name = 'hmrp_appearance_' .. store.mode,
                        label = ('%s ($%d)'):format(store.label, Config.Prices[store.mode] or 0),
                        icon = store.icon,
                        distance = Config.StoreRadius + 1.0,
                        onSelect = function() CreateThread(function() openStore(store.mode) end) end,
                    },
                    store.mode == 'clothing' and {
                        name = 'hmrp_appearance_wardrobe',
                        label = 'My outfits',
                        icon = 'fas fa-person-booth',
                        distance = Config.StoreRadius + 1.0,
                        onSelect = function() CreateThread(function() openStore('wardrobe') end) end,
                    } or nil,
                },
            })
        end
    end
end)

-- [E] fallback without hmrp-target
CreateThread(function()
    while true do
        local sleep = 1000
        if not usingTarget and not EditorOpen and exports['hmrp-core']:IsLoggedIn() then
            local c = GetEntityCoords(PlayerPedId())
            for _, store in ipairs(STORES) do
                for _, pos in ipairs(store.list) do
                    local d = #(c - pos)
                    if d < 10.0 then sleep = 0 end
                    if d < Config.StoreRadius then
                        HMRP.Functions.DrawText3D(pos, ('[E] %s ($%d)'):format(store.label, Config.Prices[store.mode] or 0))
                        if IsControlJustPressed(0, 38) then CreateThread(function() openStore(store.mode) end) end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
--- Outfits-only wardrobe (free): use in houses, job lockers, etc.
exports('OpenWardrobe', function() CreateThread(function() openStore('wardrobe') end) end)
exports('GetSkin', function() return LastSkin end)
exports('ApplySkin', function(a, b)
    -- ApplySkin(skin) applies to the player; ApplySkin(ped, skin) applies to any ped
    if type(a) == 'table' then
        CreateThread(function() ApplySkinToPlayer(Skin.Sanitize(a)) end)
    else
        ApplySkinToPed(a, Skin.Sanitize(b))
    end
end)
exports('IsEditorOpen', function() return EditorOpen end)
--- Reapply the saved look (e.g. after taking off a job uniform)
exports('ReloadSkin', function() if LastSkin then ApplySkinToPlayer(LastSkin) end end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and EditorOpen then
        SetNuiFocus(false, false)
        RenderScriptCams(false, false, 0, true, true)
        FreezeEntityPosition(PlayerPedId(), false)
    end
end)
