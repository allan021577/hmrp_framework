-- Server side: send notifications to players.
--   exports['hmrp-ui']:Notify(source, 'Saved', 'success')
--   exports['hmrp-ui']:Notify(source, { title = 'Bank', description = 'Paid $50', type = 'success' })
--   source -1 sends to everyone

local function Notify(src, data, nType, duration)
    TriggerClientEvent('hmrp-ui:notify', src, data, nType, duration)
end

exports('Notify', Notify)
