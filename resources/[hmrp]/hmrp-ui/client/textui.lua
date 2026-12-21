-- Text UI: a small prompt at the side of the screen.

local current = nil

local function ShowTextUI(text, options)
    options = options or {}
    local key = tostring(text) .. json.encode(options)
    if current == key then return end
    current = key
    Send('textui', { text = tostring(text), key = options.key, icon = options.icon, iconColor = options.iconColor,
        position = options.position or Config.TextUI.position, style = options.style })
end

local function HideTextUI()
    if not current then return end
    current = nil
    Send('textuiHide')
end

exports('ShowTextUI', ShowTextUI)
exports('HideTextUI', HideTextUI)
exports('IsTextUIOpen', function() return current ~= nil, current end)
