local M = {}

M.modes = {
    "Ride_Idle",
    "Ride_Wall_Climb",
    "Ride_Dash",
    "Ride_Aim",
    "Ride_Fly",
    "Ride_Jump",
    "Ride_CloseAttack",
    "Ride_Aim_Air",
    "Ride_Water_Idle",
    "Ride_Water_Swim",
    "Ride_Water_Jump",
    "Ride_Aim_Water",
    "Ride_Fly_Fall",
    "Ride_Zone_ContinuousStep",
    "Ride_Zone_Last_Wakk",
}

local otomonNames = {}
local controllerAddress, rideAddress, modeByEntry
local checking = {}
local resolve
local refreshPending = true
local errorsLogged = 0

local function report(message, detail)
    M.error = message
    if errorsLogged < 3 then
        errorsLogged = errorsLogged + 1
        log.error("[NormalOtomonScale] " .. message .. " " .. tostring(detail))
    end
end

function M.refresh()
    refreshPending = true
end

-- The two ride collections contain 13 regular modes and 2 zone modes.
-- Cache only numeric addresses and copies of the original coordinates.
local function readRide(data, id)
    local originals, entries = {}, {}
    for i, mode in ipairs(M.modes) do
        local group = i <= 13 and 0 or 1
        local index = i <= 13 and i - 1 or i - 14
        local entry = data:call("getParamData(System.Int32, System.Int32)", group, index)
        local argument = entry and entry:get_CameraParamArgument()
        local offset = argument and argument:get_field("AttachOfs")
        assert(offset, "Missing AttachOfs for " .. mode)
        originals[mode] = { x = offset.x, y = offset.y, z = offset.z }
        entries[entry:get_address()] = mode
    end
    return { id = id, originals = originals }, entries
end

local function updateRide(args)
    local controller = sdk.to_managed_object(args[2])
    local mount = controller and controller:get_RidingWorldOtCharacter()
    local context = mount and mount:get_Context()
    local id = context and otomonNames[tonumber(context:get_OtomonID())]
    local updater = id and controller:get_field("_RefParamUpdater")
    local data = updater and updater:get_RideData()
    if not data then
        M.current = nil
        return
    end

    local owner, address = controller:get_address(), data:get_address()
    if not M.current or M.current.id ~= id or owner ~= controllerAddress or address ~= rideAddress then
        M.current, modeByEntry = readRide(data, id)
        controllerAddress, rideAddress = owner, address
        refreshPending = true
        M.error = nil
    end
    if refreshPending then
        controller:set_field("_IsNeedForceReattach", true)
        refreshPending = false
    end
end

local function beforeSolve(args)
    local ok, err = pcall(updateRide, args)
    if not ok then
        M.current = nil
        report("Could not read ride camera data.", err)
    end
end

-- Hook storage is local to one call. Bridge only the dynamic extent of
-- checkCameraParamChange to its nested applyToCameraParam on the same thread.
local function playerController(args)
    local controller = sdk.to_managed_object(args[2])
    if controller and controller:get_address() == controllerAddress then
        return controller
    end
end

local function beforeCheck(args)
    local tid, scope = thread.get_id(), thread.get_hook_storage()
    scope.previous = checking[tid]
    checking[tid] = nil
    if not M.current then return end

    local ok, controller = pcall(playerController, args)
    if not ok then
        report("Could not identify the player camera.", controller)
    elseif controller then
        scope.controller = controller
        scope.ride = M.current
        checking[tid] = scope
    end
end

local function afterCheck(retval)
    checking[thread.get_id()] = thread.get_hook_storage().previous
    return retval
end

local function applyOffset(scope, args)
    local controller = scope.controller
    local target = controller:get_CameraParamArg()
    local argument = sdk.to_managed_object(args[2])
    if not target or not argument or target:get_address() ~= argument:get_address() then return end

    local selector = controller:get_field("_CameraParamDataSelector")
    local entry = selector and selector:get_CurrentParamData()
    local mode = entry and modeByEntry[entry:get_address()]
    local ride = scope.ride
    ride.mode = mode
    if not mode then return end

    local offset = resolve(ride.id, mode, ride.originals[mode])
    if offset == nil then
        M.error = nil
        return
    end

    local replacement = Vector3f.new(offset.x, offset.y, offset.z)
    local previous = argument:get_field("AttachOfs")
    local storage = thread.get_hook_storage()
    storage.previous = Vector3f.new(previous.x, previous.y, previous.z)
    storage.argument = argument
    argument:set_field("AttachOfs", replacement)
    M.error = nil
end

local function beforeApply(args)
    local scope = checking[thread.get_id()]
    if not scope or scope.ride ~= M.current then return end
    local ok, err = pcall(applyOffset, scope, args)
    if not ok then report("Could not apply ride camera offset.", err) end
end

local function afterApply(retval)
    local storage = thread.get_hook_storage()
    if storage.argument then
        local ok, err = pcall(storage.argument.set_field, storage.argument, "AttachOfs", storage.previous)
        if not ok then report("Could not restore camera offset.", err) end
    end
    return retval
end

local function install()
    assert(thread.get_id and thread.get_hook_storage, "Missing REFramework thread API")
    local enum = sdk.find_type_definition("app.OtomonDef.ID")
    for _, field in ipairs(enum:get_fields()) do
        local name = field:get_name()
        if field:is_static() and name:match("^OT%d%d%d%d_%d%d_%d%d$") then
            otomonNames[tonumber(field:get_data(nil))] = name
        end
    end
    assert(next(otomonNames), "No Otomon IDs found")

    local controller = sdk.find_type_definition("app.PlayerCameraController")
    local argument = sdk.find_type_definition("app.cCameraParamArgThirdPerson")
    local solve = assert(controller:get_method("solveCameraRequest(app.cSaveDataHelper_Option)"))
    local check = assert(controller:get_method("checkCameraParamChange(app.CameraManager)"))
    local apply = assert(argument:get_method("applyToCameraParam(ace.cCameraParam)"))
    sdk.hook(apply, beforeApply, afterApply)
    sdk.hook(check, beforeCheck, afterCheck)
    sdk.hook(solve, beforeSolve, function(retval) return retval end)
end

function M.start(callback)
    if not resolve then
        local ok, err = pcall(install)
        if not ok then
            report("Could not initialize ride camera hooks.", err)
            return
        end
    end
    resolve = callback
    M.refresh()
end

return M
