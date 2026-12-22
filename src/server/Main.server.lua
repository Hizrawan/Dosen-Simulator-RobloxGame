-- Dosen Simulator: Kampus Nusantara
-- Server entry point: remotes, authoritative actions, progression and loops.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local CampusMath = require(ReplicatedStorage.Shared.CampusMath)
local DataService = require(script.Parent.DataService)
local CampusService = require(script.Parent.CampusService)
local LeaderboardService = require(script.Parent.LeaderboardService)

-- ---------------------------------------------------------------------------
-- Remotes
-- ---------------------------------------------------------------------------
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local function ensureRemote(className: string, name: string)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new(className)
		r.Name = name
		r.Parent = remotes
	end
	return r
end

local DoAction = ensureRemote("RemoteFunction", "DoAction") :: RemoteFunction
local StateChanged = ensureRemote("RemoteEvent", "StateChanged") :: RemoteEvent
local Notify = ensureRemote("RemoteEvent", "Notify") :: RemoteEvent
local OpenPanel = ensureRemote("RemoteEvent", "OpenPanel") :: RemoteEvent
local OpenActivity = ensureRemote("RemoteEvent", "OpenActivity") :: RemoteEvent

-- ---------------------------------------------------------------------------
-- Runtime state (not persisted)
-- ---------------------------------------------------------------------------
local runtimes: { [Player]: any } = {}

local function now(): number
	return os.time()
end

local function notify(rt: any, msg: string, kind: string?)
	Notify:FireClient(rt.player, msg, kind or "info")
end

-- ---------------------------------------------------------------------------
-- Progression helpers
-- ---------------------------------------------------------------------------
local function rankInfo(data: any)
	local idx = 1
	for i, r in ipairs(Config.RANKS) do
		if data.level >= r.minLevel and data.rep >= r.minRep then
			idx = i
		end
	end
	local cur = Config.RANKS[idx]
	local nxt = Config.RANKS[idx + 1]
	return {
		index = idx,
		name = cur.name,
		icon = cur.icon,
		next = if nxt then {
			name = nxt.name,
			icon = nxt.icon,
			minLevel = nxt.minLevel,
			minRep = nxt.minRep,
		} else nil,
	}
end

local function addXp(rt: any, amount: number): number
	local data = rt.data
	if amount <= 0 then
		return 0
	end
	data.xp += amount
	local gained = 0
	while data.level < 50 do
		local need = Config.xpForLevel(data.level)
		if data.xp >= need then
			data.xp -= need
			data.level += 1
			data.skillPoints += 1
			gained += 1
		else
			break
		end
	end
	if gained > 0 then
		notify(rt, "🎉 Naik ke Level " .. tostring(data.level) .. "! +" .. tostring(gained) .. " Poin Skill", "good")
	end
	return gained
end

local function applyRewards(rt: any, rewards: any)
	local data = rt.data
	if rewards.money and rewards.money > 0 then
		data.money += math.floor(rewards.money + 0.5)
		data.stats.totalEarned += math.floor(rewards.money + 0.5)
	end
	if rewards.rep and rewards.rep > 0 then
		data.rep += math.floor(rewards.rep + 0.5)
	end
	if rewards.rp and rewards.rp > 0 then
		data.rp += math.floor(rewards.rp + 0.5)
	end
	if rewards.xp and rewards.xp > 0 then
		addXp(rt, math.floor(rewards.xp + 0.5))
	end
end

local function questMetric(data: any, metric: string): number
	if metric == "teachingSessions" then
		return data.stats.teachingSessions
	elseif metric == "consultations" then
		return data.stats.consultations
	elseif metric == "publications" then
		return data.stats.publications
	elseif metric == "campusOwned" then
		return if data.campus.owned then 1 else 0
	elseif metric == "campusBuildings" then
		return #data.campus.buildings
	elseif metric == "campusStaff" then
		return (data.campus.staff.dosen or 0) + (data.campus.staff.admin or 0)
	elseif metric == "campusStudents" then
		return data.campus.students
	elseif metric == "campusTier" then
		return data.campus.tier
	end
	return 0
end

local function questState(data: any)
	local total = #Config.QUESTS
	local idx = math.clamp(data.quest.index, 1, total + 1)
	if idx > total then
		return { index = idx, total = total, allDone = true, progress = 0, target = 0, ready = false, title = "Semua Misi Selesai!", desc = "Kamu telah membangun universitas impianmu. Terus kembangkan kampusmu!", hint = "Bagikan pencapaianmu ke teman-teman dosen lain!", reward = nil }
	end
	local q = Config.QUESTS[idx]
	local progress = math.min(questMetric(data, q.metric), q.target)
	return {
		index = idx,
		total = total,
		title = q.title,
		desc = q.desc,
		hint = q.hint,
		progress = progress,
		target = q.target,
		reward = q.reward,
		ready = progress >= q.target,
		allDone = false,
	}
end

local function findTopic(topicId: string)
	for _, t in ipairs(Config.RESEARCH_TOPICS) do
		if t.id == topicId then
			return t
		end
	end
	return nil
end

-- ---------------------------------------------------------------------------
-- Client state snapshot
-- ---------------------------------------------------------------------------
local function buildState(rt: any)
	local data = rt.data
	local t = now()
	local xpMax = Config.xpForLevel(data.level)

	local campusMath
	if data.campus.owned then
		campusMath = CampusMath.compute(data.campus, data.skills.leadership, data.rep)
	else
		campusMath = CampusMath.empty()
	end

	local nextTier = nil
	if data.campus.owned and data.campus.tier < #Config.TIERS then
		nextTier = CampusMath.nextTier(data.campus.tier, data.rep, campusMath.buildingsCount, data.campus.students, campusMath.programCount)
		if nextTier then
			local eligible = true
			for _, req in ipairs(nextTier.requirements) do
				if req.have < req.need then
					eligible = false
				end
			end
			nextTier.eligible = eligible
		end
	end

	local res = data.research
	local resTopic = if res.topic ~= "" then findTopic(res.topic) else nil
	local researchPub = {
		topic = res.topic,
		stage = res.stage,
		step = res.step,
		steps = if resTopic then resTopic.dataSteps else 0,
		readyIn = if res.stage == "review" then math.max(0, res.readyAt - t) else 0,
		reviewSeconds = Config.RESEARCH.reviewSeconds,
	}

	local buildingsCopy = {}
	for i, b in ipairs(data.campus.buildings) do
		buildingsCopy[i] = { pad = b.pad, type = b.type, level = b.level }
	end

	local campusPub = {
		owned = data.campus.owned,
		slot = data.campus.slot,
		buildings = buildingsCopy,
		staff = { dosen = data.campus.staff.dosen, admin = data.campus.staff.admin },
		programs = table.clone(data.campus.programs),
		students = data.campus.students,
		tier = data.campus.tier,
		cycleSeconds = Config.CAMPUS.cycle,
		cycleCount = data.campus.cycleCount,
		nextCycleIn = if data.campus.owned and data.campus.lastCycle > 0 then math.max(0, Config.CAMPUS.cycle - (t - data.campus.lastCycle)) else Config.CAMPUS.cycle,
		promoReadyIn = math.max(0, (data.campus.promoReadyAt or 0) - t),
		lifetimeIncome = data.campus.lifetimeIncome,
		math = campusMath,
		nextTier = nextTier,
	}

	return {
		serverNow = t,
		money = data.money,
		xp = data.xp,
		xpMax = xpMax,
		level = data.level,
		rep = data.rep,
		energy = data.energy,
		maxEnergy = Config.MAX_ENERGY,
		rp = data.rp,
		skillPoints = data.skillPoints,
		skills = table.clone(data.skills),
		rank = rankInfo(data),
		stats = table.clone(data.stats),
		research = researchPub,
		quest = questState(data),
		flags = table.clone(data.flags),
		campus = campusPub,
	}
end

local function pushState(rt: any)
	if runtimes[rt.player] == rt then
		StateChanged:FireClient(rt.player, buildState(rt))
	end
end

local function cooldownLeft(rt: any, key: string, seconds: number): number
	local last = rt.cd[key]
	if not last then
		return 0
	end
	local left = seconds - (now() - last)
	if left > 0 then
		return math.ceil(left)
	end
	return 0
end

-- ---------------------------------------------------------------------------
-- Teaching
-- ---------------------------------------------------------------------------
local function publicQuestion(q: any, index: number, total: number)
	return {
		index = index,
		total = total,
		student = q.student,
		emoji = q.emoji,
		title = q.title,
		prompt = q.prompt,
		options = q.options,
	}
end

local function teachStart(rt: any)
	local data = rt.data
	if rt.teaching then
		return { ok = false, msg = "Sesi mengajar masih berlangsung." }
	end
	local cd = cooldownLeft(rt, "teach", Config.TEACHING.cooldown)
	if cd > 0 then
		return { ok = false, msg = "Istirahat sebentar... siap lagi dalam " .. tostring(cd) .. " detik." }
	end
	if data.energy < Config.TEACHING.energy then
		return { ok = false, msg = "Energi tidak cukup! Isi energi di Kantin atau istirahat dulu." }
	end
	data.energy -= Config.TEACHING.energy

	local pool = Util.shuffle(Config.CLASS_QUESTIONS)
	local total = math.min(Config.TEACHING.questionCount, #pool)
	local questions = {}
	for i = 1, total do
		local src = pool[i]
		local answers = Util.shuffle(src.answers)
		local options = {}
		local correct = 1
		for j, a in ipairs(answers) do
			options[j] = a.text
			if a.ok then
				correct = j
			end
		end
		questions[i] = {
			student = src.student,
			emoji = src.emoji,
			title = src.title,
			prompt = src.prompt,
			explain = src.explain,
			options = options,
			correct = correct,
		}
	end
	rt.teaching = { questions = questions, index = 1, correct = 0, answered = false }
	pushState(rt)
	return {
		ok = true,
		event = "teaching_started",
		extra = {
			teaching = publicQuestion(questions[1], 1, total),
			timePerQuestion = Config.TEACHING.timePerQuestion,
		},
	}
end

local function teachAnswer(rt: any, payload: any)
	local data = rt.data
	local t = rt.teaching
	if not t then
		return { ok = false, msg = "Tidak ada sesi mengajar yang aktif." }
	end
	if t.answered then
		return { ok = false, msg = "Pertanyaan ini sudah dijawab." }
	end
	local qIndex = tonumber(payload.index)
	if qIndex ~= t.index then
		return { ok = false, msg = "Pertanyaan tidak cocok, muat ulang sesi." }
	end
	local q = t.questions[t.index]
	local choice = tonumber(payload.choice) or -1
	local valid = choice >= 1 and choice <= #q.options
	if not valid then
		choice = -1
	end
	local isCorrect = choice == q.correct
	if isCorrect then
		t.correct += 1
	end
	t.answered = true
	data.stats.totalAnswers += 1
	if isCorrect then
		data.stats.correctAnswers += 1
	end
	return {
		ok = true,
		event = "teaching_feedback",
		extra = {
			index = t.index,
			total = #t.questions,
			correct = isCorrect,
			chosen = choice,
			correctIndex = q.correct,
			explain = q.explain,
			correctCount = t.correct,
			timedOut = choice == -1,
			isLast = t.index >= #t.questions,
		},
	}
end

local function teachNext(rt: any)
	local data = rt.data
	local t = rt.teaching
	if not t then
		return { ok = false, msg = "Tidak ada sesi mengajar yang aktif." }
	end
	if not t.answered then
		return { ok = false, msg = "Jawab pertanyaan terlebih dahulu." }
	end
	if t.index < #t.questions then
		t.index += 1
		t.answered = false
		return {
			ok = true,
			event = "teaching_question",
			extra = {
				teaching = publicQuestion(t.questions[t.index], t.index, #t.questions),
				timePerQuestion = Config.TEACHING.timePerQuestion,
			},
		}
	end

	local tc = Config.TEACHING
	local correct = t.correct
	local total = #t.questions
	local skillMult = 1 + 0.08 * (data.skills.teaching - 1)
	local bonus = tc.gradeBonus[correct] or 0
	local payout = math.floor((tc.basePay + bonus) * skillMult + 0.5)
	local xp = tc.baseXp + tc.xpPerCorrect * correct
	local rep = 1 + math.floor(correct / 2)
	rt.teaching = nil
	rt.cd.teach = now()
	data.stats.teachingSessions += 1
	applyRewards(rt, { money = payout, xp = xp, rep = rep })
	pushState(rt)
	return {
		ok = true,
		event = "teaching_done",
		extra = {
			correct = correct,
			total = total,
			bonus = bonus,
			payout = payout,
			xp = xp,
			rep = rep,
			grade = tc.gradeName[correct] or "Selesai",
		},
	}
end

-- ---------------------------------------------------------------------------
-- Consultation & meeting scenarios
-- ---------------------------------------------------------------------------
local function startScenario(rt: any, kind: string)
	local data = rt.data
	if rt.activity then
		return { ok = false, msg = "Masih ada kegiatan yang belum selesai." }
	end
	local cfg = if kind == "consult" then Config.CONSULT else Config.MEETING
	local cd = cooldownLeft(rt, kind, cfg.cooldown)
	if cd > 0 then
		return { ok = false, msg = "Tunggu " .. tostring(cd) .. " detik lagi." }
	end
	if data.energy < cfg.energy then
		return { ok = false, msg = "Energi tidak cukup! Isi energi di Kantin atau istirahat dulu." }
	end
	data.energy -= cfg.energy
	local list = if kind == "consult" then Config.CONSULT_SCENARIOS else Config.MEETING_SCENARIOS
	local src = list[math.random(1, #list)]
	local answers = Util.shuffle(src.answers)
	local options = {}
	local okFlags = {}
	for j, a in ipairs(answers) do
		options[j] = a.text
		okFlags[j] = a.ok == true
	end
	rt.activity = { kind = kind, options = options, okFlags = okFlags, explain = src.explain, title = src.title, student = src.student, emoji = src.emoji }
	pushState(rt)
	return {
		ok = true,
		event = "activity_started",
		extra = {
			kind = kind,
			scenario = {
				student = src.student,
				emoji = src.emoji,
				title = src.title,
				prompt = src.prompt,
				options = options,
			},
		},
	}
end

local function answerScenario(rt: any, kind: string, payload: any)
	local data = rt.data
	local a = rt.activity
	if not a or a.kind ~= kind then
		return { ok = false, msg = "Tidak ada kegiatan yang aktif." }
	end
	local cfg = if kind == "consult" then Config.CONSULT else Config.MEETING
	local choice = tonumber(payload.choice) or -1
	local isCorrect = choice >= 1 and choice <= #a.options and a.okFlags[choice] == true
	local skillId = if kind == "consult" then "communication" else "administration"
	local mult = 1 + 0.10 * (data.skills[skillId] - 1)
	local money = math.floor((cfg.basePay + (if isCorrect then cfg.bonusPay else 0)) * mult + 0.5)
	local xp = cfg.baseXp + (if isCorrect then cfg.bonusXp else 0)
	local rep = if isCorrect then cfg.bonusRep else cfg.baseRep
	rt.activity = nil
	rt.cd[kind] = now()
	if kind == "consult" then
		data.stats.consultations += 1
	else
		data.stats.meetings += 1
	end
	applyRewards(rt, { money = money, xp = xp, rep = rep })
	pushState(rt)
	return {
		ok = true,
		event = "activity_result",
		extra = {
			kind = kind,
			correct = isCorrect,
			explain = a.explain,
			rewards = { money = money, xp = xp, rep = rep },
		},
	}
end

-- ---------------------------------------------------------------------------
-- Research
-- ---------------------------------------------------------------------------
local function claimResearch(rt: any, topic: any, res: any)
	local data = rt.data
	local mult = 1 + 0.08 * (data.skills.research - 1)
	local rewards = {
		money = math.floor(topic.reward.money * mult + 0.5),
		xp = topic.reward.xp,
		rep = topic.reward.rep,
		rp = topic.reward.rp,
	}
	data.research = { topic = "", stage = "idle", step = 0, readyAt = 0, startedAt = 0 }
	applyRewards(rt, rewards)
	data.stats.publications += 1
	pushState(rt)
	return {
		ok = true,
		event = "research_claimed",
		msg = "📚 Publikasi diterbitkan!",
		extra = { rewards = rewards, result = topic.result, topicName = topic.name },
	}
end

local function researchStep(rt: any)
	local data = rt.data
	local res = data.research
	if res.stage == "idle" then
		return { ok = false, msg = "Pilih topik riset terlebih dahulu." }
	end
	local topic = findTopic(res.topic)
	if not topic then
		data.research = { topic = "", stage = "idle", step = 0, readyAt = 0, startedAt = 0 }
		return { ok = false, msg = "Topik riset tidak ditemukan." }
	end

	if res.stage == "ready" or (res.stage == "review" and now() >= res.readyAt) then
		return claimResearch(rt, topic, res)
	end

	if res.stage == "data" then
		if data.energy < topic.stepEnergy then
			return { ok = false, msg = "Energi tidak cukup! Butuh " .. tostring(topic.stepEnergy) .. " energi." }
		end
		data.energy -= topic.stepEnergy
		res.step += 1
		if res.step >= topic.dataSteps then
			res.stage = "analysis"
		end
	elseif res.stage == "analysis" then
		if data.energy < Config.RESEARCH.analysisEnergy then
			return { ok = false, msg = "Energi tidak cukup! Butuh " .. tostring(Config.RESEARCH.analysisEnergy) .. " energi." }
		end
		data.energy -= Config.RESEARCH.analysisEnergy
		res.stage = "write"
	elseif res.stage == "write" then
		if data.energy < Config.RESEARCH.writeEnergy then
			return { ok = false, msg = "Energi tidak cukup! Butuh " .. tostring(Config.RESEARCH.writeEnergy) .. " energi." }
		end
		data.energy -= Config.RESEARCH.writeEnergy
		res.stage = "review"
		res.readyAt = now() + Config.RESEARCH.reviewSeconds
	elseif res.stage == "review" then
		local left = math.max(1, res.readyAt - now())
		return { ok = false, msg = "Naskah masih ditinjau reviewer (~" .. tostring(left) .. " detik lagi)." }
	end
	pushState(rt)
	return { ok = true, event = "research_updated" }
end

-- ---------------------------------------------------------------------------
-- Campus mutations
-- ---------------------------------------------------------------------------
local function findBuilding(data: any, pad: number)
	for _, b in ipairs(data.campus.buildings) do
		if b.pad == pad then
			return b
		end
	end
	return nil
end

local function buyLand(rt: any)
	local data = rt.data
	if data.campus.owned then
		return { ok = false, msg = "Kamu sudah memiliki lahan kampus." }
	end
	local cost = Config.PLOT.landCost
	if data.money < cost then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cost) .. "." }
	end
	data.money -= cost
	data.campus.owned = true
	if data.campus.slot == 0 then
		data.campus.slot = (rt.player.UserId % (Config.PLOT.cols * Config.PLOT.rows)) + 1
	end
	data.campus.lastCycle = now()
	data.campus.tier = 1
	CampusService.refreshPlot(rt.player, data)
	CampusService.teleportToPlot(rt.player, data)
	pushState(rt)
	return { ok = true, event = "campus_bought", msg = "🎉 Lahan kampus berhasil dibeli! Bangun fasilitas pertamamu." }
end

local function buildFacility(rt: any, payload: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, msg = "Beli lahan kampus terlebih dahulu." }
	end
	local pad = math.floor(tonumber(payload.pad) or 0)
	if pad < 1 or pad > Config.PLOT.pads then
		return { ok = false, msg = "Lahan tidak valid." }
	end
	if findBuilding(data, pad) then
		return { ok = false, msg = "Lahan ini sudah terisi." }
	end
	local typeId = payload.type
	local cfg = if type(typeId) == "string" then Config.BUILDINGS[typeId] else nil
	if not cfg then
		return { ok = false, msg = "Jenis fasilitas tidak dikenal." }
	end
	if data.money < cfg.price then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cfg.price) .. "." }
	end
	data.money -= cfg.price
	table.insert(data.campus.buildings, { pad = pad, type = typeId, level = 1 })
	CampusService.refreshPlot(rt.player, data)
	pushState(rt)
	return { ok = true, msg = cfg.icon .. " " .. cfg.name .. " berhasil dibangun di Lahan " .. tostring(pad) .. "!" }
end

local function upgradeFacility(rt: any, payload: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, msg = "Beli lahan kampus terlebih dahulu." }
	end
	local pad = math.floor(tonumber(payload.pad) or 0)
	local b = findBuilding(data, pad)
	if not b then
		return { ok = false, msg = "Tidak ada bangunan di lahan ini." }
	end
	if b.level >= Config.CAMPUS.maxLevel then
		return { ok = false, msg = "Bangunan sudah level maksimal." }
	end
	local cost = Config.upgradeCost(b.type, b.level)
	if data.money < cost then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cost) .. "." }
	end
	data.money -= cost
	b.level += 1
	CampusService.refreshPlot(rt.player, data)
	pushState(rt)
	local cfg = Config.BUILDINGS[b.type]
	return { ok = true, msg = "⬆️ " .. cfg.name .. " naik ke Level " .. tostring(b.level) .. "!" }
end

local function hireStaff(rt: any, payload: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, msg = "Beli lahan kampus terlebih dahulu." }
	end
	local staffType = payload.staffType
	local cfg = if type(staffType) == "string" then Config.STAFF[staffType] else nil
	if not cfg then
		return { ok = false, msg = "Jenis staf tidak dikenal." }
	end
	local count = data.campus.staff[staffType] or 0
	if count >= 4 then
		return { ok = false, msg = "Jumlah " .. cfg.name .. " sudah maksimal (4)." }
	end
	if data.money < cfg.hireCost then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cfg.hireCost) .. "." }
	end
	data.money -= cfg.hireCost
	data.campus.staff[staffType] = count + 1
	pushState(rt)
	return { ok = true, msg = cfg.icon .. " " .. cfg.name .. " bergabung dengan timmu!" }
end

local function addProgram(rt: any, payload: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, msg = "Beli lahan kampus terlebih dahulu." }
	end
	local programId = payload.program
	local cfg = if type(programId) == "string" then Config.PROGRAMS[programId] else nil
	if not cfg then
		return { ok = false, msg = "Program studi tidak dikenal." }
	end
	if data.campus.programs[programId] then
		return { ok = false, msg = "Program studi ini sudah dibuka." }
	end
	if data.rep < cfg.repReq then
		return { ok = false, msg = "Butuh reputasi " .. tostring(cfg.repReq) .. "." }
	end
	local hasReq = false
	for _, b in ipairs(data.campus.buildings) do
		if b.type == cfg.reqBuilding then
			hasReq = true
		end
	end
	if not hasReq then
		return { ok = false, msg = "Butuh fasilitas " .. Config.BUILDINGS[cfg.reqBuilding].name .. " terlebih dahulu." }
	end
	if data.money < cfg.cost then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cfg.cost) .. "." }
	end
	data.money -= cfg.cost
	data.campus.programs[programId] = true
	pushState(rt)
	return { ok = true, msg = cfg.icon .. " Program studi " .. cfg.name .. " dibuka!" }
end

local function promoteCampus(rt: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, msg = "Beli lahan kampus terlebih dahulu." }
	end
	local left = math.max(0, (data.campus.promoReadyAt or 0) - now())
	if left > 0 then
		return { ok = false, msg = "Promosi sedang berjalan, tunggu " .. tostring(left) .. " detik." }
	end
	local math = CampusMath.compute(data.campus, data.skills.leadership, data.rep)
	if data.campus.students >= math.capacity then
		return { ok = false, msg = "Kampus penuh! Bangun atau upgrade fasilitas untuk menambah daya tampung." }
	end
	local cost = Config.CAMPUS.promoCost
	if data.money < cost then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cost) .. "." }
	end
	data.money -= cost
	local added = math.min(Config.CAMPUS.promoStudents, math.capacity - data.campus.students)
	data.campus.students += added
	data.rep += Config.CAMPUS.promoRep
	data.campus.promoReadyAt = now() + Config.CAMPUS.promoCooldown
	CampusService.updateSign(rt.player, data)
	pushState(rt)
	return { ok = true, msg = "📣 Promosi berhasil! +" .. tostring(added) .. " mahasiswa, +" .. tostring(Config.CAMPUS.promoRep) .. " reputasi.", event = "promo_done" }
end

local function tierUp(rt: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, msg = "Beli lahan kampus terlebih dahulu." }
	end
	if data.campus.tier >= #Config.TIERS then
		return { ok = false, msg = "Kampusmu sudah menjadi Universitas!" }
	end
	local math = CampusMath.compute(data.campus, data.skills.leadership, data.rep)
	local nextTier = Config.TIERS[data.campus.tier + 1]
	if math.buildingsCount < nextTier.minBuildings then
		return { ok = false, msg = "Butuh " .. tostring(nextTier.minBuildings) .. " gedung." }
	end
	if data.campus.students < nextTier.minStudents then
		return { ok = false, msg = "Butuh " .. tostring(nextTier.minStudents) .. " mahasiswa aktif." }
	end
	if math.programCount < nextTier.minPrograms then
		return { ok = false, msg = "Butuh " .. tostring(nextTier.minPrograms) .. " program studi." }
	end
	if data.rep < nextTier.minRep then
		return { ok = false, msg = "Butuh reputasi " .. tostring(nextTier.minRep) .. "." }
	end
	data.campus.tier += 1
	local reward = nextTier.reward
	if reward then
		applyRewards(rt, reward)
	end
	CampusService.updateSign(rt.player, data)
	pushState(rt)
	return {
		ok = true,
		event = "tier_up",
		msg = "🎉 Kampusmu resmi menjadi " .. nextTier.name .. "!",
		extra = { tier = nextTier.name, icon = nextTier.icon, reward = reward },
	}
end

-- ---------------------------------------------------------------------------
-- Action dispatch
-- ---------------------------------------------------------------------------
local actions: { [string]: (any, any) -> any } = {}

function actions.get_state(rt: any)
	pushState(rt)
	return { ok = true }
end

function actions.dismiss_tutorial(rt: any)
	rt.data.flags.tutorialSeen = true
	pushState(rt)
	return { ok = true }
end

function actions.teach_start(rt: any)
	return teachStart(rt)
end

function actions.teach_answer(rt: any, payload: any)
	return teachAnswer(rt, payload)
end

function actions.teach_next(rt: any)
	return teachNext(rt)
end

function actions.teach_abort(rt: any)
	if rt.teaching then
		rt.teaching = nil
		rt.cd.teach = now()
		pushState(rt)
	end
	return { ok = true }
end

function actions.consult_start(rt: any)
	return startScenario(rt, "consult")
end

function actions.consult_answer(rt: any, payload: any)
	return answerScenario(rt, "consult", payload)
end

function actions.meeting_start(rt: any)
	return startScenario(rt, "meeting")
end

function actions.meeting_answer(rt: any, payload: any)
	return answerScenario(rt, "meeting", payload)
end

function actions.activity_cancel(rt: any)
	local a = rt.activity
	if a then
		rt.cd[a.kind] = now()
		rt.activity = nil
		pushState(rt)
	end
	return { ok = true }
end

function actions.library(rt: any)
	local data = rt.data
	local cd = cooldownLeft(rt, "library", Config.LIBRARY.cooldown)
	if cd > 0 then
		return { ok = false, msg = "Masih membaca... tunggu " .. tostring(cd) .. " detik." }
	end
	if data.energy < Config.LIBRARY.energy then
		return { ok = false, msg = "Energi tidak cukup! Butuh " .. tostring(Config.LIBRARY.energy) .. " energi." }
	end
	data.energy -= Config.LIBRARY.energy
	rt.cd.library = now()
	data.stats.libraryVisits += 1
	applyRewards(rt, { xp = Config.LIBRARY.xp, rp = Config.LIBRARY.rp })
	pushState(rt)
	return { ok = true, event = "library_done", msg = "📖 Membaca referensi: +" .. tostring(Config.LIBRARY.xp) .. " XP, +" .. tostring(Config.LIBRARY.rp) .. " Poin Riset" }
end

function actions.research_start(rt: any, payload: any)
	local data = rt.data
	local res = data.research
	if res.stage ~= "idle" then
		return { ok = false, msg = "Selesaikan atau batalkan riset yang sedang berjalan." }
	end
	local topic = if type(payload.topic) == "string" then findTopic(payload.topic) else nil
	if not topic then
		return { ok = false, msg = "Topik riset tidak dikenal." }
	end
	if data.level < topic.levelReq then
		return { ok = false, msg = "Butuh Level " .. tostring(topic.levelReq) .. " untuk topik ini." }
	end
	data.research = { topic = topic.id, stage = "data", step = 0, readyAt = 0, startedAt = now() }
	pushState(rt)
	return { ok = true, event = "research_updated", msg = topic.icon .. " Riset dimulai: " .. topic.name }
end

function actions.research_step(rt: any)
	return researchStep(rt)
end

function actions.research_abandon(rt: any)
	local data = rt.data
	if data.research.stage ~= "idle" then
		data.research = { topic = "", stage = "idle", step = 0, readyAt = 0, startedAt = 0 }
		pushState(rt)
		return { ok = true, msg = "Riset dibatalkan." }
	end
	return { ok = false, msg = "Tidak ada riset aktif." }
end

function actions.buy_item(rt: any, payload: any)
	local data = rt.data
	local itemId = payload.item
	local cfg = if type(itemId) == "string" then Config.SHOP[itemId] else nil
	if not cfg then
		return { ok = false, msg = "Menu tidak dikenal." }
	end
	if data.energy >= Config.MAX_ENERGY then
		return { ok = false, msg = "Energi masih penuh. Simpan uangmu untuk hal lain!" }
	end
	if data.money < cfg.price then
		return { ok = false, msg = "Uang belum cukup! Butuh " .. Util.formatMoney(cfg.price) .. "." }
	end
	data.money -= cfg.price
	local before = data.energy
	data.energy = math.min(Config.MAX_ENERGY, data.energy + cfg.energy)
	local gained = data.energy - before
	pushState(rt)
	return { ok = true, event = "item_bought", msg = cfg.icon .. " " .. cfg.name .. " dinikmati! Energi +" .. tostring(gained) }
end

function actions.upgrade_skill(rt: any, payload: any)
	local data = rt.data
	local skillId = payload.skill
	if type(skillId) ~= "string" or not Config.SKILLS[skillId] then
		return { ok = false, msg = "Skill tidak dikenal." }
	end
	local level = data.skills[skillId] or 1
	if level >= Config.SKILL_MAX then
		return { ok = false, msg = "Skill sudah level maksimal." }
	end
	if data.skillPoints < 1 then
		return { ok = false, msg = "Poin skill habis. Naik level untuk mendapat poin baru!" }
	end
	data.skillPoints -= 1
	data.skills[skillId] = level + 1
	if skillId == "leadership" and data.campus.owned then
		CampusService.updateSign(rt.player, data)
	end
	pushState(rt)
	local sk = Config.SKILLS[skillId]
	return { ok = true, msg = sk.icon .. " " .. sk.name .. " naik ke Level " .. tostring(level + 1) .. "!" }
end

function actions.quest_claim(rt: any)
	local data = rt.data
	local q = questState(data)
	if q.allDone then
		return { ok = false, msg = "Semua misi sudah selesai!" }
	end
	if not q.ready then
		return { ok = false, msg = "Misi belum selesai." }
	end
	applyRewards(rt, q.reward)
	data.quest.index += 1
	pushState(rt)
	return { ok = true, event = "quest_claimed", msg = "📜 Misi selesai: " .. q.title .. "!", extra = { title = q.title, reward = q.reward } }
end

function actions.buy_land(rt: any)
	return buyLand(rt)
end

function actions.campus_teleport(rt: any)
	local data = rt.data
	if not data.campus.owned then
		return { ok = false, code = "need_land", msg = "Kamu belum punya lahan kampus. Beli dulu di tab Kampus!" }
	end
	if CampusService.teleportToPlot(rt.player, data) then
		return { ok = true, msg = "🏫 Menuju kampusmu..." }
	end
	return { ok = false, msg = "Karakter belum siap, coba lagi sebentar." }
end

function actions.plot_return(rt: any)
	if CampusService.teleportToMain(rt.player) then
		return { ok = true, msg = "Kembali ke kampus utama." }
	end
	return { ok = false, msg = "Karakter belum siap, coba lagi sebentar." }
end

function actions.build_facility(rt: any, payload: any)
	return buildFacility(rt, payload)
end

function actions.upgrade_facility(rt: any, payload: any)
	return upgradeFacility(rt, payload)
end

function actions.hire_staff(rt: any, payload: any)
	return hireStaff(rt, payload)
end

function actions.add_program(rt: any, payload: any)
	return addProgram(rt, payload)
end

function actions.promo(rt: any)
	return promoteCampus(rt)
end

function actions.tier_up(rt: any)
	return tierUp(rt)
end

-- ---------------------------------------------------------------------------
-- RemoteFunction entry
-- ---------------------------------------------------------------------------
DoAction.OnServerInvoke = function(player: Player, payload: any)
	local rt = runtimes[player]
	if not rt then
		return { ok = false, msg = "Data sedang dimuat, coba lagi..." }
	end
	if type(payload) ~= "table" or type(payload.action) ~= "string" then
		return { ok = false, msg = "Permintaan tidak valid." }
	end
	local t = os.clock()
	if t - rt.lastAction < 0.1 then
		return { ok = false, msg = "Terlalu cepat! Pelan-pelan ya." }
	end
	rt.lastAction = t
	local fn = actions[payload.action]
	if not fn then
		return { ok = false, msg = "Aksi tidak dikenal." }
	end
	local ok, resp = xpcall(function()
		return fn(rt, payload)
	end, debug.traceback)
	if not ok then
		warn("[DosenSimulator] Action error (" .. payload.action .. "): " .. tostring(resp))
		return { ok = false, msg = "Terjadi kesalahan pada server. Coba lagi." }
	end
	return resp
end

-- ---------------------------------------------------------------------------
-- Proximity prompts in the world
-- ---------------------------------------------------------------------------
local function handlePromptAction(player: Player, action: string)
	local rt = runtimes[player]
	if not rt then
		return
	end
	if action == "teach" then
		local resp = teachStart(rt)
		if resp.ok then
			OpenActivity:FireClient(player, { kind = "teaching", data = resp.extra })
		else
			Notify:FireClient(player, resp.msg or "Belum bisa mengajar.", "warn")
		end
	elseif action == "consult_station" or action == "meeting" then
		local kind = if action == "consult_station" then "consult" else "meeting"
		local resp = startScenario(rt, kind)
		if resp.ok then
			OpenActivity:FireClient(player, { kind = kind, data = resp.extra })
		else
			Notify:FireClient(player, resp.msg or "Belum bisa sekarang.", "warn")
		end
	elseif action == "research_station" then
		OpenPanel:FireClient(player, "riset")
	elseif action == "library" then
		local resp = actions.library(rt)
		Notify:FireClient(player, resp.msg or "", if resp.ok then "good" else "warn")
	elseif action == "shop" then
		OpenPanel:FireClient(player, "toko")
	elseif action == "campus_teleport" then
		if rt.data.campus.owned then
			if CampusService.teleportToPlot(player, rt.data) then
				Notify:FireClient(player, "🏫 Menuju kampusmu...", "info")
			end
		else
			Notify:FireClient(player, "Kamu belum punya lahan kampus. Beli dulu di tab Kampus!", "warn")
			OpenPanel:FireClient(player, "kampus")
		end
	elseif action == "plot_manage" then
		OpenPanel:FireClient(player, "kampus")
		if not rt.data.campus.owned then
			Notify:FireClient(player, "Beli lahan kampus ini untuk mulai membangun!", "info")
		end
	elseif action == "plot_return" then
		CampusService.teleportToMain(player)
	elseif action == "guide" then
		OpenPanel:FireClient(player, "panduan")
	end
end

local function hookPrompt(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	if prompt:GetAttribute("DS_Hooked") then
		return
	end
	local action = prompt:GetAttribute("Action")
	if type(action) ~= "string" then
		return
	end
	prompt:SetAttribute("DS_Hooked", true)
	prompt.Triggered:Connect(function(player)
		handlePromptAction(player, action)
	end)
end

for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("ProximityPrompt") then
		hookPrompt(d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		hookPrompt(d)
	end
end)

-- ---------------------------------------------------------------------------
-- Player lifecycle
-- ---------------------------------------------------------------------------
local function onPlayerAdded(player: Player)
	local data = DataService.load(player)
	local rt = {
		player = player,
		data = data,
		lastAction = 0,
		cd = {},
		teaching = nil,
		activity = nil,
	}
	runtimes[player] = rt
	if data.campus.owned then
		CampusService.refreshPlot(player, data)
	end
	-- Push initial state a few times to cover client script load order.
	task.delay(1, function()
		if runtimes[player] == rt then
			pushState(rt)
		end
	end)
	task.delay(3, function()
		if runtimes[player] == rt then
			pushState(rt)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	local rt = runtimes[player]
	if rt then
		LeaderboardService.publish(player, rt.data)
		DataService.release(player)
		CampusService.removePlot(player)
		runtimes[player] = nil
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

-- ---------------------------------------------------------------------------
-- Background loops
-- ---------------------------------------------------------------------------
DataService.init()
LeaderboardService.init()

-- 1) Campus economy cycles + research review completion notifications
task.spawn(function()
	while true do
		task.wait(1)
		for _, rt in pairs(runtimes) do
			local cycle = CampusService.tick(rt.player, rt.data)
			if cycle then
				pushState(rt)
				if cycle.lost > 0 then
					notify(rt, "📉 Siklus #" .. tostring(cycle.cycle) .. ": " .. tostring(cycle.lost) .. " mahasiswa keluar karena kepuasan rendah.", "warn")
				elseif cycle.enrolled > 0 then
					local netText = if cycle.net >= 0 then "+" .. Util.formatMoney(cycle.net) else "-" .. Util.formatMoney(-cycle.net)
					notify(rt, "🏫 Siklus #" .. tostring(cycle.cycle) .. ": " .. netText .. " • 🎓 +" .. tostring(cycle.enrolled) .. " mahasiswa baru", if cycle.net >= 0 then "good" else "warn")
				elseif cycle.net > 0 or cycle.upkeep > 0 then
					local netText = if cycle.net >= 0 then "+" .. Util.formatMoney(cycle.net) else "-" .. Util.formatMoney(-cycle.net)
					notify(rt, "🏫 Siklus #" .. tostring(cycle.cycle) .. ": " .. netText .. " (operasional " .. Util.formatMoney(cycle.upkeep) .. ")", if cycle.net >= 0 then "good" else "warn")
				end
			end
		end
	end
end)

-- 2) Passive energy regeneration (+1 every 5 seconds)
task.spawn(function()
	while true do
		task.wait(5)
		for _, rt in pairs(runtimes) do
			local data = rt.data
			if data.energy < Config.MAX_ENERGY and not rt.teaching then
				data.energy = math.min(Config.MAX_ENERGY, data.energy + 1)
				pushState(rt)
			end
		end
	end
end)

-- 3) Publish leaderboard scores periodically
task.spawn(function()
	while true do
		task.wait(60)
		for _, plr in ipairs(Players:GetPlayers()) do
			local rt = runtimes[plr]
			if rt then
				LeaderboardService.publish(plr, rt.data)
			end
		end
	end
end)

print("[DosenSimulator] Server ready. World parts: " .. tostring(#workspace:GetDescendants()))
