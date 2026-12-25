-- Nearest postal lookup on a 500 m grid (client and server)

local CELL = 500.0
local grid, byCode = {}, {}

for i, p in ipairs(Postals) do
    local code, x, y = p[1], p[2], p[3]
    byCode[code] = { code = code, x = x, y = y }
    local k = math.floor(x / CELL) .. ':' .. math.floor(y / CELL)
    grid[k] = grid[k] or {}
    grid[k][#grid[k] + 1] = i
end

--- Returns code, distance (2D metres) of the postal nearest to x, y
function NearestPostal(x, y)
    local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
    local best, bestD
    for ring = 0, 30 do
        for gx = cx - ring, cx + ring do
            for gy = cy - ring, cy + ring do
                if ring == 0 or math.abs(gx - cx) == ring or math.abs(gy - cy) == ring then
                    for _, i in ipairs(grid[gx .. ':' .. gy] or {}) do
                        local p = Postals[i]
                        local d = (p[2] - x) ^ 2 + (p[3] - y) ^ 2
                        if not bestD or d < bestD then best, bestD = p[1], d end
                    end
                end
            end
        end
        -- anything found inside this ring is final once the next ring can't be closer
        if bestD and math.sqrt(bestD) <= ring * CELL then break end
    end
    if not best then return nil, nil end
    return best, math.sqrt(bestD)
end

--- Returns { code, x, y } for a code (accepts 245 or '245'), or nil
function PostalByCode(code)
    code = tostring(code or ''):gsub('%s', '')
    return byCode[code]
end

function FormatDistance(m)
    if Config.Units == 'metric' then
        return m >= 1000 and ('%.1f km'):format(m / 1000) or ('%d m'):format(math.floor(m / 10 + 0.5) * 10)
    end
    local ft = m * 3.28084
    return ft >= 1000 and ('%.1f mi'):format(m / 1609.34) or ('%d ft'):format(math.floor(ft / 10 + 0.5) * 10)
end
