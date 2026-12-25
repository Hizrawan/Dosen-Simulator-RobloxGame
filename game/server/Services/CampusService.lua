--!strict
-- Petak, kursi, level, wujud, staf, dan akreditasi.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local Map = require(Shared.Config.Campus)
local W = require(Shared.Config.World)
local F = require(Shared.Formulas)
local Rules = require(Shared.BuildRules)
local Net = require(Shared.Net)
local S = require(Shared.Config.Students)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local Data = require(script.Parent.DataService)
local Analytics = require(script.Parent.Analytics)
local M = {}
function M.view(s: R.Session): any
	local d = s.data
	local list = {}
	for i, st in d.students do
		list[i] = { id = st.id, c = st.characterId, m = st.mutation, r = st.gpa >= 4, f = st.favorite }
	end
	return { plot = s.plot, owner = s.player.UserId, name = s.player.DisplayName, acc = d.accreditation, level = d.campusLevel, built = d.built, branch = d.branch, seats = d.seats, layout = d.layout, styles = d.styles, students = list, staff = d.staff, likes = d.likes, rank = d.level, vip = s.passes.vip == true }
end
function M.push(s: R.Session)
	Net.ev("Campus"):FireAllClients(M.view(s))
end
local function placeSeat(d: any)
	local p = Rules.placeSeat(d.layout)
	if p then
		table.insert(d.layout, p)
	end
end
local function changed(s: R.Session)
	s.dirty = true
	M.push(s)
	s.campusDirty = false
end
-- kind: "kursi" atau "bangun" (id = bagian kampus)
function M.buy(s: R.Session, kind: any, id: any): (boolean, any)
	local d = s.data
	if kind == "kursi" then
		if d.seats >= F.maxSeats(d.accreditation, s.passes.kursi == true) then
			return false, "batas"
		end
		if #d.layout >= E.MaxPlacedItems then
			return false, "penuh"
		end
		if not Eco.spend(s, F.seatCost(d.seats), "kursi") then
			return false, "uang"
		end
		d.seats += 1
		placeSeat(d)
	elseif kind == "bangun" then
		local node = if type(id) == "string" then Map.ById[id] else nil
		if not node or not Map.open(node, d.built, d.accreditation) then
			return false, "batas"
		end
		if not Eco.spend(s, Map.cost(node), "bangun") then
			return false, "uang"
		end
		d.built[node.id] = true
		d.campusLevel = Map.count(d.built)
	else
		return false, "?"
	end
	if Students.OnMission then
		Students.OnMission(s, "upgrade", 1)
	end
	Eco.xp(s, 5)
	Analytics.event(s.player, "upgrade_buy", if kind == "kursi" then d.seats else d.campusLevel, if kind == "kursi" then "kursi" else id)
	changed(s)
	return true, if kind == "kursi" then d.seats else d.campusLevel
end
function M.collect(s: R.Session): (boolean, number)
	local pos = R.localPos(s.player, W.Plots[s.plot])
	if not pos or (Vector3.new(pos.X, 0, pos.Z) - W.KasirPad).Magnitude > 14 then
		return false, 0
	end
	local n = Eco.collect(s)
	return n > 0, n
end
function M.buyStaff(s: R.Session, id: any): (boolean, string)
	for _, st in E.Staff do
		if st.id == id then
			if s.data.staff[id] then
				return false, "punya"
			end
			if s.data.campusLevel < st.level then
				return false, "level"
			end
			if not Eco.spend(s, st.cost, "staf") then
				return false, "uang"
			end
			s.data.staff[id] = true
			s.dirty, s.campusDirty = true, true
			return true, ""
		end
	end
	return false, "?"
end
function M.canAccredit(d: any): boolean
	local need = F.stage(d.accreditation).need
	return need ~= nil and d.cash >= need.cost and d.graduatedThisStage >= need.grads and d.campusLevel >= need.level
end
function M.accredit(s: R.Session): (boolean, string)
	local d = s.data
	if not M.canAccredit(d) then
		return false, "syarat"
	end
	local need = F.stage(d.accreditation).need
	-- akreditasi membuka lahan baru; kampus yang sudah dibangun tetap berdiri
	Eco.spend(s, need.cost, "akreditasi")
	d.accreditation += 1
	d.graduatedThisStage = 0
	Net.ev("Fx"):FireAllClients("akreditasi", s.plot, d.accreditation, s.player.DisplayName, need.grade)
	Analytics.event(s.player, "accredit", math.floor(d.playtime / 60), need.grade)
	task.delay(4.6, function()
		if R.Sessions[s.player] == s then
			changed(s)
		end
	end)
	return true, ""
end
-- Cabang baru (rebirth): bangun lagi dari ruko dengan pemasukan permanen lebih besar.
function M.rebirth(s: R.Session): (boolean, any)
	local d = s.data
	if d.accreditation < #E.Stages - 1 or d.campusLevel < E.BranchNeed then
		return false, "syarat"
	end
	d.branch += 1
	d.accreditation, d.campusLevel, d.built, d.graduatedThisStage = 0, 0, {}, 0
	d.cash, d.bank = E.StartCash, 0
	local favs: { any } = {}
	for _, st in d.students do
		if st.favorite then
			table.insert(favs, st)
		end
	end
	d.students = favs
	d.seats = math.max(E.SeatStart, #favs + E.StarterStudents)
	for i = #d.layout, 1, -1 do
		if d.layout[i].itemId == "seat" then
			table.remove(d.layout, i)
		end
	end
	for _ = 1, d.seats do
		placeSeat(d)
	end
	local pool = S.ByRarity.reguler
	for _ = 1, E.StarterStudents do
		table.insert(d.students, Data.newStudent(pool[math.random(#pool)].id))
	end
	changed(s)
	Net.ev("Fx"):FireAllClients("cabang", s.plot, d.branch, s.player.DisplayName, s.player.UserId)
	Analytics.event(s.player, "rebirth", d.branch, "")
	return true, d.branch
end
return M
