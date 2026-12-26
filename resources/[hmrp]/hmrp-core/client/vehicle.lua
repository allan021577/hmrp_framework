-- Vehicle behaviour: the front passenger stays put when the driver gets out (GTA normally slides
-- them into the driver's seat; /shuff moves over on purpose), and no automatic bike helmet.

local PREVENT_AUTO_SHUFFLE = 184   -- ped config flag: don't shuffle to the driver's seat on your own
local AUTO_HELMET = 35             -- ped config flag: put a helmet on when getting on a bike
local TASK_SHUFFLE = 165           -- CTaskInVehicleSeatShuffle
local shuffling = false

if Config.DisableSeatShuffle or Config.DisableAutoHelmet then
    CreateThread(function()
        while true do
            local ped = PlayerPedId()
            -- re-applied every time: the ped changes on respawn and on model/appearance changes
            if Config.DisableAutoHelmet then SetPedConfigFlag(ped, AUTO_HELMET, false) end
            if Config.DisableSeatShuffle and not shuffling then SetPedConfigFlag(ped, PREVENT_AUTO_SHUFFLE, true) end
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and Config.DisableSeatShuffle and not shuffling then
                -- backup for vehicles where the flag is ignored: put the passenger back in their seat
                if GetPedInVehicleSeat(veh, 0) == ped and GetIsTaskActive(ped, TASK_SHUFFLE) then
                    SetPedIntoVehicle(ped, veh, 0)
                end
                Wait(0)
            else
                Wait(500)
            end
        end
    end)
end

local function shuffle()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then return HMRP.Functions.Notify('You are not in a vehicle', 'error') end
    if GetPedInVehicleSeat(veh, 0) ~= ped then return HMRP.Functions.Notify('Only the front passenger can slide over', 'error') end
    if not IsVehicleSeatFree(veh, -1) then return HMRP.Functions.Notify('The driver\'s seat is taken', 'error') end
    shuffling = true
    SetPedConfigFlag(ped, PREVENT_AUTO_SHUFFLE, false)
    TaskShuffleToNextVehicleSeat(ped, veh)
    CreateThread(function()
        local ends = GetGameTimer() + 5000
        Wait(300)
        while GetGameTimer() < ends and GetIsTaskActive(ped, TASK_SHUFFLE) do Wait(100) end
        shuffling = false
        if Config.DisableSeatShuffle then SetPedConfigFlag(ped, PREVENT_AUTO_SHUFFLE, true) end
    end)
end

RegisterCommand('shuff', shuffle, false)
TriggerEvent('chat:addSuggestion', '/shuff', 'Slide over from the front passenger seat to the driver\'s seat')
