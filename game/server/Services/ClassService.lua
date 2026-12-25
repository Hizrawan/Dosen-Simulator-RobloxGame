--!strict
-- Kelas 45 detik: jadwal kejadian, validasi ketukan, hasil bintang.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ev = require(Shared.Config.Events)
local E = require(Shared.Config.Economy)
local W = require(Shared.Config.World)
local S = require(Shared.Config.Students)
local F = require(Shared.Formulas)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local Analytics = require(script.Parent.Analytics)
local Akademik = require(script.Parent.AkademikService)
local M = {}
type Live = { id: number, kind: string, targets: { string }, at: number, window: number, correct: number?, need: number, hits: { [any]: boolean }, count: number, done: boolean }
type Class = { owner: R.Session, guest: R.Session?, startAt: number, endAt: number, subject: any, events: { [number]: Live }, nextId: number, total: number, spawned: number, success: number, combo: number, best: number, points: number, mini: boolean, ended: boolean, golden: { string } }
M.Active = {} :: { [number]: Class }
local cooldown = {} :: { [Player]: number }
local function now(): number
	return workspace:GetServerTimeNow()
end
local function send(c: Class, ...: any)
	Net.ev("Class"):FireClient(c.owner.player, ...)
	if c.guest then
		Net.ev("Class"):FireClient(c.guest.player, ...)
	end
end
function M.subjectFor(s: R.Session): any
	local open = {}
	for _, sub in Ev.Subjects do
		if s.data.accreditation >= sub.accreditation then
			if sub.id == s.data.subject then
				return sub
			end
			table.insert(open, sub)
		end
	end
	return open[math.random(#open)]
end
local function choose(c: Class, busy: { [string]: boolean }): (string, { string })
	local free = {}
	for _, st in c.owner.data.students do
		if not busy[st.id] then
			table.insert(free, st.id)
		end
	end
	local kind = "tidur"
	if math.random() < Ev.IdeaChance then
		kind = "ide"
	else
		local sum = 0
		for _, w in c.subject.weights do
			sum += w
		end
		local x = math.random() * sum
		for k, w in c.subject.weights do
			x -= w
			if x <= 0 then
				kind = k
				break
			end
		end
	end
	if kind == "ngobrol" and #free < 2 then
		kind = "hp"
	end
	if #free == 0 then
		kind = "proyektor"
	end
	if kind == "proyektor" and busy.proyektor then
		return "", {}
	end
	if kind == "proyektor" then
		return kind, { "proyektor" }
	end
	local a = table.remove(free, math.random(#free)) :: string
	if kind == "ngobrol" then
		return kind, { a, free[math.random(#free)] }
	end
	return kind, { a }
end
local function finishCombo(c: Class, ok: boolean)
	if ok then
		c.combo += 1
		c.best = math.max(c.best, c.combo)
	else
		c.combo = 0
	end
end
local function comboMult(n: number): number
	for _, k in Ev.Combo do
		if n >= k[1] then
			return k[2]
		end
	end
	return 1
end
local function closeEvent(c: Class, e: Live, ok: boolean, by: R.Session?)
	if e.done then
		return
	end
	e.done = true
	local gained = 0
	local def = Ev.Types[e.kind]
	if ok then
		c.success += 1
		finishCombo(c, true)
		gained = math.floor(def.points * comboMult(c.combo))
		c.points += gained
		if Students.OnMission then
			local who = by or c.owner
			if e.kind == "ide" or e.kind == "tidur" then
				Students.OnMission(who, e.kind, 1)
			end
			if c.combo == 10 then
				Students.OnMission(who, "kombo", 1)
			end
		end
		if e.kind == "ide" and math.random() < S.MutationChance.emas then
			local st = Students.find(c.owner, e.targets[1])
			if st then
				Students.mutate(c.owner, st, "emas")
			end
		end
	else
		finishCombo(c, false)
	end
	send(c, "resolve", e.id, ok, gained, c.combo, if by then by.player.UserId else 0)
	c.events[e.id] = nil
end
local function spawnEvent(c: Class, forced: string?)
	local busy: { [string]: boolean } = {}
	for _, e in c.events do
		for _, t in e.targets do
			busy[t] = true
		end
	end
	local kind, targets = choose(c, busy)
	if forced and c.owner.data.students[1] then
		kind = forced
		targets = { c.owner.data.students[(c.spawned % #c.owner.data.students) + 1].id }
		if busy[targets[1]] then
			return
		end
	end
	if kind == "" then
		return
	end
	local def = Ev.Types[kind]
	c.nextId += 1
	c.spawned += 1
	-- makin tinggi level dosen, makin singkat waktunya (maksimal 25%)
	local window = def.window * (if kind == "ide" then 1 else 1 - math.min(0.25, c.owner.data.level * 0.004)) * (if c.mini then 1.8 else 1)
	local e: Live = { id = c.nextId, kind = kind, targets = targets, at = now(), window = window, need = def.taps, hits = {}, count = 0, done = false }
	local extra: any = nil
	if kind == "tanya" then
		local q = Ev.Questions[math.random(#Ev.Questions)]
		e.correct = math.random(2)
		extra = { q = { q[1], q[2] }, a = if e.correct == 1 then { q[3], q[4] } else { q[4], q[3] } }
	elseif kind == "titip" then
		extra = { reveal = Ev.RevealDelay + (if c.owner.data.staff.satpam then 0 else 1) }
	end
	c.events[e.id] = e
	send(c, "spawn", { id = e.id, kind = kind, targets = targets, at = e.at, window = window, extra = extra })
end
local function finish(c: Class)
	if c.ended then
		return
	end
	c.ended = true
	for _, e in c.events do
		closeEvent(c, e, false)
	end
	M.Active[c.owner.plot] = nil
	cooldown[c.owner.player] = os.clock() + (if c.mini then 6 else Ev.Cooldown)
	local ratio = if c.spawned > 0 then c.success / c.spawned else 0
	local star = if c.mini then 3 else F.star(ratio)
	local list = { c.owner }
	if c.guest then
		table.insert(list, c.guest)
	end
	for _, s in list do
		if R.Sessions[s.player] ~= s then
			continue
		end
		if s.buffUntil < os.clock() or star >= s.buffStar then
			s.buffStar = star
		end
		s.buffUntil = os.clock() + E.BuffSeconds
		Eco.xp(s, c.points + 20 * star)
		local rain = math.floor(math.max(15, Eco.income(s) * 5) * star)
		Eco.add(s, rain, "kelas")
		if not c.mini then
			Akademik.taught(s, star)
		end
		if star == 3 and not c.mini and Students.OnMission then
			Students.OnMission(s, "bintang3", 1)
		end
		s.dirty = true
		Net.ev("Class"):FireClient(s.player, "end", { star = star, ratio = ratio, points = c.points, best = c.best, cash = rain, success = c.success, total = c.spawned, mini = c.mini, cooldown = if s == c.owner then (if c.mini then 6 else Ev.Cooldown) else 0 })
		Analytics.event(s.player, "class_end", star, tostring(c.best), c.subject.id)
	end
	if c.guest then
		if Students.OnMission then
			Students.OnMission(c.guest, "tamu", 1)
		end
		c.guest.data.coop += 1
		Analytics.event(c.guest.player, "coop_class", 1)
	end
	Net.ev("Fx"):FireAllClients("kelasSelesai", c.owner.plot, star)
end
function M.start(s: R.Session, mini: boolean?): (boolean, any)
	if M.Active[s.plot] then
		return false, "aktif"
	end
	if s.job or s.village then
		return false, "sibuk"
	end
	local cd = (cooldown[s.player] or 0) - os.clock()
	if cd > 0.3 then
		return false, "jeda"
	end
	if #s.data.students < 1 then
		return false, "kosong"
	end
	for _, o in M.Active do
		if o.guest == s then
			return false, "aktif"
		end
	end
	local pos = R.localPos(s.player, W.Plots[s.plot])
	if not pos then
		return false, "jauh"
	end
	local root = (s.player.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
	if math.abs(pos.X) > W.PlotHalfX + 4 or pos.Z < W.PlotBack - 4 or pos.Z > W.PlotFront + 6 then
		return false, "jauh"
	end
	root.CFrame = W.Plots[s.plot] * CFrame.new(W.Teach + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, math.pi, 0)
	local dur = if mini then Ev.MiniDuration else Ev.Duration
	local total = if mini then 4 else math.min(Ev.MaxEvents, Ev.MinEvents + s.data.level // 5)
	local sub = if mini then Ev.Subjects[1] else M.subjectFor(s)
	local c: Class = { owner = s, startAt = now() + 1.5, endAt = now() + 1.5 + dur, subject = sub, events = {}, nextId = 0, total = total, spawned = 0, success = 0, combo = 0, best = 0, points = 0, mini = mini == true, ended = false, golden = {} }
	M.Active[s.plot] = c
	Net.ev("Class"):FireClient(s.player, "start", { plot = s.plot, startAt = c.startAt, endAt = c.endAt, subject = sub.id, mini = c.mini, guest = false })
	Net.ev("Fx"):FireAllClients("kelasMulai", s.plot, s.player.UserId, sub.id, c.endAt)
	task.spawn(function()
		task.wait(1.5)
		local forced = { "tidur", "hp", "tidur", "hp" }
		while not c.ended and c.spawned < c.total do
			local left = c.endAt - 4 - now()
			if left <= 0 or R.Sessions[s.player] ~= s then
				break
			end
			spawnEvent(c, if c.mini then forced[c.spawned + 1] else nil)
			local gap = left / math.max(1, c.total - c.spawned + 1)
			gap = if c.mini then 2.4 else math.min(gap * (0.7 + math.random() * 0.6), 6)
			if sub.beat then
				-- Seni Musik: kejadian jatuh tepat di ketukan
				local target = now() - c.startAt + gap
				gap = math.max(sub.beat, math.ceil(target / sub.beat) * sub.beat - (now() - c.startAt))
			end
			task.wait(gap)
		end
	end)
	return true, nil
end
function M.join(s: R.Session, ownerId: any): (boolean, string)
	local o = if type(ownerId) == "number" then R.byUserId(ownerId) else nil
	local c = if o then M.Active[o.plot] else nil
	if not o or not c or o == s or c.mini then
		return false, "tidak ada kelas"
	end
	if c.guest or M.Active[s.plot] then
		return false, "penuh"
	end
	if c.endAt - now() < 8 then
		return false, "hampir selesai"
	end
	c.guest = s
	c.total = math.min(24, c.spawned + math.ceil((c.total - c.spawned) * Ev.CoopMult))
	local char = s.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.CFrame = W.Plots[o.plot] * CFrame.new(W.Teach + Vector3.new(5, 3.2, 0)) * CFrame.Angles(0, math.pi, 0)
	end
	Net.ev("Class"):FireClient(s.player, "start", { plot = o.plot, startAt = c.startAt, endAt = c.endAt, subject = c.subject.id, mini = false, guest = true })
	Net.ev("Fx"):FireClient(o.player, "tamu", s.player.DisplayName)
	return true, ""
end
function M.resolve(s: R.Session, eventId: any, choice: any): (boolean, string)
	for _, c in M.Active do
		if c.owner == s or c.guest == s then
			if eventId == 0 then
				-- salah ketuk pada mahasiswa yang tidak bermasalah
				if c.combo > 0 then
					c.combo = 0
					send(c, "combo", 0)
				end
				return false, "salah"
			end
			local e = if type(eventId) == "number" then c.events[eventId] else nil
			if not e or e.done then
				return false, "lewat"
			end
			local t = now() - e.at
			if t > e.window + Ev.Grace then
				closeEvent(c, e, false, s)
				return false, "lewat"
			end
			if e.kind == "tanya" then
				closeEvent(c, e, choice == e.correct, s)
				return choice == e.correct, "tanya"
			elseif e.kind == "nyontek" then
				local phase = t % Ev.PeekPeriod
				local peek = phase < Ev.PeekPeriod / 2 + Ev.Grace or phase > Ev.PeekPeriod - Ev.Grace
				closeEvent(c, e, peek, s)
				return peek, "nyontek"
			elseif e.kind == "ngobrol" then
				if choice ~= 1 and choice ~= 2 or e.hits[choice] then
					return false, "sudah"
				end
				e.hits[choice] = true
			end
			e.count += 1
			if e.count >= e.need then
				closeEvent(c, e, true, s)
			else
				send(c, "progress", e.id, e.count, choice)
			end
			return true, ""
		end
	end
	return false, "tidak ada"
end
function M.tick()
	for _, c in M.Active do
		if R.Sessions[c.owner.player] ~= c.owner then
			finish(c)
			continue
		end
		if c.guest and R.Sessions[c.guest.player] ~= c.guest then
			c.guest = nil
		end
		for _, e in c.events do
			if now() - e.at > e.window + Ev.Grace + 0.1 then
				closeEvent(c, e, false)
			end
		end
		if now() >= c.endAt then
			finish(c)
		end
	end
end
function M.clear(p: Player)
	cooldown[p] = nil
end
return M
