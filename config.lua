Config = {}

Config.Debug = false

-- Main scan timing. Keep this above a few hundred ms; ambient traffic pools can be large.
Config.ScanInterval = 650

-- Emergency vehicle detection.
Config.EmergencyVehicleClass = 18
Config.RequireSiren = true
Config.EmergencyModels = {
    -- Add custom emergency model names here if any are not class 18.
    -- ['polbuffalo'] = true,
}

-- Traffic selection.
Config.ScanRadius = 115.0
Config.FrontConeDegrees = 150.0
Config.SideRadius = 55.0
Config.BehindRadius = 28.0
Config.MinEmergencySpeed = 4.0
Config.MaxNpcSpeed = 35.0

-- Yield behavior.
Config.RetaskCooldown = 4500
Config.YieldDuration = 2800
Config.HoldDuration = 1500
Config.PullRightDistance = 5.6
Config.PullForwardDistance = 12.0
Config.YieldSpeed = 6.0
Config.StopSpeedThreshold = 2.0

-- GTA driving style flags. 786603 is cautious enough to path around traffic while still moving.
Config.DrivingStyle = 786603

-- Safety filters.
Config.IgnoreParkedVehicles = true
Config.IgnoreEmergencyVehicles = true
Config.IgnoreMissionVehicles = true
