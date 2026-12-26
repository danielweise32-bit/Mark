--!nocheck
-- Loads a dependency-free src/shared module under Lune with Roblox datatypes in scope.
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
return function(name)
	if not cache[name] then
		local env = { Color3 = roblox.Color3, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Enum = roblox.Enum, NumberRange = roblox.NumberRange }
		local path = "src/shared/" .. name .. ".luau"
		cache[name] = luau.load(fs.readFile(path), { debugName = path, environment = env, injectGlobals = true })()
	end
	return cache[name]
end
