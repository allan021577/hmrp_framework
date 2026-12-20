-- Text messages between phone numbers.

local function rowToMessage(r)
    return { id = r.id, sender = r.sender, receiver = r.receiver, message = r.message, kind = r.kind, extra = r.extra, read = r.is_read == 1 or r.is_read == true, ts = r.ts }
end

PhoneCallback('hmrp-phone:server:conversations', function(src)
    local p, _, number = Character(src)
    if not p then return {} end
    local rows = MySQL.query.await([[
        SELECT m.id, m.sender, m.receiver, m.message, m.kind, UNIX_TIMESTAMP(m.created_at) AS ts,
               IF(m.sender = ?, m.receiver, m.sender) AS other
        FROM hmrp_phone_messages m
        JOIN (
            SELECT MAX(id) AS id FROM hmrp_phone_messages
            WHERE (sender = ? AND sender_deleted = 0) OR (receiver = ? AND receiver_deleted = 0)
            GROUP BY IF(sender = ?, receiver, sender)
        ) x ON x.id = m.id
        ORDER BY m.id DESC LIMIT 60
    ]], { number, number, number, number }) or {}
    local unread = {}
    for _, r in ipairs(MySQL.query.await([[
        SELECT sender, COUNT(*) AS c FROM hmrp_phone_messages
        WHERE receiver = ? AND is_read = 0 AND receiver_deleted = 0 GROUP BY sender
    ]], { number }) or {}) do
        unread[r.sender] = r.c
    end
    local list = {}
    for _, r in ipairs(rows) do
        list[#list + 1] = { number = r.other, last = r.kind == 'location' and 'Shared a location' or r.message, ts = r.ts, unread = unread[r.other] or 0, mine = r.sender == number }
    end
    return list
end)

PhoneCallback('hmrp-phone:server:messages', function(src, other)
    local p, _, number = Character(src)
    other = type(other) == 'string' and other:sub(1, 20) or nil
    if not p or not other then return {} end
    MySQL.update.await('UPDATE hmrp_phone_messages SET is_read = 1 WHERE receiver = ? AND sender = ? AND is_read = 0', { number, other })
    local rows = MySQL.query.await([[
        SELECT * FROM (
            SELECT id, sender, receiver, message, kind, extra, is_read, UNIX_TIMESTAMP(created_at) AS ts
            FROM hmrp_phone_messages
            WHERE (sender = ? AND receiver = ? AND sender_deleted = 0) OR (sender = ? AND receiver = ? AND receiver_deleted = 0)
            ORDER BY id DESC LIMIT ?
        ) t ORDER BY id ASC
    ]], { number, other, other, number, Config.Messages.historyLimit }) or {}
    local list = {}
    for _, r in ipairs(rows) do list[#list + 1] = rowToMessage(r) end
    return list
end)

--- Stores a message and delivers it live when the receiver is online with a phone.
--- sender may be a number or a short name for system messages (e.g. 'Fleeca Bank').
function StoreMessage(sender, receiver, message, kind, extra)
    local id = MySQL.insert.await('INSERT INTO hmrp_phone_messages (sender, receiver, message, kind, extra) VALUES (?, ?, ?, ?, ?)',
        { sender, receiver, message, kind or 'text', extra })
    local msg = { id = id, sender = sender, receiver = receiver, message = message, kind = kind or 'text', extra = extra, read = false, ts = os.time() }
    local rsrc = SourceByNumber(receiver)
    if rsrc and HasPhone(rsrc) then
        TriggerClientEvent('hmrp-phone:client:message', rsrc, msg)
    end
    return msg
end

PhoneCallback('hmrp-phone:server:send', function(src, to, text, kind)
    local p, _, number = Character(src)
    if not p then return false, 'Not logged in' end
    if not HasPhone(src) then return false, 'You have no phone' end
    to = CleanNumber(to)
    if not to then return false, 'Invalid number' end
    if to == number then return false, 'You cannot text yourself' end
    if OnCooldown(src, 'sms', Config.Messages.cooldown) then return false, 'Slow down' end

    local extra
    if kind == 'location' then
        local c = GetEntityCoords(GetPlayerPed(src))
        extra = ('%.1f,%.1f'):format(c.x, c.y)
        text = 'Shared a location'
    else
        kind = 'text'
        text = CleanText(text, Config.Messages.maxLength)
        if text == '' then return false, 'Message is empty' end
    end
    if not NumberExists(to) then return false, 'This number is not in service' end
    return true, StoreMessage(number, to, text, kind, extra)
end)

PhoneCallback('hmrp-phone:server:markRead', function(src, other)
    local p, _, number = Character(src)
    if not p or type(other) ~= 'string' then return false end
    MySQL.update.await('UPDATE hmrp_phone_messages SET is_read = 1 WHERE receiver = ? AND sender = ? AND is_read = 0', { number, other:sub(1, 20) })
    return true
end)

PhoneCallback('hmrp-phone:server:deleteConversation', function(src, other)
    local p, _, number = Character(src)
    if not p or type(other) ~= 'string' then return false end
    other = other:sub(1, 20)
    MySQL.update.await('UPDATE hmrp_phone_messages SET sender_deleted = 1 WHERE sender = ? AND receiver = ?', { number, other })
    MySQL.update.await('UPDATE hmrp_phone_messages SET receiver_deleted = 1, is_read = 1 WHERE receiver = ? AND sender = ?', { number, other })
    MySQL.update.await('DELETE FROM hmrp_phone_messages WHERE sender_deleted = 1 AND receiver_deleted = 1 AND ((sender = ? AND receiver = ?) OR (sender = ? AND receiver = ?))',
        { number, other, other, number })
    return true
end)

--- exports['hmrp-phone']:SendMessage(from, toNumber, text)  -- from may be a name like 'Pacific Bank'
exports('SendMessage', function(from, to, text, cb)
    CreateThread(function()
        while not DBReady do Wait(50) end
        local n = CleanNumber(to)
        text = CleanText(text, Config.Messages.maxLength)
        local ok = n ~= nil and text ~= ''
        if ok then StoreMessage(tostring(from):sub(1, 20), n, text, 'text') end
        if cb then cb(ok) end
    end)
end)
