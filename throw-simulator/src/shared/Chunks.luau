-- Sorts the map into stretches of a hundred studs, so that only what is near is shown, and
-- decides which pieces are solid. A "way in" made by :into() can be used as the parent for
-- everything in Kit.
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)
local Layout = require(script.Parent.Layout)
local L, R, FY, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y, Config.LEDGE
local NEON = Enum.Material.Neon

local Chunks = {}
Chunks.__index = Chunks
Chunks.SIZE = 100
Chunks.BIG = 6 -- pieces from this size on can be seen from further away

function Chunks.new(parent: any, touch: boolean): any
	local root = Instance.new("Folder")
	root.Name = "ThrowMap"
	root.Parent = parent
	return setmetatable({
		root = root,
		list = {},
		sight = if touch then Config.SIGHT_TOUCH else Config.SIGHT,
		small = if touch then Config.SIGHT_SMALL_TOUCH else Config.SIGHT_SMALL,
	}, Chunks)
end

local function stretch(self: any, k: number): any
	local c = self.list[k]
	if not c then
		c = { z0 = -k * Chunks.SIZE, z1 = -(k + 1) * Chunks.SIZE }
		for _, name in { "far", "near" } do
			local f = Instance.new("Folder")
			f.Name = name .. k
			c[name] = f
		end
		self.list[k] = c
	end
	return c
end

local function ground(p: Vector3): number?
	if p.Z > 12 then
		return 0
	elseif p.X > L and p.X < R then
		return if p.Z > 0 then 0 else FY
	elseif p.X > L - LEDGE and p.X < R + LEDGE then
		return Layout.ledgeY(math.max(1, Layout.worldOf(p)))
	end
	return nil
end
-- Trunks, rocks, walls and boxes stop you. Leaves overhead, grass and paint do not.
local function solid(cf: CFrame, size: Vector3, material: any?): boolean
	if material == NEON or math.min(size.X, size.Y, size.Z) < 0.9 then
		return false
	end
	local g = ground(cf.Position)
	if not g then
		return false
	end
	local h = (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z) / 2
	return cf.Y - h < g + 4 and cf.Y + h > g + 0.9
end

-- mode "look": nothing is solid · "bare": the same, but it already has studs of its own ·
-- "props": what stands on the ground is solid · "hard": everything of some size is, for
-- buildings and climbs
function Chunks:into(mode: string): any
	local chunks = self
	local way = {}
	function way:put(p: any, cf: CFrame, size: Vector3, material: any?)
		if mode == "hard" and math.min(size.X, size.Y, size.Z) >= 0.3 and math.max(size.X, size.Y, size.Z) >= 1 or mode == "props" and solid(cf, size, material) then
			p.CanCollide = true
			p.CanQuery = true
		elseif material ~= NEON and size.X + size.Y + size.Z - math.min(size.X, size.Y, size.Z) - math.max(size.X, size.Y, size.Z) >= 1.9 then
			p.CanQuery = true -- the studs under the player's feet look for these
			if mode == "bare" then
				p:SetAttribute("Bare", true)
			end
		end
		local c = stretch(chunks, math.floor(-cf.Z / Chunks.SIZE))
		p.Parent = if math.max(size.X, size.Y, size.Z) >= Chunks.BIG then c.far else c.near
	end
	return way
end

-- Shows and hides stretches around the camera. At most `most` changes in one go.
function Chunks:update(z: number, most: number)
	for _, c in self.list do
		local d = math.max(0, z - c.z0, c.z1 - z)
		for _, name in { "near", "far" } do
			local reach = if name == "far" then self.sight else self.small
			local f = c[name]
			local on = f.Parent ~= nil
			if (d < reach) ~= on and (not on or d > reach + 50) then
				f.Parent = if on then nil else self.root
				most -= 1
				if most <= 0 then
					return
				end
			end
		end
	end
end

return Chunks
