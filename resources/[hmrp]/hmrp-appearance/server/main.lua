local DBReady = false
local FreeEdit = {}      -- [src] = true while an admin-granted editor is open

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_appearance` (
          `citizenid` VARCHAR(16) NOT NULL,
          `skin` LONGTEXT NOT NULL,
          `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
          PRIMARY KEY (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_outfits` (
          `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
          `citizenid` VARCHAR(16) NOT NULL,
          `name` VARCHAR(40) NOT NULL,
          `outfit` LONGTEXT NOT NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    DBReady = true
end)

--- Core callbacks from another resource must not yield, so work runs in our own thread.
local function callback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            while not DBReady do Wait(50) end
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-appearance] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

local function decode(raw)
    if not raw then return nil end
    local ok, v = pcall(json.decode, raw)
    return ok and v or nil
end

local function loadSkin(cid)
    return decode(MySQL.scalar.await('SELECT skin FROM hmrp_appearance WHERE citizenid = ?', { cid }))
end

local function saveSkin(cid, skin)
    MySQL.prepare.await('INSERT INTO hmrp_appearance (citizenid, skin) VALUES (?, ?) ON DUPLICATE KEY UPDATE skin = VALUES(skin)',
        { cid, json.encode(skin) })
end

local function character(src)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return nil end
    return p, p.PlayerData.citizenid
end

local function nearAny(src, list)
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, pos in ipairs(list) do
        if #(c - pos) <= Config.StoreRadius + 3.0 then return true end
    end
    return false
end

local function charge(p, amount, reason)
    if amount <= 0 then return true end
    return p.Functions.RemoveMoney('cash', amount, reason) or p.Functions.RemoveMoney('bank', amount, reason)
end

AddEventHandler('playerDropped', function() FreeEdit[source] = nil end)

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------
--- Own skin (nil = never created -> client opens the creator)
callback('hmrp-appearance:server:getMine', function(src)
    local p, cid = character(src)
    if not p then return nil end
    return loadSkin(cid), p.PlayerData.charinfo.gender
end)

--- Skin for the character-selection preview (only the player's own characters)
callback('hmrp-appearance:server:getPreview', function(src, cid)
    local license = HMRP.Functions.GetIdentifier(src, 'license')
    if type(cid) ~= 'string' or not license then return nil end
    return decode(MySQL.scalar.await([[
        SELECT a.skin FROM hmrp_appearance a JOIN hmrp_characters c ON c.citizenid = a.citizenid
        WHERE a.citizenid = ? AND c.license = ?
    ]], { cid, license }))
end)

---------------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------------
--- mode: 'creation' | 'admin' | 'clothing' | 'barber'
callback('hmrp-appearance:server:save', function(src, incoming, mode)
    local p, cid = character(src)
    if not p then return false, 'Not logged in' end
    if type(incoming) ~= 'table' then return false, 'Invalid appearance' end

    local current = loadSkin(cid)
    local skin

    if mode == 'creation' then
        if current and not FreeEdit[src] then return false, 'Your character already exists' end
        skin = Skin.Sanitize(incoming)
        skin.model = Skin.Models[(p.PlayerData.charinfo.gender == 1) and 2 or 1]
    elseif mode == 'admin' then
        if not FreeEdit[src] then return false, 'Not authorized' end
        skin = Skin.Sanitize(incoming, current)
    elseif mode == 'clothing' or mode == 'barber' then
        if not current then return false, 'Create your character first' end
        local stores = mode == 'clothing' and Config.ClothingStores or Config.BarberShops
        if not nearAny(src, stores) then return false, 'You are not in a store' end
        local price = Config.Prices[mode] or 0
        if not charge(p, price, mode == 'clothing' and 'Clothing store' or 'Barber') then
            return false, ('You need $%d'):format(price)
        end
        skin = Skin.Merge(current, incoming, mode)
    else
        return false, 'Invalid mode'
    end

    saveSkin(cid, skin)
    FreeEdit[src] = nil
    return true, 'Appearance saved', skin
end)

RegisterNetEvent('hmrp-appearance:server:editorClosed', function()
    FreeEdit[source] = nil
end)

---------------------------------------------------------------------------
-- Outfits
---------------------------------------------------------------------------
callback('hmrp-appearance:server:getOutfits', function(src)
    local p, cid = character(src)
    if not p then return {} end
    return MySQL.query.await('SELECT id, name FROM hmrp_outfits WHERE citizenid = ? ORDER BY name', { cid }) or {}
end)

callback('hmrp-appearance:server:saveOutfit', function(src, name)
    local p, cid = character(src)
    if not p then return false, 'Not logged in' end
    name = HMRP.Shared.Trim(type(name) == 'string' and name or '')
    if #name < 1 or #name > 40 then return false, 'Name must be 1-40 characters' end
    local skin = loadSkin(cid)
    if not skin then return false, 'Create your character first' end
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM hmrp_outfits WHERE citizenid = ?', { cid }) or 0
    if count >= Config.MaxOutfits then return false, ('You can save %d outfits'):format(Config.MaxOutfits) end
    -- outfits are taken from the *saved* (paid for) appearance, never from the client
    MySQL.insert.await('INSERT INTO hmrp_outfits (citizenid, name, outfit) VALUES (?, ?, ?)',
        { cid, name, json.encode({ components = skin.components, props = skin.props }) })
    return true, 'Outfit saved'
end)

callback('hmrp-appearance:server:deleteOutfit', function(src, id)
    local p, cid = character(src)
    if not p then return false end
    MySQL.update.await('DELETE FROM hmrp_outfits WHERE id = ? AND citizenid = ?', { tonumber(id) or 0, cid })
    return true, 'Outfit deleted'
end)

--- Wearing a saved outfit is free and works anywhere the wardrobe is opened.
callback('hmrp-appearance:server:wearOutfit', function(src, id)
    local p, cid = character(src)
    if not p then return false, 'Not logged in' end
    local raw = MySQL.scalar.await('SELECT outfit FROM hmrp_outfits WHERE id = ? AND citizenid = ?', { tonumber(id) or 0, cid })
    local outfit = decode(raw)
    local current = loadSkin(cid)
    if not outfit or not current then return false, 'Outfit not found' end
    local skin = Skin.Merge(current, outfit, 'clothing')
    saveSkin(cid, skin)
    return true, 'Outfit changed', skin
end)

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('skin', 'Open the full character editor', { { name = 'id', help = 'Player ID (optional)' } }, 'admin', function(src, args)
    local target = tonumber(args[1]) or src
    if target == 0 or not HMRP.Functions.GetPlayer(target) then
        if src ~= 0 then HMRP.Functions.Notify(src, 'Player not found', 'error') end
        return
    end
    FreeEdit[target] = true
    TriggerClientEvent('hmrp-appearance:client:openEditor', target, 'admin')
end)

--- Server export: let another resource open the full editor for free (e.g. plastic surgeon job)
exports('OpenFreeEditor', function(src)
    FreeEdit[src] = true
    TriggerClientEvent('hmrp-appearance:client:openEditor', src, 'admin')
end)

--- Async export: cb(skin or nil)
exports('GetSkin', function(citizenid, cb)
    CreateThread(function() cb(loadSkin(citizenid)) end)
end)
