Config = {}

Config.Debug = false

-- Main scan timing. Keep this above a few hundred ms; ambient traffic pools can be large.
Config.ScanInterval = 450

-- Emergency vehicle detection.
Config.EmergencyVehicleClass = 18
Config.RequireSiren = true
Config.EmergencyModels = {
    -- Add custom emergency model names here if any are not class 18.
    -- ['polbuffalo'] = true,
}

-- Traffic selection.
Config.ScanRadius = 115.0
Config.FrontConeDegrees = 130.0
Config.SideRadius = 42.0
Config.BehindRadius = 18.0
Config.AlwaysAvoidRadius = 0.0
Config.MinEmergencySpeed = 1.0
Config.MaxNpcSpeed = 35.0

-- Yield behavior.
Config.RetaskCooldown = 2600
Config.YieldDuration = 3200
Config.HoldDuration = 1600
Config.PullRightDistance = 3.8
Config.PullForwardDistance = 18.0
Config.YieldSpeed = 4.5
Config.StopSpeedThreshold = 2.0
Config.CloseBrakeDistance = 18.0
Config.CloseBrakeDuration = 900
Config.MinForwardDotForPullOver = 0.15
Config.SameDirectionDot = 0.35

-- GTA driving style flags. 786603 is cautious enough to path around traffic while still moving.
Config.DrivingStyle = 786603

-- Safety filters.
Config.IgnoreParkedVehicles = true
Config.IgnoreEmergencyVehicles = true
Config.IgnoreMissionVehicles = true
