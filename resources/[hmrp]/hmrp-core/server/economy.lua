---------------------------------------------------------------------------
-- Society (job) accounts
---------------------------------------------------------------------------
local Societies = {}   -- [job] = balance

-- Jobs that were renamed: characters and society money move to the new job on start.
-- grades = { [old grade] = new grade } (grades not listed keep their number)
local JobRenames = {
    police = { to = 'sasp', grades = { [0] = 0, [1] = 1, [2] = 7, [3] = 10, [4] = 15 } },
    ambulance = { to = 'sams', grades = { [0] = 0, [1] = 1, [2] = 2, [3] = 4 } },              -- Chief -> Chief
    mechanic = { to = 'cruisincraftsman', grades = { [0] = 0, [1] = 1, [2] = 2, [3] = 4 } },   -- Owner -> Owner
}

local function migrateRenamedJobs()
    for old, r in pairs(JobRenames) do
        if Jobs[r.to] and not Jobs[old] then
            local case = {}
            for from, to in pairs(r.grades or {}) do case[#case + 1] = ('WHEN %d THEN %d'):format(from, to) end
            local gradeSql = #case > 0 and ('CASE job_grade %s ELSE job_grade END'):format(table.concat(case, ' ')) or 'job_grade'
            local moved = MySQL.update.await(('UPDATE hmrp_characters SET job = ?, job_grade = %s WHERE job = ?'):format(gradeSql), { r.to, old }) or 0
            local bal = MySQL.scalar.await('SELECT balance FROM hmrp_society_accounts WHERE job = ?', { old })
            if bal then
                MySQL.insert.await('INSERT IGNORE INTO hmrp_society_accounts (job, balance) VALUES (?, 0)', { r.to })
                MySQL.update.await('UPDATE hmrp_society_accounts SET balance = balance + ? WHERE job = ?', { bal, r.to })
                MySQL.update.await('DELETE FROM hmrp_society_accounts WHERE job = ?', { old })
            end
            if moved > 0 or bal then
                print(('^3[hmrp] job "%s" is now "%s": moved %d character(s)%s^7'):format(old, r.to, moved, bal and (' and $' .. bal .. ' society money') or ''))
            end
        end
    end
end

CreateThread(function()
    migrateRenamedJobs()
    local rows = MySQL.query.await('SELECT job, balance FROM hmrp_society_accounts') or {}
    for _, r in ipairs(rows) do Societies[r.job] = r.balance end
    for name in pairs(Jobs) do
        if name ~= 'unemployed' and Societies[name] == nil then
            Societies[name] = 0
            MySQL.insert('INSERT IGNORE INTO hmrp_society_accounts (job, balance) VALUES (?, 0)', { name })
        end
    end
end)

local function persistSociety(job)
    MySQL.update('UPDATE hmrp_society_accounts SET balance = ? WHERE job = ?', { Societies[job], job })
end

function HMRP.Functions.GetSocietyBalance(job)
    return Societies[job]
end

function HMRP.Functions.AddSocietyMoney(job, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if Societies[job] == nil or amount <= 0 then return false end
    Societies[job] = Societies[job] + amount
    persistSociety(job)
    TriggerEvent('hmrp:server:societyChanged', job, amount, 'add', Societies[job], reason)
    return true
end

function HMRP.Functions.RemoveSocietyMoney(job, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if Societies[job] == nil or amount <= 0 or Societies[job] < amount then return false end
    Societies[job] = Societies[job] - amount
    persistSociety(job)
    TriggerEvent('hmrp:server:societyChanged', job, amount, 'remove', Societies[job], reason)
    return true
end

exports('GetSocietyBalance', HMRP.Functions.GetSocietyBalance)
exports('AddSocietyMoney', HMRP.Functions.AddSocietyMoney)
exports('RemoveSocietyMoney', HMRP.Functions.RemoveSocietyMoney)

---------------------------------------------------------------------------
-- Transfers (works for offline targets too)
---------------------------------------------------------------------------
--- Moves `amount` from src's `account` to the target citizen's bank.
function HMRP.Functions.TransferMoney(src, targetCitizenId, amount, account)
    account = account or 'bank'
    amount = math.floor(tonumber(amount) or 0)
    local sender = HMRP.Functions.GetPlayer(src)
    if not sender then return false, 'Not logged in' end
    if amount <= 0 or amount > Config.Transfer.maxAmount then return false, 'Invalid amount' end
    if type(targetCitizenId) ~= 'string' then return false, 'Invalid citizen ID' end
    targetCitizenId = targetCitizenId:upper()
    if targetCitizenId == sender.PlayerData.citizenid then return false, 'You cannot transfer to yourself' end

    local target = HMRP.Functions.GetPlayerByCitizenId(targetCitizenId)
    local targetName
    if not target then
        local row = MySQL.single.await('SELECT firstname, lastname, accounts FROM hmrp_characters WHERE citizenid = ?', { targetCitizenId })
        if not row then return false, 'Account not found' end
        targetName = row.firstname .. ' ' .. row.lastname
    else
        targetName = target.PlayerData.charinfo.firstname .. ' ' .. target.PlayerData.charinfo.lastname
    end

    if not sender.Functions.RemoveMoney(account, amount, 'Transfer to ' .. targetCitizenId) then
        return false, 'Insufficient funds'
    end

    local reason = 'Transfer from ' .. sender.PlayerData.citizenid
    if target then
        target.Functions.AddMoney('bank', amount, reason)
        HMRP.Functions.Notify(target.PlayerData.source,
            ('You received $%s from %s %s'):format(HMRP.Shared.CommaValue(amount), sender.PlayerData.charinfo.firstname, sender.PlayerData.charinfo.lastname), 'success')
    else
        -- Atomic JSON update so concurrent offline transfers cannot clobber each other
        MySQL.update.await(
            "UPDATE hmrp_characters SET accounts = JSON_SET(accounts, '$.bank', COALESCE(JSON_EXTRACT(accounts, '$.bank'), 0) + ?) WHERE citizenid = ?",
            { amount, targetCitizenId })
        if Config.LogTransactions then
            local bal = MySQL.scalar.await("SELECT JSON_EXTRACT(accounts, '$.bank') FROM hmrp_characters WHERE citizenid = ?", { targetCitizenId })
            MySQL.insert('INSERT INTO hmrp_transactions (citizenid, account, action, amount, balance, reason) VALUES (?, ?, ?, ?, ?, ?)',
                { targetCitizenId, 'bank', 'add', amount, tonumber(bal) or 0, reason })
        end
    end
    return true, targetName
end

-- Async export (it may query the database): cb(success, targetNameOrError)
exports('TransferMoney', function(src, targetCitizenId, amount, account, cb)
    CreateThread(function()
        local ok, res = HMRP.Functions.TransferMoney(src, targetCitizenId, amount, account)
        if cb then cb(ok, res) end
    end)
end)

---------------------------------------------------------------------------
-- Paychecks
---------------------------------------------------------------------------
CreateThread(function()
    if not Config.Paycheck.enabled then return end
    while true do
        Wait(Config.Paycheck.interval * 60000)
        for src, p in pairs(HMRP.Players) do
            local job = p.PlayerData.job
            local eligible = job.salary > 0 and (job.name == 'unemployed' or job.onDuty or job.offDutyPay or not Config.Paycheck.requireDuty)
            if eligible and not p.PlayerData.metadata.isDead then
                local paid = true
                if Config.Paycheck.fromSociety and job.name ~= 'unemployed' then
                    paid = HMRP.Functions.RemoveSocietyMoney(job.name, job.salary, 'Paycheck ' .. p.PlayerData.citizenid)
                end
                if paid then
                    p.Functions.AddMoney(Config.Paycheck.account, job.salary, 'Paycheck')
                    HMRP.Functions.Notify(src, ('Paycheck received: $%s'):format(HMRP.Shared.CommaValue(job.salary)), 'success')
                else
                    HMRP.Functions.Notify(src, 'Your employer could not afford your paycheck.', 'error')
                end
            end
        end
    end
end)

---------------------------------------------------------------------------
-- Give cash to nearby player
---------------------------------------------------------------------------
function HMRP.Functions.GiveCash(src, targetSrc, amount)
    local p, t = HMRP.Functions.GetPlayer(src), HMRP.Functions.GetPlayer(targetSrc)
    if not p or not t or src == targetSrc then return false, 'Invalid player' end
    local dist = #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(targetSrc)))
    if dist > 3.0 then return false, 'Player is too far away' end
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false, 'Invalid amount' end
    if not p.Functions.RemoveMoney('cash', amount, 'Gave cash to ' .. t.PlayerData.citizenid) then
        return false, 'Not enough cash'
    end
    t.Functions.AddMoney('cash', amount, 'Received cash from ' .. p.PlayerData.citizenid)
    HMRP.Functions.Notify(targetSrc, ('You received $%s in cash'):format(HMRP.Shared.CommaValue(amount)), 'success')
    return true
end
