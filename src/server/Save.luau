-- Saves settings and character progress. If saving is unavailable (unpublished game, or Studio without
-- API access) everything still works and resets next time.
-- Only one server at a time holds a player's save. The others can still add to it, but tickets and crates can only be spent
-- where it is held. A server lets go when the player leaves. If it crashed, its hold runs out by itself.
-- Each save adds what was earned since the last one to what is stored, so two servers, or a load that failed at first, never erase anything.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Options = require(Shared.Options)
local Progress = require(Shared.Progress).use(require(Shared.Parts), require(Shared.Skins), { Enemies = require(Shared.Enemies), Items = require(Shared.Items), Secondaries = require(Shared.Secondaries), Cores = require(Shared.Cores) })
local Cores = require(Shared.Cores)

local Save = {}
-- base: the counters already included in the store. sent, sentId: the last attempt, in case it went through but the answer got lost.
type Record = { settings: any, progress: any, base: any, sent: any, sentId: string?, loaded: boolean, dirty: boolean, busy: boolean, id: string, heldAt: number?, leaving: boolean, look: string }
local HOLD = 150 -- seconds until a hold that nobody renews is free for others
local RENEW = 45
local SPEND = 60 -- no spending this long after the last renewal: what was spent must be stored before others can take over
local records: { [Player]: Record } = {}
local store: any = nil
pcall(function()
	store = DataStoreService:GetDataStore("PlayerData")
end)

-- These add up across servers. The other counters are records, where the best one wins.
local SUMS = { "ticketsEarned", "ticketsSpent", "cratesEarned", "cratesOpened" }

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

local function counts(data: any): any
	local out = { xp = table.clone(data.xp) }
	for _, name in SUMS do
		out[name] = data[name]
	end
	return out
end

-- Loadout and outfit as one string. The stored ones only give way to ours if the player changed something here.
local function look(data: any): string
	local out = {}
	for _, core in Cores.Order do
		table.insert(out, data.wearing[core] or "")
		for _, slot in { "core", "barrel", "mag", "grip" } do
			table.insert(out, data.loadout[core][slot] or "")
		end
	end
	return table.concat(out, ",")
end

local function nothing(): any
	return counts(Progress.clean(nil, Cores.Order))
end

-- Stored progress plus whatever `mine` earned on top of `base`. trustMine: use my loadout and outfit.
local function merge(stored: any, mine: any, base: any, trustMine: boolean): any
	local a, b = Progress.clean(stored, Cores.Order), Progress.clean(mine, Cores.Order)
	local from = if trustMine then b else a
	local out: any = { xp = {}, parts = table.clone(a.parts), loadout = from.loadout, skins = table.clone(a.skins), wearing = from.wearing, seen = table.clone(a.seen), cores = table.clone(a.cores) }
	for id in b.skins do
		out.skins[id] = true
	end
	for id in b.cores do
		out.cores[id] = true
	end
	for id in b.seen do
		out.seen[id] = true
	end
	for _, name in Progress.Counters do
		out[name] = math.max(a[name], b[name])
	end
	for _, name in SUMS do
		out[name] = a[name] + math.max(0, b[name] - base[name])
	end
	for id, rarity in b.parts do
		out.parts[id] = math.max(out.parts[id] or 0, rarity)
	end
	for _, core in Cores.Order do
		out.xp[core] = a.xp[core] + math.max(0, b.xp[core] - (base.xp[core] or 0))
	end
	out = Progress.clean(out, Cores.Order)
	-- Things this server has never heard of (it may be running an older version) are kept as they are.
	local raw = if type(stored) == "table" then stored else {}
	for field, known in { cores = function(id) return Cores[id] end, seen = Progress.kind, skins = require(Shared.Skins).get, parts = require(Shared.Parts).get, xp = function(id) return Cores[id] end, loadout = function(id) return Cores[id] end, wearing = function(id) return Cores[id] end } :: { [string]: (any) -> any } do
		for id, value in if type(raw[field]) == "table" then raw[field] else {} do
			if not known(id) then
				out[field][id] = value
			end
		end
	end
	return out
end
Save.merge = merge -- for tests

-- Takes, keeps or gives back this record's hold on stored data. Returns whether it is ours now.
local function hold(r: Record, data: any): boolean
	local h = data.hold
	local mine = type(h) == "table" and h.id == r.id
	if not mine and type(h) == "table" and type(h.at) == "number" and math.abs(os.time() - h.at) < HOLD then
		return false
	end
	data.hold = if r.leaving then nil else { id = r.id, at = os.time() }
	return not r.leaving
end

-- Tries to become the server that holds the save, and catches up with what the last one stored.
local function claim(plr: Player, r: Record): boolean
	while r.busy do
		task.wait(0.1)
	end
	if r.leaving or records[plr] ~= r then
		return false
	end
	r.busy = true
	local from, got, data = os.clock(), false, nil :: any
	local ok = pcall(function()
		store:UpdateAsync(tostring(plr.UserId), function(old)
			old = if type(old) == "table" then old else {}
			got = hold(r, old)
			data = old
			return if got then old else nil -- nil changes nothing
		end)
	end)
	r.busy = false
	if not ok or not got then
		return false
	end
	-- A save whose answer got lost may be in there already.
	local base = if r.sentId and data.saveId == r.sentId then r.sent else r.base
	r.progress = Progress.clean(merge(data.progress, r.progress, base, r.loaded and look(r.progress) ~= r.look), Cores.Order)
	r.base, r.sent, r.sentId = counts(Progress.clean(data.progress, Cores.Order)), nil, nil
	r.settings = r.settings or cleanSettings(data.settings)
	r.heldAt, r.look = from, look(r.progress)
	return true
end

-- Returns the player's record once it has loaded, or nil if they left. While the store is not answering it keeps trying, and
-- `waiting` is called after the first few failures.
function Save.load(plr: Player, waiting: (() -> ())?): Record?
	if records[plr] then
		return records[plr]
	end
	local r: Record = { settings = nil, progress = Progress.clean(nil, Cores.Order), base = nothing(), sent = nil, sentId = nil, loaded = false, dirty = false, busy = false, id = HttpService:GenerateGUID(false), heldAt = nil, leaving = false, look = "" }
	records[plr] = r
	local try = 0
	while store and records[plr] == r do
		try += 1
		local ok, data = pcall(function()
			return store:GetAsync(tostring(plr.UserId))
		end)
		if ok then
			if not claim(plr, r) then
				-- Another server still holds it. Playing is fine, spending waits (see Save.hold).
				data = if type(data) == "table" then data else {}
				r.settings = r.settings or cleanSettings(data.settings)
				-- Keeps anything earned while this was loading.
				local base = if r.sentId and data.saveId == r.sentId then r.sent else r.base
				r.progress = Progress.clean(merge(data.progress, r.progress, base, false), Cores.Order)
				r.base, r.sent, r.sentId = counts(Progress.clean(data.progress, Cores.Order)), nil, nil
				r.look = look(r.progress)
			end
			r.loaded = true
			break
		end
		if try == 3 then
			if RunService:IsStudio() then
				store = nil -- Studio without API access: this will never work
				break
			elseif waiting then
				task.spawn(waiting)
			end
		end
		task.wait(math.min(30, try * 2))
	end
	return if records[plr] == r then r else nil
end

-- Whether tickets and crates may be spent here: not before the save has loaded, nor while another server holds it.
function Save.ready(plr: Player): boolean
	local r = records[plr]
	return store == nil or r ~= nil and r.loaded and r.heldAt ~= nil and os.clock() - r.heldAt < SPEND
end

-- Runs while the player is here: keeps the hold, or waits for another server to let go. `caughtUp` gets the progress whenever
-- it had to be read again.
function Save.hold(plr: Player, caughtUp: (any) -> ())
	local r = records[plr]
	local try = 0
	while store and r and r.loaded and records[plr] == r and not r.leaving do
		if r.heldAt then
			try = 0
			task.wait(if os.clock() - r.heldAt > RENEW then 8 else RENEW - 5 + math.random() * 10)
			if records[plr] == r and not r.leaving then
				Save.write(plr, true)
			end
			if r.heldAt and os.clock() - r.heldAt > HOLD then
				r.heldAt = nil -- others may have taken it
			end
		else
			try += 1
			task.wait(math.min(15, 1 + try * 2))
			if records[plr] == r and claim(plr, r) then
				caughtUp(r.progress)
			end
		end
	end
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

-- always: also when nothing changed, to renew or give back the hold
function Save.write(plr: Player, always: boolean?)
	local r = records[plr]
	if not store or not r or r.busy or not (r.dirty or always) then
		return
	end
	r.busy, r.dirty = true, false
	local from, held = os.clock(), false
	local lastId, last = r.sentId, r.sent
	-- A copy: what is earned while this is on its way belongs to the next save.
	local mine = Progress.clean(r.progress, Cores.Order)
	local id, now, dressed = HttpService:GenerateGUID(false), counts(mine), look(mine)
	r.sentId, r.sent = id, now
	local base = r.base
	local ok = pcall(function()
		store:UpdateAsync(tostring(plr.UserId), function(old)
			old = if type(old) == "table" then old else {}
			-- The previous attempt looked failed but did arrive: don't add it twice.
			base = if lastId and old.saveId == lastId then last else r.base
			-- If loading failed, keep the stored loadout and settings instead of overwriting them with blanks.
			old.progress = merge(old.progress, mine, base, r.loaded and dressed ~= r.look)
			old.settings = r.settings or old.settings
			old.saveId = id
			held = hold(r, old)
			return old
		end)
	end)
	r.busy = false
	if ok then
		r.base, r.sent, r.sentId = now, nil, nil
		r.look = if r.loaded then dressed else r.look
		r.heldAt = if held then from else nil
	else
		r.base, r.dirty = base, true
	end
end

-- Keeps trying until everything is stored.
function Save.flush(plr: Player)
	local r = records[plr]
	if r then
		r.leaving = true
	end
	for try = 1, 6 do
		while r and r.busy do
			task.wait(0.1)
		end
		if not store or not r or not (r.dirty or r.heldAt) then
			return
		end
		Save.write(plr, true)
		if r.dirty then
			task.wait(try)
		end
	end
end

function Save.forget(plr: Player)
	Save.flush(plr)
	records[plr] = nil
end

-- The server is closing: Roblox gives us up to 30 seconds.
function Save.close()
	for plr in records do
		task.spawn(Save.flush, plr)
	end
	local stop = os.clock() + 25
	local function pending(): boolean
		for _, r in records do
			if store and (r.busy or r.dirty or r.heldAt) then
				return true
			end
		end
		return false
	end
	while pending() and os.clock() < stop do
		task.wait(0.1)
	end
end

return Save
