-- hmrp-ui for your own resources.  fxmanifest.lua:  shared_script '@hmrp-ui/import.lua'
-- Client functions that wait for the player (Progress, Alert, Input, SkillCheck)
-- block in *your* resource's thread.

UI = {}
local ui = exports['hmrp-ui']

if IsDuplicityVersion() then
    --- UI.Notify(source, { title, description, type, duration, icon, iconColor, position, id })
    function UI.Notify(src, data, nType, duration) ui:Notify(src, data, nType, duration) end
    return
end

local function await(fn, ...)
    local p = promise.new()
    fn(function(...) p:resolve(table.pack(...)) end, ...)
    local r = Citizen.Await(p)
    return table.unpack(r, 1, r.n)
end

--- UI.Notify('Saved', 'success') or UI.Notify({ title = 'Bank', description = 'Paid $50', type = 'success' })
function UI.Notify(data, nType, duration) ui:Notify(data, nType, duration) end

--- Progress bar. Returns true when it finished, false if cancelled.
--- { label, duration, type = 'bar'|'circle', canCancel, useWhileDead, allowRagdoll, allowSwimming, allowCuffed, allowFalling,
---   anim = { dict, clip, flag, scenario, blendIn, blendOut }, prop = { model, bone, pos = vec3, rot = vec3 } or a list of them,
---   disable = { move, car, combat, mouse, sprint } }
function UI.Progress(data) return await(function(cb) ui:StartProgress(data, cb) end) end
function UI.ProgressCircle(data) data = data or {} data.type = 'circle' return UI.Progress(data) end
function UI.ProgressActive() return ui:ProgressActive() end
function UI.CancelProgress() ui:CancelProgress() end

--- Alert. Returns 'confirm' or 'cancel'.  { header, content, centered, cancel = true, labels = { confirm, cancel }, size }
function UI.Alert(data) return await(function(cb) ui:Alert(data, cb) end) end

--- Input dialog. Returns a list of values (by row) or nil if cancelled.
--- rows: { type = 'input'|'number'|'textarea'|'select'|'multi-select'|'checkbox'|'slider'|'color'|'date'|'time', label, description,
---         placeholder, default, required, min, max, step, options = { { value, label } }, icon, disabled, password }
function UI.Input(heading, rows, options) return await(function(cb) ui:Input(heading, rows, options, cb) end) end

--- Skill check. Returns true or false.  difficulty: 'easy'|'medium'|'hard' or { areaSize = 50, speedMultiplier = 1 }, or a list
--- keys: list of keys to press, e.g. { 'e' } (default) or { 'w', 'a', 's', 'd' }
function UI.SkillCheck(difficulty, keys) return await(function(cb) ui:SkillCheck(difficulty, keys, cb) end) end
function UI.SkillCheckActive() return ui:SkillCheckActive() end

--- Context menus
function UI.RegisterContext(menu) ui:RegisterContext(menu) end
function UI.ShowContext(id) ui:ShowContext(id) end
function UI.HideContext() ui:HideContext() end
function UI.GetOpenContext() return ui:GetOpenContext() end

--- Radial menu
function UI.AddRadialItem(item) ui:AddRadialItem(item) end
function UI.RemoveRadialItem(id) ui:RemoveRadialItem(id) end
function UI.RegisterRadial(menu) ui:RegisterRadial(menu) end
function UI.HideRadial() ui:HideRadial() end
function UI.DisableRadial(state) ui:DisableRadial(state) end

--- Text UI.  UI.ShowTextUI('Open the shop', { key = 'E', icon = 'fas fa-store', position = 'right-center' })
function UI.ShowTextUI(text, options) ui:ShowTextUI(text, options) end
function UI.HideTextUI() ui:HideTextUI() end
function UI.IsTextUIOpen() return ui:IsTextUIOpen() end
