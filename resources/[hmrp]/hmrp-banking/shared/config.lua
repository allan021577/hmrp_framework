Config = {}

Config.Debug = false

-- Locations ----------------------------------------------------------------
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
Config.BankBlip = { sprite = 108, colour = 2, scale = 0.75 }
Config.BankDistance = 3.0

Config.ATMModels = {
    `prop_atm_01`, `prop_atm_02`, `prop_atm_03`, `prop_fleeca_atm`,
}

-- Limits -------------------------------------------------------------------
Config.MaxAmount = 1000000          -- largest single deposit / withdrawal / transfer
Config.Cooldown = 1                 -- seconds between banking actions per player

-- Extra accounts -------------------------------------------------------------
-- The character's main (checking) account is the hmrp-core 'bank' balance,
-- so paychecks, shops and every other script keep working with it.
Config.Accounts = {
    maxSavings = 1,                 -- savings accounts per character (earn interest)
    maxShared = 2,                  -- shared accounts a character may own
    maxMembers = 5,                 -- members per shared account (excluding owner)
    openingFee = 0,                 -- charged from checking when opening an account
}

Config.Savings = {
    interestRate = 0.005,           -- 0.5% per payout
    interval = 60,                  -- minutes between payouts
    maxPayout = 2500,               -- cap per account per payout
}

-- Mobile banking in hmrp-phone (checking balance, transfers, invoices) -------
Config.Mobile = {
    enabled = true,
    requireItem = 'phone',          -- false to allow without the item
}

-- Cards & ATMs ---------------------------------------------------------------
Config.Card = {
    item = 'bank_card',
    fee = 100,                      -- cost of a new / replacement card
    maxAttempts = 3,                -- wrong PINs before the card locks
}

Config.ATM = {
    dailyLimit = 10000,             -- max withdrawn per card owner per day (resets on restart)
    fastCash = { 100, 500, 1000, 2500 },
    sessionTime = 300,              -- seconds an ATM login stays valid
}

-- Invoices -----------------------------------------------------------------
Config.Invoices = {
    jobs = { sasp = 0, sams = 0, cruisincraftsman = 0, sandyshoresmotors = 0, doj = 0, taxi = 0 },   -- job = min grade allowed to bill (on duty)
    allowPersonal = true,           -- anyone can send personal invoices (paid to their checking)
    commission = 0.10,              -- share of a job invoice paid to the employee who sent it
    maxAmount = 100000,
    distance = 5.0,                 -- max distance to the person being billed
}
