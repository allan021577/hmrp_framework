-- Callbacks, bank data and account actions.

AtmSessions = {}    -- [src] = { citizenid = card owner, card = number, expires = os.time() }
local lastAction = {}
local withdrawnToday = {}   -- [citizenid .. date] = amount

local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

--- Registers a core callback whose handler may query the database.
--- (Cross-resource callbacks must not yield, so the work runs in our own thread.)
function BankCallback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            while not DBReady do Wait(50) end
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-banking] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

local function rateLimited(src)
    local now = GetGameTimer()
    if lastAction[src] and now - lastAction[src] < Config.Cooldown * 1000 then return true end
    lastAction[src] = now
    return false
end

AddEventHandler('playerDropped', function()
    lastAction[source] = nil
    AtmSessions[source] = nil
end)

function GetCharacter(src)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return nil end
    local pd = p.PlayerData
    return p, pd.citizenid, ('%s %s'):format(pd.charinfo.firstname, pd.charinfo.lastname)
end

function NearBank(src)
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, b in ipairs(Config.Banks) do
        if #(c - b.coords) <= Config.BankDistance + 2.5 then return true end
    end
    return false
end

function DailyKey(cid) return cid .. os.date('%Y%m%d') end
function WithdrawnToday(cid) return withdrawnToday[DailyKey(cid)] or 0 end
function AddWithdrawn(cid, amount)
    local k = DailyKey(cid)
    withdrawnToday[k] = (withdrawnToday[k] or 0) + amount
end

--- mode is 'bank' (at a branch), 'atm' (valid card session) or 'remote' (invoices only)
local function resolveMode(src, requested)
    if requested == 'bank' and NearBank(src) then return 'bank' end
    if requested == 'atm' then
        local s = AtmSessions[src]
        if s and s.expires > os.time() then return 'atm', s end
        AtmSessions[src] = nil
        return nil
    end
    if requested == 'remote' then return 'remote' end
end

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
function BuildBankData(src)
    local p, cid, name = GetCharacter(src)
    if not p then return nil end
    return {
        mode = 'bank',
        name = name,
        citizenid = cid,
        cash = p.Functions.GetMoney('cash'),
        accounts = Accounts.ListFor(src, cid),
        card = GetCardInfo(cid),
        invoices = GetInvoices(cid),
        limits = {
            maxSavings = Config.Accounts.maxSavings,
            maxShared = Config.Accounts.maxShared,
            maxMembers = Config.Accounts.maxMembers,
            openingFee = Config.Accounts.openingFee,
            cardFee = Config.Card.fee,
            interestRate = Config.Savings.interestRate,
            interval = Config.Savings.interval,
        },
    }
end

function BuildAtmData(src, session)
    local p = HMRP.Functions.GetPlayer(src)
    local acc = Accounts.Get(session.citizenid)
    local holder = MySQL.scalar.await("SELECT CONCAT(firstname, ' ', lastname) FROM hmrp_characters WHERE citizenid = ?", { session.citizenid })
    return {
        mode = 'atm',
        holder = holder,
        card = session.card,
        cash = p and p.Functions.GetMoney('cash') or 0,
        balance = acc and acc.balance or 0,
        history = Accounts.History(session.citizenid, 6),
        dailyLimit = Config.ATM.dailyLimit,
        withdrawn = WithdrawnToday(session.citizenid),
        fastCash = Config.ATM.fastCash,
    }
end

BankCallback('hmrp-banking:server:getBank', function(src)
    if not NearBank(src) then return nil, 'You are not at a bank' end
    return BuildBankData(src)
end)

BankCallback('hmrp-banking:server:getInvoices', function(src)
    local p, cid, name = GetCharacter(src)
    if not p then return nil end
    return { mode = 'remote', name = name, citizenid = cid, cash = p.Functions.GetMoney('cash'), invoices = GetInvoices(cid), accounts = { Accounts.Get(cid) } }
end)

BankCallback('hmrp-banking:server:history', function(src, accountId, mode)
    local p, cid = GetCharacter(src)
    if not p then return {} end
    local m = resolveMode(src, mode)
    if m ~= 'bank' then return {} end
    if not Accounts.CanAccess(src, cid, accountId, 'bank') then return {} end
    return Accounts.History(accountId, 40)
end)

---------------------------------------------------------------------------
-- Actions at a bank branch
---------------------------------------------------------------------------
local Actions = {}

function Actions.deposit(src, cid, name, d)
    local amount = Accounts.SanitizeAmount(d.amount)
    if not amount then return false, 'Invalid amount' end
    local acc, err = Accounts.CanAccess(src, cid, d.account, 'bank')
    if not acc then return false, err end
    local p = HMRP.Functions.GetPlayer(src)
    if not p.Functions.RemoveMoney('cash', amount, 'Deposit to ' .. acc.label) then return false, 'Not enough cash' end
    if not Accounts.Add(acc.id, amount, 'Cash deposit by ' .. name, cid) then
        p.Functions.AddMoney('cash', amount, 'Deposit refund')
        return false, 'Deposit failed'
    end
    return true, ('Deposited $%s'):format(HMRP.Shared.CommaValue(amount))
end

function Actions.withdraw(src, cid, name, d)
    local amount = Accounts.SanitizeAmount(d.amount)
    if not amount then return false, 'Invalid amount' end
    local acc, err = Accounts.CanAccess(src, cid, d.account, 'bank')
    if not acc then return false, err end
    if not Accounts.Remove(acc.id, amount, 'Cash withdrawal by ' .. name, cid) then return false, 'Insufficient funds' end
    HMRP.Functions.GetPlayer(src).Functions.AddMoney('cash', amount, 'Withdrawal from ' .. acc.label)
    return true, ('Withdrew $%s'):format(HMRP.Shared.CommaValue(amount))
end

function Actions.transfer(src, cid, name, d)
    local amount = Accounts.SanitizeAmount(d.amount)
    if not amount then return false, 'Invalid amount' end
    local from, err = Accounts.CanAccess(src, cid, d.from, 'bank')
    if not from then return false, err end

    local to = type(d.to) == 'string' and d.to:upper():gsub('%s', '') or ''
    local kind = Accounts.Kind(to)
    if kind == 'society' or not kind then return false, 'Enter a citizen ID or account number' end
    local target = Accounts.Get(to)
    if not target then return false, 'Recipient account not found' end

    local note = HMRP.Shared.Trim(type(d.note) == 'string' and d.note:sub(1, 80) or '')
    local reason = ('Transfer %s -> %s%s'):format(from.id, target.id, note ~= '' and (': ' .. note) or '')
    local ok, terr = Accounts.Transfer(from.id, target.id, amount, reason, cid)
    if not ok then return false, terr end

    if kind == 'checking' and target.id ~= cid then
        local rp = HMRP.Functions.GetPlayerByCitizenId(target.id)
        if rp then
            notify(rp.PlayerData.source, ('You received $%s from %s'):format(HMRP.Shared.CommaValue(amount), name), 'success')
        end
    end
    return true, ('Sent $%s to %s'):format(HMRP.Shared.CommaValue(amount), target.id)
end

function Actions.openAccount(src, cid, name, d)
    local accType = d.type == 'shared' and 'shared' or 'savings'
    local label = HMRP.Shared.Trim(type(d.label) == 'string' and d.label or '')
    if #label < 2 or #label > 30 or not label:match("^[%w%s'%-%.&]+$") then return false, 'Name must be 2-30 letters/numbers' end
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM hmrp_bank_accounts WHERE owner = ? AND type = ?', { cid, accType }) or 0
    local max = accType == 'shared' and Config.Accounts.maxShared or Config.Accounts.maxSavings
    if count >= max then return false, ('You can own at most %d %s account(s)'):format(max, accType) end

    local fee = Config.Accounts.openingFee
    if fee > 0 and not Accounts.Remove(cid, fee, 'Account opening fee', cid) then return false, 'You cannot afford the opening fee' end

    local id = Accounts.GenerateId()
    MySQL.insert.await('INSERT INTO hmrp_bank_accounts (id, type, owner, label) VALUES (?, ?, ?, ?)', { id, accType, cid, label })
    return true, ('Opened %s account %s'):format(accType, id)
end

function Actions.closeAccount(src, cid, name, d)
    local acc = Accounts.Get(d.account)
    if not acc or acc.type == 'checking' or acc.type == 'society' then return false, 'Invalid account' end
    if acc.owner ~= cid then return false, 'Only the owner can close this account' end
    if acc.balance > 0 then
        if not Accounts.Transfer(acc.id, cid, acc.balance, 'Account closed: ' .. acc.id, cid) then return false, 'Could not move the balance' end
    end
    MySQL.update.await('DELETE FROM hmrp_bank_account_members WHERE account_id = ?', { acc.id })
    MySQL.update.await('DELETE FROM hmrp_bank_accounts WHERE id = ?', { acc.id })
    return true, ('Closed %s. $%s moved to checking'):format(acc.label, HMRP.Shared.CommaValue(acc.balance))
end

function Actions.renameAccount(src, cid, name, d)
    local acc = Accounts.Get(d.account)
    if not acc or acc.owner ~= cid or Accounts.Kind(acc.id) ~= 'extra' then return false, 'Not authorized' end
    local label = HMRP.Shared.Trim(type(d.label) == 'string' and d.label or '')
    if #label < 2 or #label > 30 or not label:match("^[%w%s'%-%.&]+$") then return false, 'Name must be 2-30 letters/numbers' end
    MySQL.update.await('UPDATE hmrp_bank_accounts SET label = ? WHERE id = ?', { label, acc.id })
    return true, 'Account renamed'
end

function Actions.addMember(src, cid, name, d)
    local acc = Accounts.Get(d.account)
    if not acc or acc.type ~= 'shared' or acc.owner ~= cid then return false, 'Not authorized' end
    local member = type(d.citizenid) == 'string' and d.citizenid:upper():gsub('%s', '') or ''
    if member == cid then return false, 'You already own this account' end
    if not MySQL.scalar.await('SELECT 1 FROM hmrp_characters WHERE citizenid = ?', { member }) then return false, 'Citizen not found' end
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM hmrp_bank_account_members WHERE account_id = ?', { acc.id }) or 0
    if count >= Config.Accounts.maxMembers then return false, 'Member limit reached' end
    MySQL.insert.await('INSERT IGNORE INTO hmrp_bank_account_members (account_id, citizenid) VALUES (?, ?)', { acc.id, member })
    local mp = HMRP.Functions.GetPlayerByCitizenId(member)
    if mp then notify(mp.PlayerData.source, ('%s added you to the shared account "%s"'):format(name, acc.label), 'info') end
    return true, 'Member added'
end

function Actions.removeMember(src, cid, name, d)
    local acc = Accounts.Get(d.account)
    if not acc or acc.type ~= 'shared' then return false, 'Invalid account' end
    local member = type(d.citizenid) == 'string' and d.citizenid or ''
    -- owners can remove anyone, members can remove themselves (leave)
    if acc.owner ~= cid and member ~= cid then return false, 'Not authorized' end
    MySQL.update.await('DELETE FROM hmrp_bank_account_members WHERE account_id = ? AND citizenid = ?', { acc.id, member })
    return true, member == cid and 'You left the account' or 'Member removed'
end

---------------------------------------------------------------------------
-- Mobile banking (hmrp-phone): checking account only
---------------------------------------------------------------------------
local function mobileAllowed(src)
    if not Config.Mobile.enabled then return false end
    if Config.Mobile.requireItem and GetResourceState('hmrp-inventory') == 'started'
        and not exports['hmrp-inventory']:HasItem(src, Config.Mobile.requireItem) then
        return false
    end
    return true
end

local function buildMobileData(src)
    local p, cid, name = GetCharacter(src)
    if not p then return nil end
    return {
        name = name,
        citizenid = cid,
        cash = p.Functions.GetMoney('cash'),
        account = Accounts.Get(cid),
        history = Accounts.History(cid, 15),
        invoices = GetInvoices(cid),
    }
end

BankCallback('hmrp-banking:server:mobile', function(src)
    if not mobileAllowed(src) then return nil, 'Mobile banking is unavailable' end
    return buildMobileData(src)
end)

BankCallback('hmrp-banking:server:mobileAction', function(src, action, data)
    if not mobileAllowed(src) then return false, 'Mobile banking is unavailable' end
    if rateLimited(src) then return false, 'Please wait a moment' end
    local p, cid, name = GetCharacter(src)
    if not p or type(data) ~= 'table' then return false, 'Invalid request' end
    local ok, msg
    if action == 'transfer' then
        -- always from the character's own checking account
        ok, msg = Actions.transfer(src, cid, name, { from = cid, to = data.to, amount = data.amount, note = data.note })
    elseif action == 'payInvoice' then
        ok, msg = InvoiceActions.payInvoice(src, cid, name, { id = data.id })
    else
        return false, 'Unknown action'
    end
    return ok, msg, buildMobileData(src)
end)

BankCallback('hmrp-banking:server:action', function(src, action, data)
    if rateLimited(src) then return false, 'Please wait a moment' end
    local fn = Actions[action] or CardActions[action] or InvoiceActions[action]
    if not fn or type(data) ~= 'table' then return false, 'Unknown action' end

    local p, cid, name = GetCharacter(src)
    if not p then return false, 'Not logged in' end

    -- invoice payments work from anywhere (/invoices); everything else needs a branch
    local remoteOk = InvoiceActions[action] ~= nil
    if not remoteOk and not NearBank(src) then return false, 'You are not at a bank' end

    local ok, msg = fn(src, cid, name, data)
    local fresh
    if NearBank(src) then
        fresh = BuildBankData(src)
    else
        fresh = { mode = 'remote', name = name, citizenid = cid, cash = p.Functions.GetMoney('cash'), invoices = GetInvoices(cid), accounts = { Accounts.Get(cid) } }
    end
    return ok, msg, fresh
end)

---------------------------------------------------------------------------
-- ATM
---------------------------------------------------------------------------
BankCallback('hmrp-banking:server:atmAction', function(src, action, amount)
    if rateLimited(src) then return false, 'Please wait a moment' end
    local mode, session = resolveMode(src, 'atm')
    if mode ~= 'atm' then return false, 'Session expired, insert your card again' end
    local p, cid, name = GetCharacter(src)
    if not p then return false, 'Not logged in' end

    amount = Accounts.SanitizeAmount(amount)
    if not amount then return false, 'Invalid amount', BuildAtmData(src, session) end

    local owner = session.citizenid
    local ok, msg = false, 'Unknown action'
    if action == 'withdraw' then
        if WithdrawnToday(owner) + amount > Config.ATM.dailyLimit then
            msg = ('Daily limit reached ($%s left today)'):format(HMRP.Shared.CommaValue(math.max(0, Config.ATM.dailyLimit - WithdrawnToday(owner))))
        elseif Accounts.Remove(owner, amount, ('ATM withdrawal (card %s)'):format(session.card:sub(-4)), cid) then
            AddWithdrawn(owner, amount)
            p.Functions.AddMoney('cash', amount, 'ATM withdrawal')
            ok, msg = true, ('Withdrew $%s'):format(HMRP.Shared.CommaValue(amount))
            if owner ~= cid then
                print(('[hmrp-banking] %s (%s) withdrew $%d with card of %s'):format(name, cid, amount, owner))
            end
        else
            msg = 'Insufficient funds'
        end
    elseif action == 'deposit' then
        if p.Functions.RemoveMoney('cash', amount, 'ATM deposit') then
            Accounts.Add(owner, amount, ('ATM deposit (card %s)'):format(session.card:sub(-4)), cid)
            ok, msg = true, ('Deposited $%s'):format(HMRP.Shared.CommaValue(amount))
        else
            msg = 'Not enough cash'
        end
    end
    session.expires = os.time() + Config.ATM.sessionTime
    return ok, msg, BuildAtmData(src, session)
end)

RegisterNetEvent('hmrp-banking:server:atmLogout', function()
    AtmSessions[source] = nil
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
-- All exports are async (they use the database): pass a callback for the result.
exports('GetAccount', function(id, cb)
    CreateThread(function() cb(Accounts.Get(id)) end)
end)
exports('AddAccountMoney', function(id, amount, reason, cb)
    CreateThread(function()
        local a = Accounts.SanitizeAmount(amount, math.huge)
        local ok = a and Accounts.Add(id, a, reason) or false
        if cb then cb(ok) end
    end)
end)
exports('RemoveAccountMoney', function(id, amount, reason, cb)
    CreateThread(function()
        local a = Accounts.SanitizeAmount(amount, math.huge)
        local ok = a and Accounts.Remove(id, a, reason) or false
        if cb then cb(ok) end
    end)
end)
exports('TransferBetweenAccounts', function(fromId, toId, amount, reason, cb)
    CreateThread(function()
        local a = Accounts.SanitizeAmount(amount, math.huge)
        local ok, err = false, 'Invalid amount'
        if a then ok, err = Accounts.Transfer(fromId, toId, a, reason) end
        if cb then cb(ok, err) end
    end)
end)
