local yieldedVehicles = {}

local function dbg(message)
    if Config.Debug then
        print(('[pulse-ai-yield] %s'):format(message))
    end
end

local function isValidVehicle(vehicle)
    return vehicle and vehicle ~= 0 and DoesEntityExist(vehicle)
end

local function isPlayerPed(ped)
    if not ped or ped == 0 then return false end
    return IsPedAPlayer(ped)
end

local function getModelNameHash(vehicle)
    return GetEntityModel(vehicle)
end

local function isEmergencyVehicle(vehicle)
    if not isValidVehicle(vehicle) then return false end

    if GetVehicleClass(vehicle) == Config.EmergencyVehicleClass then
        return true
    end

    if type(Config.EmergencyModels) == 'table' then
        local model = getModelNameHash(vehicle)
        for modelName, enabled in pairs(Config.EmergencyModels) do
            if enabled and model == GetHashKey(modelName) then
                return true
            end
        end
    end

    return false
end

local function isActiveEmergencyVehicle(vehicle)
    if not isEmergencyVehicle(vehicle) then return false end
    if Config.RequireSiren and not IsVehicleSirenOn(vehicle) then return false end
    if GetEntitySpeed(vehicle) < (Config.MinEmergencySpeed or 0.0) then return false end
    return true
end

local function getActiveEmergencyVehicles()
    local emergencyVehicles = {}

    for _, playerId in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(playerId)
        if ped and ped ~= 0 then
            local vehicle = GetVehiclePedIsIn(ped, false)
            if isActiveEmergencyVehicle(vehicle) then
                emergencyVehicles[#emergencyVehicles + 1] = vehicle
            end
        end
    end

    return emergencyVehicles
end

local function isNpcTrafficVehicle(vehicle)
    if not isValidVehicle(vehicle) then return false end
    if Config.IgnoreMissionVehicles and IsEntityAMissionEntity(vehicle) then return false end
    if Config.IgnoreEmergencyVehicles and isEmergencyVehicle(vehicle) then return false end
    if GetEntitySpeed(vehicle) > (Config.MaxNpcSpeed or 35.0) then return false end

    local driver = GetPedInVehicleSeat(vehicle, -1)
    if not driver or driver == 0 or not DoesEntityExist(driver) then return false end
    if isPlayerPed(driver) then return false end
    if IsPedDeadOrDying(driver, true) then return false end

    if Config.IgnoreParkedVehicles and GetEntitySpeed(vehicle) < 0.2 and not IsVehicleEngineOn(vehicle) then
        return false
    end

    return true
end

local function normalise2d(vec)
    local length = math.sqrt(vec.x * vec.x + vec.y * vec.y)
    if length <= 0.001 then return vector3(0.0, 0.0, 0.0) end
    return vector3(vec.x / length, vec.y / length, 0.0)
end

local function getRightVectorFromForward(forward)
    forward = normalise2d(forward)
    return vector3(forward.y, -forward.x, 0.0)
end

local function isTrafficInYieldArea(emergencyVehicle, trafficVehicle)
    local eCoords = GetEntityCoords(emergencyVehicle)
    local tCoords = GetEntityCoords(trafficVehicle)
    local delta = tCoords - eCoords
    local distance = #(delta)

    if distance > (Config.ScanRadius or 70.0) then return false end

    local forward = normalise2d(GetEntityForwardVector(emergencyVehicle))
    local toTraffic = normalise2d(delta)
    local dot = forward.x * toTraffic.x + forward.y * toTraffic.y
    local cone = math.cos(math.rad((Config.FrontConeDegrees or 85.0) * 0.5))

    if dot >= cone then return true end

    local right = getRightVectorFromForward(forward)
    local sideDot = math.abs(right.x * toTraffic.x + right.y * toTraffic.y)
    if sideDot > 0.55 and distance <= (Config.SideRadius or 55.0) then
        return true
    end

    return distance <= (Config.BehindRadius or 28.0)
end

local function getYieldTarget(vehicle)
    local coords = GetEntityCoords(vehicle)
    local forward = normalise2d(GetEntityForwardVector(vehicle))
    local right = getRightVectorFromForward(forward)

    local target = coords
        + (right * (Config.PullRightDistance or 4.2))
        + (forward * (Config.PullForwardDistance or 9.0))

    local found, groundZ = GetGroundZFor_3dCoord(target.x, target.y, target.z + 5.0, false)
    if found then
        target = vector3(target.x, target.y, groundZ)
    end

    return target
end

local function markYielded(vehicle)
    yieldedVehicles[vehicle] = GetGameTimer() + (Config.RetaskCooldown or 4500)
end

local function canYield(vehicle)
    local expires = yieldedVehicles[vehicle]
    if not expires then return true end
    return GetGameTimer() >= expires
end

local function cleanupYielded()
    local now = GetGameTimer()
    for vehicle, expires in pairs(yieldedVehicles) do
        if not DoesEntityExist(vehicle) or now >= expires + 10000 then
            yieldedVehicles[vehicle] = nil
        end
    end
end

local function yieldTrafficVehicle(emergencyVehicle, trafficVehicle)
    if not canYield(trafficVehicle) then return end

    local driver = GetPedInVehicleSeat(trafficVehicle, -1)
    if not driver or driver == 0 then return end

    markYielded(trafficVehicle)

    local target = getYieldTarget(trafficVehicle)
    local trafficSpeed = GetEntitySpeed(trafficVehicle)
    local emergencySpeed = GetEntitySpeed(emergencyVehicle)

    SetDriverAbility(driver, 0.75)
    SetDriverAggressiveness(driver, 0.05)
    SetDriveTaskDrivingStyle(driver, Config.DrivingStyle or 786603)

    if emergencySpeed < 8.0 or trafficSpeed < (Config.StopSpeedThreshold or 2.0) then
        TaskVehicleTempAction(driver, trafficVehicle, 27, Config.HoldDuration or 1500)
        dbg('holding traffic')
        return
    end

    TaskVehicleDriveToCoordLongrange(
        driver,
        trafficVehicle,
        target.x,
        target.y,
        target.z,
        Config.YieldSpeed or 6.0,
        Config.DrivingStyle or 786603,
        3.0
    )

    SetTimeout(Config.YieldDuration or 2800, function()
        if DoesEntityExist(driver) and DoesEntityExist(trafficVehicle) and not isPlayerPed(driver) then
            TaskVehicleTempAction(driver, trafficVehicle, 1, 700)
        end
    end)

    dbg('yielding traffic')
end

CreateThread(function()
    while true do
        Wait(Config.ScanInterval or 650)
        cleanupYielded()

        local emergencyVehicles = getActiveEmergencyVehicles()
        if #emergencyVehicles > 0 then
            local vehicles = GetGamePool('CVehicle')
            for i = 1, #vehicles do
                local trafficVehicle = vehicles[i]
                if isNpcTrafficVehicle(trafficVehicle) then
                    for j = 1, #emergencyVehicles do
                        local emergencyVehicle = emergencyVehicles[j]
                        if trafficVehicle ~= emergencyVehicle and isTrafficInYieldArea(emergencyVehicle, trafficVehicle) then
                            yieldTrafficVehicle(emergencyVehicle, trafficVehicle)
                            break
                        end
                    end
                end
            end
        end
    end
end)
