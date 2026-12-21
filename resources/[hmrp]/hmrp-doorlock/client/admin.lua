-- /doorlock: create, edit, delete, lock and teleport to doors in game.

local function run(fn, ...)
    local args = table.pack(...)
    CreateThread(function() fn(table.unpack(args, 1, args.n)) end)
end

local function notify(text, t) UI.Notify({ title = 'Door lock', description = text, type = t or 'info', icon = 'fas fa-door-closed' }) end

---------------------------------------------------------------------------
-- Text <-> tables for the form
---------------------------------------------------------------------------
local function trim(s) return (s:gsub('^%s+', ''):gsub('%s+$', '')) end

local function split(text)
    local out = {}
    for part in tostring(text or ''):gmatch('[^,;]+') do
        part = trim(part)
        if part ~= '' then out[#out + 1] = part end
    end
    return out
end

-- "police:2, mechanic" -> { police = 2, mechanic = 0 }
local function parseGrades(text)
    local out, any = {}, false
    for _, part in ipairs(split(text)) do
        local name, grade = part:match('^([%w_%-]+)%s*[:=%s]?%s*(%d*)$')
        if name then out[name] = tonumber(grade) or 0 any = true end
    end
    return any and out or nil
end

local function gradesText(t)
    if not t then return '' end
    local out = {}
    for k, v in pairs(t) do out[#out + 1] = v > 0 and ('%s:%d'):format(k, v) or k end
    table.sort(out)
    return table.concat(out, ', ')
end

local function listText(t) return t and table.concat(t, ', ') or '' end
local function parseList(text) local l = split(text) return #l > 0 and l or nil end

local DIFFS = { { value = 'easy', label = 'Easy' }, { value = 'medium', label = 'Medium' }, { value = 'hard', label = 'Hard' } }

--- Shows the door form. Returns the door fields, or nil if cancelled.
local function doorForm(heading, d)
    d = d or {}
    local diff = d.lockpickDifficulty and d.lockpickDifficulty[#d.lockpickDifficulty] or 'medium'
    local v = UI.Input(heading, {
        { type = 'input', label = 'Name', required = true, default = d.label or '', placeholder = 'Mission Row - Armoury', icon = 'fas fa-tag', max = 64 },
        { type = 'input', label = 'Jobs', default = gradesText(d.jobs), placeholder = 'police:2, ambulance',
          description = 'Job name and lowest grade. No grade means every grade.', icon = 'fas fa-briefcase' },
        { type = 'input', label = 'Job types', default = gradesText(d.jobTypes), placeholder = 'leo', icon = 'fas fa-shield-halved' },
        { type = 'input', label = 'Items', default = listText(d.items), placeholder = 'police_keycard', icon = 'fas fa-id-card' },
        { type = 'input', label = 'Citizen IDs', default = listText(d.citizenids), placeholder = 'ABC12345, XYZ98765', icon = 'fas fa-user' },
        { type = 'input', label = 'Keypad code', default = d.passcode or '', placeholder = 'Leave empty for no keypad', icon = 'fas fa-keyboard', max = 16 },
        { type = 'number', label = 'Distance (m)', default = d.distance or Config.DefaultDistance, min = 1, max = 30, step = 0.5 },
        { type = 'number', label = 'Lock again after (seconds, 0 = never)', default = d.autoLock or 0, min = 0, max = 3600 },
        { type = 'checkbox', label = 'Locked when the server starts', checked = d.locked ~= false },
        { type = 'checkbox', label = 'Job must be on duty', checked = d.onDuty == true },
        { type = 'checkbox', label = 'Take the item when used (one-use keycards)', checked = d.removeItem == true },
        { type = 'checkbox', label = 'Can be lockpicked', checked = d.lockpick == true },
        { type = 'select', label = 'Lockpick difficulty', options = DIFFS, default = diff, required = true },
        { type = 'checkbox', label = 'Gate or garage door (opens by itself)', checked = d.gate == true },
        { type = 'checkbox', label = 'Hide the prompt (opened by another script)', checked = d.hidePrompt == true },
    }, { submit = 'Save door', size = 'lg' })
    if not v then return nil end
    local diffs = { easy = { 'easy', 'easy' }, medium = { 'easy', 'medium', 'medium' }, hard = { 'medium', 'hard', 'hard' } }
    return {
        label = v[1],
        jobs = parseGrades(v[2]),
        jobTypes = parseGrades(v[3]),
        items = parseList(v[4]),
        citizenids = parseList(v[5]),
        passcode = v[6] and trim(tostring(v[6])) ~= '' and trim(tostring(v[6])) or nil,
        distance = tonumber(v[7]) or Config.DefaultDistance,
        autoLock = tonumber(v[8]) or 0,
        locked = v[9] == true,
        onDuty = v[10] == true,
        removeItem = v[11] == true,
        lockpick = v[12] == true,
        lockpickDifficulty = diffs[v[13] or 'medium'],
        gate = v[14] == true,
        hidePrompt = v[15] == true,
    }
end

local function hasAnyAccess(data)
    return data.jobs or data.jobTypes or data.items or data.citizenids or data.passcode or data.lockpick
end

---------------------------------------------------------------------------
-- Picking door objects
---------------------------------------------------------------------------
local function rotationToDirection(rot)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local n = math.abs(math.cos(x))
    return vector3(-math.sin(z) * n, math.cos(z) * n, math.sin(x))
end

local function aimedObject()
    local ped = PlayerPedId()
    local cam = GetGameplayCamCoord()
    local dest = cam + rotationToDirection(GetGameplayCamRot(2)) * 15.0
    local h = StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, dest.x, dest.y, dest.z, 511, ped, 4)
    local _, hit, _, _, entity = GetShapeTestResult(h)
    if (hit == 1 or hit == true) and entity ~= 0 and GetEntityType(entity) == 3 then return entity end
end

local function knownDoorAt(model, coords)
    for _, d in pairs(Doors) do
        for _, p in ipairs(d.doors) do
            if p.model == model and #(p.coords - coords) < 0.5 then return d end
        end
    end
end

--- Aim at one or two door objects. Returns { { model, coords } } or nil if cancelled.
local function pickDoors()
    local picked, outlined = {}, {}
    local hover = nil
    local function outline(e, on)
        if not e or not DoesEntityExist(e) then return end
        SetEntityDrawOutline(e, on)
        outlined[e] = on or nil
    end
    SetEntityDrawOutlineColor(124, 92, 255, 255)
    SetEntityDrawOutlineShader(1)
    local result
    while true do
        local text = #picked == 0 and 'Aim at the door and press E · ENTER when done · BACKSPACE cancels'
            or 'One door picked · E adds the second (double doors) · ENTER saves · BACKSPACE cancels'
        UI.ShowTextUI(text, { key = 'E', icon = 'fas fa-crosshairs', iconColor = '#7c5cff' })
        DisablePlayerFiring(PlayerId(), true)
        for _, c in ipairs({ 24, 25, 38, 140, 141, 142, 177, 191, 200, 199, 257, 263, 264 }) do DisableControlAction(0, c, true) end

        local e = aimedObject()
        local isPicked = false
        for _, p in ipairs(picked) do if p.entity == e then isPicked = true end end
        if e ~= hover then
            if hover then
                local keep = false
                for _, p in ipairs(picked) do if p.entity == hover then keep = true end end
                if not keep then outline(hover, false) end
            end
            hover = e
            if e then outline(e, true) end
        end

        if IsDisabledControlJustPressed(0, 38) and e and not isPicked then
            local model, coords = GetEntityModel(e), GetEntityCoords(e)
            local known = knownDoorAt(model, coords)
            if known then
                notify(('That door is already set up: %s'):format(known.label), 'error')
            else
                picked[#picked + 1] = { entity = e, model = model, coords = coords }
                PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
                if #picked == 2 then result = picked break end
            end
        elseif IsDisabledControlJustPressed(0, 191) then
            if #picked > 0 then result = picked break end
            notify('Pick at least one door first', 'error')
        elseif IsDisabledControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 200) or IsDisabledControlJustPressed(0, 199) then
            break
        end
        Wait(0)
    end
    for ent in pairs(outlined) do if type(ent) == 'number' and DoesEntityExist(ent) then SetEntityDrawOutline(ent, false) end end
    UI.HideTextUI()
    if not result then return nil end
    local out = {}
    for i, p in ipairs(result) do out[i] = { model = p.model, coords = { x = p.coords.x, y = p.coords.y, z = p.coords.z } } end
    return out
end

---------------------------------------------------------------------------
-- Menus
---------------------------------------------------------------------------
local openAdmin

local function save(data, editId)
    local ok, res = HMRP.Functions.AwaitCallback('hmrp-doorlock:server:adminSave', data, editId)
    if ok then notify(editId and 'Door saved' or 'Door created', 'success') else notify(res or 'Could not save the door', 'error') end
    return ok
end

local function createDoor()
    UI.HideContext()
    local parts = pickDoors()
    if not parts then return notify('Cancelled') end
    local data = doorForm(#parts == 2 and 'New double door' or 'New door')
    if not data then return notify('Cancelled') end
    if not hasAnyAccess(data) then
        local a = UI.Alert({ header = 'Nobody can open this door', content = 'You did not add jobs, items, citizen IDs, a keypad code or lockpicking. Only admins will be able to open it.\n\nSave it anyway?', cancel = true })
        if a ~= 'confirm' then return end
    end
    data.doors = parts
    save(data)
end

local function editDoor(d)
    local data = doorForm('Edit door', d)
    if not data then return end
    data.doors = d.doors
    if save(data, d.id) then openAdmin() end
end

local function deleteDoor(d)
    local a = UI.Alert({ header = 'Delete door?', content = ('**%s** will be removed for everyone.'):format(d.label), cancel = true,
        labels = { confirm = 'Delete', cancel = 'Keep' } })
    if a ~= 'confirm' then return openAdmin() end
    local ok, err = HMRP.Functions.AwaitCallback('hmrp-doorlock:server:adminDelete', d.id)
    if ok then notify('Door deleted', 'success') else notify(err or 'Could not delete', 'error') end
    openAdmin()
end

local ORIGIN = { db = 'Made in game', config = 'Config file' }

local function doorMenu(d, dist)
    local editable = d.origin == 'db'
    local who = {}
    if d.jobs then who[#who + 1] = 'Jobs: ' .. gradesText(d.jobs) end
    if d.jobTypes then who[#who + 1] = 'Job types: ' .. gradesText(d.jobTypes) end
    if d.items then who[#who + 1] = 'Items: ' .. listText(d.items) end
    if d.citizenids then who[#who + 1] = ('%d citizen IDs'):format(#d.citizenids) end
    if d.passcode then who[#who + 1] = 'Keypad' end
    if d.lockpick then who[#who + 1] = 'Lockpickable' end
    UI.RegisterContext({
        id = 'hmrp_doorlock_door', title = d.label, menu = 'hmrp_doorlock_admin',
        options = {
            { title = ('%s · %.0f m away'):format(ORIGIN[d.origin] or ('Added by ' .. tostring(d.origin)), dist),
              description = #who > 0 and table.concat(who, ' · ') or 'Admins only', icon = 'fas fa-circle-info', readOnly = true },
            { title = d.locked and 'Unlock' or 'Lock', icon = d.locked and 'fas fa-lock-open' or 'fas fa-lock',
              iconColor = d.locked and '#22c55e' or '#ef4444',
              onSelect = function() run(function()
                  local ok, locked = HMRP.Functions.AwaitCallback('hmrp-doorlock:server:adminToggle', d.id)
                  if ok then notify(locked and 'Locked' or 'Unlocked', 'success') end
                  openAdmin()
              end) end },
            { title = 'Teleport to it', icon = 'fas fa-location-arrow',
              onSelect = function()
                  local c = d.center
                  SetPedCoordsKeepVehicle(PlayerPedId(), c.x, c.y, c.z - 0.5)
              end },
            { title = 'Edit', icon = 'fas fa-pen', disabled = not editable,
              description = editable and nil or 'Change this one in hmrp-doorlock/shared/config.lua',
              onSelect = function() run(editDoor, d) end },
            { title = 'Delete', icon = 'fas fa-trash', iconColor = '#ef4444', disabled = not editable,
              onSelect = function() run(deleteDoor, d) end },
        },
    })
    UI.ShowContext('hmrp_doorlock_door')
end

openAdmin = function()
    local list = HMRP.Functions.AwaitCallback('hmrp-doorlock:server:adminDoors')
    if not list then return end
    local pos = GetEntityCoords(PlayerPedId())
    for _, d in ipairs(list) do
        d.dist = #(pos - d.center)
        for _, p in ipairs(d.doors) do p.coords = vector3(p.coords.x, p.coords.y, p.coords.z) end
        local live = Doors[d.id]
        d.locked = live and live.locked or d.locked
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    local options = {
        { title = 'Add a door', description = 'Aim at a door (or two, for double doors) and fill in who can open it',
          icon = 'fas fa-plus', iconColor = '#7c5cff', onSelect = function() run(createDoor) end },
    }
    for i, d in ipairs(list) do
        if i > 60 then break end
        options[#options + 1] = {
            title = d.label,
            description = ('%s · %.0f m%s'):format(d.locked and 'Locked' or 'Unlocked', d.dist, d.origin == 'db' and '' or ' · config'),
            icon = d.locked and 'fas fa-lock' or 'fas fa-lock-open', iconColor = d.locked and '#ef4444' or '#22c55e',
            arrow = true,
            onSelect = function() doorMenu(d, d.dist) end,
        }
    end
    UI.RegisterContext({ id = 'hmrp_doorlock_admin', title = ('Doors (%d)'):format(#list), options = options })
    UI.ShowContext('hmrp_doorlock_admin')
end

RegisterNetEvent('hmrp-doorlock:client:admin', function() openAdmin() end)
