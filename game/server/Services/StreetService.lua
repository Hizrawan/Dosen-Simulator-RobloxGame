--!strict
-- Calon mahasiswa di Jalan Pendaftaran. Posisi dihitung dari waktu, bukan disimulasikan.
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local W = require(Shared.Config.World)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local Analytics = require(script.Parent.Analytics)
local M = {}
export type Walker = { id: string, char: string, t0: number, lane: number, dir: number, owner: number?, bench: number?, expire: number, cx: number }
M.Active = {} :: { [string]: Walker }
local function now(): number
	return workspace:GetServerTimeNow()
end
local function pick(festival: boolean, paid: boolean): string
	if festival and R.weekend() and math.random() < 0.03 then
		return S.Weekly[R.week() % #S.Weekly + 1].id
	end
	local total: number, weights: { [string]: number } = 0, {}
	for _, r in S.Order do
		local info = S.Rarity[r]
		local c = info.chance * (if festival and not paid and info.i >= 4 then E.FestivalRareMult else 1)
		weights[r] = c
		total += c
	end
	local x = math.random() * total
	local chosen = "reguler"
	for _, r in S.Order do
		x -= weights[r]
		if x <= 0 then
			chosen = r
			break
		end
	end
	local pool = S.ByRarity[chosen]
	return pool[math.random(#pool)].id
end
function M.spawn(char: string, owner: number?): Walker
	local spots = {}
	for _, s in R.Sessions do
		if not owner or s.player.UserId == owner then
			table.insert(spots, W.Plots[s.plot].X)
		end
	end
	local cx = if #spots > 0 then spots[math.random(#spots)] else 0
	local w: Walker = { id = string.sub(HttpService:GenerateGUID(false), 1, 8), char = char, t0 = now(), lane = math.random(-8, 8), dir = if math.random() < 0.5 then 1 else -1, owner = owner, expire = now() + E.WalkSeconds, cx = cx }
	M.Active[w.id] = w
	Net.ev("Street"):FireAllClients("add", w)
	return w
end
function M.position(w: Walker): Vector3
	if w.bench then
		return (W.Plots[w.bench] * CFrame.new(W.Bench)).Position
	end
	return W.walker(w.lane, w.dir, now() - w.t0, E.WalkSeconds, w.cx)
end
local function remove(w: Walker, by: number?)
	M.Active[w.id] = nil
	Net.ev("Street"):FireAllClients("del", w.id, by)
end
-- replaceId: mahasiswa yang diganti bila kelas penuh
function M.recruit(s: R.Session, id: any, replaceId: any, auto: boolean?): (boolean, string)
	local w = if type(id) == "string" then M.Active[id] else nil
	if not w then
		return false, "hilang"
	end
	if w.owner and w.owner ~= s.player.UserId then
		return false, "khusus"
	end
	local info = S.Rarity[S.ById[w.char].rarity]
	if not auto then
		local char = s.player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - M.position(w)).Magnitude > E.RecruitDistance then
			return false, "jauh"
		end
		if info.i >= 4 then
			local h = s.holds[id]
			if not h or os.clock() - h < E.HoldSeconds - 0.15 or os.clock() - h > 10 then
				return false, "tahan"
			end
		end
	end
	if s.data.cash < info.cost then
		return false, "uang"
	end
	if #s.data.students >= s.data.seats then
		local old, i = Students.find(s, replaceId)
		if not old or old.favorite then
			return false, "penuh"
		end
		-- yang sudah 4,0 diwisuda, bukan dibuang
		if old.gpa >= 4 then
			Students.graduate(s, old.id)
		else
			table.remove(s.data.students, i)
		end
	end
	if not Eco.spend(s, info.cost, "rekrut") then
		return false, "uang"
	end
	remove(w, s.player.UserId)
	s.holds = {}
	local st = Students.add(s, w.char)
	if Students.OnMission then
		Students.OnMission(s, "rekrut", 1)
	end
	Net.ev("Fx"):FireAllClients("rekrut", s.plot, st.id, w.char, s.player.UserId)
	Analytics.event(s.player, "recruit", info.cost, S.ById[w.char].rarity)
	return true, st.id
end
function M.hold(s: R.Session, id: any, on: boolean): boolean
	if on and type(id) == "string" and M.Active[id] then
		s.holds = { [id] = os.clock() }
	else
		s.holds = {}
	end
	return true
end
local acc = 0
function M.tick(dt: number)
	local n = 0
	for _ in R.Sessions do
		n += 1
	end
	if n == 0 then
		return
	end
	local fest = R.World.festivalUntil > os.clock()
	acc += dt * n / E.SpawnEvery * (if fest then E.FestivalSpawnMult else 1)
	while acc >= 1 do
		acc -= 1
		local char = pick(fest, R.World.festivalPaid)
		M.spawn(char, nil)
	end
	-- Jenius jaminan untuk pemain baru
	for p, s in R.Sessions do
		if not s.data.geniusSeen and not s.geniusSpawned and s.data.playtime >= E.GuaranteedGeniusAt then
			s.geniusSpawned = true
			s.data.geniusSeen = true
			local pool = S.ByRarity.jenius
			M.spawn(pool[math.random(#pool)].id, p.UserId)
			Net.ev("Fx"):FireClient(p, "jaminan")
		end
	end
	for _, w in M.Active do
		if now() > w.expire then
			local s = if w.owner and not w.bench then R.byUserId(w.owner) else nil
			if s then
				w.bench = s.plot
				w.expire = now() + E.GuaranteedGeniusHold
				Net.ev("Street"):FireAllClients("add", w)
			else
				remove(w)
			end
		end
	end
	-- Admin Pendaftaran
	for _, s in R.Sessions do
		if s.data.staff.admin and #s.data.students < s.data.seats then
			for _, w in M.Active do
				local r = S.ById[w.char].rarity
				if s.data.adminFilter[r] and not w.owner and now() - w.t0 > 6 and s.data.cash >= S.Rarity[r].cost then
					M.recruit(s, w.id, nil, true)
					break
				end
			end
		end
	end
end
function M.snapshot(): { Walker }
	local t = {}
	for _, w in M.Active do
		table.insert(t, w)
	end
	return t
end
return M
