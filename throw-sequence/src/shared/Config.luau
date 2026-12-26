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
Config.LANE_END = -15780 -- world Z where the palace court stops

-- The reveal is filmed on a scale model of the kingdom, parked far to the side.
Config.MODEL_SCALE = 0.15
Config.MODEL_ORIGIN = CFrame.new(6000, 0, 0)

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

-- Small touch screens get stud relief on fewer checks.
Config.RELIEF_LEFT = -92
Config.RELIEF_RIGHT = -144
Config.RELIEF_TOUCH = -48

-- Seconds of building per frame while the far areas go up behind the aiming screen.
Config.BUILD_BUDGET = 0.008
Config.BUILD_HURRY = 0.06 -- once someone has clicked and is waiting for it

-- Set the Workspace attribute "ThrowPreview" to true (or press P) for the fixed run.
Config.PREVIEW_ATTRIBUTE = "ThrowPreview"
Config.PREVIEW_CLICK_AT = 0.97 -- seconds, as in the recording

return Config
