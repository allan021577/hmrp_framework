Config = {}

Config.ServerName = 'HMRP'
Config.Debug = false

-- Characters ------------------------------------------------------------
Config.MaxCharacters = 3               -- default per user (hmrp_users.max_characters overrides)
Config.CitizenIdPrefix = 'HM'
Config.DefaultSpawn = vector4(-1037.74, -2737.95, 20.17, 329.0) -- LSIA arrivals
Config.SpawnAtLastPosition = true
Config.AutoSaveInterval = 5            -- minutes

-- Character selection scene: preview ped position, camera placed in front of it
Config.Selection = {
    ped = vector4(-1037.74, -2737.95, 20.17, 329.0),
    camDistance = 2.6,
    camHeight = 0.35,
}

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
    maxAmount = 1000000,               -- largest single TransferMoney() amount
}
-- Banks, ATMs, cards, savings and invoices live in hmrp-banking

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

-- The front passenger stays in their seat when the driver gets out (GTA slides them over).
-- Players can still move over with /shuff or the radial menu's Seats option.
Config.DisableSeatShuffle = true

-- Riders don't get a helmet put on automatically when they get on a motorcycle or bicycle.
-- Helmets worn as clothing (appearance) are not touched.
Config.DisableAutoHelmet = true
