-- NUI bridge and focus handling shared by every component.

function Send(action, data) SendNUIMessage({ action = action, data = data }) end

-- Several components can want focus at once (a context menu that opens a
-- dialog). Focus stays on while anyone holds it.
local holders = {}

function Focus(owner, on, mouse)
    holders[owner] = on and { mouse = mouse ~= false } or nil
    local any, wantMouse = false, false
    for _, h in pairs(holders) do any = true if h.mouse then wantMouse = true end end
    SetNuiFocus(any, any and wantMouse)
    SetNuiFocusKeepInput(false)
end

function HasFocus(owner) return holders[owner] ~= nil end

--- Calls a function that may belong to another resource without breaking ours
function SafeCall(fn, ...)
    if not fn then return end
    local ok, err = pcall(fn, ...)
    if not ok then print('^1[hmrp-ui] callback error: ' .. tostring(err) .. '^7') end
end

CreateThread(function()
    Wait(500)
    Send('init', {
        theme = Config.Theme,
        notify = Config.Notify,
        progress = Config.Progress,
        textui = Config.TextUI,
    })
end)

RegisterNUICallback('ready', function(_, cb)
    cb({ theme = Config.Theme, notify = Config.Notify, progress = Config.Progress, textui = Config.TextUI })
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then SetNuiFocus(false, false) end
end)
