-- Saves settings and character progress. If saving is unavailable (unpublished game, or Studio without
-- API access) everything still works and resets next time.
-- XP, part rarities and counters only ever go up, and every save keeps the higher value, so two servers can never erase progress.
local DataStoreService = game:GetService("DataStoreService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Options = require(Shared.Options)
local Progress = require(Shared.Progress).use(require(Shared.Parts), require(Shared.Skins))
local Cores = require(Shared.Cores)

local Save = {}
type Record = { settings: any, progress: any, loaded: boolean, dirty: boolean, busy: boolean }
local records: { [Player]: Record } = {}
local store: any = nil
pcall(function()
	store = DataStoreService:GetDataStore("PlayerData")
end)

-- Keep only known settings with values in range.
local function cleanSettings(data: any): { [string]: number }
	local out = {}
	if type(data) == "table" then
		for _, o in Options do
			local v = data[o.id]
			if type(v) == "number" and v == v then
				out[o.id] = math.clamp(math.floor(v / o.step + 0.5) * o.step, o.min, o.max)
			end
		end
	end
	return out
end

-- Combine what was earned this session with what is stored.
local function merge(stored: any, mine: any, trustMine: boolean): any
	local a, b = Progress.clean(stored, Cores.Order), Progress.clean(mine, Cores.Order)
	local mine_ = if trustMine then b else a
	local out: any = { xp = {}, parts = table.clone(a.parts), loadout = mine_.loadout, skins = table.clone(a.skins), wearing = mine_.wearing }
	for id in b.skins do
		out.skins[id] = true
	end
	for _, name in Progress.Counters do
		out[name] = math.max(a[name], b[name])
	end
	for id, rarity in b.parts do
		out.parts[id] = math.max(out.parts[id] or 0, rarity)
	end
	for _, core in Cores.Order do
		out.xp[core] = math.max(a.xp[core], b.xp[core])
	end
	return Progress.clean(out, Cores.Order)
end

function Save.load(plr: Player): Record?
	if records[plr] then
		return records[plr]
	end
	local r: Record = { settings = nil, progress = Progress.clean(nil, Cores.Order), loaded = false, dirty = false, busy = false }
	records[plr] = r
	if store then
		for try = 1, 3 do
			local ok, data = pcall(function()
				return store:GetAsync(tostring(plr.UserId))
			end)
			if ok then
				data = if type(data) == "table" then data else {}
				r.settings = r.settings or cleanSettings(data.settings)
				r.progress = merge(data.progress, r.progress, false) -- keeps XP earned while this was loading
				r.loaded = true
				break
			end
			task.wait(try)
		end
	end
	return if records[plr] == r then r else nil
end

function Save.settings(plr: Player, data: any)
	local r = records[plr]
	if r then
		r.settings, r.dirty = cleanSettings(data), true
	end
end

function Save.progress(plr: Player, data: any)
	local r = records[plr]
	if r then
		r.progress, r.dirty = data, true
	end
end

function Save.write(plr: Player)
	local r = records[plr]
	if not store or not r or not r.dirty or r.busy then
		return
	end
	r.busy, r.dirty = true, false
	local ok = pcall(function()
		store:UpdateAsync(tostring(plr.UserId), function(old)
			old = if type(old) == "table" then old else {}
			-- If loading failed, keep the stored loadout and settings instead of overwriting them with blanks.
			old.progress = merge(old.progress, r.progress, r.loaded)
			old.settings = r.settings or old.settings
			return old
		end)
	end)
	r.busy = false
	if not ok then
		r.dirty = true
	end
end

function Save.forget(plr: Player)
	Save.write(plr)
	records[plr] = nil
end

return Save
