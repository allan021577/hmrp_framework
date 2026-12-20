local hudVisible = false

-- hmrp-hud replaces this HUD while it is running
local function externalHud() return GetResourceState('hmrp-hud') == 'started' end

local function pushHud()
    local pd = HMRP.PlayerData
    if not pd or not pd.accounts then return end
    local ped = PlayerPedId()
    SendNUIMessage({
        action = 'hud',
        show = hudVisible and not IsPauseMenuActive() and not externalHud(),
        data = {
            cash = pd.accounts.cash,
            bank = pd.accounts.bank,
            job = pd.job and (pd.job.label .. ' - ' .. pd.job.gradeLabel) or '',
            onDuty = pd.job and pd.job.onDuty,
            hunger = pd.metadata and pd.metadata.hunger or 100,
            thirst = pd.metadata and pd.metadata.thirst or 100,
            health = math.max(0, GetEntityHealth(ped) - 100),
            armor = GetPedArmour(ped),
            id = GetPlayerServerId(PlayerId()),
        },
    })
end

AddEventHandler('hmrp:client:playerLoaded', function()
    hudVisible = true
    pushHud()
end)

AddEventHandler('hmrp:client:onLogout', function()
    hudVisible = false
    SendNUIMessage({ action = 'hud', show = false })
end)

AddEventHandler('hmrp:client:onPlayerDataUpdate', pushHud)

RegisterNetEvent('hmrp:client:moneyChanged', function(account, amount, action)
    if action == 'set' or externalHud() then return end
    SendNUIMessage({ action = 'moneyChange', account = account, amount = amount, add = action == 'add' })
end)

RegisterNetEvent('hmrp:client:statusTick', function(_, _, damage)
    if damage and damage > 0 and HMRP.IsLoggedIn then
        local ped = PlayerPedId()
        SetEntityHealth(ped, math.max(0, GetEntityHealth(ped) - damage))
    end
end)

CreateThread(function()
    while true do
        if hudVisible then
            pushHud()
            Wait(500)
        else
            Wait(1000)
        end
    end
end)

-- Hide default GTA money / ammo HUD components
CreateThread(function()
    while true do
        if HMRP.IsLoggedIn then
            HideHudComponentThisFrame(3)  -- cash
            HideHudComponentThisFrame(4)  -- mp cash
            HideHudComponentThisFrame(13) -- cash change
            Wait(0)
        else
            Wait(500)
        end
    end
end)

RegisterCommand('togglehud', function()
    if externalHud() then return TriggerEvent('hmrp-hud:client:toggle') end
    hudVisible = not hudVisible
    pushHud()
end, false)
