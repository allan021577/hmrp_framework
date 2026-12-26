-- Mechanic businesses: every job that owns at least one shop in Config.Shops.

--- The job that owns a shop
function ShopJob(shopId)
    local s = Config.Shops[shopId]
    return s and s.job or Config.Job
end

Businesses = {}          -- [job name] = { shops = { shopId, ... } }
for id, shop in pairs(Config.Shops) do
    local job = shop.job or Config.Job
    Businesses[job] = Businesses[job] or { shops = {} }
    table.insert(Businesses[job].shops, id)
end

function IsBusiness(jobName) return jobName ~= nil and Businesses[jobName] ~= nil end
