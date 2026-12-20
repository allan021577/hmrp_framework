HMRP = HMRP or {}
HMRP.Config = Config
HMRP.Shared = HMRP.Shared or {}
HMRP.Shared.Jobs = Jobs

local upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
local digits = '0123456789'
local alnum = upper .. digits

local function randomFrom(set, len)
    local out = {}
    for i = 1, len do
        local idx = math.random(1, #set)
        out[i] = set:sub(idx, idx)
    end
    return table.concat(out)
end

function HMRP.Shared.RandomStr(len) return randomFrom(upper, len) end
function HMRP.Shared.RandomInt(len) return randomFrom(digits, len) end
function HMRP.Shared.RandomAlnum(len) return randomFrom(alnum, len) end

function HMRP.Shared.Round(value, decimals)
    local m = 10 ^ (decimals or 0)
    return math.floor(value * m + 0.5) / m
end

function HMRP.Shared.Trim(s)
    if type(s) ~= 'string' then return s end
    return (s:gsub('^%s*(.-)%s*$', '%1'))
end

function HMRP.Shared.CommaValue(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local formatted, k = s, 0
    repeat
        formatted, k = formatted:gsub('^(-?%d+)(%d%d%d)', '%1,%2')
    until k == 0
    return formatted
end

function HMRP.Shared.DeepCopy(t)
    if type(t) ~= 'table' then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = HMRP.Shared.DeepCopy(v) end
    return out
end

--- Returns job definition and grade definition (or nil if invalid)
function HMRP.Shared.GetJobGrade(jobName, grade)
    local job = Jobs[jobName]
    if not job then return nil end
    local g = job.grades[tonumber(grade) or -1]
    if not g then return nil end
    return job, g
end

function HMRP.Shared.Debug(...)
    if Config.Debug then print('^5[hmrp]^7', ...) end
end
