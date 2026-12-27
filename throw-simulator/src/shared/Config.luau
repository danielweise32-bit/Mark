-- Everything you are likely to tune lives here.
local Config = {}

-- The master frame. UI is authored in these pixels and scaled uniformly.
Config.DESIGN = Vector2.new(1280, 714)

-- Opening camera, solved from throw-hud.png (edges agree to about 1 px).
Config.OPENING_FOV = 60.374
Config.OPENING_CAMERA = CFrame.new(0.0874, 5.4241, 12.6297) * CFrame.fromEulerAnglesYXZ(-0.1001, 0.1444, 0)

-- Trench cross-section in studs. One check is 4 studs and carries a 4 x 4 grid of small studs.
Config.CHECK = 4
Config.FLOOR_Y = -15
Config.LEFT_X = -38
Config.RIGHT_X = 34
Config.LIP_Y = 25 -- top of the lower wall
Config.LEDGE = 36 -- depth of the ledge between the two walls
Config.RIM_Y = 65 -- top of the upper wall
Config.LANE_X = -2 -- centre line the projectile follows

-- Flat, sunlit plastic. Ambient carries most of the light so colours stay predictable;
-- the sun only separates tops from sides. Kit.top / Kit.side undo these factors so the
-- palette below can be written as the colour that should end up on screen.
Config.LIGHT = {
	Ambient = Color3.new(0.88, 0.88, 0.88),
	Brightness = 0.7,
	ClockTime = 13,
	TopFactor = 1.08,
	SideFactor = 0.89,
}

-- Distance haze: camera-facing sheets that repeat the sky gradient. Turn off if you
-- would rather use an Atmosphere.
Config.HAZE = true
Config.HAZE_LENGTH = 520 -- clear up to about half of this, 63 % sky at this distance

-- Square stud pits on the walls next to the platform; small touch screens get fewer.
Config.RELIEF_LEFT = -92
Config.RELIEF_RIGHT = -144
Config.RELIEF_TOUCH = -48

-- The map goes up over the first seconds: this much of a frame at a time, more while the
-- loading screen is still up.
Config.BUILD_BUDGET = 0.007
Config.BUILD_HURRY = 0.05
-- How far down the valley scenery is shown, in studs. Small pieces disappear sooner.
Config.SIGHT = 760
Config.SIGHT_SMALL = 300
Config.SIGHT_TOUCH = 560
Config.SIGHT_SMALL_TOUCH = 170

return Config
