-- Account primitives. An account id is one of:
--   <citizenid>        a character's checking account (= hmrp-core 'bank' balance)
--   society:<job>      a job's society account (hmrp-core)
--   AC########         a savings or shared account (hmrp_bank_accounts)

Accounts = {}

function DebugPrint(...)
    if Config.Debug then print('^5[hmrp-banking]^7', ...) end
end

local function logAccount(id, cid, action, amount, balance, reason)
    MySQL.insert('INSERT INTO hmrp_bank_account_transactions (account_id, citizenid, action, amount, balance, reason) VALUES (?, ?, ?, ?, ?, ?)',
        { id, cid, action, amount, balance, (reason or ''):sub(1, 255) })
end

local function logChecking(cid, action, amount, balance, reason)
    MySQL.insert('INSERT INTO hmrp_transactions (citizenid, account, action, amount, balance, reason) VALUES (?, ?, ?, ?, ?, ?)',
        { cid, 'bank', action, amount, balance, (reason or ''):sub(1, 255) })
end

function Accounts.Kind(id)
    if type(id) ~= 'string' then return nil end
    if id:sub(1, 8) == 'society:' then return 'society' end
    if id:match('^AC%d%d%d%d%d%d%d%d$') then return 'extra' end
    if id:match('^[%w]+$') and #id <= 16 then return 'checking' end
end

function Accounts.SanitizeAmount(amount, max)
    amount = tonumber(amount)
    if not amount or amount ~= amount or amount == math.huge then return nil end
    amount = math.floor(amount)
    if amount <= 0 or amount > (max or Config.MaxAmount) then return nil end
    return amount
end

function Accounts.GenerateId()
    while true do
        local id = 'AC' .. HMRP.Shared.RandomInt(8)
        if not MySQL.scalar.await('SELECT 1 FROM hmrp_bank_accounts WHERE id = ?', { id }) then return id end
    end
end

---------------------------------------------------------------------------
-- Checking (online players through hmrp-core, offline through the database)
---------------------------------------------------------------------------
local function checkingBalance(cid)
    local p = HMRP.Functions.GetPlayerByCitizenId(cid)
    if p then return p.Functions.GetMoney('bank'), p end
    local bal = MySQL.scalar.await("SELECT JSON_EXTRACT(accounts, '$.bank') FROM hmrp_characters WHERE citizenid = ?", { cid })
    if bal == nil then return nil end
    return tonumber(bal) or 0
end

local function checkingAdd(cid, amount, reason)
    local p = HMRP.Functions.GetPlayerByCitizenId(cid)
    if p then return p.Functions.AddMoney('bank', amount, reason) end
    local affected = MySQL.update.await(
        "UPDATE hmrp_characters SET accounts = JSON_SET(accounts, '$.bank', COALESCE(JSON_EXTRACT(accounts, '$.bank'), 0) + ?) WHERE citizenid = ?",
        { amount, cid })
    if not affected or affected == 0 then return false end
    logChecking(cid, 'add', amount, checkingBalance(cid) or 0, reason)
    return true
end

local function checkingRemove(cid, amount, reason)
    local p = HMRP.Functions.GetPlayerByCitizenId(cid)
    if p then return p.Functions.RemoveMoney('bank', amount, reason) end
    local affected = MySQL.update.await(
        "UPDATE hmrp_characters SET accounts = JSON_SET(accounts, '$.bank', JSON_EXTRACT(accounts, '$.bank') - ?) WHERE citizenid = ? AND JSON_EXTRACT(accounts, '$.bank') >= ?",
        { amount, cid, amount })
    if not affected or affected == 0 then return false end
    logChecking(cid, 'remove', amount, checkingBalance(cid) or 0, reason)
    return true
end

---------------------------------------------------------------------------
-- Generic API
---------------------------------------------------------------------------
--- Returns { id, type, label, balance, owner } or nil
function Accounts.Get(id)
    local kind = Accounts.Kind(id)
    if kind == 'checking' then
        local bal = checkingBalance(id)
        if bal == nil then return nil end
        return { id = id, type = 'checking', label = 'Checking', balance = bal, owner = id }
    elseif kind == 'society' then
        local job = id:sub(9)
        local bal = HMRP.Functions.GetSocietyBalance(job)
        if bal == nil then return nil end
        local def = HMRP.Shared.Jobs[job]
        return { id = id, type = 'society', label = def and def.label or job, balance = bal, job = job }
    elseif kind == 'extra' then
        local row = MySQL.single.await('SELECT id, type, owner, label, balance FROM hmrp_bank_accounts WHERE id = ?', { id })
        if not row then return nil end
        return { id = row.id, type = row.type, label = row.label, balance = row.balance, owner = row.owner }
    end
end

function Accounts.Add(id, amount, reason, actorCid)
    local kind = Accounts.Kind(id)
    if kind == 'checking' then
        return checkingAdd(id, amount, reason)
    elseif kind == 'society' then
        local job = id:sub(9)
        if not HMRP.Functions.AddSocietyMoney(job, amount, reason) then return false end
        logAccount(id, actorCid, 'add', amount, HMRP.Functions.GetSocietyBalance(job) or 0, reason)
        return true
    elseif kind == 'extra' then
        local affected = MySQL.update.await('UPDATE hmrp_bank_accounts SET balance = balance + ? WHERE id = ?', { amount, id })
        if not affected or affected == 0 then return false end
        logAccount(id, actorCid, 'add', amount, MySQL.scalar.await('SELECT balance FROM hmrp_bank_accounts WHERE id = ?', { id }) or 0, reason)
        return true
    end
    return false
end

function Accounts.Remove(id, amount, reason, actorCid)
    local kind = Accounts.Kind(id)
    if kind == 'checking' then
        return checkingRemove(id, amount, reason)
    elseif kind == 'society' then
        local job = id:sub(9)
        if not HMRP.Functions.RemoveSocietyMoney(job, amount, reason) then return false end
        logAccount(id, actorCid, 'remove', amount, HMRP.Functions.GetSocietyBalance(job) or 0, reason)
        return true
    elseif kind == 'extra' then
        local affected = MySQL.update.await('UPDATE hmrp_bank_accounts SET balance = balance - ? WHERE id = ? AND balance >= ?', { amount, id, amount })
        if not affected or affected == 0 then return false end
        logAccount(id, actorCid, 'remove', amount, MySQL.scalar.await('SELECT balance FROM hmrp_bank_accounts WHERE id = ?', { id }) or 0, reason)
        return true
    end
    return false
end

--- Moves money between any two accounts. Rolls back if the deposit fails.
function Accounts.Transfer(fromId, toId, amount, reason, actorCid)
    if fromId == toId then return false, 'Choose a different account' end
    if not Accounts.Remove(fromId, amount, reason, actorCid) then return false, 'Insufficient funds' end
    if not Accounts.Add(toId, amount, reason, actorCid) then
        Accounts.Add(fromId, amount, 'Refund: ' .. (reason or 'transfer'), actorCid)
        return false, 'Transfer failed'
    end
    return true
end

---------------------------------------------------------------------------
-- Access control
---------------------------------------------------------------------------
--- Returns the account if character `cid` (player `src`) may use it, else nil, error
function Accounts.CanAccess(src, cid, id, mode)
    local kind = Accounts.Kind(id)
    if kind == 'checking' then
        if id ~= cid then return nil, 'Not your account' end
        return Accounts.Get(id)
    end
    if mode ~= 'bank' then return nil, 'Visit a bank branch for this account' end
    if kind == 'society' then
        local p = HMRP.Functions.GetPlayer(src)
        local job = p and p.PlayerData.job
        if not job or not job.isBoss or job.bankAuth == false or ('society:' .. job.name) ~= id then return nil, 'Not authorized' end
        return Accounts.Get(id)
    elseif kind == 'extra' then
        local acc = Accounts.Get(id)
        if not acc then return nil, 'Account not found' end
        if acc.owner == cid then return acc end
        if acc.type == 'shared' and MySQL.scalar.await('SELECT 1 FROM hmrp_bank_account_members WHERE account_id = ? AND citizenid = ?', { id, cid }) then
            return acc
        end
        return nil, 'Not authorized'
    end
    return nil, 'Invalid account'
end

--- Every account a character can see at a bank branch
function Accounts.ListFor(src, cid)
    local list = {}
    local checking = Accounts.Get(cid)
    if checking then list[#list + 1] = checking end

    local rows = MySQL.query.await([[
        SELECT a.id, a.type, a.owner, a.label, a.balance FROM hmrp_bank_accounts a
        LEFT JOIN hmrp_bank_account_members m ON m.account_id = a.id AND m.citizenid = ?
        WHERE a.owner = ? OR m.citizenid IS NOT NULL
        ORDER BY a.type, a.created_at
    ]], { cid, cid }) or {}
    for _, r in ipairs(rows) do
        local acc = { id = r.id, type = r.type, label = r.label, balance = r.balance, owner = r.owner, isOwner = r.owner == cid }
        if r.type == 'shared' then
            acc.members = MySQL.query.await([[
                SELECT m.citizenid, CONCAT(c.firstname, ' ', c.lastname) AS name FROM hmrp_bank_account_members m
                LEFT JOIN hmrp_characters c ON c.citizenid = m.citizenid WHERE m.account_id = ?
            ]], { r.id }) or {}
            acc.ownerName = MySQL.scalar.await("SELECT CONCAT(firstname, ' ', lastname) FROM hmrp_characters WHERE citizenid = ?", { r.owner })
        end
        list[#list + 1] = acc
    end

    local p = HMRP.Functions.GetPlayer(src)
    local job = p and p.PlayerData.job
    if job and job.isBoss and job.bankAuth ~= false then
        local soc = Accounts.Get('society:' .. job.name)
        if soc then list[#list + 1] = soc end
    end
    return list
end

function Accounts.History(id, limit)
    limit = limit or 30
    if Accounts.Kind(id) == 'checking' then
        return MySQL.query.await(
            "SELECT action, amount, balance, reason, UNIX_TIMESTAMP(created_at) AS ts FROM hmrp_transactions WHERE citizenid = ? AND account = 'bank' ORDER BY id DESC LIMIT ?",
            { id, limit }) or {}
    end
    return MySQL.query.await([[
        SELECT t.action, t.amount, t.balance, t.reason, UNIX_TIMESTAMP(t.created_at) AS ts,
               CONCAT(c.firstname, ' ', c.lastname) AS actor
        FROM hmrp_bank_account_transactions t
        LEFT JOIN hmrp_characters c ON c.citizenid = t.citizenid
        WHERE t.account_id = ? ORDER BY t.id DESC LIMIT ?
    ]], { id, limit }) or {}
end

---------------------------------------------------------------------------
-- Savings interest
---------------------------------------------------------------------------
CreateThread(function()
    while not DBReady do Wait(100) end
    while true do
        Wait(Config.Savings.interval * 60000)
        local rate, cap = Config.Savings.interestRate, Config.Savings.maxPayout
        if rate > 0 then
            MySQL.query.await([[
                INSERT INTO hmrp_bank_account_transactions (account_id, citizenid, action, amount, balance, reason)
                SELECT id, NULL, 'add', LEAST(FLOOR(balance * ?), ?), balance + LEAST(FLOOR(balance * ?), ?), 'Interest'
                FROM hmrp_bank_accounts WHERE type = 'savings' AND FLOOR(balance * ?) >= 1
            ]], { rate, cap, rate, cap, rate })
            local affected = MySQL.update.await(
                "UPDATE hmrp_bank_accounts SET balance = balance + LEAST(FLOOR(balance * ?), ?) WHERE type = 'savings' AND FLOOR(balance * ?) >= 1",
                { rate, cap, rate })
            DebugPrint(('paid interest on %s savings accounts'):format(affected or 0))
        end
    end
end)
