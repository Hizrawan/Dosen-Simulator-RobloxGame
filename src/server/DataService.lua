--!strict
-- Persistence layer: versioned schema, validation, pcall-protected DataStore access
-- with an in-memory fallback so the game always stays playable in Studio.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Util = require(game:GetService("ReplicatedStorage").Shared.Util)

local DataService = {}

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
end)

local cache: { [number]: any } = {}
local lastSaveOk: { [number]: boolean } = {}
local warned = false

local function num(v: any, default: number, lo: number?, hi: number?): number
	local n = tonumber(v)
	if n == nil or n ~= n then
		return default
	end
	if lo ~= nil and n < lo then
		n = lo
	end
	if hi ~= nil and n > hi then
		n = hi
	end
	return n
end

function DataService.defaultData()
	local skills = {}
	for _, id in ipairs(Config.SKILL_ORDER) do
		skills[id] = 1
	end
	local programs = {}
	for _, id in ipairs(Config.PROGRAM_ORDER) do
		programs[id] = false
	end
	return {
		version = Config.DATA_SCHEMA,
		money = Config.STARTING.money,
		xp = Config.STARTING.xp,
		level = Config.STARTING.level,
		rep = Config.STARTING.rep,
		energy = Config.STARTING.energy,
		rp = Config.STARTING.researchPoints,
		skillPoints = Config.STARTING.skillPoints,
		skills = skills,
		stats = {
			teachingSessions = 0,
			consultations = 0,
			meetings = 0,
			publications = 0,
			correctAnswers = 0,
			totalAnswers = 0,
			libraryVisits = 0,
			totalEarned = 0,
		},
		research = {
			topic = "",
			stage = "idle",
			step = 0,
			readyAt = 0,
			startedAt = 0,
		},
		campus = {
			owned = false,
			slot = 0,
			buildings = {},
			staff = { dosen = 0, admin = 0 },
			programs = programs,
			students = 0,
			tier = 1,
			cycleCount = 0,
			lastCycle = 0,
			lifetimeIncome = 0,
			promoReadyAt = 0,
		},
		quest = {
			index = 1,
		},
		flags = {
			tutorialSeen = false,
		},
	}
end

function DataService.sanitize(raw: any, userId: number)
	local d = DataService.defaultData()
	if type(raw) ~= "table" then
		return d, false
	end
	d.money = math.floor(num(raw.money, d.money, 0, 1e12))
	d.xp = math.floor(num(raw.xp, 0, 0, 1e9))
	d.level = math.floor(num(raw.level, 1, 1, 100))
	d.rep = math.floor(num(raw.rep, 5, 0, 1e6))
	d.energy = math.floor(num(raw.energy, 100, 0, Config.MAX_ENERGY))
	d.rp = math.floor(num(raw.rp, 0, 0, 1e9))
	d.skillPoints = math.floor(num(raw.skillPoints, 0, 0, 1000))

	local skills = raw.skills
	if type(skills) == "table" then
		for _, id in ipairs(Config.SKILL_ORDER) do
			d.skills[id] = math.floor(num(skills[id], 1, 1, Config.SKILL_MAX))
		end
	end

	local stats = raw.stats
	if type(stats) == "table" then
		for k in pairs(d.stats) do
			local v = stats[k]
			if type(v) == "number" and v == v then
				(d.stats :: any)[k] = math.max(0, math.floor(v))
			end
		end
	end

	local res = raw.research
	if type(res) == "table" then
		local topicId = res.topic
		if type(topicId) == "string" then
			local found = nil
			for _, t in ipairs(Config.RESEARCH_TOPICS) do
				if t.id == topicId then
					found = t
				end
			end
			if found then
				d.research.topic = topicId
				local stage = res.stage
				local validStages = { idle = true, data = true, analysis = true, write = true, review = true, ready = true }
				if type(stage) == "string" and validStages[stage] then
					d.research.stage = stage
				end
				d.research.step = math.floor(num(res.step, 0, 0, found.dataSteps))
				d.research.readyAt = math.floor(num(res.readyAt, 0, 0, 2e9))
				d.research.startedAt = math.floor(num(res.startedAt, 0, 0, 2e9))
			end
		end
	end

	local campus = raw.campus
	if type(campus) == "table" then
		d.campus.owned = campus.owned == true
		d.campus.slot = math.floor(num(campus.slot, 0, 0, Config.PLOT.cols * Config.PLOT.rows))
		if d.campus.slot == 0 then
			d.campus.slot = (userId % (Config.PLOT.cols * Config.PLOT.rows)) + 1
		end
		d.campus.students = math.floor(num(campus.students, 0, 0, 1e6))
		d.campus.tier = math.floor(num(campus.tier, 1, 1, #Config.TIERS))
		d.campus.cycleCount = math.floor(num(campus.cycleCount, 0, 0, 2e9))
		d.campus.lastCycle = math.floor(num(campus.lastCycle, 0, 0, 2e9))
		d.campus.lifetimeIncome = math.floor(num(campus.lifetimeIncome, 0, 0, 1e12))
		d.campus.promoReadyAt = math.floor(num(campus.promoReadyAt, 0, 0, 2e9))

		local seenPads: { [number]: boolean } = {}
		if type(campus.buildings) == "table" then
			for _, b in ipairs(campus.buildings) do
				if type(b) == "table" and type(b.type) == "string" and Config.BUILDINGS[b.type] then
					local pad = math.floor(num(b.pad, 0, 0, Config.PLOT.pads))
					if pad >= 1 and not seenPads[pad] and #d.campus.buildings < Config.PLOT.pads then
						seenPads[pad] = true
						table.insert(d.campus.buildings, {
							pad = pad,
							type = b.type,
							level = math.floor(num(b.level, 1, 1, Config.CAMPUS.maxLevel)),
						})
					end
				end
			end
		end

		local staff = campus.staff
		if type(staff) == "table" then
			d.campus.staff.dosen = math.floor(num(staff.dosen, 0, 0, Config.CAMPUS.staffMax))
			d.campus.staff.admin = math.floor(num(staff.admin, 0, 0, Config.CAMPUS.staffMax))
		end

		if type(campus.programs) == "table" then
			for id in pairs(Config.PROGRAMS) do
				d.campus.programs[id] = campus.programs[id] == true
			end
		end
	end

	if d.campus.owned then
		if d.campus.slot == 0 then
			d.campus.slot = (userId % (Config.PLOT.cols * Config.PLOT.rows)) + 1
		end
	else
		d.campus.students = 0
		d.campus.buildings = {}
		d.campus.staff.dosen = 0
		d.campus.staff.admin = 0
		for id in pairs(d.campus.programs) do
			d.campus.programs[id] = false
		end
		d.campus.tier = 1
	end

	local quest = raw.quest
	if type(quest) == "table" then
		d.quest.index = math.floor(num(quest.index, 1, 1, #Config.QUESTS + 1))
	end

	local flags = raw.flags
	if type(flags) == "table" then
		d.flags.tutorialSeen = flags.tutorialSeen == true
	end

	return d, true
end

function DataService.load(player: Player)
	local userId = player.UserId
	local raw = nil
	local loaded = false
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync("User_" .. tostring(userId))
			end)
			if ok then
				raw = result
				loaded = true
				break
			end
			if not warned then
				warned = true
				warn("[DosenSimulator] DataStore load failed (using memory fallback): " .. tostring(result))
			end
			task.wait(0.6 * attempt)
		end
	end
	local data = DataService.sanitize(raw, userId)
	if data.campus.slot == 0 then
		data.campus.slot = (userId % (Config.PLOT.cols * Config.PLOT.rows)) + 1
	end
	cache[userId] = data
	return data, loaded
end

function DataService.get(player: Player)
	return cache[player.UserId]
end

function DataService.markDirty(player: Player)
	lastSaveOk[player.UserId] = false
end

function DataService.save(player: Player): boolean
	local userId = player.UserId
	local data = cache[userId]
	if not data then
		return false
	end
	if not store then
		return false
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("User_" .. tostring(userId), data)
	end)
	if not ok then
		warn("[DosenSimulator] Save failed for " .. player.Name .. ": " .. tostring(err))
	end
	lastSaveOk[userId] = ok
	return ok
end

function DataService.release(player: Player)
	DataService.save(player)
	cache[player.UserId] = nil
	lastSaveOk[player.UserId] = nil
end

function DataService.init()
	local Players = game:GetService("Players")
	-- Periodic autosave
	task.spawn(function()
		while true do
			task.wait(Config.SAVE_INTERVAL)
			for _, plr in ipairs(Players:GetPlayers()) do
				if cache[plr.UserId] then
					DataService.save(plr)
				end
			end
		end
	end)
	-- Final save on shutdown
	game:BindToClose(function()
		if game:GetService("RunService"):IsStudio() then
			-- Studio playtests can end abruptly; still attempt to save.
		end
		local threads = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			if cache[plr.UserId] then
				threads += 1
				task.spawn(function()
					DataService.save(plr)
					threads -= 1
				end)
			end
		end
		local t0 = os.clock()
		while threads > 0 and os.clock() - t0 < 5 do
			task.wait(0.1)
		end
	end)
end

return DataService
