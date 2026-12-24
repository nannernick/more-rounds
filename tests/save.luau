-- Runs the real Save.luau against a pretend DataStore that is slow, fails and loses answers.  lune run tests/save.luau
local fs, luau, task = require("@lune/fs"), require("@lune/luau"), require("@lune/task")
local Parts, Skins, Cores, Options = require("../src/shared/Parts") :: any, require("../src/shared/Skins") :: any, require("../src/shared/Cores") :: any, require("../src/shared/Options") :: any
local Progress = (require("../src/shared/Progress") :: any).use(Parts, Skins)
local passed = 0
local function check(name: string, ok: any)
	assert(ok, "FAILED: " .. name)
	passed += 1
end

local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end

local data: { [string]: any } = {}
local fake = { delay = 0.02, failGet = 0, failSet = 0, loseAnswer = 0 }
local function server(studio: boolean?): any
	local store = {}
	function store.GetAsync(_, key)
		task.wait(fake.delay)
		if fake.failGet > 0 then
			fake.failGet -= 1
			error("get failed")
		end
		return copy(data[key])
	end
	function store.UpdateAsync(_, key, fn)
		task.wait(fake.delay)
		if fake.failSet > 0 then
			fake.failSet -= 1
			error("set failed")
		end
		data[key] = copy(fn(copy(data[key])))
		if fake.loseAnswer > 0 then
			fake.loseAnswer -= 1
			error("timed out")
		end
	end
	local names: any = { Options = Options, Progress = Progress, Parts = Parts, Skins = Skins, Cores = Cores }
	local shared_ = {}
	for k in names do
		shared_[k] = k
	end
	local n = 0
	local services: any = {
		DataStoreService = { GetDataStore = function() return store end },
		HttpService = { GenerateGUID = function() n += 1 return `{os.clock()}-{n}` end },
		RunService = { IsStudio = function() return studio or false end },
		ReplicatedStorage = { WaitForChild = function() return shared_ end },
	}
	return luau.load(fs.readFile("src/server/Save.luau"), {
		environment = { game = { GetService = function(_, s) return services[s] end }, require = function(k) return names[k] end, task = {
			wait = function(t) return task.wait(math.min(t, 0.05)) end, spawn = task.spawn,
		} },
	})()
end
local function player(id: number): any
	return { UserId = id }
end
local function earn(save: any, plr: any, progress: any, tickets: number, xp: number)
	progress.ticketsEarned += tickets
	progress.xp.Fire += xp
	save.progress(plr, progress)
end

-- the normal way
local A = server()
local p = player(1)
local mine = copy(A.load(p).progress)
earn(A, p, mine, 50, 100)
A.write(p)
check("a save is stored", data["1"].progress.ticketsEarned == 50 and data["1"].progress.xp.Fire == 100)
earn(A, p, mine, 10, 10)
A.write(p)
check("a second one is not counted twice", data["1"].progress.ticketsEarned == 60 and data["1"].progress.xp.Fire == 110)

-- leaving while a save is running, and with a failing store
fake.delay = 0.1
earn(A, p, mine, 5, 0)
task.spawn(A.write, p)
earn(A, p, mine, 100, 0)
fake.failSet = 2
A.forget(p)
check("leaving in the middle of a save keeps everything", data["1"].progress.ticketsEarned == 165)

-- the last player leaves and the server closes at once
A = server()
mine = copy(A.load(p).progress)
earn(A, p, mine, 35, 0)
task.spawn(A.forget, p)
A.close()
check("closing waits for the last save", data["1"].progress.ticketsEarned == 200)
fake.delay = 0.01

-- the store does not answer at first
A, fake.failGet = server(), 5
local told = false
local record
task.spawn(function()
	record = A.load(p, function()
		told = true
	end)
end)
check("no spending before the save has loaded", not A.ready(p))
local early = Progress.clean(nil, Cores.Order)
earn(A, p, early, 20, 40)
while not record do
	task.wait(0.05)
end
check("it keeps trying, and says so", told and A.ready(p))
check("what you earned meanwhile is added on top", record.progress.ticketsEarned == 220 and record.progress.xp.Fire == 150)
mine = copy(record.progress)
A.progress(p, mine)
A.forget(p)
check("and saved once", data["1"].progress.ticketsEarned == 220 and data["1"].progress.xp.Fire == 150)

-- never loaded at all
A, fake.failGet = server(), 1e9
task.spawn(A.load, p)
early = Progress.clean(nil, Cores.Order)
earn(A, p, early, 30, 0)
A.write(p)
check("earnings survive a load that never worked", data["1"].progress.ticketsEarned == 250)
A.forget(p)
fake.failGet = 0

-- the save went through but the answer got lost
A = server()
mine = copy(A.load(p).progress)
earn(A, p, mine, 50, 0)
fake.loseAnswer = 1
A.write(p)
A.write(p)
check("a lost answer does not count twice", data["1"].progress.ticketsEarned == 300)

-- two servers at once
local B = server()
local other = copy(B.load(p).progress)
earn(A, p, mine, 10, 5)
earn(B, p, other, 20, 5)
A.write(p)
B.write(p)
check("two servers add up", data["1"].progress.ticketsEarned == 330 and data["1"].progress.xp.Fire == 160)

-- a newer version of the game saved things this one does not know
data["2"] = { progress = { ticketsEarned = 2000, ticketsSpent = 1400, skins = { FutureSkin = true, BlueBlood = true }, parts = { FutureBarrel = 4 }, xp = { FutureHero = 900 } } }
local q = player(2)
A = server()
mine = copy(A.load(q).progress)
earn(A, q, mine, 1, 0)
A.forget(q)
local kept = data["2"].progress
check("unknown skins, parts and XP are kept", kept.skins.FutureSkin and kept.skins.BlueBlood and kept.parts.FutureBarrel == 4 and kept.xp.FutureHero == 900 and kept.ticketsEarned == 2001)

-- Studio without API access
A, fake.failGet = server(true), 1e9
check("Studio without saves still lets you play and spend", A.load(player(3)) ~= nil and A.ready(player(3)))
print(`{passed} save checks passed`)
