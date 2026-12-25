--!strict
-- Festival, cuaca, siang-malam, papan peringkat, kostum jabatan, kendaraan, absen, misi, kode.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local DSS = game:GetService("DataStoreService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local Career = require(Shared.Config.Career)
local S = require(Shared.Config.Students)
local Ev = require(Shared.Config.Events)
local Props = require(Shared.Props)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local Data = require(script.Parent.DataService)
local M = {}
M.Boards = { wisuda = {}, level = {}, langka = {}, suka = {} } :: { [string]: { any } }
local w = R.World
local startClock = os.clock()
w.nextFestival = startClock + E.FestivalFirst
local nextRain = startClock + 240
local dayT = 0.42 -- pagi

function M.worldState(): any
	local t, now = os.clock(), workspace:GetServerTimeNow()
	return { festivalEnd = if w.festivalUntil > t then now + w.festivalUntil - t else 0, festivalNext = now + w.nextFestival - t, paid = w.festivalPaid, rain = w.rainUntil > t, night = w.night, weekend = R.weekend(), boards = M.Boards }
end
function M.pushWorld()
	Net.ev("World"):FireAllClients(M.worldState())
end
function M.festival(paid: boolean)
	local t = os.clock()
	w.festivalUntil = math.max(w.festivalUntil, t) + E.FestivalSeconds
	w.festivalPaid = paid
	Net.ev("Fx"):FireAllClients("festival", paid)
	M.pushWorld()
end
function M.tick(dt: number)
	local t = os.clock()
	if t >= w.nextFestival then
		w.nextFestival = t + E.FestivalEvery
		M.festival(false)
	end
	if t >= nextRain then
		w.rainUntil = t + 100
		nextRain = t + math.random(480, 780)
		M.pushWorld()
		task.delay(101, M.pushWorld)
	end
	-- satu hari = 12 menit, malam sekitar sepertiganya
	dayT = (dayT + dt / 720) % 1
	local clock = dayT * 24
	Lighting.ClockTime = clock
	local night = clock < 5.5 or clock > 18.5
	if night ~= w.night then
		w.night = night
		M.pushWorld()
	end
end
-- Papan peringkat ------------------------------------------------------------
local function store(name: string): OrderedDataStore?
	local ok, r = pcall(function()
		return DSS:GetOrderedDataStore(name)
	end)
	return if ok then r else nil
end
local names: { [number]: string } = {}
local function nameOf(id: number): string
	if not names[id] then
		local ok, n = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		names[id] = if ok then n else "Dosen " .. id
	end
	return names[id]
end
function M.refreshBoards()
	local defs: { [string]: string } = { wisuda = "ds2_wisuda", level = "ds2_level", langka = "ds2_langka_" .. R.week() }
	local value: { [string]: (any) -> number } = {
		wisuda = function(d: any) return d.totalGraduated end,
		level = function(d: any) return d.level end,
		langka = function(d: any) return if d.rarestWeek == R.week() then d.rarestValue else 0 end,
	}
	for k, n in defs do
		local list: { any } = {}
		local os_ = if Data.MemoryOnly then nil else store(n)
		if os_ then
			for p, s in R.Sessions do
				local v = value[k](s.data)
				if v > 0 then
					pcall(function()
						os_:SetAsync(tostring(p.UserId), math.floor(v))
					end)
				end
			end
			pcall(function()
				for i, e in os_:GetSortedAsync(false, 10):GetCurrentPage() do
					list[i] = { nameOf(tonumber(e.key) or 0), e.value }
				end
			end)
		end
		if #list == 0 then
			for p, s in R.Sessions do
				table.insert(list, { p.DisplayName, value[k](s.data) })
			end
			table.sort(list, function(a: any, b: any)
				return a[2] > b[2]
			end)
		end
		M.Boards[k] = list
	end
	local likes: { any } = {}
	for p, s in R.Sessions do
		table.insert(likes, { p.DisplayName, s.data.likes })
	end
	table.sort(likes, function(a: any, b: any)
				return a[2] > b[2]
			end)
	M.Boards.suka = likes
	M.pushWorld()
end
-- Kostum dan tag jabatan -------------------------------------------------------
function M.dress(s: R.Session)
	local char = s.player.Character
	if not char then
		return
	end
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	local head = char:FindFirstChild("Head") :: BasePart?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not torso or not head or not root then
		return
	end
	for _, c in char:GetChildren() do
		if c:GetAttribute("DSGear") then
			c:Destroy()
		end
	end
	local old = head:FindFirstChild("DSTag")
	if old then
		old:Destroy()
	end
	local rank, idx = Career.rank(s.data.level)
	local function put(id: string, to: BasePart, cf: CFrame, opt: any?)
		local m = Props.weld(id, to, cf, opt)
		m:SetAttribute("DSGear", true)
		m.Name = "Gear_" .. id
		m.Parent = char
	end
	local mid = CFrame.new(0, if torso.Name == "UpperTorso" then -0.25 else 0, 0)
	if s.passes.kostum or s.passes.starter then
		put("g_jas", torso, mid, { override = if s.passes.kostum then "FF4FA3" else "1FB5A6", material = if s.passes.kostum then Enum.Material.Neon else nil })
	elseif idx >= 7 then
		put("g_toga", torso, mid)
		put("g_topi_toga", head, CFrame.new(0, 0.25, 0))
	elseif idx >= 5 then
		put("g_jas", torso, mid)
	elseif idx >= 2 then
		put("g_batik", torso, mid)
		put("g_lanyard", torso, mid)
	else
		put("g_tas", torso, mid)
	end
	if idx >= 7 then
		for i = 1, 4 do
			put("buku_aura", root, CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 1.2, -3.2) * CFrame.Angles(0.5, 0, 0.3), { tint = nil })
		end
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "DSTag"
	bb.Size = UDim2.fromScale(7, 1.7)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.9, 0)
	bb.MaxDistance = 90
	bb.Adornee = head
	local function line(text: string, y: number, h: number, color: Color3)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, h)
		l.Position = UDim2.fromScale(0, y)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.2
		l.TextStrokeColor3 = Color3.fromRGB(30, 28, 44)
		l.Parent = bb
	end
	local stars = if s.data.level >= 110 then " " .. string.rep("★", math.min(5, (s.data.level - 100) // 10)) else ""
	line((if s.passes.vip then "👑 " else "") .. s.player.DisplayName, 0, 0.52, Color3.new(1, 1, 1))
	line(rank[2] .. " · Lv " .. s.data.level .. stars, 0.52, 0.46, Props.color(rank[6]))
	bb.Parent = head
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.WalkSpeed = if s.vehicle then 36 else 22
	end
	if s.vehicle then
		if idx >= 6 or s.passes.golf then
			put("mobil_golf", root, CFrame.new(0, -3, 0.4), if s.passes.golf then { material = Enum.Material.Neon, override = "7FD8FF" } else nil)
		else
			put("motor_kampus", root, CFrame.new(0, -3, 0))
		end
	end
end
function M.vehicle(s: R.Session): (boolean, string)
	local _, idx = Career.rank(s.data.level)
	if idx < 3 and not s.passes.golf then
		return false, "level"
	end
	s.vehicle = not s.vehicle
	M.dress(s)
	return true, ""
end
local emoteAt: { [Player]: number } = {}
function M.emote(s: R.Session, i: any): (boolean, string)
	if type(i) ~= "number" or not Ev.Emotes[i] or os.clock() - (emoteAt[s.player] or 0) < 1.5 then
		return false, "jeda"
	end
	emoteAt[s.player] = os.clock()
	Net.ev("Fx"):FireAllClients("emote", s.player.UserId, i)
	return true, ""
end
-- Harian -----------------------------------------------------------------------
function M.missionsToday(s: R.Session): { any }
	local rng = Random.new(R.day() * 7919 + s.player.UserId % 100000)
	local pool = table.clone(Career.Missions)
	local out = {}
	for _ = 1, if s.passes.vip then 4 else 3 do
		table.insert(out, table.remove(pool, rng:NextInteger(1, #pool)))
	end
	return out
end
local function rollDay(s: R.Session)
	local dl = s.data.daily
	if dl.missionDay ~= R.day() then
		dl.missionDay, dl.missions, dl.claimed = R.day(), {}, {}
	end
end
function M.progress(s: R.Session, id: string, n: number)
	rollDay(s)
	for _, m in M.missionsToday(s) do
		if m.id == id then
			local before = s.data.daily.missions[id] or 0
			s.data.daily.missions[id] = math.min(m.goal, before + n)
			s.dirty = true
			if before < m.goal and before + n >= m.goal then
				Net.ev("Fx"):FireClient(s.player, "misi", id)
			end
		end
	end
end
Students.OnMission = M.progress
function M.reward(s: R.Session, r: any, source: string): (number, number)
	local cash = 0
	if r.cash then
		cash = math.max(r.cash, math.floor(Eco.baseIncome(s) * 60 * (r.min or 0)))
		Eco.add(s, cash, source)
	end
	if r.xp then
		Eco.xp(s, r.xp)
	end
	return cash, r.xp or 0
end
function M.claimMission(s: R.Session, id: any): (boolean, any)
	rollDay(s)
	for _, m in M.missionsToday(s) do
		if m.id == id and (s.data.daily.missions[id] or 0) >= m.goal and not s.data.daily.claimed[id] then
			s.data.daily.claimed[id] = true
			local c, x = M.reward(s, Career.MissionReward, "misi")
			return true, { cash = c, xp = x }
		end
	end
	return false, "?"
end
function M.claimDaily(s: R.Session, pick: any): (boolean, any)
	local dl = s.data.daily
	if dl.lastDay == R.day() then
		return false, "sudah"
	end
	local i = dl.streak % 7 + 1
	local r = Career.Daily[i]
	if r.pick then
		local c = if type(pick) == "string" then S.ById[pick] else nil
		if not c or c.rarity ~= "prestasi" then
			return false, "pilih"
		end
		if #s.data.students >= s.data.seats then
			return false, "penuh"
		end
		Students.add(s, pick)
	end
	local c, x = M.reward(s, r, "absen")
	dl.lastDay = R.day()
	dl.streak += 1
	s.dirty = true
	return true, { cash = c, xp = x, day = i }
end
function M.code(s: R.Session, text: any): (boolean, any)
	if type(text) ~= "string" or #text > 30 then
		return false, "?"
	end
	local k = string.upper((string.gsub(text, "%s", "")))
	local r = Career.Codes[k]
	if not r then
		return false, "salah"
	end
	if s.data.codes[k] then
		return false, "sudah"
	end
	s.data.codes[k] = true
	local c, x = M.reward(s, r, "kode")
	return true, { cash = c, xp = x }
end
return M
