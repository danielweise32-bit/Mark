--!strict
local Util = {}
local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Util.short(n: number): string
	if n < 1000 then return if n < 10 and n % 1 > 0.049 then string.format("%.1f", n) else tostring(math.floor(n)) end
	local i = math.min(#SUFFIX, math.floor(math.log10(n) / 3 + 1e-9) + 1)
	local v = n / 1000 ^ (i - 1)
	local s = if v < 10 then string.format("%.2f", math.floor(v * 100) / 100) elseif v < 100 then string.format("%.1f", math.floor(v * 10) / 10) else tostring(math.floor(v))
	return s .. SUFFIX[i]
end
function Util.comma(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end

-- Easing
function Util.outCubic(t: number): number return 1 - (1 - t) ^ 3 end
function Util.inCubic(t: number): number return t ^ 3 end
function Util.inOut(t: number): number return if t < 0.5 then 4 * t ^ 3 else 1 - (-2 * t + 2) ^ 3 / 2 end
function Util.outBack(t: number): number return 1 + 2.70158 * (t - 1) ^ 3 + 1.70158 * (t - 1) ^ 2 end
function Util.outElastic(t: number): number
	if t <= 0 then return 0 elseif t >= 1 then return 1 end
	return 2 ^ (-9 * t) * math.sin((t * 9 - 0.75) * (2 * math.pi) / 3) + 1
end

-- Semi-implicit damped spring for numbers or Vector3s; sub-stepped so low frame rates stay stable.
export type Spring = { p: any, v: any, target: any, freq: number, damp: number, step: (Spring, number) -> any, kick: (Spring, any) -> () }
local S = {}
S.__index = S
function Util.spring(initial: any, freq: number, damp: number): Spring
	return setmetatable({ p = initial, v = initial * 0, target = initial, freq = freq, damp = damp }, S) :: any
end
function S.step(self: any, dt: number)
	dt = math.min(dt, 0.1)
	local n = math.max(1, math.ceil(dt * 120))
	local h = dt / n
	local w = self.freq * 2 * math.pi
	for _ = 1, n do
		self.v += ((self.target - self.p) * w * w - self.v * 2 * self.damp * w) * h
		self.p += self.v * h
	end
	return self.p
end
function S.kick(self: any, impulse: any) self.v += impulse end
return Util
