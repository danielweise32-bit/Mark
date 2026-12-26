--!strict
local Config = {
	-- ═══ OPTIONAL UPLOADS ═══════════════════════════════════════════════════════════════
	-- The game runs without any of these. See assets/upload/README.md for the files to upload.
	-- Leave "" to use the built-in fallback (runtime-drawn studs / layered engine sounds).
	Assets = {
		StudTexture = "",
	},

	InventoryMax = 200,
	StartSlots = 4,
	MaxSlots = 10,
	SlotPrices = { [5] = 800, [6] = 4000, [7] = 20000, [8] = 90000, [9] = 400000, [10] = 1500000 } :: { [number]: number },
	MaxWeaponLevel = 10,
	PopulationPerBiome = 7,
	RespawnDelay = NumberRange.new(2.5, 6),

	-- Server-side shot validation
	ShotRewind = 1.0, -- oldest shot timestamp accepted (seconds)
	ShotLead = 0.25, -- clock error tolerated the other way
	OriginSlack = 14, -- studs between claimed eye position and the server's character
	CooldownSlack = 0.88, -- fraction of the reload that must really have elapsed

	AutosaveInterval = 90,
	StreakTimeout = 25,
	CinematicSkill = 4.2, -- skill multiplier that earns the full flight camera
	MaxVisualLength = 420,
}
return Config
