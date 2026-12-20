-- Invoices: jobs (paid into the society, with commission) and personal bills.

InvoiceActions = {}

function GetInvoices(cid)
    local received = MySQL.query.await([[
        SELECT id, sender_name, society, amount, reason, status, UNIX_TIMESTAMP(created_at) AS ts
        FROM hmrp_bank_invoices WHERE recipient_citizenid = ? AND status = 'unpaid' ORDER BY id DESC LIMIT 50
    ]], { cid }) or {}
    local sent = MySQL.query.await([[
        SELECT i.id, CONCAT(c.firstname, ' ', c.lastname) AS recipient_name, i.society, i.amount, i.reason, i.status, UNIX_TIMESTAMP(i.created_at) AS ts
        FROM hmrp_bank_invoices i LEFT JOIN hmrp_characters c ON c.citizenid = i.recipient_citizenid
        WHERE i.sender_citizenid = ? ORDER BY i.id DESC LIMIT 30
    ]], { cid }) or {}
    for _, inv in ipairs(received) do
        if inv.society then
            local job = HMRP.Shared.Jobs[inv.society]
            inv.societyLabel = job and job.label or inv.society
        end
    end
    return { received = received, sent = sent }
end

--- Creates an invoice. senderCid may be nil for system invoices (e.g. fines from a script).
function CreateInvoice(senderCid, senderName, recipientCid, amount, reason, society)
    amount = Accounts.SanitizeAmount(amount, Config.Invoices.maxAmount)
    if not amount then return false, 'Invalid amount' end
    reason = HMRP.Shared.Trim(tostring(reason or '')):sub(1, 255)
    if reason == '' then reason = 'Invoice' end
    if not MySQL.scalar.await('SELECT 1 FROM hmrp_characters WHERE citizenid = ?', { recipientCid }) then return false, 'Citizen not found' end
    local id = MySQL.insert.await(
        'INSERT INTO hmrp_bank_invoices (sender_citizenid, sender_name, recipient_citizenid, society, amount, reason) VALUES (?, ?, ?, ?, ?, ?)',
        { senderCid, senderName, recipientCid, society, amount, reason })
    local rp = HMRP.Functions.GetPlayerByCitizenId(recipientCid)
    if rp then
        HMRP.Functions.Notify(rp.PlayerData.source,
            ('New invoice from %s: $%s - %s. Use /invoices to pay.'):format(senderName, HMRP.Shared.CommaValue(amount), reason), 'warning', 8000)
    end
    return true, id
end

function InvoiceActions.payInvoice(src, cid, name, d)
    local id = tonumber(d.id)
    local inv = id and MySQL.single.await("SELECT * FROM hmrp_bank_invoices WHERE id = ? AND recipient_citizenid = ? AND status = 'unpaid'", { id, cid })
    if not inv then return false, 'Invoice not found' end

    -- claim the invoice first so it cannot be paid twice
    local claimed = MySQL.update.await("UPDATE hmrp_bank_invoices SET status = 'paid', paid_at = NOW() WHERE id = ? AND status = 'unpaid'", { id })
    if not claimed or claimed == 0 then return false, 'Invoice already handled' end

    local reason = ('Invoice #%d: %s'):format(id, inv.reason)
    if not Accounts.Remove(cid, inv.amount, reason, cid) then
        MySQL.update.await("UPDATE hmrp_bank_invoices SET status = 'unpaid', paid_at = NULL WHERE id = ?", { id })
        return false, 'Insufficient funds in checking'
    end

    if inv.society then
        local commission = inv.sender_citizenid and math.floor(inv.amount * Config.Invoices.commission) or 0
        Accounts.Add('society:' .. inv.society, inv.amount - commission, reason, cid)
        if commission > 0 then Accounts.Add(inv.sender_citizenid, commission, ('Commission %s'):format(reason), cid) end
    elseif inv.sender_citizenid then
        Accounts.Add(inv.sender_citizenid, inv.amount, reason, cid)
    end

    if inv.sender_citizenid then
        local sp = HMRP.Functions.GetPlayerByCitizenId(inv.sender_citizenid)
        if sp then HMRP.Functions.Notify(sp.PlayerData.source, ('%s paid invoice #%d ($%s)'):format(name, id, HMRP.Shared.CommaValue(inv.amount)), 'success') end
    end
    TriggerEvent('hmrp-banking:server:invoicePaid', id, cid, inv.society, inv.amount)
    return true, ('Paid invoice #%d'):format(id)
end

function InvoiceActions.cancelInvoice(src, cid, name, d)
    local id = tonumber(d.id)
    local affected = id and MySQL.update.await("UPDATE hmrp_bank_invoices SET status = 'cancelled' WHERE id = ? AND sender_citizenid = ? AND status = 'unpaid'", { id, cid })
    if not affected or affected == 0 then return false, 'Invoice not found' end
    return true, ('Cancelled invoice #%d'):format(id)
end

---------------------------------------------------------------------------
-- /bill [id] [amount] [reason]
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('bill', 'Send an invoice to a nearby player', {
    { name = 'id', help = 'Player ID' }, { name = 'amount', help = 'Amount' }, { name = 'reason', help = 'Reason' },
}, nil, function(src, args)
    if src == 0 then return end
    CreateThread(function()
        local p, cid, name = GetCharacter(src)
        local target = tonumber(args[1])
        local tp = target and HMRP.Functions.GetPlayer(target)
        if not p or not tp or target == src then return HMRP.Functions.Notify(src, 'Player not found', 'error') end
        if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target))) > Config.Invoices.distance then
            return HMRP.Functions.Notify(src, 'Player is too far away', 'error')
        end

        local job = p.PlayerData.job
        local min = Config.Invoices.jobs[job.name]
        local society, senderName = nil, name
        if min ~= nil and job.grade >= min and job.onDuty then
            society, senderName = job.name, ('%s (%s)'):format(name, job.label)
        elseif not Config.Invoices.allowPersonal then
            return HMRP.Functions.Notify(src, 'You cannot send invoices', 'error')
        end

        local reason = table.concat(args, ' ', 3)
        local ok, res = CreateInvoice(cid, senderName, tp.PlayerData.citizenid, args[2], reason, society)
        HMRP.Functions.Notify(src, ok and ('Invoice #%d sent'):format(res) or res, ok and 'success' or 'error')
    end)
end)

HMRP.Functions.AddCommand('invoices', 'View and pay your invoices', {}, nil, function(src)
    if src ~= 0 then TriggerClientEvent('hmrp-banking:client:openInvoices', src) end
end)

--- Async export: exports['hmrp-banking']:CreateInvoice(recipientCid, amount, reason, society, senderName, cb, senderCid)
--- Pass senderCid (the employee's citizenid) to pay them commission on a society invoice.
exports('CreateInvoice', function(recipientCid, amount, reason, society, senderName, cb, senderCid)
    CreateThread(function()
        local label = senderName or (society and HMRP.Shared.Jobs[society] and HMRP.Shared.Jobs[society].label) or 'State of San Andreas'
        local ok, res = CreateInvoice(senderCid, label, recipientCid, amount, reason, society)
        if cb then cb(ok, res) end
    end)
end)
