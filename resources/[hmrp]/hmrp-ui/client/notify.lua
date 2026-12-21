-- Notifications

local SOUNDS = {
    success = { 'CHALLENGE_UNLOCKED', 'HUD_AWARDS' },
    error = { 'ERROR', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    warning = { 'Hack_Failed', 'DLC_HEIST_BIOLAB_PREP_HACKING_SOUNDS' },
    info = { 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
}

--- Notify('Text', 'success', 5000) or Notify({ title, description, type, duration, icon, iconColor, position, id, sound })
function Notify(data, nType, duration)
    if type(data) ~= 'table' then
        data = { description = tostring(data), type = nType, duration = duration }
    end
    data.type = data.type or 'info'
    if data.type == 'primary' or data.type == 'inform' then data.type = 'info' end
    data.duration = tonumber(data.duration) or Config.Notify.duration
    if data.title == nil and data.description == nil then data.description = '' end
    Send('notify', data)
    if Config.Notify.sound and data.sound ~= false then
        local s = SOUNDS[data.type] or SOUNDS.info
        PlaySoundFrontend(-1, s[1], s[2], true)
    end
end

exports('Notify', Notify)
RegisterNetEvent('hmrp-ui:notify', Notify)
