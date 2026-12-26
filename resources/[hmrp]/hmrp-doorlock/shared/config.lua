Config = {}

-- How players open doors. Both can be on at once.
Config.UseKey = true              -- show a prompt near the door and press the key
Config.Key = 'E'                  -- default key (players can rebind it in Settings > Key Bindings > FiveM)
Config.UseTarget = true           -- add "Lock / Unlock" options to the door in the third eye (hmrp-target)

Config.DefaultDistance = 2.0      -- how close you must be to use a door (per door: distance = 3.0)
Config.ShowLockedToAll = true     -- show "Locked" next to doors you can't open (no key shown)
Config.Animation = true           -- play a key / keycard animation when you lock or unlock
Config.AdminAccess = true         -- players with the admin permission can open every door

-- Sounds played for everyone near a door when its state changes. Set to false to turn off.
Config.Sounds = {
    lock   = { name = 'Keycard_Fail', set = 'DLC_HEISTS_BIOLAB_FINALE_SOUNDS' },
    unlock = { name = 'Keycard_Success', set = 'DLC_HEISTS_BIOLAB_FINALE_SOUNDS' },
    denied = { name = 'ERROR', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
}

-- Lockpicking doors that have lockpick = true
Config.Lockpick = {
    item = 'lockpick',            -- same item as the vehicle lockpick
    difficulty = { 'easy', 'easy', 'medium' },   -- default skill check rounds (per door: lockpickDifficulty)
    keys = { 'e' },
    breakChance = 35,             -- % chance the lockpick breaks when you fail
    alertChance = 60,             -- % chance police get an alert (success or fail)
    alertJobs = { sasp = true },
    blipTime = 60,                -- seconds the alert blip stays on the map
}

-- Doors with a passcode show a keypad. Wrong codes lock the keypad for a while.
Config.Passcode = {
    attempts = 3,
    lockout = 60,                 -- seconds
}

Config.AdminPermission = 'admin'  -- who can use /doorlock (create, edit and delete doors in game)

-- Doors from this file are added every time the resource starts.
-- Doors made in game with /doorlock are saved in the database (hmrp_doors) instead.
-- The quickest way to add a door is /doorlock in game; use this file for doors you want in version control.
--
-- Fields (only id, label, doors and one way to open it are needed):
--   id        unique text id
--   label     name shown in menus and alerts
--   doors     one or two door objects: { model = `hash` or 'name', coords = vec3(...) }
--             two doors open and lock together (double doors)
--   locked    locked when the server starts (default true)
--   distance  how close you need to be (default Config.DefaultDistance)
--   autoLock  lock again this many seconds after it is opened (0 = never)
--   jobs      { sasp = 0 }   -- job name and the lowest grade allowed
--   jobTypes  { leo = 0 }    -- any job of this type (police, sheriff...) and lowest grade
--   onDuty    true to need the job and to be on duty
--   items     { 'police_keycard' } -- any of these items opens it
--   removeItem  true to take the item when it is used (one use keycards)
--   citizenids { 'ABC12345' } -- these characters can open it
--   passcode  '1234' -- a keypad code (never sent to players)
--   lockpick  true to allow lockpicking;  lockpickDifficulty = { 'medium', 'hard' }
--   gate      true for sliding gates and garage doors (they open on their own when unlocked)
--   hidePrompt  true to never show the prompt (for doors opened by other scripts)
Config.Doors = {
    -- Mission Row police station (unmodified map). Check the positions in game before going live.
    {
        id = 'mrpd_front', label = 'Mission Row - Front doors', locked = false,
        jobTypes = { leo = 0 }, onDuty = true, distance = 2.5,
        doors = {
            { model = 'v_ilev_ph_door01', coords = vec3(434.7479, -980.6184, 30.83926) },
            { model = 'v_ilev_ph_door002', coords = vec3(434.7479, -983.2151, 30.83926) },
        },
    },
    {
        id = 'mrpd_locker', label = 'Mission Row - Locker room',
        jobTypes = { leo = 0 },
        doors = { { model = 'v_ilev_ph_gendoor004', coords = vec3(449.6983, -986.4698, 30.68959) } },
    },
    {
        id = 'mrpd_captain', label = 'Mission Row - Captain\'s office',
        jobs = { sasp = 10 },     -- Lieutenant and up
        doors = { { model = 'v_ilev_ph_gendoor002', coords = vec3(447.2363, -980.6301, 30.68959) } },
    },
    {
        id = 'mrpd_cells', label = 'Mission Row - Cells',
        jobTypes = { leo = 0 }, autoLock = 10,
        doors = { { model = 'v_ilev_ph_cellgate', coords = vec3(463.8150, -992.6862, 24.91487) } },
    },
    {
        id = 'mrpd_roof', label = 'Mission Row - Roof',
        jobTypes = { leo = 0 }, items = { 'police_keycard' },
        doors = { { model = 'v_ilev_gtdoor02', coords = vec3(464.3613, -984.6780, 43.83443) } },
    },
    {
        id = 'mrpd_backdoors', label = 'Mission Row - Back doors',
        jobTypes = { leo = 0 }, distance = 2.5,
        doors = {
            { model = 'v_ilev_rc_door2', coords = vec3(467.3716, -1014.452, 26.53623) },
            { model = 'v_ilev_rc_door2', coords = vec3(469.9679, -1014.452, 26.53623) },
        },
    },
    {
        id = 'mrpd_gate', label = 'Mission Row - Garage gate',
        jobTypes = { leo = 0 }, gate = true, distance = 10.0, autoLock = 20,
        doors = { { model = 'hei_prop_station_gate', coords = vec3(488.8948, -1017.212, 27.14935) } },
    },
}
