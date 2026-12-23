local camera = require("NormalOtomonScale.camera")
local defaults = require("NormalOtomonScale.defaults")

local M = { path = "NormalOtomonScale/camera.json" }

function M.newProfile()
    return {
        base = "auto",
        offset = { x = 0, y = 0, z = 0 },
        actions = {},
    }
end

local function isZero(v)
    return v.x == 0 and v.y == 0 and v.z == 0
end

function M.customProfile(profile)
    for mode, delta in pairs(profile.actions) do
        if isZero(delta) then profile.actions[mode] = nil end
    end
    if profile.base ~= "auto" or not isZero(profile.offset) or next(profile.actions) then
        return profile
    end
    return nil
end

local function validVector(v)
    if type(v) ~= "table" then return false end
    for _, axis in ipairs({ "x", "y", "z" }) do
        if type(v[axis]) ~= "number" or not (math.abs(v[axis]) < math.huge) then
            return false
        end
    end
    return true
end

local function load()
    local data = json.load_file(M.path)
    if data == nil then
        -- A parse error and a missing file both return nil. Protect even a zero-byte file.
        if next(fs.glob([[NormalOtomonScale[\\/]camera\.json]])) then
            error(M.path, 0)
        end
        return { enabled = true, monsties = {} }
    end

    if type(data) ~= "table" or type(data.enabled) ~= "boolean" then error(M.path, 0) end
    -- REFramework serializes empty Lua tables as JSON null.
    if data.monsties == nil then data.monsties = {} end
    if type(data.monsties) ~= "table" then error("monsties", 0) end
    local known = {}
    for _, mode in ipairs(camera.modes) do known[mode] = true end
    for id, profile in pairs(data.monsties) do
        if type(id) ~= "string" or not id:match("^OT%d%d%d%d_%d%d_%d%d$")
            or type(profile) ~= "table"
            or (profile.base ~= "auto" and profile.base ~= "original")
            or not validVector(profile.offset)
        then
            error("monsties." .. tostring(id), 0)
        end
        if profile.actions == nil then profile.actions = {} end
        if type(profile.actions) ~= "table" then error(id .. ".actions", 0) end
        for mode, vector in pairs(profile.actions) do
            if not known[mode] or not validVector(vector) then
                error(id .. ".actions." .. tostring(mode), 0)
            end
        end
        data.monsties[id] = M.customProfile({
            base = profile.base, offset = profile.offset, actions = profile.actions,
        })
    end
    return data
end

local ok, result = pcall(load)
if ok then
    M.settings = result
else
    M.loadError = tostring(result)
    log.error("[NormalOtomonScale] " .. M.path .. " " .. M.loadError)
    M.settings = { enabled = false, monsties = {} }
end

function M.save()
    if M.loadError then return false, M.loadError end
    local success, written = pcall(json.dump_file, M.path, M.settings)
    if not success then return false, tostring(written) end
    return written == true, M.path
end

local function scaled(value, ratio)
    -- Match the old patcher's round(value * ratio, 4) before adding user offsets.
    return tonumber(string.format("%.4f", value * ratio))
end

function M.values(id, mode, original)
    local profile = M.settings.monsties[id]
    local x, y, z = original.x, original.y, original.z
    local ratio = defaults.ratios[id]
    if ratio and (not profile or profile.base == "auto") then
        x, y, z = scaled(x, ratio), scaled(y, ratio), scaled(z, ratio)
    end
    if profile then
        local delta = profile.offset
        x, y, z = x + delta.x, y + delta.y, z + delta.z
        local action = profile.actions[mode]
        if action then
            x, y, z = x + action.x, y + action.y, z + action.z
        end
    end
    return { x = x, y = y, z = z }
end

return M
