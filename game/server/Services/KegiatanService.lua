--!strict
-- Kegiatan di luar kelas: layanan mahasiswa di loket, pengabdian di desa, dan kerja sampingan.
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local A = require(Shared.Config.Academic)
local S = require(Shared.Config.Students)
local W = require(Shared.Config.World)
local Props = require(Shared.Props)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local Akademik = require(script.Parent.AkademikService)
local Class = require(script.Parent.ClassService)
local Social = require(script.Parent.SocialService)
local Analytics = require(script.Parent.Analytics)
local M = {}
export type Order = { id: string, c: string, k: string, slot: number, t0: number, exp: number }
local queues: { [number]: { Order } } = {}
local nextAt: { [number]: number } = {}
local clerkAt: { [number]: number } = {}
local function now(): number
	return workspace:GetServerTimeNow()
end
local function mission(s: R.Session, id: string, n: number)
	if Students.OnMission then
		Students.OnMission(s, id, n)
	end
end
local function push(plot: number)
	Net.ev("Layanan"):FireAllClients(plot, queues[plot] or {})
end
function M.snapshot(p: Player)
	for i, q in queues do
		Net.ev("Layanan"):FireClient(p, i, q)
	end
end
local function near(s: R.Session, at: Vector3, r: number): boolean
	local pos = R.localPos(s.player, W.Plots[s.plot])
	return pos ~= nil and (Vector3.new(pos.X, 0, pos.Z) - at).Magnitude <= r
end
local function carry(s: R.Session, k: string?)
	s.carry = k
	local char = s.player.Character
	if not char then
		return
	end
	local old = char:FindFirstChild("DSBawa")
	if old then
		old:Destroy()
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if k and root then
		local m = Props.weld(A.Orders[k].model, root, CFrame.new(0, -0.2, -1.7), { shadow = false })
		m.Name = "DSBawa"
		m.Parent = char
	end
end
function M.fetch(s: R.Session, k: any): (boolean, string)
	local o = if type(k) == "string" then A.Orders[k] else nil
	if not o or s.data.campusLevel < o.level then
		return false, "level"
	end
	if not near(s, W.Stations[k], 13) then
		return false, "jauh"
	end
	carry(s, k)
	return true, ""
end
local function finish(s: R.Session, i: number, mult: number, byClerk: boolean): number
	local q = queues[s.plot]
	local o = table.remove(q, i) :: Order
	local pay = math.floor(math.max(A.OrderFloor, Eco.baseIncome(s) * A.OrderSeconds) * A.Orders[o.k].pay * mult)
	Eco.add(s, pay, "layanan")
	s.data.served += 1
	push(s.plot)
	Net.ev("Fx"):FireAllClients("dilayani", s.plot, o, pay, if byClerk then 0 else s.player.UserId, s.streak)
	return pay
end
function M.serve(s: R.Session, id: any): (boolean, any)
	local q = queues[s.plot] or {}
	for i, o in q do
		if o.id == id then
			if s.carry ~= o.k then
				s.streak = 0
				return false, "salah"
			end
			if not near(s, W.Slots[o.slot], 13) then
				return false, "jauh"
			end
			carry(s, nil)
			s.streak = math.min(10, s.streak + 1)
			-- cepat melayani = tip; beruntun = bonus sampai +50%
			local tip = if now() - o.t0 < 16 then 1.5 else 1
			local pay = finish(s, i, tip * (1 + s.streak * 0.05), false)
			Eco.xp(s, 4)
			Akademik.credit(s, "tunjang", A.ServedKum)
			Akademik.duty(s, "tunjang", 1)
			mission(s, "layani", 1)
			return true, pay
		end
	end
	return false, "hilang"
end
local function tickQueue(s: R.Session, t: number)
	local p = s.plot
	local q = queues[p]
	if not q then
		q = {}
		queues[p] = q
	end
	for i = #q, 1, -1 do
		if now() > q[i].exp then
			table.remove(q, i)
			push(p)
		end
	end
	local clerk = s.data.staff.layanan
	local home = near(s, Vector3.new(0, 0, -46), 110)
	if t >= (nextAt[p] or 0) and (clerk or home) and s.data.tutorial >= 2 and #q < math.min(#W.Slots, 3 + s.data.accreditation) then
		nextAt[p] = t + A.OrderEvery * (0.7 + math.random() * 0.6)
		local open = {}
		for _, k in A.OrderList do
			if s.data.campusLevel >= A.Orders[k].level then
				table.insert(open, k)
			end
		end
		local slot = 0
		for i = 1, #W.Slots do
			local used = false
			for _, o in q do
				used = used or o.slot == i
			end
			if not used then
				slot = i
				break
			end
		end
		local pool = if math.random() < 0.6 then S.ByRarity.reguler else S.ByRarity.rajin
		table.insert(q, { id = string.sub(HttpService:GenerateGUID(false), 1, 8), c = pool[math.random(#pool)].id, k = open[math.random(#open)], slot = slot, t0 = now(), exp = now() + A.OrderPatience })
		push(p)
	end
	if clerk and t >= (clerkAt[p] or 0) and q[1] and now() - q[1].t0 > 9 then
		clerkAt[p] = t + 8
		finish(s, 1, 0.5, true)
	end
end
-- Pengabdian ---------------------------------------------------------------------------------
M.Community = { n = 0, who = {} :: { [number]: boolean } }
local V = A.Village
local function endVillage(s: R.Session, done: number)
	local share = done / V.tasks
	s.village = nil
	s.villageCd = os.clock() + V.cooldown
	if share < 0.5 then
		Net.ev("Fx"):FireClient(s.player, "abdi", false, 0)
		return
	end
	local cash = math.floor(math.max(V.floor, Eco.baseIncome(s) * 60 * V.minutes) * share)
	Eco.add(s, cash, "pengabdian")
	Eco.xp(s, V.xp * share)
	s.data.abdi += 1
	Akademik.credit(s, "abdi", V.kum * share)
	Akademik.duty(s, "abdi", 1)
	mission(s, "abdi", 1)
	Analytics.event(s.player, "village", done, "")
	Net.ev("Fx"):FireClient(s.player, "abdi", true, cash)
end
function M.village(s: R.Session, action: any, i: any): (boolean, any)
	local pos = R.localPos(s.player, W.Village)
	if not pos then
		return false, "jauh"
	end
	if action == "mulai" then
		if s.village or s.job then
			return false, "sibuk"
		end
		if os.clock() < s.villageCd then
			return false, "jeda"
		end
		if pos.Magnitude > 130 then
			return false, "jauh"
		end
		local all = {}
		for k in V.spots do
			table.insert(all, k)
		end
		local spots: { [string]: boolean } = {}
		for _ = 1, V.tasks do
			spots[tostring(table.remove(all, math.random(#all)))] = true
		end
		s.village = { spots = spots, done = 0, endAt = os.clock() + V.seconds, last = 0 }
		return true, { spots = spots, endAt = now() + V.seconds }
	elseif action == "kerja" and s.village and type(i) == "number" then
		local v = s.village
		local sp = V.spots[i]
		if not sp or not v.spots[tostring(i)] or os.clock() - v.last < 0.4 then
			return false, "?"
		end
		if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(sp[1], 0, sp[2])).Magnitude > 16 then
			return false, "jauh"
		end
		v.last = os.clock()
		v.spots[tostring(i)] = nil
		v.done += 1
		M.Community.n += 1
		M.Community.who[s.player.UserId] = true
		if M.Community.n >= V.goal then
			-- gotong royong satu server: semua yang ikut mendapat hadiah
			for _, o in R.Sessions do
				if M.Community.who[o.player.UserId] then
					Eco.add(o, math.max(500, Eco.baseIncome(o) * 60 * 10), "gotongroyong")
				end
			end
			Net.ev("Fx"):FireAllClients("gotongroyong")
			M.Community.n, M.Community.who = 0, {}
		end
		if v.done >= V.tasks then
			endVillage(s, v.done)
		end
		return true, { done = v.done, community = M.Community.n }
	end
	return false, "?"
end
-- Kerja sampingan -------------------------------------------------------------------------------
local JOB: { [string]: any } = {}
for _, j in A.Jobs do
	JOB[j.id] = j
end
local function rate(s: R.Session, j: any): number
	return math.floor(math.max(j.floor, Eco.baseIncome(s) * j.pay))
end
local function endJob(s: R.Session, j: any, units: number, cash: number)
	s.job = nil
	s.jobCd[j.id] = os.clock() + j.cooldown
	if units > 0 then
		s.data.jobs += 1
		Eco.xp(s, A.JobXp)
		Akademik.credit(s, "tunjang", A.JobKum)
		Akademik.duty(s, "tunjang", 4)
		mission(s, "kerja", 1)
		Analytics.event(s.player, "job", units, j.id)
	end
	Net.ev("Fx"):FireClient(s.player, "kerja", j.id, units, cash)
end
local function vehicle(s: R.Session, on: boolean)
	if s.vehicle ~= on then
		s.vehicle = on
		Social.dress(s)
	end
end
function M.job(s: R.Session, action: any, a: any): (boolean, any)
	if action == "mulai" then
		local j = if type(a) == "string" then JOB[a] else nil
		if not j or s.data.jab < j.jab then
			return false, "jabatan"
		end
		if s.job or s.village or Class.Active[s.plot] then
			return false, "sibuk"
		end
		if os.clock() < (s.jobCd[j.id] or 0) then
			return false, "jeda"
		end
		if j.id == "privat" then
			s.jobCd[j.id] = os.clock() + j.cooldown
			return true, { next = Akademik.startQuiz(s, "privat", 6, true) }
		elseif j.id == "seminar" then
			s.job = { j = j, t0 = now() + 1.5, i = 0, hits = 0, cash = 0, endAt = os.clock() + j.seconds }
			return true, { t0 = s.job.t0 }
		end
		-- lima kampus berbeda, dimulai dari yang terdekat supaya rutenya masuk akal
		local list = {}
		for i in W.Plots do
			if i ~= s.plot then
				table.insert(list, i)
			end
		end
		while #list > 5 do
			table.remove(list, math.random(#list))
		end
		local from = W.Plots[s.plot].Position
		table.sort(list, function(x: number, y: number)
			return (W.Plots[x].Position - from).Magnitude < (W.Plots[y].Position - from).Magnitude
		end)
		s.job = { j = j, list = list, i = 1, cash = 0, endAt = os.clock() + j.seconds, had = s.vehicle }
		vehicle(s, true)
		return true, { list = list, endAt = now() + j.seconds }
	end
	local job = s.job
	if not job then
		return false, "?"
	end
	if action == "antar" and job.list then
		local pos = R.localPos(s.player, W.Plots[job.list[job.i]])
		if not pos or (Vector3.new(pos.X, 0, pos.Z) - W.Drop).Magnitude > 20 then
			return false, "jauh"
		end
		local pay = rate(s, job.j)
		job.i += 1
		if job.i > #job.list then
			pay *= 3
		end
		job.cash += pay
		Eco.add(s, pay, "kurir")
		if job.i > #job.list then
			vehicle(s, job.had)
			endJob(s, job.j, #job.list, job.cash)
		end
		return true, pay
	elseif action == "tekan" and job.t0 and type(a) == "number" and a == a then
		-- waktu tekan berasal dari client, tetapi harus masuk akal menurut jam server
		if math.abs(now() - a) > 0.6 or a < job.t0 or os.clock() - (job.last or 0) < 0.25 then
			return false, "?"
		end
		job.last = os.clock()
		job.i += 1
		local x = math.abs(((a - job.t0) / A.Seminar.period) % 2 - 1)
		local hit = math.abs(x - 0.5) <= A.Seminar.zone
		if hit then
			job.hits += 1
			local pay = rate(s, job.j)
			job.cash += pay
			Eco.add(s, pay, "seminar")
		end
		if job.i >= A.Seminar.taps then
			endJob(s, job.j, job.hits, job.cash)
		end
		return true, { hit = hit, i = job.i }
	end
	return false, "?"
end
Akademik.OnQuiz.privat = function(s, right)
	local j = JOB.privat
	local cash = rate(s, j) * right
	Eco.add(s, cash, "privat")
	endJob(s, j, right, cash)
	return { ok = right > 0, right = right, cash = cash }
end
function M.tick()
	local t = os.clock()
	for _, s in R.Sessions do
		tickQueue(s, t)
		if s.village and t > s.village.endAt + 1 then
			endVillage(s, s.village.done)
		end
		if s.job and t > s.job.endAt + 1 then
			if s.job.list then
				vehicle(s, s.job.had)
			end
			endJob(s, s.job.j, if s.job.list then s.job.i - 1 else s.job.hits, s.job.cash)
		end
	end
end
function M.queue(plot: number): { Order }
	return queues[plot] or {}
end
function M.clear(plot: number)
	queues[plot], nextAt[plot], clerkAt[plot] = nil :: any, nil :: any, nil :: any
	push(plot)
end
return M
