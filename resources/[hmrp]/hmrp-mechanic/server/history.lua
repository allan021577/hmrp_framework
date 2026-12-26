-- Service history per plate, logs, and invoicing shared by Part 2 features.

CreateThread(function()
    while not DBReady do Wait(50) end
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_mechanic_history` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `plate` VARCHAR(12) NOT NULL,
          `kind` VARCHAR(20) NOT NULL,
          `detail` VARCHAR(255) NOT NULL,
          `amount` INT NOT NULL DEFAULT 0,
          `mechanic` VARCHAR(100) NULL,
          `shop` VARCHAR(50) NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `plate` (`plate`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    HistoryReady = true
end)

function PlayerName(src)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return GetPlayerName(src) or 'Unknown' end
    local ci = p.PlayerData.charinfo or {}
    return ('%s %s'):format(ci.firstname or '', ci.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

---------------------------------------------------------------------------
-- Logs
---------------------------------------------------------------------------
function Log(src, action, text)
    local who = src and ('%s [%s]'):format(PlayerName(src), src) or 'server'
    local line = ('[%s] %s: %s'):format(action, who, text)
    if Config.Logs.console then print('^3[hmrp-mechanic]^7 ' .. line) end
    if Config.Logs.webhook and Config.Logs.webhook ~= '' then
        PerformHttpRequest(Config.Logs.webhook, function() end, 'POST', json.encode({
            username = 'Mechanic',
            embeds = { { title = action, description = text, color = 15761536, footer = { text = who } } },
        }), { ['Content-Type'] = 'application/json' })
    end
end

---------------------------------------------------------------------------
-- History
---------------------------------------------------------------------------
--- AddHistory(plate, kind, detail, amount, src)
--- kind: repair, customs, swap, tune, nitrous, workorder, tow, selfservice
function AddHistory(plate, kind, detail, amount, src)
    if not plate or plate == '?' then return end
    local shop
    if src then
        local id = BayAt(PedCoords(src))
        shop = id and Config.Shops[id].label or nil
    end
    CreateThread(function()
        while not HistoryReady do Wait(50) end
        MySQL.insert('INSERT INTO hmrp_mechanic_history (plate, kind, detail, amount, mechanic, shop) VALUES (?, ?, ?, ?, ?, ?)', {
            plate, kind, tostring(detail):sub(1, 255), math.floor(tonumber(amount) or 0), src and PlayerName(src) or nil, shop,
        })
    end)
end

function GetHistory(plate, limit)
    while not HistoryReady do Wait(50) end
    return MySQL.query.await([[
        SELECT kind, detail, amount, mechanic, shop, UNIX_TIMESTAMP(created_at) AS at
        FROM hmrp_mechanic_history WHERE plate = ? ORDER BY id DESC LIMIT ?
    ]], { plate, limit or 30 }) or {}
end

-- Part 1 events feed the history
AddEventHandler('hmrp-mechanic:server:repaired', function(src, plate, part)
    if part == 'self-service' then return AddHistory(plate, 'selfservice', 'Self-service repair', 0, nil) end
    AddHistory(plate, 'repair', (Parts[part] and Parts[part].label or part) .. ' repaired', 0, src)
end)

AddEventHandler('hmrp-mechanic:server:customised', function(src, plate, cart, price)
    local n = 0
    for _ in pairs(cart or {}) do n = n + 1 end
    local isSelf = not IsMechanic(src)
    AddHistory(plate, 'customs', ('%d change%s%s'):format(n, n == 1 and '' or 's', isSelf and ' (self-service)' or ''), price, not isSelf and src or nil)
end)

---------------------------------------------------------------------------
-- Customers near a vehicle (to invoice), the driver first
---------------------------------------------------------------------------
function NearbyCustomers(src, veh, radius)
    local list = {}
    local pos = GetEntityCoords(veh)
    local driver = GetPedInVehicleSeat(veh, -1)
    for _, osrc in ipairs(HMRP.Functions.GetPlayers()) do
        if osrc ~= src and HMRP.Functions.GetPlayer(osrc) and #(PedCoords(osrc) - pos) <= (radius or 12.0) then
            table.insert(list, GetPlayerPed(osrc) == driver and 1 or #list + 1, { id = osrc, name = PlayerName(osrc) })
        end
    end
    return list
end

--- Sends a job invoice from the mechanic (src) to a citizen ID. Returns true if sent.
function InvoiceCitizen(src, citizenid, amount, reason)
    if amount <= 0 or not citizenid or GetResourceState('hmrp-banking') ~= 'started' then return false end
    local job, p = Job(src)
    if not p then return false end
    exports['hmrp-banking']:CreateInvoice(citizenid, math.floor(amount), reason, BusinessOf(src) or Config.Job,
        ('%s (%s)'):format(PlayerName(src), job.label), nil, p.PlayerData.citizenid)
    return true
end

function InvoicePlayer(src, target, amount, reason)
    local cp = HMRP.Functions.GetPlayer(tonumber(target) or -1)
    if not cp then return false end
    return InvoiceCitizen(src, cp.PlayerData.citizenid, amount, reason), PlayerName(tonumber(target))
end

--- Phone notification (if the player is online and has hmrp-phone), else a normal one
function PhoneNotify(src, title, text, icon)
    if GetResourceState('hmrp-phone') == 'started' then
        TriggerClientEvent('hmrp-mechanic:client:phoneNotify', src, title, text, icon)
    else
        Notify(src, text, 'info')
    end
end
