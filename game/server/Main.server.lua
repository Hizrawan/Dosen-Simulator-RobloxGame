--!strict
-- Pintu masuk server Dosen Simulator (GDD 24 Des 2026).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local Ev = require(Shared.Config.Events)
local W = require(Shared.Config.World)
local F = require(Shared.Formulas)
local Net = require(Shared.Net)
local Sv = script.Parent.Services
local R = require(Sv.Registry)
local Data = require(Sv.DataService)
local Eco = require(Sv.EconomyService)
local Students = require(Sv.StudentService)
local Street = require(Sv.StreetService)
local Class = require(Sv.ClassService)
local Campus = require(Sv.CampusService)
local Build = require(Sv.BuildService)
local Social = require(Sv.SocialService)
local Akademik = require(Sv.AkademikService)
local Kegiatan = require(Sv.KegiatanService)
local Shop = require(Sv.ShopService)
local World = require(Sv.WorldService)
local Analytics = require(Sv.Analytics)

Players.CharacterAutoLoads = false
World.build()
Shop.init()
require(Sv.DevService).init({ Students = Students, Campus = Campus, Social = Social, Street = Street, Eco = Eco, Kegiatan = Kegiatan })

local function push(s: R.Session)
	s.dirty = false
	local d = s.data
	Akademik.rollDay(s)
	Net.ev("Data"):FireClient(s.player, {
		cash = d.cash, xp = d.xp, level = d.level, acc = d.accreditation, grads = d.graduatedThisStage, total = d.totalGraduated, seats = d.seats, campusLevel = d.campusLevel,
		maxSeats = F.maxSeats(d.accreditation, s.passes.kursi == true), seatCost = F.seatCost(d.seats), built = d.built, jab = d.jab, kum = d.kum, kumToday = d.kumToday, riset = d.riset, bidang = d.bidang, pubs = d.pubs, intl = d.intl, abdi = d.abdi, served = d.served, jobs = d.jobs, bkd = d.bkd, hot = Akademik.hot(), clock = os.time(), carry = s.carry,
		branch = d.branch, layout = d.layout, decorOwned = d.decorOwned, stylesOwned = d.stylesOwned, styles = d.styles,
		students = d.students, staff = d.staff, adminFilter = d.adminFilter, yearbook = d.yearbook, daily = d.daily, today = R.day(), missions = Social.missionsToday(s), subject = d.subject, tutorial = d.tutorial,
		settings = d.settings, passes = s.passes, plot = s.plot, likes = d.likes, liked = if d.likeDay == R.day() then d.liked else {}, baseIncome = Eco.baseIncome(s), bonus = Eco.bonus(s), friends = s.friends, codes = d.codes, memory = Data.MemoryOnly, country = s.country, vehicle = s.vehicle,
	})
end
Eco.OnLevel = Social.dress
Akademik.OnRank = Social.dress
Akademik.Reward = Social.reward

local function spawnCharacter(s: R.Session)
	local p = s.player
	p:LoadCharacterAsync()
	local char = p.Character
	if char then
		local root = char:WaitForChild("HumanoidRootPart", 5) :: BasePart?
		if root then
			-- langsung di depan kelas sendiri, menghadap mahasiswa
			char:PivotTo(W.Plots[s.plot] * CFrame.new(0, 4, -25) * CFrame.Angles(0, math.pi, 0))
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Died:Once(function()
				task.wait(3)
				if R.Sessions[p] == s then
					spawnCharacter(s)
				end
			end)
		end
		Social.dress(s)
	end
end
local reserved: { [number]: Player } = {}
local function onPlayer(player: Player)
	local plot = 0
	for i = 1, #W.Plots do
		if not reserved[i] then
			plot = i
			break
		end
	end
	if plot == 0 then
		player:Kick("Server penuh. Coba masuk lagi.")
		return
	end
	reserved[plot] = player
	local data, why = Data.load(player)
	if not data then
		if reserved[plot] == player then
			reserved[plot] = nil
		end
		if player.Parent then
			player:Kick("Data kamu masih dibuka di server lain. Tunggu sebentar lalu masuk lagi. (" .. why .. ")")
		end
		return
	end
	if not player.Parent then
		Data.save(player, data, true)
		reserved[plot] = nil
		return
	end
	local s: R.Session = {
		player = player, data = data, plot = plot, joinedAt = os.clock(), buffUntil = 0, buffStar = 0, friends = 0, passes = {}, dirty = true, campusDirty = true,
		calls = 0, callWindow = 0, income = 0, vehicle = false, geniusSpawned = false, offline = nil, holds = {}, ready = false, country = "",
		carry = nil, streak = 0, quiz = nil, village = nil, villageCd = 0, job = nil, jobCd = {}, sidangCd = 0,
	}
	-- hasil offline
	local away = os.time() - data.lastSeen
	if away > 60 and data.tutorial >= 3 then
		local cash = F.offline(data.students, data.campusLevel, data.accreditation, Eco.bonus(s), away)
		local ready = 0
		for _, st in data.students do
			st.gpa = math.min(4, st.gpa + F.gpaPerSecond(st.characterId) * away)
			ready += if st.gpa >= 4 then 1 else 0
		end
		data.cash += cash
		s.offline = { seconds = away, cash = cash, ready = ready, capped = away > E.OfflineMaxSeconds }
	end
	pcall(function()
		s.country = game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(player)
	end)
	if not player.Parent then
		Data.save(player, data, true)
		reserved[plot] = nil
		return
	end
	R.Sessions[player] = s
	R.Plots[plot] = player
	task.spawn(function()
		Shop.loadPasses(s)
		Eco.refreshFriends()
	end)
	spawnCharacter(s)
end
local function onLeave(player: Player)
	local s = R.Sessions[player]
	R.Sessions[player] = nil
	Class.clear(player)
	if s then
		R.Plots[s.plot] = nil
		Kegiatan.clear(s.plot)
		Net.ev("Campus"):FireAllClients({ plot = s.plot })
		Data.save(player, s.data, true)
	end
	for i, p in reserved do
		if p == player then
			reserved[i] = nil
		end
	end
end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(onLeave)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end

-- Remote: semua dibatasi 10 panggilan per detik per pemain ---------------------
local H: { [string]: (R.Session, ...any) -> ...any } = {}
H.Ready = function(s)
	if s.ready then
		return false
	end
	s.ready = true
	for _, o in R.Sessions do
		Net.ev("Campus"):FireClient(s.player, Campus.view(o))
	end
	Net.ev("Street"):FireClient(s.player, "all", Street.snapshot())
	Net.ev("World"):FireClient(s.player, Social.worldState())
	Kegiatan.snapshot(s.player)
	push(s)
	if s.offline then
		Net.ev("Fx"):FireClient(s.player, "offline", s.offline)
		s.offline = nil
	end
	return true
end
H.RecruitStudent = function(s, id, replace) return Street.recruit(s, id, replace) end
H.HoldRecruit = function(s, id, on) return Street.hold(s, id, on == true) end
H.StartClass = function(s)
	local mini = s.data.tutorial < 2
	return Class.start(s, mini)
end
H.ResolveEvent = function(s, id, choice) return Class.resolve(s, id, choice) end
H.BuyUpgrade = function(s, kind, id) return Campus.buy(s, kind, id) end
H.Fetch = function(s, k) return Kegiatan.fetch(s, k) end
H.Serve = function(s, id) return Kegiatan.serve(s, id) end
H.Research = function(s, a, b, c) return Akademik.research(s, a, b, c) end
H.Quiz = function(s, choice) return Akademik.answer(s, choice) end
H.Promote = function(s) return Akademik.promote(s) end
H.Village = function(s, a, i) return Kegiatan.village(s, a, i) end
H.Job = function(s, a, b) return Kegiatan.job(s, a, b) end
H.ClaimBkd = function(s, weekly) return Akademik.claimBkd(s, weekly == true) end
H.Rebirth = function(s) return Campus.rebirth(s) end
H.Graduate = function(s, id) return Students.graduate(s, id) end
H.GraduateAll = function(s)
	local n, total = Students.graduateAll(s)
	if n > 0 then
		Net.ev("Fx"):FireAllClients("wisudaMassal", s.plot, n, total, s.player.UserId)
	end
	return n > 0, n, total
end
H.Accredit = function(s) return Campus.accredit(s) end
H.JoinClass = function(s, id) return Class.join(s, id) end
H.PlaceItem = function(s, id, x, z, rot, index) return Build.place(s, id, x, z, rot, index) end
H.StoreItem = function(s, i) return Build.store(s, i) end
H.LikeCampus = function(s, id) return Build.like(s, id) end
H.BuyDecor = function(s, id) return Build.buyDecor(s, id) end
H.SetStyle = function(s, k, id) return Build.style(s, k, id) end
H.BuyStaff = function(s, id) return Campus.buyStaff(s, id) end
H.SetAdminFilter = function(s, r: any, on)
	if type(r) ~= "string" or not S.Rarity[r] then
		return false
	end
	s.data.adminFilter[r] = on == true
	s.dirty = true
	return true
end
H.SetFavorite = function(s, id, on) return Students.setFavorite(s, id, on == true) end
H.SetSubject = function(s, id)
	for _, sub in Ev.Subjects do
		if sub.id == id and s.data.accreditation >= sub.accreditation then
			s.data.subject = id
			s.dirty = true
			return true
		end
	end
	s.data.subject = ""
	s.dirty = true
	return id == ""
end
H.ClaimDaily = function(s, pick) return Social.claimDaily(s, pick) end
H.ClaimMission = function(s, id) return Social.claimMission(s, id) end
H.RedeemCode = function(s, c) return Social.code(s, c) end
H.Emote = function(s, i) return Social.emote(s, i) end
H.Vehicle = function(s) return Social.vehicle(s) end
H.Setting = function(s, k: any, v)
	if type(k) == "string" and type(v) == "boolean" and s.data.settings[k] ~= nil then
		s.data.settings[k] = v
		return true
	end
	return false
end
H.DropStudent = function(s, id)
	local st, i = Students.find(s, id)
	if not st or st.favorite or #s.data.students <= 1 then
		return false
	end
	table.remove(s.data.students, i)
	s.dirty, s.campusDirty = true, true
	return true
end
H.TutorialStep = function(s, n: any)
	if type(n) == "number" and n == s.data.tutorial + 1 and n <= 8 then
		s.data.tutorial = n
		s.dirty = true
		Analytics.funnel(s.player, n, "ftue_" .. n)
		return true
	end
	return false
end
for name: any, fn: any in H :: any do
	Net.fn(name).OnServerInvoke = function(player: Player, ...: any)
		local s = R.Sessions[player]
		if not s then
			return false, "muat"
		end
		local t = os.clock()
		if t - s.callWindow >= 1 then
			s.callWindow, s.calls = t, 0
		end
		s.calls += 1
		if s.calls > 10 then
			return false, "cepat"
		end
		return fn(s, ...)
	end
end

-- Putaran utama ------------------------------------------------------------------
task.spawn(function()
	local last, n = os.clock(), 0
	while true do
		task.wait(1)
		local t = os.clock()
		local dt = math.min(5, t - last)
		last = t
		n += 1
		Social.tick(dt)
		for p, s in R.Sessions do
			local ok, err = pcall(function()
				s.data.playtime += dt
				Students.tick(s, dt)
				s.income = Eco.income(s)
				Eco.add(s, s.income * dt, "tik")
				if Eco.bailout(s) then
					local pool = S.ByRarity.reguler
					Students.add(s, pool[math.random(#pool)].id)
				end
				if s.data.staff.panitia and n % 5 == 0 then
					Students.graduateAll(s, true)
				end
				if s.passes.starter then
					Shop.GrantOnce(s)
				end
				if s.ready then
					local gpa = {}
					for i, st in s.data.students do
						gpa[i] = math.floor(st.gpa * 1000) / 1000
					end
					local _, _, star = Eco.buff(s)
					Net.ev("Tick"):FireClient(p, s.data.cash, s.income, gpa, math.max(0, s.buffUntil - os.clock()), star)
				end
			end)
			if not ok then
				warn("[DosenSim] tik: " .. tostring(err))
			end
		end
		local fine, why = pcall(Kegiatan.tick)
		if not fine then
			warn("[DosenSim] kegiatan: " .. tostring(why))
		end
		local ok, err = pcall(Street.tick, dt)
		if not ok then
			warn("[DosenSim] jalan: " .. tostring(err))
		end
	end
end)
-- Kirim perubahan tertunda empat kali per detik
task.spawn(function()
	while true do
		task.wait(0.25)
		for _, s in R.Sessions do
			if s.ready and s.dirty then
				push(s)
			end
			if s.campusDirty then
				s.campusDirty = false
				Campus.push(s)
			end
		end
	end
end)
RunService.Heartbeat:Connect(function()
	Class.tick()
end)
task.spawn(function()
	while true do
		task.wait(75)
		for p, s in R.Sessions do
			task.spawn(Data.save, p, s.data, false)
		end
		Eco.refreshFriends()
	end
end)
task.spawn(function()
	task.wait(8)
	while true do
		Social.refreshBoards()
		task.wait(60)
	end
end)
game:BindToClose(function()
	local pending = 0
	for p, s in R.Sessions do
		pending += 1
		task.spawn(function()
			Data.save(p, s.data, true)
			pending -= 1
		end)
	end
	local t = os.clock()
	while pending > 0 and os.clock() - t < 25 do
		task.wait(0.1)
	end
end)
