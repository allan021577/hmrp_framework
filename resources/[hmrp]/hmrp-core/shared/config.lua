Config = {}

Config.ServerName = 'HMRP'
Config.Debug = false

-- Characters ------------------------------------------------------------
Config.MaxCharacters = 3               -- default per user (hmrp_users.max_characters overrides)
Config.CitizenIdPrefix = 'HM'
Config.DefaultSpawn = vector4(-1037.74, -2737.95, 20.17, 329.0) -- LSIA arrivals
Config.SpawnAtLastPosition = true
Config.AutoSaveInterval = 5            -- minutes

Config.Models = {
    [0] = `mp_m_freemode_01`,          -- male
    [1] = `mp_f_freemode_01`,          -- female
}

-- Economy ---------------------------------------------------------------
-- Every account a character owns. Add your own (e.g. crypto) and it is
-- automatically persisted, synced, and usable through AddMoney/RemoveMoney.
Config.Accounts = {
    cash = { label = 'Cash', default = 500,  allowNegative = false },
    bank = { label = 'Bank', default = 5000, allowNegative = false },
}

Config.LogTransactions = true          -- write every money change to hmrp_transactions

Config.Paycheck = {
    enabled = true,
    interval = 15,                     -- minutes
    account = 'bank',
    fromSociety = false,               -- true = salaries are paid out of the job's society account
    requireDuty = true,                -- only pay players that are on duty (unemployed is always paid)
}

Config.Transfer = {
    maxAmount = 1000000,
    cooldown = 2,                      -- seconds between bank actions per player
}

Config.ATMModels = {
    `prop_atm_01`, `prop_atm_02`, `prop_atm_03`, `prop_fleeca_atm`,
}

Config.Banks = {
    { label = 'Fleeca Bank', coords = vector3(149.9, -1040.5, 29.37) },
    { label = 'Fleeca Bank', coords = vector3(314.2, -278.6, 54.17) },
    { label = 'Fleeca Bank', coords = vector3(-350.9, -49.6, 49.04) },
    { label = 'Fleeca Bank', coords = vector3(-1213.0, -330.9, 37.79) },
    { label = 'Fleeca Bank', coords = vector3(-2962.6, 482.6, 15.70) },
    { label = 'Fleeca Bank', coords = vector3(1175.1, 2706.8, 38.09) },
    { label = 'Pacific Standard', coords = vector3(247.4, 222.9, 106.29) },
    { label = 'Blaine County Savings', coords = vector3(-112.2, 6469.3, 31.63) },
}
Config.BankInteractDistance = 3.0

-- Status ----------------------------------------------------------------
Config.Status = {
    enabled = true,
    tick = 60,                         -- seconds between status updates
    hungerRate = 1.0,                  -- points removed per tick
    thirstRate = 1.5,
    starvingDamage = 5,                -- health removed per tick when hunger or thirst is 0
}

-- Death / Respawn -------------------------------------------------------
Config.Death = {
    respawnTime = 180,                 -- seconds before a player may respawn
    respawnFee = 500,                  -- removed from bank on respawn
    hospital = vector4(298.67, -584.53, 43.26, 72.0),
    clearInventoryOnRespawn = false,
}

-- Permissions -----------------------------------------------------------
-- Permission checks use ACE: HasPermission(src, 'admin') => IsPlayerAceAllowed(src, 'hmrp.admin')
-- server.cfg: add_ace group.admin hmrp.admin allow
Config.PermissionPrefix = 'hmrp.'
