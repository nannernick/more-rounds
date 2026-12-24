-- 2D math on the X/Z plane, shared by server checks and client prediction.
local Geo = {}

-- Fraction (0-1) along the segment where it enters the box, or nil.
function Geo.segBox(x1: number, z1: number, x2: number, z2: number, box: { number }, pad: number): number?
	local hx, hz = box[3] / 2 + pad, box[4] / 2 + pad
	if hx <= 0 or hz <= 0 then
		return nil
	end
	local t0, t1 = 0, 1
	local dx, dz = x2 - x1, z2 - z1
	local function clip(origin: number, delta: number, lo: number, hi: number): boolean
		if math.abs(delta) < 1e-6 then
			return origin >= lo and origin <= hi
		end
		local a, b = (lo - origin) / delta, (hi - origin) / delta
		if a > b then
			a, b = b, a
		end
		t0, t1 = math.max(t0, a), math.min(t1, b)
		return t0 <= t1
	end
	if clip(x1, dx, box[1] - hx, box[1] + hx) and clip(z1, dz, box[2] - hz, box[2] + hz) then
		return t0
	end
	return nil
end

-- First wall/box hit along a segment as a fraction, or nil.
function Geo.cast(x1: number, z1: number, x2: number, z2: number, boxes: { { number } }, pad: number, half: { x: number, z: number }): number?
	local best: number? = nil
	for _, b in boxes do
		local t = Geo.segBox(x1, z1, x2, z2, b, pad)
		if t and (not best or t < best) then
			best = t
		end
	end
	local function edge(a: number, b: number, lim: number)
		if math.abs(b) > lim and b ~= a then
			local t = math.clamp(((b > 0 and lim or -lim) - a) / (b - a), 0, 1)
			if not best or t < best then
				best = t
			end
		end
	end
	edge(x1, x2, half.x)
	edge(z1, z2, half.z)
	return best
end

-- Push a circle out of boxes and back inside the arena.
function Geo.resolve(x: number, z: number, r: number, boxes: { { number } }, half: { x: number, z: number }): (number, number)
	for _, b in boxes do
		local hx, hz = b[3] / 2 + r, b[4] / 2 + r
		local dx, dz = x - b[1], z - b[2]
		if math.abs(dx) < hx and math.abs(dz) < hz then
			if hx - math.abs(dx) < hz - math.abs(dz) then
				x = b[1] + (dx >= 0 and hx or -hx)
			else
				z = b[2] + (dz >= 0 and hz or -hz)
			end
		end
	end
	return math.clamp(x, r - half.x, half.x - r), math.clamp(z, r - half.z, half.z - r)
end

function Geo.distToSeg(px: number, pz: number, x1: number, z1: number, x2: number, z2: number): number
	local dx, dz = x2 - x1, z2 - z1
	local len = dx * dx + dz * dz
	local t = if len > 0 then math.clamp(((px - x1) * dx + (pz - z1) * dz) / len, 0, 1) else 0
	local ex, ez = px - (x1 + dx * t), pz - (z1 + dz * t)
	return math.sqrt(ex * ex + ez * ez)
end

-- Angle of one pellet. Deterministic so client and server agree. Angles: x = cos, z = sin.
function Geo.pelletAngle(aim: number, i: number, count: number, spread: number, jitter: number, shotId: number): number
	local a = aim
	if count > 1 then
		a += math.rad(spread) * ((i - 1) / (count - 1) - 0.5)
	end
	if jitter > 0 then
		a += math.rad(jitter) * ((shotId * 7919 % 101) / 50 - 1)
	end
	return a
end

return Geo
