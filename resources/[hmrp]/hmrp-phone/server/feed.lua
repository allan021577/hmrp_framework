-- Social feed: short public posts.

local function handle(name)
    return '@' .. name:gsub('%s+', '_'):gsub('[^%w_]', ''):lower()
end

PhoneCallback('hmrp-phone:server:feed', function(src)
    local p, cid = Character(src)
    if not p or not Config.Feed.enabled then return {} end
    local rows = MySQL.query.await('SELECT id, citizenid, author, message, UNIX_TIMESTAMP(created_at) AS ts FROM hmrp_phone_posts ORDER BY id DESC LIMIT ?',
        { Config.Feed.keep }) or {}
    local list = {}
    for _, r in ipairs(rows) do
        list[#list + 1] = { id = r.id, author = r.author, handle = handle(r.author), message = r.message, ts = r.ts, mine = r.citizenid == cid }
    end
    return list
end)

PhoneCallback('hmrp-phone:server:post', function(src, text)
    local p, cid, _, name = Character(src)
    if not p or not Config.Feed.enabled then return false, 'Not available' end
    if not HasPhone(src) then return false, 'You have no phone' end
    text = CleanText(text, Config.Feed.maxLength)
    if #text < 1 then return false, 'Write something first' end
    local wait, left = OnCooldown(src, 'post', Config.Feed.cooldown)
    if wait then return false, ('Wait %ds before posting again'):format(left) end
    local id = MySQL.insert.await('INSERT INTO hmrp_phone_posts (citizenid, author, message) VALUES (?, ?, ?)', { cid, name, text })
    local post = { id = id, author = name, handle = handle(name), message = text, ts = os.time(), mine = false }
    for _, s in ipairs(HMRP.Functions.GetPlayers()) do
        if s ~= src then TriggerClientEvent('hmrp-phone:client:newPost', s, post) end
    end
    post.mine = true
    return true, post
end)

PhoneCallback('hmrp-phone:server:deletePost', function(src, id)
    local p, cid = Character(src)
    if not p then return false end
    id = tonumber(id) or 0
    local owner = MySQL.scalar.await('SELECT citizenid FROM hmrp_phone_posts WHERE id = ?', { id })
    if not owner then return false, 'Post not found' end
    if owner ~= cid and not HMRP.Functions.HasPermission(src, 'admin') then return false, 'Not your post' end
    MySQL.update.await('DELETE FROM hmrp_phone_posts WHERE id = ?', { id })
    TriggerClientEvent('hmrp-phone:client:postDeleted', -1, id)
    return true
end)
