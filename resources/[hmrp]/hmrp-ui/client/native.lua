-- Hides the game's own notifications and HUD text (see Config.Native).

local N = Config.Native
local SNIPER = 3082541095

local components = {}
if N.vehicleName then components[#components + 1] = 6 components[#components + 1] = 8 end
if N.areaName then components[#components + 1] = 7 components[#components + 1] = 9 end
if N.helpText then components[#components + 1] = 10 end
if N.cash then components[#components + 1] = 3 components[#components + 1] = 4 components[#components + 1] = 13 end
if N.subtitles then components[#components + 1] = 15 end
if N.weaponStats then components[#components + 1] = 20 end

CreateThread(function()
    if N.feed then ThefeedFlushQueue() end
    while true do
        if N.feed then ThefeedHideThisFrame() end
        for i = 1, #components do HideHudComponentThisFrame(components[i]) end
        if N.reticle then
            local _, weapon = GetCurrentPedWeapon(PlayerPedId(), true)
            if GetWeapontypeGroup(weapon) ~= SNIPER then HideHudComponentThisFrame(14) end
        end
        Wait(0)
    end
end)
