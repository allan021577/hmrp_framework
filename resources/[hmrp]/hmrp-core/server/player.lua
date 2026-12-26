-- Player object. All methods are closures under Player.Functions so they keep
-- working when the object is passed to other resources through exports.

local function decode(str, fallback)
    if type(str) ~= 'string' or str == '' then return fallback end
    local ok, val = pcall(json.decode, str)
    if ok and val ~= nil then return val end
    return fallback
end

local function defaultMetadata()
    return {
        hunger = 100,
        thirst = 100,
        stress = 0,
        isDead = false,
        armor = 0,
        health = 200,
    }
end

function HMRP.Functions.BuildJob(name, grade, onDuty)
    local job, g = HMRP.Shared.GetJobGrade(name, grade)
    if not job then
        name, grade = 'unemployed', 0
        job, g = HMRP.Shared.GetJobGrade(name, grade)
    end
    if onDuty == nil then onDuty = job.defaultDuty end
    return {
        name = name,
        label = job.label,
        type = job.type,
        grade = tonumber(grade),
        gradeLabel = g.label,
        salary = g.salary,
        isBoss = g.isBoss == true,
        bankAuth = g.isBoss == true and g.bankAuth ~= false,
        offDutyPay = job.offDutyPay == true,
        onDuty = onDuty == true,
    }
end

local function logTransaction(citizenid, account, action, amount, balance, reason)
    if not Config.LogTransactions then return end
    MySQL.insert('INSERT INTO hmrp_transactions (citizenid, account, action, amount, balance, reason) VALUES (?, ?, ?, ?, ?, ?)',
        { citizenid, account, action, amount, balance, (reason or ''):sub(1, 255) })
end

function HMRP.Functions.CreatePlayer(src, license, row)
    local self = {}
    self.Functions = {}

    local accounts = decode(row.accounts, {})
    for name, acc in pairs(Config.Accounts) do
        if type(accounts[name]) ~= 'number' then accounts[name] = acc.default end
    end

    local metadata = decode(row.metadata, {})
    for k, v in pairs(defaultMetadata()) do
        if metadata[k] == nil then metadata[k] = v end
    end

    self.PlayerData = {
        source = src,
        license = license,
        name = GetPlayerName(src),
        citizenid = row.citizenid,
        slot = row.slot,
        charinfo = {
            firstname = row.firstname,
            lastname = row.lastname,
            dob = row.dob,
            gender = row.gender,
            nationality = row.nationality,
            phone = row.phone,
        },
        accounts = accounts,
        job = HMRP.Functions.BuildJob(row.job, row.job_grade, row.job_duty == 1 or row.job_duty == true),
        metadata = metadata,
        position = decode(row.position, nil),
    }

    local function syncState()
        local state = Player(src).state
        state:set('citizenid', self.PlayerData.citizenid, true)
        state:set('job', {
            name = self.PlayerData.job.name,
            grade = self.PlayerData.job.grade,
            type = self.PlayerData.job.type,
            onDuty = self.PlayerData.job.onDuty,
        }, true)
    end

    function self.Functions.UpdateClient()
        TriggerClientEvent('hmrp:client:setPlayerData', src, self.PlayerData)
    end

    function self.Functions.GetData()
        return self.PlayerData
    end

    -- Money --------------------------------------------------------------
    local function moneyChanged(account, amount, action, reason)
        local balance = self.PlayerData.accounts[account]
        self.Functions.UpdateClient()
        TriggerClientEvent('hmrp:client:moneyChanged', src, account, amount, action, balance)
        TriggerEvent('hmrp:server:moneyChanged', src, account, amount, action, balance, reason)
        logTransaction(self.PlayerData.citizenid, account, action, amount, balance, reason)
    end

    local function sanitize(account, amount)
        if not Config.Accounts[account] then return nil end
        amount = tonumber(amount)
        if not amount or amount ~= amount or amount <= 0 or amount == math.huge then return nil end
        return math.floor(amount)
    end

    function self.Functions.GetMoney(account)
        return self.PlayerData.accounts[account] or 0
    end

    function self.Functions.AddMoney(account, amount, reason)
        amount = sanitize(account, amount)
        if not amount or amount <= 0 then return false end
        self.PlayerData.accounts[account] = self.PlayerData.accounts[account] + amount
        moneyChanged(account, amount, 'add', reason)
        return true
    end

    function self.Functions.RemoveMoney(account, amount, reason)
        amount = sanitize(account, amount)
        if not amount or amount <= 0 then return false end
        local current = self.PlayerData.accounts[account]
        if current - amount < 0 and not Config.Accounts[account].allowNegative then
            return false
        end
        self.PlayerData.accounts[account] = current - amount
        moneyChanged(account, amount, 'remove', reason)
        return true
    end

    function self.Functions.SetMoney(account, amount, reason)
        if not Config.Accounts[account] then return false end
        amount = math.floor(tonumber(amount) or -1)
        if amount < 0 and not Config.Accounts[account].allowNegative then return false end
        self.PlayerData.accounts[account] = amount
        moneyChanged(account, amount, 'set', reason)
        return true
    end

    -- Job ----------------------------------------------------------------
    function self.Functions.SetJob(name, grade)
        grade = tonumber(grade) or 0
        local job = HMRP.Shared.GetJobGrade(name, grade)
        if not job then return false end
        local old = self.PlayerData.job
        self.PlayerData.job = HMRP.Functions.BuildJob(name, grade)
        syncState()
        self.Functions.UpdateClient()
        TriggerClientEvent('hmrp:client:jobChanged', src, self.PlayerData.job, old)
        TriggerEvent('hmrp:server:jobChanged', src, self.PlayerData.job, old)
        return true
    end

    function self.Functions.SetDuty(onDuty)
        self.PlayerData.job.onDuty = onDuty == true
        syncState()
        self.Functions.UpdateClient()
        TriggerClientEvent('hmrp:client:dutyChanged', src, self.PlayerData.job.onDuty)
        TriggerEvent('hmrp:server:dutyChanged', src, self.PlayerData.job.onDuty)
    end

    -- Metadata -----------------------------------------------------------
    function self.Functions.GetMetadata(key)
        return self.PlayerData.metadata[key]
    end

    function self.Functions.SetMetadata(key, value, silent)
        if type(key) ~= 'string' then return end
        if key == 'hunger' or key == 'thirst' or key == 'stress' then
            value = math.max(0, math.min(100, tonumber(value) or 0))
        end
        self.PlayerData.metadata[key] = value
        if key == 'isDead' then Player(src).state:set('isDead', value == true, true) end
        if not silent then self.Functions.UpdateClient() end
    end

    function self.Functions.AddStatus(key, amount)
        local cur = tonumber(self.PlayerData.metadata[key]) or 0
        self.Functions.SetMetadata(key, cur + (tonumber(amount) or 0))
    end

    -- Persistence --------------------------------------------------------
    --- Persists the character. `wait` = true blocks until written (core-internal use).
    function self.Functions.Save(wait)
        local pd = self.PlayerData
        local ped = GetPlayerPed(src)
        if ped and ped ~= 0 then
            local c = GetEntityCoords(ped)
            if #(c - vector3(0, 0, 0)) > 1.0 and not pd.metadata.isDead then
                pd.position = { x = c.x, y = c.y, z = c.z, w = GetEntityHeading(ped) }
            end
            pd.metadata.armor = GetPedArmour(ped)
            local health = GetEntityHealth(ped)
            if health > 0 then pd.metadata.health = health end
        end
        local query = 'UPDATE hmrp_characters SET accounts = ?, job = ?, job_grade = ?, job_duty = ?, position = ?, metadata = ? WHERE citizenid = ?'
        local params = {
            json.encode(pd.accounts), pd.job.name, pd.job.grade, pd.job.onDuty and 1 or 0,
            pd.position and json.encode(pd.position) or nil, json.encode(pd.metadata), pd.citizenid,
        }
        if wait then MySQL.update.await(query, params) else MySQL.update(query, params) end
        HMRP.Shared.Debug(('saved %s (%s)'):format(pd.citizenid, src))
    end

    function self.Functions.Logout()
        HMRP.Functions.UnloadPlayer(src, true)
    end

    syncState()
    return self
end

--- Saves and removes a player from the active player list.
function HMRP.Functions.UnloadPlayer(src, toCharSelect)
    local p = HMRP.Players[src]
    if not p then return end
    local citizenid = p.PlayerData.citizenid
    p.Functions.Save(true)
    TriggerEvent('hmrp:server:playerUnloaded', src, citizenid)
    HMRP.Players[src] = nil
    if GetPlayerName(src) then
        Player(src).state:set('citizenid', nil, true)
        Player(src).state:set('job', nil, true)
        TriggerClientEvent('hmrp:client:playerUnloaded', src, toCharSelect)
    end
end

function HMRP.Functions.SaveAll()
    for _, p in pairs(HMRP.Players) do
        local ok, err = pcall(p.Functions.Save)
        if not ok then print('^1[hmrp] save failed: ' .. tostring(err) .. '^7') end
    end
end

CreateThread(function()
    while true do
        Wait(Config.AutoSaveInterval * 60000)
        HMRP.Functions.SaveAll()
        TriggerEvent('hmrp:server:autoSave')
    end
end)

AddEventHandler('txAdmin:events:serverShuttingDown', function()
    HMRP.Functions.SaveAll()
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    HMRP.Functions.SaveAll()
end)
