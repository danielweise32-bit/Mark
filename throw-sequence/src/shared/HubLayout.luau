-- Where things are on the plaza. The server builds the invisible floor and walls from this,
-- every client builds what is seen on top of them (Hub.luau).
local V = Vector3.new
local Layout = {}

-- far to the side of the throwing lane, so nobody ever stands in a throw
Layout.ORIGIN = V(-4000, 0, 0)
Layout.HALF_X, Layout.HALF_Z = 92, 88 -- inner edge of the walls

-- six plots, three on either side of the path; `side` is the direction its front faces
Layout.PLOTS = {}
for i, z in { -28, 14, 56 } do
	Layout.PLOTS[i * 2 - 1] = { at = V(-58, 0, z), side = 1 }
	Layout.PLOTS[i * 2] = { at = V(58, 0, z), side = -1 }
end
Layout.PLOT_X, Layout.PLOT_Z = 46, 34

-- where each of the eight pens is, seen from the middle of a plot
function Layout.pen(plot: any, i: number): CFrame
	local row, col = math.floor((i - 1) / 4), (i - 1) % 4
	local p = plot.at + V(plot.side * (6 - row * 15), 0, (col - 1.5) * 8.2)
	return CFrame.new(Layout.ORIGIN + p) * CFrame.Angles(0, -plot.side * math.pi / 2, 0)
end

-- walk onto one of these and its window opens
Layout.PADS = {
	{ id = "throw", at = V(0, 0, -62), r = 9, label = "THROW", color = "F0A018" },
	{ id = "shop", at = V(-20, 0, 40), r = 6, label = "SHOP", color = "3FA0F0" },
	{ id = "creatures", at = V(20, 0, 40), r = 6, label = "CREATURES", color = "5CCB3C" },
	{ id = "rebirth", at = V(0, 0, 70), r = 6, label = "REBIRTH", color = "B95CE4" },
}
Layout.SPAWN = V(0, 0, 10)

function Layout.solids(parent: any)
	local f = Instance.new("Folder")
	f.Name = "PlazaSolids"
	local function solid(name: string, class: string, p: Vector3, size: Vector3): any
		local b: any = Instance.new(class)
		b.Name = name
		b.Anchored = true
		b.Transparency = 1
		b.CastShadow = false
		b.TopSurface = Enum.SurfaceType.Smooth
		b.BottomSurface = Enum.SurfaceType.Smooth
		b.Size = size
		b.CFrame = CFrame.new(Layout.ORIGIN + p)
		b.Parent = f
		return b
	end
	local x, z = Layout.HALF_X, Layout.HALF_Z
	solid("Floor", "Part", V(0, -4, 0), V(x * 2 + 40, 8, z * 2 + 40))
	for s = -1, 1, 2 do
		solid("Wall", "Part", V(s * (x + 4), 40, 0), V(8, 80, z * 2 + 40))
		solid("Wall", "Part", V(0, 40, s * (z + 4)), V(x * 2 + 40, 80, 8))
	end
	for s = -1, 1, 2 do
		solid("Wall", "Part", V(s * 17, 13, -76), V(8, 26, 8)) -- the towers of the gate
	end
	-- the raised floors of the plots and pens, low enough to walk up on
	for _, plot in Layout.PLOTS do
		solid("Step", "Part", plot.at + V(0, 0.35, 0), V(Layout.PLOT_X, 0.7, Layout.PLOT_Z))
		for i = 1, 8 do
			solid("Step", "Part", Layout.pen(plot, i).Position - Layout.ORIGIN + V(0, 0.65, 0), V(6.8, 1.3, 6.8))
		end
	end
	local spawn = solid("Spawn", "SpawnLocation", Layout.SPAWN + V(0, 0.1, 0), V(14, 0.4, 14))
	spawn.Neutral = true
	spawn.Duration = 0
	f.Parent = parent
	return f
end

return Layout
