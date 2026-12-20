-- Debit cards and ATM login. PINs are stored as bcrypt hashes (GetPasswordHash).

CardActions = {}
local Inventory = exports['hmrp-inventory']

local function validPin(pin)
    return type(pin) == 'string' and pin:match('^%d%d%d%d$') ~= nil
end

local function generateCardNumber()
    while true do
        local n = ('4512 %s %s %s'):format(HMRP.Shared.RandomInt(4), HMRP.Shared.RandomInt(4), HMRP.Shared.RandomInt(4))
        if not MySQL.scalar.await('SELECT 1 FROM hmrp_bank_cards WHERE card_number = ?', { n }) then return n end
    end
end

function GetCardInfo(cid)
    local row = MySQL.single.await('SELECT card_number, locked FROM hmrp_bank_cards WHERE citizenid = ?', { cid })
    if not row then return nil end
    return { number = row.card_number, locked = row.locked == 1 or row.locked == true }
end

--- Removes this character's old cards from the player's own inventory
local function removeOldCards(src, cid)
    for _, item in ipairs(Inventory:GetInventoryItems(src)) do
        if item.name == Config.Card.item and item.metadata and item.metadata.citizenid == cid then
            Inventory:RemoveItem(src, item.name, 1, nil, item.slot)
        end
    end
end

function CardActions.orderCard(src, cid, name, d)
    if not validPin(d.pin) then return false, 'PIN must be 4 digits' end
    if not Inventory:CanCarryItem(src, Config.Card.item, 1) then return false, 'You have no room for a card' end
    if Config.Card.fee > 0 and not Accounts.Remove(cid, Config.Card.fee, 'Bank card fee', cid) then
        return false, ('The card costs $%d from your checking account'):format(Config.Card.fee)
    end

    local number = generateCardNumber()
    MySQL.prepare.await([[
        INSERT INTO hmrp_bank_cards (citizenid, card_number, pin_hash, locked, failed_attempts) VALUES (?, ?, ?, 0, 0)
        ON DUPLICATE KEY UPDATE card_number = VALUES(card_number), pin_hash = VALUES(pin_hash), locked = 0, failed_attempts = 0
    ]], { cid, number, GetPasswordHash(d.pin) })

    removeOldCards(src, cid)
    Inventory:AddItem(src, Config.Card.item, 1, { number = number, holder = name, citizenid = cid })
    return true, 'New card issued. Any old card no longer works.'
end

function CardActions.changePin(src, cid, name, d)
    if not validPin(d.pin) then return false, 'PIN must be 4 digits' end
    local affected = MySQL.update.await('UPDATE hmrp_bank_cards SET pin_hash = ?, failed_attempts = 0 WHERE citizenid = ?', { GetPasswordHash(d.pin), cid })
    if not affected or affected == 0 then return false, 'You do not have a card' end
    return true, 'PIN changed'
end

function CardActions.toggleCardLock(src, cid, name, d)
    local card = GetCardInfo(cid)
    if not card then return false, 'You do not have a card' end
    local locked = not card.locked
    MySQL.update.await('UPDATE hmrp_bank_cards SET locked = ?, failed_attempts = 0 WHERE citizenid = ?', { locked and 1 or 0, cid })
    return true, locked and 'Card frozen' or 'Card unfrozen'
end

---------------------------------------------------------------------------
-- ATM login
---------------------------------------------------------------------------
BankCallback('hmrp-banking:server:atmLogin', function(src, number, pin)
    local p, cid = GetCharacter(src)
    if not p then return false, 'Not logged in' end
    if type(number) ~= 'string' or not validPin(pin) then return false, 'Invalid card or PIN' end

    local hasCard = false
    for _, item in ipairs(Inventory:GetInventoryItems(src)) do
        if item.name == Config.Card.item and item.metadata and item.metadata.number == number then hasCard = true break end
    end
    if not hasCard then return false, 'Insert a card first' end

    local card = MySQL.single.await('SELECT citizenid, pin_hash, locked, failed_attempts FROM hmrp_bank_cards WHERE card_number = ?', { number })
    if not card then return false, 'This card has been cancelled' end
    if card.locked == 1 or card.locked == true then return false, 'This card is locked. Visit a bank.' end

    if not VerifyPasswordHash(pin, card.pin_hash) then
        local attempts = card.failed_attempts + 1
        local lock = attempts >= Config.Card.maxAttempts
        MySQL.update.await('UPDATE hmrp_bank_cards SET failed_attempts = ?, locked = ? WHERE card_number = ?', { attempts, lock and 1 or 0, number })
        if lock then
            local owner = HMRP.Functions.GetPlayerByCitizenId(card.citizenid)
            if owner then HMRP.Functions.Notify(owner.PlayerData.source, 'Your bank card was locked after too many wrong PINs', 'warning', 8000) end
            return false, 'Too many attempts. Card locked.'
        end
        return false, ('Wrong PIN (%d attempt(s) left)'):format(Config.Card.maxAttempts - attempts)
    end

    MySQL.update.await('UPDATE hmrp_bank_cards SET failed_attempts = 0 WHERE card_number = ?', { number })
    local session = { citizenid = card.citizenid, card = number, expires = os.time() + Config.ATM.sessionTime }
    AtmSessions[src] = session
    return true, 'ok', BuildAtmData(src, session)
end)
