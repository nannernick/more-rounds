-- Runs the real Save.luau against a pretend DataStore that is slow, fails and loses answers.  lune run tests/save.luau
local fs, luau, task = require("@lune/fs"), require("@lune/luau"), require("@lune/task")
local Parts, Skins, Cores, Options = require("../src/shared/Parts") :: any, require("../src/shared/Skins") :: any, require("../src/shared/Cores") :: any, require("../src/shared/Options") :: any
local finds = { Enemies = require("../src/shared/Enemies") :: any, Items = require("../src/shared/Items") :: any, Secondaries = require("../src/shared/Secondaries") :: any, Cores = Cores }
local Progress = (require("../src/shared/Progress") :: any).use(Parts, Skins, finds)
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

local now = 0 -- added to the clock, to let holds run out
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
		local new = fn(copy(data[key]))
		if new ~= nil then -- returning nothing cancels the update
			data[key] = copy(new)
		end
		if fake.loseAnswer > 0 then
			fake.loseAnswer -= 1
			error("timed out")
		end
	end
	local names: any = { Options = Options, Progress = Progress, Parts = Parts, Skins = Skins, Cores = Cores, Enemies = finds.Enemies, Items = finds.Items, Secondaries = finds.Secondaries }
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
		environment = { os = { clock = function() return os.clock() + now end, time = function() return os.time() + math.floor(now) end }, game = { GetService = function(_, s) return services[s] end }, require = function(k) return names[k] end, task = {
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

-- earning something while a save is on its way
A, fake.delay = server(), 0.05
local w = player(4)
mine = A.load(w).progress -- the live table, as in the game
earn(A, w, mine, 10, 0)
task.spawn(A.write, w)
earn(A, w, mine, 5, 0)
task.wait(0.15)
A.forget(w)
check("earning during a save is not counted twice", data["4"].progress.ticketsEarned == 15)
check("leaving lets go of the save", data["4"].hold == nil)
fake.delay = 0.01

-- hopping to another server to spend the same tickets again
A, B = server(), server()
local onA, onB = player(5), player(5)
data["5"] = { progress = { ticketsEarned = 500 } }
mine = A.load(onA).progress
check("the first server holds the save", A.ready(onA))
mine.ticketsSpent += 450
mine.skins.BlueBlood = true
mine.wearing.Storm = nil
A.progress(onA, mine)
local caught
local seen = B.load(onB).progress
check("the second one shows it but may not spend", Progress.tickets(seen) == 500 and not B.ready(onB))
task.spawn(B.hold, onB, function(newer)
	caught = newer
end)
task.wait(0.3)
check("still not while the first is running", caught == nil and not B.ready(onB))
earn(B, onB, seen, 7, 0)
A.forget(onA)
task.wait(0.3)
check("it takes over once the first lets go", caught ~= nil and B.ready(onB))
check("and sees what was spent, plus what was earned meanwhile", Progress.tickets(caught) == 57)
B.forget(onB)
check("nothing was spent twice", data["5"].progress.ticketsEarned == 507 and data["5"].progress.ticketsSpent == 450)

-- a server that crashed never lets go
A, B = server(), server()
A.load(onA)
onB = player(5)
B.load(onB)
check("a crashed server blocks spending", not B.ready(onB))
now = 200
task.spawn(B.hold, onB, function() end)
task.wait(0.3)
check("but only for a few minutes", B.ready(onB))
check("the old server may not spend any more", not A.ready(onA))
local late = A.load(onA).progress
earn(A, onA, late, 3, 0)
A.write(onA)
check("what it still saves is added, and it stays without the hold", data["5"].progress.ticketsEarned == 510 and not A.ready(onA) and data["5"].hold ~= nil)
B.forget(onB)
A.forget(onA)

-- a loadout changed right before hopping
data["6"] = { progress = { parts = { Heavy = 1, Vented = 1 }, xp = { Fire = 1000 }, loadout = { Fire = { barrel = "Heavy" } } } }
A, B, onA, onB = server(), server(), player(6), player(6)
mine = A.load(onA).progress
mine.loadout.Fire.barrel = "Vented"
A.progress(onA, mine)
seen = B.load(onB).progress
check("the second server starts with the old loadout", seen.loadout.Fire.barrel == "Heavy")
earn(B, onB, seen, 1, 0)
A.forget(onA)
B.forget(onB)
check("but does not write it over the new one", data["6"].progress.loadout.Fire.barrel == "Vented")

-- the collection: two servers at once, an old save, and things only a newer version knows
data["7"] = { progress = { ticketsEarned = 5, seen = { Fork = true, FutureFoe = true, [3] = true } } }
A, B, onA, onB = server(), server(), player(7), player(7)
mine, seen = A.load(onA).progress, B.load(onB).progress
check("discoveries are loaded", mine.seen.Fork and seen.seen.Fork and not mine.seen.FutureFoe)
mine.seen.Chaser = true
A.progress(onA, mine)
seen.seen.Warden = true
B.progress(onB, seen)
A.forget(onA)
B.forget(onB)
local book = data["7"].progress.seen
check("two servers never lose one", book.Fork and book.Chaser and book.Warden)
check("ones from a newer version are kept", book.FutureFoe)
A, onA = server(), player(5)
mine = A.load(onA).progress
check("a save from before the collection starts empty", next(mine.seen) == nil)
A.forget(onA)
-- the training floor is remembered, by whichever server saw it
data["7"] = nil
A, B, onA, onB = server(), server(), player(7), player(7)
mine = A.load(onA).progress
check("a new save has not done the training", mine.trained == 0 and Progress.isNew(mine))
seen = B.load(onB).progress
mine.trained = 1
mine.ticketsEarned += Progress.TrainingTickets
A.progress(onA, mine)
A.forget(onA)
earn(B, onB, seen, 1, 0)
B.forget(onB)
check("finishing the training is saved and survives another server", data["7"].progress.trained == 1 and data["7"].progress.ticketsEarned == Progress.TrainingTickets + 1)
check("saves from before there was one still load", Progress.clean({ best = 2 }, Cores.Order).trained == 0 and Progress.clean({ trained = "yes" }, Cores.Order).trained == 0)

-- the store stops answering for a while: spending stops before others could take over
A, onA = server(), player(6)
A.load(onA)
now += 100
check("no spending on an old hold", not A.ready(onA))
A.write(onA, true)
check("until it is renewed", A.ready(onA))
A.forget(onA)

-- Studio without API access
A, fake.failGet = server(true), 1e9
check("Studio without saves still lets you play and spend", A.load(player(3)) ~= nil and A.ready(player(3)))
local both = server().merge({ cores = { Steel = true, Later = true } }, { cores = { Blood = true } }, Progress.clean(nil, Cores.Order), true)
check("characters found on two servers are both kept", both.cores.Steel and both.cores.Blood and both.cores.Later)
print(`{passed} save checks passed`)
